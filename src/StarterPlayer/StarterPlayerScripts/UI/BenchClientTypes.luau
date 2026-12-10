--!strict
--[[
	BenchClientTypes (StarterPlayer/StarterPlayerScripts/UI/BenchClientTypes.luau)
	Shared strict type contracts for sanitized server-to-client bench state,
	diagnostic reports, scenario summaries, and completion reports.
]]

export type ClientInstalledPartView = {
	id: string,
	installed: boolean?,
	orientation: string?,
}

export type ClientCableView = {
	atx24_plugged: boolean,
	eps8_plugged: boolean,
	pcie_power_plugged: boolean,
	fan_hub_plugged: boolean,
	front_panel_plugged: boolean,
}

export type ClientBenchView = {
	psu_switch_on: boolean,
	ac_cord_plugged: boolean,
	display_cable_port: string,
	standoffs_installed: boolean,
	paste_applied: boolean,
	cooler_plastic_removed: boolean,
	stress_test_passed: boolean,
	has_diagnostic_check: boolean,
	cables: ClientCableView?,
	tray_parts: { string },
	bench_spare_parts: { string },
	installed_parts: { [string]: ClientInstalledPartView },
}

export type ClientComponentMeta = {
	name: string,
	category: string,
	tooltip_key: string?,
}

export type ClientViolation = {
	severity: string,
	penalty: number,
	msg_key: string,
	is_red_herring: boolean?,
}

export type ScenarioSummary = {
	scenario_id: string,
	scenario_type: string,
	tier: string,
	difficulty: number,
	title_key: string,
	exam_time_sec: number,
	completed: boolean,
	best_score: number?,
	passed_free: boolean?,
	passed_exam: boolean?,
	attempts: number?,
}

export type VisualClueReport = {
	slot: string,
	fault_detected: boolean,
	clue_key: string,
}

export type PostCardReport = {
	powered: boolean,
	display_code: string,
	beep_key: string,
	meaning_key: string,
}

export type MultimeterEntry = {
	rail_key: string,
	label: string,
	voltage: number,
	formatted: string,
}

export type MultimeterReport = {
	powered: boolean,
	rail_group: string,
	status_key: string,
	entries: { MultimeterEntry },
}

export type StressTestReading = {
	display_out: boolean?,
	cpu_temp_load: number?,
	gpu_temp_load: number?,
	system_watt: number?,
}

export type ClientSessionPayload = {
	ok: boolean,
	err_key: string?,
	scenario_id: string?,
	scenario_type: string?,
	assembly_scope: string?,
	assembly_checks: { string }?,
	mode: string?,
	time_limit_sec: number?,
	exam_ends_at: number?,
	sop_score: number?,
	title_key: string?,
	symptom_key: string?,
	red_herring_cue_keys: { string }?,
	bench_view: ClientBenchView?,
	components_meta: { [string]: ClientComponentMeta }?,
	scenario_catalog: { ScenarioSummary }?,
}

export type ClientActionPayload = {
	ok: boolean,
	err_key: string?,
	action_id: string?,
	target_slot: string?,
	installed_slot: string?,
	installed_component_id: string?,
	removed_slot: string?,
	sop_score: number?,
	status: string?,
	instant_fail: boolean?,
	fail_reason_key: string?,
	violations: { ClientViolation }?,
	violation_log: { ClientViolation }?,
	bench_view: ClientBenchView?,
	disclaimer_key: string?,
}

export type ClientDiagnosticPayload = {
	ok: boolean,
	err_key: string?,
	tool: string?,
	target_slot: string?,
	sop_score: number?,
	status: string?,
	instant_fail: boolean?,
	fail_reason_key: string?,
	violations: { ClientViolation }?,
	violation_log: { ClientViolation }?,
	disclaimer_key: string?,
	visual_clue: VisualClueReport?,
	post_report: PostCardReport?,
	multimeter_report: MultimeterReport?,
	stress_test: StressTestReading?,
}

export type ClientReportPayload = {
	ok: boolean,
	err_key: string?,
	scenario_id: string?,
	mode: string?,
	status: string?,
	status_key: string?,
	passed: boolean?,
	final_score: number?,
	sop_score: number?,
	instant_fail: boolean?,
	failed_checks: { string }?,
	missing_step_count: number?,
	fail_reason_key: string?,
	next_scenario_id: string?,
	violations: { ClientViolation }?,
	violation_log: { ClientViolation }?,
	edu_summary_key: string?,
	disclaimer_key: string?,
}

export type ClientProfileSummaryPayload = {
	scenario_catalog: { ScenarioSummary }?,
}

return table.freeze({})
