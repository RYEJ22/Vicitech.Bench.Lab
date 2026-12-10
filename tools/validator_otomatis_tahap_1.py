#!/usr/bin/env python3
"""
Validator Otomatis & Generator Luau Tahap 1 — ViciTech Bench Lab (Single Source of Truth)

Penggunaan:
  Mode ketat (DoD Tahap 1 — wajib 20 skenario FREE_01..FREE_20):
    python validate_tahap1.py data_schema_master.json scenarios_master_template.csv localization_id_template.csv

  Mode draf sementara (saat curator masih mengisi sebagian baris):
    python validate_tahap1.py data_schema_master.json scenarios_master_template.csv localization_id_template.csv --allow-partial

  Ekspor otomatis ModuleScript Luau setelah lolos validasi:
    python validate_tahap1.py data_schema_master.json scenarios_master_template.csv localization_id_template.csv --export-luau ./luau_out
"""

import argparse
import copy
import csv
import json
import math
import re
import sys
from pathlib import Path
from typing import Any

EXPECTED_COLUMNS = [
    "scenario_id", "scenario_type", "assembly_scope", "tier", "difficulty",
    "base_build_id", "mutations_expr", "checks_or_root_cause", "post_code",
    "multimeter_readings", "stress_test_readings", "red_herring_cue_key",
    "red_herring_wrong_action", "red_herring_feedback_key", "exam_time_sec",
    "title_key", "symptom_key", "edu_summary_key",
]

STRESS_TEST_SCHEMA = {
    "display_out": "bool",
    "cpu_temp_load": "number",
    "gpu_temp_load": "number",
    "system_watt": "number",
}


def cell(row: dict[str, Any], key: str) -> str:
    val = row.get(key)
    return val.strip() if isinstance(val, str) else ""


def parse_bool(raw: str) -> tuple[bool, bool]:
    if raw == "true":
        return True, True
    if raw == "false":
        return True, False
    return False, False


def parse_number(raw: str) -> tuple[bool, float]:
    try:
        val = float(raw)
        if math.isnan(val) or math.isinf(val):
            return False, 0.0
        return True, val
    except ValueError:
        return False, 0.0


def get_nested(obj: dict[str, Any], dot_path: str) -> tuple[bool, Any]:
    cur: Any = obj
    for part in dot_path.split("."):
        if isinstance(cur, dict) and part in cur:
            cur = cur[part]
        else:
            return False, None
    return True, cur


def set_nested(obj: dict[str, Any], dot_path: str, value: Any) -> None:
    parts = dot_path.split(".")
    cur = obj
    for part in parts[:-1]:
        cur = cur[part]
    cur[parts[-1]] = value


def del_nested(obj: dict[str, Any], dot_path: str) -> bool:
    parts = dot_path.split(".")
    cur = obj
    for part in parts[:-1]:
        if isinstance(cur, dict) and part in cur:
            cur = cur[part]
        else:
            return False
    if isinstance(cur, dict) and parts[-1] in cur:
        del cur[parts[-1]]
        return True
    return False


def has_cycle(nodes: list[str], edges: list[list[str]]) -> bool:
    adj: dict[str, list[str]] = {n: [] for n in nodes}
    for u, v in edges:
        if u in adj:
            adj[u].append(v)
    state: dict[str, int] = {n: 0 for n in nodes}

    def dfs(u: str) -> bool:
        state[u] = 1
        for v in adj.get(u, []):
            if state.get(v, 0) == 1:
                return True
            if state.get(v, 0) == 0 and dfs(v):
                return True
        state[u] = 2
        return False

    return any(state[n] == 0 and dfs(n) for n in nodes)


def validate_master_schema(schema: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    components = schema.get("components", {})
    base_builds = schema.get("base_builds", {})
    actions = schema.get("action_registry", {})
    root_causes = schema.get("root_causes", {})
    sop = schema.get("global_sop_rules", {})

    for bid, bdata in base_builds.items():
        for slot, pdata in bdata.get("installed_parts", {}).items():
            cid = pdata.get("id")
            if cid not in components:
                errors.append(f"[SCHEMA:BaseBuilds:{bid}] Komponen tidak ada di components: {slot} -> {cid}")
        for spare in bdata.get("bench_spare_parts", []):
            if spare not in components:
                errors.append(f"[SCHEMA:BaseBuilds:{bid}] bench_spare_parts tidak ada di components: {spare}")

    for rcid, rc in root_causes.items():
        req_actions = rc.get("required_actions", [])
        for act in req_actions:
            if act not in actions:
                errors.append(f"[SCHEMA:RootCauses:{rcid}] Aksi tidak terdaftar di action_registry: {act}")
        pairs = rc.get("required_order_pairs", [])
        for pair in pairs:
            if not isinstance(pair, list) or len(pair) != 2:
                errors.append(f"[SCHEMA:RootCauses:{rcid}] Format required_order_pairs tidak valid: {pair}")
                continue
            for act in pair:
                if act not in actions:
                    errors.append(f"[SCHEMA:RootCauses:{rcid}] Aksi urutan tidak ada di action_registry: {act}")
                if act not in req_actions:
                    errors.append(f"[SCHEMA:RootCauses:{rcid}] Aksi urutan tidak masuk required_actions: {act}")
        if has_cycle(req_actions, pairs):
            errors.append(f"[SCHEMA:RootCauses:{rcid}] required_order_pairs mengandung siklus (deadlock).")

    for rule in sop.get("sequence_rules", []):
        for field in ("required_prior_action", "before_action"):
            act = rule.get(field)
            if act not in actions:
                errors.append(f"[SCHEMA:GlobalSOPRules] Aksi tidak ada di action_registry: {act}")

    return errors


def load_localization(path: Path, schema: dict[str, Any]) -> tuple[dict[str, str], list[str]]:
    errors: list[str] = []
    loc_map: dict[str, str] = {}
    forbidden_tokens = schema.get("forbidden_internal_tokens_in_text", [])

    with path.open("r", encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        if reader.fieldnames != ["key", "category", "text_id"]:
            errors.append(f"[LOC:HEADER] Header lokalisasi harus ['key', 'category', 'text_id'], ditemukan: {reader.fieldnames}")
            return loc_map, errors

        for idx, row in enumerate(reader, start=2):
            if None in row or any(v is None for v in row.values()):
                errors.append(f"[LOC:{idx}] Baris CSV tidak lengkap / kelebihan kolom.")
                continue
            k = cell(row, "key")
            t = cell(row, "text_id")
            if not k or not t:
                errors.append(f"[LOC:{idx}] Key atau text_id kosong.")
            elif k in loc_map:
                errors.append(f"[LOC:{idx}] Duplikat localization key: {k}")
            else:
                loc_map[k] = t
                for tok in forbidden_tokens:
                    if tok in t:
                        errors.append(f"[LOC:{idx}] Token internal '{tok}' bocor di teks pemain untuk key {k}.")

    return loc_map, errors


def compute_total_tdp(state: dict[str, Any], components: dict[str, Any]) -> int:
    total = 0
    for slot, pdata in state.get("installed_parts", {}).items():
        if not isinstance(pdata, dict) or not pdata.get("installed", True):
            continue
        comp = components.get(pdata.get("id", ""), {})
        total += int(comp.get("tdp_watt", 0))
    return total


def validate_and_apply_mutations(
    sid: str,
    base_id: str,
    mut_expr: str,
    schema: dict[str, Any],
) -> tuple[dict[str, Any], list[dict[str, Any]], set[str], list[str]]:
    errors: list[str] = []
    components = schema["components"]
    base_builds = schema["base_builds"]
    mschema = schema["mutation_schema"]
    root_keys = mschema["root_keys"]
    part_props = mschema["installed_part_props"]
    slot_cat_map = mschema["slot_category_map"]

    mutated = copy.deepcopy(base_builds[base_id]) if base_id in base_builds else {}
    parsed_mutations: list[dict[str, Any]] = []
    mutated_paths: set[str] = set()

    if not mut_expr or mut_expr == "NONE":
        return mutated, parsed_mutations, mutated_paths, errors

    for seg in mut_expr.split(";"):
        seg = seg.strip()
        if not seg:
            continue

        # Operasi DEL (!path)
        if seg.startswith("!"):
            target_path = seg[1:].strip()
            if not target_path:
                errors.append(f"[{sid}] Mutasi DEL kosong: {seg}")
                continue
            parts = target_path.split(".")
            if len(parts) == 2 and parts[0] == "installed_parts":
                if parts[1] not in mutated.get("installed_parts", {}):
                    errors.append(f"[{sid}] Mutasi DEL merujuk slot yang tidak ada di {base_id}: {target_path}")
                else:
                    del_nested(mutated, target_path)
                    mutated_paths.add(target_path)
                    parsed_mutations.append({"path": target_path, "op": "DEL"})
            else:
                errors.append(f"[{sid}] Mutasi DEL hanya diizinkan pada slot installed_parts.<Slot>: {seg}")
            continue

        # Operasi SET (path=value)
        if "=" not in seg:
            errors.append(f"[{sid}] Sintaks mutasi tidak valid (wajib path=val atau !path): {seg}")
            continue

        path, raw_val = seg.split("=", 1)
        path = path.strip()
        raw_val = raw_val.strip()

        if path in root_keys:
            spec = root_keys[path]
            stype = spec["type"]
            if stype == "bool":
                ok, bval = parse_bool(raw_val)
                if not ok:
                    errors.append(f"[{sid}] Nilai mutasi {path} harus true/false, ditemukan: {raw_val}")
                    continue
                mutated[path] = bval
                parsed_mutations.append({"path": path, "op": "SET", "value": bval})
            elif stype == "enum":
                if raw_val not in spec["values"]:
                    errors.append(f"[{sid}] Nilai mutasi {path} tidak valid ({raw_val}); harus salah satu dari {spec['values']}")
                    continue
                mutated[path] = raw_val
                parsed_mutations.append({"path": path, "op": "SET", "value": raw_val})
            elif stype == "component_list":
                if not (raw_val.startswith("[") and raw_val.endswith("]")):
                    errors.append(f"[{sid}] {path} harus memakai format [item1,item2].")
                    continue
                items = [p.strip() for p in raw_val[1:-1].split(",") if p.strip()]
                bad = [p for p in items if p not in components]
                for p in bad:
                    errors.append(f"[{sid}] Komponen di {path} tidak terdaftar di data_schema_master.json: {p}")
                mutated[path] = items
                parsed_mutations.append({"path": path, "op": "SET", "value": items})
            mutated_paths.add(path)
            continue

        if path.startswith("installed_parts."):
            parts = path.split(".")
            if len(parts) != 3:
                errors.append(f"[{sid}] Path mutasi installed_parts harus 3 segmen (installed_parts.<Slot>.<prop>): {path}")
                continue
            _, slot, prop = parts
            if slot not in mutated.get("installed_parts", {}):
                errors.append(f"[{sid}] Slot '{slot}' tidak ada di {base_id}: {path}")
                continue
            if prop not in part_props:
                errors.append(f"[{sid}] Properti '{prop}' tidak valid pada {path} (kemungkinan typo).")
                continue
            spec = part_props[prop]
            stype = spec["type"]
            if stype == "bool":
                ok, bval = parse_bool(raw_val)
                if not ok:
                    errors.append(f"[{sid}] Nilai {path} harus true/false, ditemukan: {raw_val}")
                    continue
                val: Any = bval
            elif stype == "enum":
                if raw_val not in spec["values"]:
                    errors.append(f"[{sid}] Nilai {path} tidak valid ({raw_val}); diizinkan: {spec['values']}")
                    continue
                val = raw_val
            elif stype == "component_id":
                if raw_val not in components:
                    errors.append(f"[{sid}] Komponen '{raw_val}' pada {path} tidak terdaftar.")
                    continue
                expected_cat = slot_cat_map.get(slot)
                actual_cat = components[raw_val].get("category")
                if expected_cat and actual_cat != expected_cat:
                    errors.append(f"[{sid}] Kategori komponen '{raw_val}' ({actual_cat}) tidak cocok dengan slot '{slot}' ({expected_cat}).")
                    continue
                val = raw_val
            else:
                errors.append(f"[{sid}] Tipe properti tidak dikenali: {stype}")
                continue

            set_nested(mutated, path, val)
            mutated_paths.add(path)
            parsed_mutations.append({"path": path, "op": "SET", "value": val})
            continue

        errors.append(f"[{sid}] Path mutasi tidak dikenali (kemungkinan typo): {path}")

    return mutated, parsed_mutations, mutated_paths, errors


def check_root_cause_semantics(
    sid: str,
    rcid: str,
    mutated_state: dict[str, Any],
    mutated_paths: set[str],
    schema: dict[str, Any],
) -> list[str]:
    errors: list[str] = []
    components = schema["components"]
    rc = schema["root_causes"][rcid]

    # 1. Pastikan mutasi menyentuh expected_mutation_paths (cocok dengan target_slot)
    expected_paths = set(rc.get("expected_mutation_paths", []))
    if expected_paths and not (mutated_paths & expected_paths):
        errors.append(
            f"[{sid}] Semantik {rcid}: mutasi tidak menyentuh target_slot '{rc['target_slot']}' "
            f"(diharapkan minimal salah satu dari {sorted(expected_paths)})."
        )

    # 2. Pastikan goal_state benar-benar dilanggar oleh mutated_state
    violated_any = False
    for gkey, gval in rc.get("goal_state", {}).items():
        if gkey == "psu_wattage_tdp_rule":
            psu_slot = mutated_state.get("installed_parts", {}).get("PSU", {})
            psu_comp = components.get(psu_slot.get("id", ""), {})
            psu_watt = int(psu_comp.get("wattage", 0))
            total_tdp = compute_total_tdp(mutated_state, components)
            req_watt = math.ceil(total_tdp * gval["multiplier"] + gval["base_overhead_watt"])
            if psu_watt < req_watt:
                violated_any = True
            else:
                errors.append(
                    f"[{sid}] Semantik {rcid}: PSU saat ini ({psu_watt}W) masih cukup untuk kebutuhan TDP ({req_watt}W; total TDP {total_tdp}W)."
                )
        else:
            exists, cur_val = get_nested(mutated_state, gkey)
            if not exists or cur_val != gval:
                violated_any = True

    if not violated_any:
        errors.append(f"[{sid}] Semantik {rcid}: state setelah mutasi sudah memenuhi seluruh goal_state (tidak ada kerusakan aktif).")

    return errors


def validate_scenarios(
    scen_path: Path,
    schema: dict[str, Any],
    loc_map: dict[str, str],
    allow_partial: bool,
) -> tuple[list[dict[str, Any]], list[str]]:
    errors: list[str] = []
    parsed_rows: list[dict[str, Any]] = []
    seen_ids: dict[str, str] = {}

    components = schema["components"]
    base_builds = schema["base_builds"]
    assembly_checks = schema["assembly_checks"]
    root_causes = schema["root_causes"]
    wrong_actions = set(schema["wrong_actions"])

    with scen_path.open("r", encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        if reader.fieldnames != EXPECTED_COLUMNS:
            errors.append(f"[HEADER] Kolom CSV tidak sesuai 18 kolom standar. Ditemukan: {reader.fieldnames}")
            return parsed_rows, errors

        for idx, row in enumerate(reader, start=2):
            if None in row or any(v is None for v in row.values()):
                errors.append(f"[ROW:{idx}] Baris CSV pendek/rusak (jumlah kolom tidak sama dengan 18).")
                continue

            sid = cell(row, "scenario_id")
            if not sid or sid in seen_ids:
                errors.append(f"[ROW:{idx}] scenario_id kosong atau duplikat: '{sid}'")
                continue

            stype = cell(row, "scenario_type")
            scope = cell(row, "assembly_scope")
            tier = cell(row, "tier")
            diff_raw = cell(row, "difficulty")
            base_id = cell(row, "base_build_id")
            seen_ids[sid] = stype

            # 1. Validasi tier & difficulty
            if tier not in {"FREE", "PRO"}:
                errors.append(f"[{sid}] tier tidak valid: '{tier}' (wajib FREE atau PRO).")
            try:
                difficulty = int(diff_raw)
                if not (1 <= difficulty <= 5):
                    errors.append(f"[{sid}] difficulty di luar rentang 1-5: {difficulty}")
            except ValueError:
                errors.append(f"[{sid}] difficulty bukan angka bulat: '{diff_raw}'")
                difficulty = 1

            # 2. Validasi scenario_type & assembly_scope
            if stype == "ASSEMBLY" and scope not in {"PARTIAL", "FULL"}:
                errors.append(f"[{sid}] ASSEMBLY wajib assembly_scope PARTIAL atau FULL.")
            elif stype == "TROUBLESHOOT" and scope != "NONE":
                errors.append(f"[{sid}] TROUBLESHOOT wajib assembly_scope NONE.")
            elif stype not in {"ASSEMBLY", "TROUBLESHOOT"}:
                errors.append(f"[{sid}] scenario_type tidak valid: '{stype}'")

            if scope == "PARTIAL":
                if cell(row, "post_code") != "POST_NONE" or cell(row, "multimeter_readings") != "NONE" or cell(row, "stress_test_readings") != "NONE":
                    errors.append(f"[{sid}] ASSEMBLY PARTIAL wajib POST_NONE, multimeter NONE, dan stress_test NONE.")

            # 3. Validasi base_build_id & mutasi
            if base_id not in base_builds:
                errors.append(f"[{sid}] base_build_id tidak terdaftar: '{base_id}'")
                mutated_state, parsed_muts, mut_paths = {}, [], set()
            else:
                mutated_state, parsed_muts, mut_paths, m_errs = validate_and_apply_mutations(
                    sid, base_id, cell(row, "mutations_expr"), schema
                )
                errors.extend(m_errs)

            # 4. Validasi checks_or_root_cause & semantik
            corc = cell(row, "checks_or_root_cause")
            parsed_checks: list[str] = []
            root_cause_id: str | None = None

            if stype == "ASSEMBLY":
                parsed_checks = [c.strip() for c in corc.split(",") if c.strip()]
                if not parsed_checks:
                    errors.append(f"[{sid}] ASSEMBLY wajib memiliki minimal 1 check.")
                tray_parts = mutated_state.get("tray_parts", [])
                cat_counts: dict[str, int] = {}
                for cid in tray_parts:
                    if cid in components:
                        cat = components[cid]["category"]
                        cat_counts[cat] = cat_counts.get(cat, 0) + 1

                for c in parsed_checks:
                    if c not in assembly_checks:
                        errors.append(f"[{sid}] AssemblyCheck tidak terdaftar: '{c}'")
                        continue
                    req_cat = assembly_checks[c].get("requires_category")
                    min_cnt = assembly_checks[c].get("min_count", 1)
                    if req_cat and cat_counts.get(req_cat, 0) < min_cnt:
                        errors.append(
                            f"[{sid}] Cek '{c}' membutuhkan minimal {min_cnt} komponen kategori '{req_cat}' di tray_parts."
                        )

                if scope == "FULL":
                    for core_cat in ("Case", "Motherboard", "CPU", "Cooler", "RAM", "Storage", "PSU"):
                        if cat_counts.get(core_cat, 0) < 1:
                            errors.append(f"[{sid}] ASSEMBLY FULL kekurangan komponen wajib kategori '{core_cat}' di tray_parts.")
                    cpus = [components[c] for c in tray_parts if c in components and components[c]["category"] == "CPU"]
                    if cpus and not cpus[0].get("has_igpu", False) and cat_counts.get("GPU", 0) < 1:
                        errors.append(f"[{sid}] ASSEMBLY FULL memakai CPU non-iGPU tetapi tidak menyediakan GPU di tray_parts.")
                    if "post_boot_ok" not in parsed_checks:
                        errors.append(f"[{sid}] ASSEMBLY FULL wajib mencantumkan cek 'post_boot_ok'.")

            elif stype == "TROUBLESHOOT":
                if corc not in root_causes:
                    errors.append(f"[{sid}] root_cause tidak terdaftar di data_schema_master.json: '{corc}'")
                else:
                    root_cause_id = corc
                    if base_id in base_builds:
                        errors.extend(check_root_cause_semantics(sid, corc, mutated_state, mut_paths, schema))

            # 5. Validasi POST, Multimeter, & Stress Test
            post_code = cell(row, "post_code")
            if not post_code.startswith("POST_"):
                errors.append(f"[{sid}] post_code wajib berawalan POST_: '{post_code}'")

            mm_raw = cell(row, "multimeter_readings")
            mm_parsed: Any = mm_raw
            if mm_raw not in {"NONE", "ALL_NOMINAL"}:
                mm_parsed = {}
                for pair in mm_raw.split(";"):
                    pair = pair.strip()
                    if not re.match(r"^[A-Za-z0-9_]+=\d+(\.\d+)?$", pair):
                        errors.append(f"[{sid}] Format multimeter_readings tidak valid (harus rail=angka): '{pair}'")
                    else:
                        rk, rv = pair.split("=", 1)
                        mm_parsed[rk] = float(rv)

            st_raw = cell(row, "stress_test_readings")
            st_parsed: Any = "NONE"
            if st_raw != "NONE":
                st_parsed = {}
                for pair in st_raw.split(";"):
                    pair = pair.strip()
                    if "=" not in pair:
                        errors.append(f"[{sid}] Format stress_test_readings tidak valid: '{pair}'")
                        continue
                    sk, sv = pair.split("=", 1)
                    sk, sv = sk.strip(), sv.strip()
                    if sk not in STRESS_TEST_SCHEMA:
                        errors.append(f"[{sid}] Key stress_test_readings tidak dikenal: '{sk}'")
                        continue
                    if STRESS_TEST_SCHEMA[sk] == "bool":
                        ok, bval = parse_bool(sv)
                        if not ok:
                            errors.append(f"[{sid}] stress_test_readings.{sk} harus true/false: '{sv}'")
                        else:
                            st_parsed[sk] = bval
                    else:
                        ok, nval = parse_number(sv)
                        if not ok or nval < 0:
                            errors.append(f"[{sid}] stress_test_readings.{sk} harus angka >= 0: '{sv}'")
                        else:
                            st_parsed[sk] = nval

            # 6. Validasi exam_time_sec (300 - 600)
            exam_raw = cell(row, "exam_time_sec")
            try:
                exam_sec = int(exam_raw)
                if not (300 <= exam_sec <= 600):
                    errors.append(f"[{sid}] exam_time_sec di luar rentang 300-600: {exam_sec}")
            except ValueError:
                errors.append(f"[{sid}] exam_time_sec bukan angka bulat: '{exam_raw}'")
                exam_sec = 480

            # 7. Validasi Red Herring (semua NONE atau semua terisi)
            rh_cue = cell(row, "red_herring_cue_key")
            rh_act = cell(row, "red_herring_wrong_action")
            rh_fb = cell(row, "red_herring_feedback_key")
            rh_vals = [rh_cue, rh_act, rh_fb]
            red_herrings = []
            if not (all(v == "NONE" for v in rh_vals) or all(v != "NONE" for v in rh_vals)):
                errors.append(f"[{sid}] 3 kolom red_herring harus semua NONE atau semua terisi.")
            elif rh_cue != "NONE":
                if rh_act not in wrong_actions:
                    errors.append(f"[{sid}] red_herring_wrong_action tidak valid: '{rh_act}'")
                for k in (rh_cue, rh_fb):
                    if k not in loc_map:
                        errors.append(f"[{sid}] Missing localization key: '{k}'")
                red_herrings.append({
                    "cue_key": rh_cue,
                    "wrong_action": rh_act,
                    "penalty": 10,
                    "feedback_key": rh_fb,
                })

            # 8. Validasi localization keys skenario
            for col in ("title_key", "symptom_key", "edu_summary_key"):
                k = cell(row, col)
                if k not in loc_map:
                    errors.append(f"[{sid}] Missing localization key ({col}): '{k}'")

            parsed_rows.append({
                "scenario_id": sid,
                "scenario_type": stype,
                "assembly_scope": scope,
                "tier": tier,
                "difficulty": difficulty,
                "base_build_id": base_id,
                "mutations": parsed_muts,
                "assembly_checks": parsed_checks if stype == "ASSEMBLY" else None,
                "root_cause_id": root_cause_id,
                "diagnostic_readings": {
                    "post_code": post_code,
                    "multimeter": mm_parsed,
                    "stress_test": st_parsed,
                },
                "red_herrings": red_herrings,
                "scoring_config": {
                    "base_score": 100,
                    "min_score_floor": 0,
                    "repeat_penalty_allowed": True,
                    "pass_criteria": {"min_sop_score": 80},
                    "mode_overrides": {
                        "PRACTICE": {"instant_fail_on_fatal": False, "time_limit_sec": None},
                        "EXAM": {"instant_fail_on_fatal": True, "time_limit_sec": exam_sec},
                    },
                },
                "title_key": cell(row, "title_key"),
                "symptom_key": cell(row, "symptom_key"),
                "edu_summary_key": cell(row, "edu_summary_key"),
            })

    # 9. Validasi kelengkapan 20 skenario gratis (default ketat kecuali --allow-partial)
    if not allow_partial:
        for i in range(1, 21):
            expected_id = f"FREE_{i:02d}"
            expected_type = "ASSEMBLY" if i <= 10 else "TROUBLESHOOT"
            if expected_id not in seen_ids:
                errors.append(f"[COMPLETENESS] Skenario wajib belum ada: {expected_id} (diharapkan {expected_type}).")
            elif seen_ids[expected_id] != expected_type:
                errors.append(f"[COMPLETENESS] {expected_id} bertipe {seen_ids[expected_id]}, seharusnya {expected_type}.")

    # 10. Validasi kunci lokalisasi global dari data_schema_master.json (zero drift)
    required_keys: set[str] = set(schema.get("required_ui_loc_keys", []))
    for cid, cdata in components.items():
        tk = cdata.get("tooltip_key")
        if tk:
            required_keys.add(tk)
        else:
            errors.append(f"[SCHEMA:Components:{cid}] Tidak memiliki tooltip_key.")

    sop = schema.get("global_sop_rules", {})
    for rule in sop.get("state_preconditions", []) + sop.get("sequence_rules", []):
        required_keys.add(rule["msg_key"])
    for rule in sop.get("generic_minor_rules", {}).values():
        required_keys.add(rule["msg_key"])

    for chk_name, chk_data in assembly_checks.items():
        required_keys.add(chk_data["fail_msg_key"])

    for rk in sorted(required_keys):
        if rk not in loc_map:
            errors.append(f"[GLOBAL_LOC] Missing required localization key: '{rk}'")

    return parsed_rows, errors


def to_luau(val: Any, indent: int = 0) -> str:
    sp = "\t" * indent
    sp_in = "\t" * (indent + 1)
    if val is None:
        return "nil"
    if isinstance(val, bool):
        return "true" if val else "false"
    if isinstance(val, (int, float)):
        return str(val)
    if isinstance(val, str):
        escaped = val.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
        return f'"{escaped}"'
    if isinstance(val, list):
        if not val:
            return "{}"
        items = [f"{sp_in}{to_luau(x, indent + 1)}," for x in val]
        return "{\n" + "\n".join(items) + f"\n{sp}}}"
    if isinstance(val, dict):
        if not val:
            return "{}"
        lines = []
        for k, v in val.items():
            if v is None:
                continue
            key_str = k if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", str(k)) else f'[{to_luau(str(k))}]'
            lines.append(f"{sp_in}{key_str} = {to_luau(v, indent + 1)},")
        return "{\n" + "\n".join(lines) + f"\n{sp}}}"
    raise TypeError(f"Unsupported type for Luau serialization: {type(val)}")


def export_luau_modules(out_dir: Path, schema: dict[str, Any], scenarios: list[dict[str, Any]], loc_map: dict[str, str]) -> None:
    rep_dir = out_dir / "ReplicatedStorage" / "Data"
    srv_dir = out_dir / "ServerStorage" / "Data"
    rep_dir.mkdir(parents=True, exist_ok=True)
    srv_dir.mkdir(parents=True, exist_ok=True)

    scen_dict = {row["scenario_id"]: row for row in scenarios}

    files = {
        rep_dir / "Components.lua": schema["components"],
        rep_dir / "LocalizationStrings.lua": loc_map,
        srv_dir / "BaseBuilds.lua": schema["base_builds"],
        srv_dir / "ActionRegistry.lua": schema["action_registry"],
        srv_dir / "GlobalSOPRules.lua": schema["global_sop_rules"],
        srv_dir / "RootCauses.lua": schema["root_causes"],
        srv_dir / "Scenarios.lua": scen_dict,
    }
    for fpath, payload in files.items():
        header = f"-- AUTO-GENERATED from data_schema_master.json (v{schema['schema_version']})\nreturn "
        fpath.write_text(header + to_luau(payload) + "\n", encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description="Validator & Luau Generator Tahap 1 ViciTech Bench Lab")
    parser.add_argument("schema_json", type=Path, help="Path ke data_schema_master.json")
    parser.add_argument("scenarios_csv", type=Path, help="Path ke scenarios_master_template.csv")
    parser.add_argument("localization_csv", type=Path, help="Path ke localization_id_template.csv")
    parser.add_argument("--allow-partial", action="store_true", help="Izinkan jumlah skenario < 20 saat masa draf")
    parser.add_argument("--export-luau", type=Path, default=None, help="Direktori output untuk generate ModuleScript .lua")
    args = parser.parse_args()

    schema = json.loads(args.schema_json.read_text(encoding="utf-8-sig"))
    schema_errors = validate_master_schema(schema)
    loc_map, loc_errors = load_localization(args.localization_csv, schema)
    scenarios, scen_errors = validate_scenarios(args.scenarios_csv, schema, loc_map, args.allow_partial)

    all_errors = schema_errors + loc_errors + scen_errors
    if all_errors:
        print(f"GAGAL VALIDASI ({len(all_errors)} error ditemukan):")
        for e in all_errors:
            print("  -", e)
        return 1

    mode_label = "DRAF PARSIAL" if args.allow_partial else "KETAT (20/20 LENGKAP)"
    print(f"SUKSES [{mode_label}]: {len(scenarios)} skenario & {len(loc_map)} string lokalisasi lulus validasi (0 error).")

    if args.export_luau:
        export_luau_modules(args.export_luau, schema, scenarios, loc_map)
        print(f"EXPORT SELESAI: 7 file ModuleScript Luau berhasil dibuat di {args.export_luau}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
