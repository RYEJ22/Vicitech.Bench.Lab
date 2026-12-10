#!/usr/bin/env python3
"""
Validate all installed Agent Skills (.claude/skills/) for:
  1. Zero UTF-8 BOMs (which break strict YAML frontmatter parsers).
  2. Valid YAML frontmatter with `name` and `description`.
  3. Folder name matches frontmatter `name` (Agent Skills spec).
  4. Zero duplicate skill names.
  5. All local relative markdown links resolve to real files.

Usage:
  python scripts/validate-toolkit-skills.py [project_root]
"""

import re
import sys
from pathlib import Path


def parse_frontmatter(text: str) -> dict[str, str]:
    m = re.match(r"^---\s*\n(.*?)\n---", text, re.S)
    if not m:
        return {}
    fm: dict[str, str] = {}
    cur_key = None
    for line in m.group(1).splitlines():
        if re.match(r"^[A-Za-z0-9_-]+\s*:", line):
            k, v = line.split(":", 1)
            cur_key = k.strip()
            fm[cur_key] = v.strip().strip('"').strip("'")
        elif cur_key and (line.startswith("  ") or line.startswith("\t")):
            fm[cur_key] = (fm[cur_key] + " " + line.strip()).strip()
    return fm


def validate(root: Path) -> int:
    skills_dir = root / ".claude" / "skills"
    if not skills_dir.is_dir():
        print(f"ERROR: Missing skills directory: {skills_dir}")
        return 1

    errors: list[str] = []
    seen_names: dict[str, Path] = {}
    skill_dirs = sorted(p for p in skills_dir.iterdir() if p.is_dir())

    for sdir in skill_dirs:
        skill_md = sdir / "SKILL.md"
        if not skill_md.is_file():
            errors.append(f"[{sdir.name}] Missing SKILL.md")
            continue

        raw = skill_md.read_bytes()
        if raw.startswith(b"\xef\xbb\xbf"):
            errors.append(f"[{sdir.name}] SKILL.md has a leading UTF-8 BOM (breaks YAML frontmatter parsers)")
            raw = raw[3:]

        txt = raw.decode("utf-8", errors="replace").replace("\r\n", "\n")
        fm = parse_frontmatter(txt)
        name = fm.get("name", "")
        desc = fm.get("description", "")

        if not name:
            errors.append(f"[{sdir.name}] Missing frontmatter `name`")
        elif name != sdir.name:
            errors.append(f"[{sdir.name}] Folder name '{sdir.name}' != frontmatter name '{name}'")
        elif name in seen_names:
            errors.append(f"[{sdir.name}] Duplicate skill name '{name}' (already at {seen_names[name]})")
        else:
            seen_names[name] = sdir

        if not desc or desc in {">", "|"}:
            errors.append(f"[{sdir.name}] Missing or empty frontmatter `description`")

        stripped = re.sub(r"```.*?```", "", txt, flags=re.S)
        for link in re.findall(r"\[[^\]]+\]\(([^)]+)\)", stripped):
            target = link.split("#", 1)[0].strip()
            if not target or target.startswith(("http://", "https://", "mailto:")):
                continue
            resolved = (sdir / target).resolve()
            if not resolved.exists():
                errors.append(f"[{sdir.name}] Broken relative link: ({link}) -> {resolved}")

    for afrxo_skill in ("luau-expert", "roblox-dev", "roblox-toolchain", "roblox-ui-fusion"):
        if afrxo_skill in seen_names:
            shared_policy = root / ".claude" / "shared" / "integration-policy.md"
            if not shared_policy.is_file():
                errors.append(f"Missing required shared policy: {shared_policy}")
            break

    if errors:
        print(f"SKILL VALIDATION FAILED ({len(errors)} error(s)):")
        for e in errors:
            print("  -", e)
        return 1

    print(f"SKILL VALIDATION OK: {len(seen_names)} skill(s) verified with 0 BOMs, 0 collisions, and 0 broken links.")
    return 0


if __name__ == "__main__":
    target_root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path.cwd()
    sys.exit(validate(target_root))
