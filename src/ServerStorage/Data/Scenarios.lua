-- AUTO-GENERATED from data_schema_master.json (v2.6)
return {
	FREE_01 = {
		scenario_id = "FREE_01",
		scenario_type = "ASSEMBLY",
		assembly_scope = "PARTIAL",
		tier = "FREE",
		difficulty = 1,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
		},
		diagnostic_readings = {
			post_code = "POST_NONE",
			multimeter = "NONE",
			stress_test = "NONE",
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 300,
				},
			},
		},
		title_key = "SCEN_FREE_01_TITLE",
		symptom_key = "SCEN_FREE_01_BRIEF",
		edu_summary_key = "SCEN_FREE_01_EDU",
	},
	FREE_02 = {
		scenario_id = "FREE_02",
		scenario_type = "ASSEMBLY",
		assembly_scope = "PARTIAL",
		tier = "FREE",
		difficulty = 1,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
					"cpu_r5_5600",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
			"cpu_seated",
		},
		diagnostic_readings = {
			post_code = "POST_NONE",
			multimeter = "NONE",
			stress_test = "NONE",
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 360,
				},
			},
		},
		title_key = "SCEN_FREE_02_TITLE",
		symptom_key = "SCEN_FREE_02_BRIEF",
		edu_summary_key = "SCEN_FREE_02_EDU",
	},
	FREE_03 = {
		scenario_id = "FREE_03",
		scenario_type = "ASSEMBLY",
		assembly_scope = "PARTIAL",
		tier = "FREE",
		difficulty = 1,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
					"cpu_r5_5600",
					"cooler_tower_120",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
			"cpu_seated",
			"cooler_plastic_removed",
			"thermal_paste_applied",
			"cooler_mounted",
		},
		diagnostic_readings = {
			post_code = "POST_NONE",
			multimeter = "NONE",
			stress_test = "NONE",
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 360,
				},
			},
		},
		title_key = "SCEN_FREE_03_TITLE",
		symptom_key = "SCEN_FREE_03_BRIEF",
		edu_summary_key = "SCEN_FREE_03_EDU",
	},
	FREE_04 = {
		scenario_id = "FREE_04",
		scenario_type = "ASSEMBLY",
		assembly_scope = "PARTIAL",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
					"cpu_r5_5600",
					"ram_ddr4_8gb_3200",
					"ram_ddr4_8gb_3200",
					"fan_120mm_pwm",
					"fan_120mm_pwm",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
			"cpu_seated",
			"dual_channel_ram",
			"fan_airflow",
			"fan_hub_connected",
			"front_panel_wired",
		},
		diagnostic_readings = {
			post_code = "POST_NONE",
			multimeter = "NONE",
			stress_test = "NONE",
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 420,
				},
			},
		},
		title_key = "SCEN_FREE_04_TITLE",
		symptom_key = "SCEN_FREE_04_BRIEF",
		edu_summary_key = "SCEN_FREE_04_EDU",
	},
	FREE_05 = {
		scenario_id = "FREE_05",
		scenario_type = "ASSEMBLY",
		assembly_scope = "FULL",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
					"cpu_r5_5600",
					"cooler_tower_120",
					"ram_ddr4_8gb_3200",
					"ram_ddr4_8gb_3200",
					"gpu_rx6600_8gb",
					"ssd_nvme_512gb",
					"psu_550w_bronze",
					"fan_120mm_pwm",
					"fan_120mm_pwm",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
			"cpu_seated",
			"cooler_plastic_removed",
			"thermal_paste_applied",
			"cooler_mounted",
			"dual_channel_ram",
			"gpu_seated",
			"storage_installed",
			"psu_mounted",
			"atx24_plugged",
			"eps8_plugged",
			"pcie_gpu_plugged",
			"fan_airflow",
			"fan_hub_connected",
			"front_panel_wired",
			"display_cable_gpu",
			"post_boot_ok",
		},
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = true,
				cpu_temp_load = 68.0,
				gpu_temp_load = 66.0,
				system_watt = 245.0,
			},
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 600,
				},
			},
		},
		title_key = "SCEN_FREE_05_TITLE",
		symptom_key = "SCEN_FREE_05_BRIEF",
		edu_summary_key = "SCEN_FREE_05_EDU",
	},
	FREE_06 = {
		scenario_id = "FREE_06",
		scenario_type = "ASSEMBLY",
		assembly_scope = "PARTIAL",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
					"cpu_r5_5600",
					"gpu_rx6600_8gb",
					"ssd_nvme_512gb",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
			"cpu_seated",
			"gpu_seated",
			"storage_installed",
		},
		diagnostic_readings = {
			post_code = "POST_NONE",
			multimeter = "NONE",
			stress_test = "NONE",
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 360,
				},
			},
		},
		title_key = "SCEN_FREE_06_TITLE",
		symptom_key = "SCEN_FREE_06_BRIEF",
		edu_summary_key = "SCEN_FREE_06_EDU",
	},
	FREE_07 = {
		scenario_id = "FREE_07",
		scenario_type = "ASSEMBLY",
		assembly_scope = "PARTIAL",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
					"cpu_r5_5600",
					"gpu_rx6600_8gb",
					"psu_550w_bronze",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
			"cpu_seated",
			"gpu_seated",
			"psu_mounted",
			"atx24_plugged",
			"eps8_plugged",
			"pcie_gpu_plugged",
		},
		diagnostic_readings = {
			post_code = "POST_NONE",
			multimeter = "NONE",
			stress_test = "NONE",
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 420,
				},
			},
		},
		title_key = "SCEN_FREE_07_TITLE",
		symptom_key = "SCEN_FREE_07_BRIEF",
		edu_summary_key = "SCEN_FREE_07_EDU",
	},
	FREE_08 = {
		scenario_id = "FREE_08",
		scenario_type = "ASSEMBLY",
		assembly_scope = "FULL",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
					"cpu_r5_5600g",
					"cooler_tower_120",
					"ram_ddr4_8gb_3200",
					"ram_ddr4_8gb_3200",
					"ssd_nvme_512gb",
					"psu_350w_basic",
					"fan_120mm_pwm",
					"fan_120mm_pwm",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
			"cpu_seated",
			"cooler_plastic_removed",
			"thermal_paste_applied",
			"cooler_mounted",
			"dual_channel_ram",
			"storage_installed",
			"psu_mounted",
			"atx24_plugged",
			"eps8_plugged",
			"fan_airflow",
			"fan_hub_connected",
			"front_panel_wired",
			"post_boot_ok",
		},
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = true,
				cpu_temp_load = 66.0,
				gpu_temp_load = 0.0,
				system_watt = 110.0,
			},
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 480,
				},
			},
		},
		title_key = "SCEN_FREE_08_TITLE",
		symptom_key = "SCEN_FREE_08_BRIEF",
		edu_summary_key = "SCEN_FREE_08_EDU",
	},
	FREE_09 = {
		scenario_id = "FREE_09",
		scenario_type = "ASSEMBLY",
		assembly_scope = "FULL",
		tier = "FREE",
		difficulty = 3,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
					"cpu_r7_5800x",
					"cooler_dual_tower",
					"ram_ddr4_8gb_3200",
					"ram_ddr4_8gb_3200",
					"gpu_rx6600_8gb",
					"ssd_nvme_512gb",
					"psu_750w_gold",
					"fan_120mm_pwm",
					"fan_120mm_pwm",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
			"cpu_seated",
			"cooler_plastic_removed",
			"thermal_paste_applied",
			"cooler_mounted",
			"dual_channel_ram",
			"gpu_seated",
			"storage_installed",
			"psu_mounted",
			"atx24_plugged",
			"eps8_plugged",
			"pcie_gpu_plugged",
			"fan_airflow",
			"fan_hub_connected",
			"front_panel_wired",
			"display_cable_gpu",
			"post_boot_ok",
		},
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = true,
				cpu_temp_load = 74.0,
				gpu_temp_load = 66.0,
				system_watt = 295.0,
			},
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 540,
				},
			},
		},
		title_key = "SCEN_FREE_09_TITLE",
		symptom_key = "SCEN_FREE_09_BRIEF",
		edu_summary_key = "SCEN_FREE_09_EDU",
	},
	FREE_10 = {
		scenario_id = "FREE_10",
		scenario_type = "ASSEMBLY",
		assembly_scope = "FULL",
		tier = "FREE",
		difficulty = 3,
		base_build_id = "BUILD_EMPTY_BENCH",
		mutations = {
			{
				path = "tray_parts",
				op = "SET",
				value = {
					"case_matx_airflow",
					"mobo_b550m_pro",
					"cpu_r5_5600",
					"cooler_tower_120",
					"ram_ddr4_8gb_3200",
					"ram_ddr4_8gb_3200",
					"gpu_rx6600_8gb",
					"ssd_nvme_512gb",
					"psu_550w_bronze",
					"fan_120mm_pwm",
					"fan_120mm_pwm",
				},
			},
		},
		assembly_checks = {
			"standoffs",
			"mobo_mounted",
			"cpu_seated",
			"cooler_plastic_removed",
			"thermal_paste_applied",
			"cooler_mounted",
			"dual_channel_ram",
			"gpu_seated",
			"storage_installed",
			"psu_mounted",
			"atx24_plugged",
			"eps8_plugged",
			"pcie_gpu_plugged",
			"fan_airflow",
			"fan_hub_connected",
			"front_panel_wired",
			"display_cable_gpu",
			"post_boot_ok",
		},
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = true,
				cpu_temp_load = 68.0,
				gpu_temp_load = 66.0,
				system_watt = 245.0,
			},
		},
		red_herrings = {},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 600,
				},
			},
		},
		title_key = "SCEN_FREE_10_TITLE",
		symptom_key = "SCEN_FREE_10_BRIEF",
		edu_summary_key = "SCEN_FREE_10_EDU",
	},
	FREE_11 = {
		scenario_id = "FREE_11",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 1,
		base_build_id = "BUILD_MID_AM4",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "display_cable_port",
				op = "SET",
				value = "MOBO_HDMI",
			},
		},
		root_cause_id = "DISPLAY_CABLE_IN_MOBO",
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = false,
				cpu_temp_load = 45.0,
				gpu_temp_load = 40.0,
				system_watt = 65.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_11_CUE",
				wrong_action = "REPLACE_HEALTHY_GPU",
				penalty = 10,
				feedback_key = "RH_FREE_11_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 300,
				},
			},
		},
		title_key = "SCEN_FREE_11_TITLE",
		symptom_key = "SCEN_FREE_11_SYMPTOM",
		edu_summary_key = "SCEN_FREE_11_EDU",
	},
	FREE_12 = {
		scenario_id = "FREE_12",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_MID_AM4",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "installed_parts.GPU.pcie_power_plugged",
				op = "SET",
				value = false,
			},
		},
		root_cause_id = "MISSING_PCIE_6PLUS2PIN_POWER",
		diagnostic_readings = {
			post_code = "POST_d6",
			multimeter = {
				ATX_24pin_12V = 12.04,
				EPS_8pin_12V = 12.02,
				GPU_PCIe_6plus2pin_cable = 12.05,
				GPU_board_vcore = 0.0,
			},
			stress_test = {
				display_out = false,
				cpu_temp_load = 39.0,
				gpu_temp_load = 31.0,
				system_watt = 42.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_12_CUE",
				wrong_action = "REPLACE_HEALTHY_GPU",
				penalty = 10,
				feedback_key = "RH_FREE_12_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 480,
				},
			},
		},
		title_key = "SCEN_FREE_12_TITLE",
		symptom_key = "SCEN_FREE_12_SYMPTOM",
		edu_summary_key = "SCEN_FREE_12_EDU",
	},
	FREE_13 = {
		scenario_id = "FREE_13",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_MID_AM4",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "installed_parts.Cooler.plastic_removed",
				op = "SET",
				value = false,
			},
			{
				path = "installed_parts.Cooler.paste_applied",
				op = "SET",
				value = false,
			},
		},
		root_cause_id = "COOLER_PLASTIC_UNREMOVED",
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = true,
				cpu_temp_load = 98.0,
				gpu_temp_load = 64.0,
				system_watt = 195.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_13_CUE",
				wrong_action = "REPLACE_HEALTHY_PSU",
				penalty = 10,
				feedback_key = "RH_FREE_13_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 480,
				},
			},
		},
		title_key = "SCEN_FREE_13_TITLE",
		symptom_key = "SCEN_FREE_13_SYMPTOM",
		edu_summary_key = "SCEN_FREE_13_EDU",
	},
	FREE_14 = {
		scenario_id = "FREE_14",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_MID_AM4",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "installed_parts.RAM_A2.seated_ok",
				op = "SET",
				value = false,
			},
		},
		root_cause_id = "LOOSE_RAM_MODULE",
		diagnostic_readings = {
			post_code = "POST_55",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = false,
				cpu_temp_load = 38.0,
				gpu_temp_load = 30.0,
				system_watt = 40.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_14_CUE",
				wrong_action = "REPLACE_HEALTHY_RAM",
				penalty = 10,
				feedback_key = "RH_FREE_14_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 360,
				},
			},
		},
		title_key = "SCEN_FREE_14_TITLE",
		symptom_key = "SCEN_FREE_14_SYMPTOM",
		edu_summary_key = "SCEN_FREE_14_EDU",
	},
	FREE_15 = {
		scenario_id = "FREE_15",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 3,
		base_build_id = "BUILD_MID_AM4",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "installed_parts.PSU.id",
				op = "SET",
				value = "psu_350w_basic",
			},
		},
		root_cause_id = "PSU_UNDER_WATTAGE",
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = {
				ATX_24pin_12V = 11.32,
				EPS_8pin_12V = 11.28,
				GPU_PCIe_6plus2pin_cable = 11.18,
			},
			stress_test = {
				display_out = false,
				cpu_temp_load = 70.0,
				gpu_temp_load = 68.0,
				system_watt = 254.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_15_CUE",
				wrong_action = "REPLACE_HEALTHY_GPU",
				penalty = 10,
				feedback_key = "RH_FREE_15_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 540,
				},
			},
		},
		title_key = "SCEN_FREE_15_TITLE",
		symptom_key = "SCEN_FREE_15_SYMPTOM",
		edu_summary_key = "SCEN_FREE_15_EDU",
	},
	FREE_16 = {
		scenario_id = "FREE_16",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_PRO_WORKSTATION",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "display_cable_port",
				op = "SET",
				value = "MOBO_HDMI",
			},
		},
		root_cause_id = "DISPLAY_CABLE_IN_MOBO",
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = false,
				cpu_temp_load = 48.0,
				gpu_temp_load = 40.0,
				system_watt = 85.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_16_CUE",
				wrong_action = "REPLACE_HEALTHY_MOBO",
				penalty = 10,
				feedback_key = "RH_FREE_16_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 360,
				},
			},
		},
		title_key = "SCEN_FREE_16_TITLE",
		symptom_key = "SCEN_FREE_16_SYMPTOM",
		edu_summary_key = "SCEN_FREE_16_EDU",
	},
	FREE_17 = {
		scenario_id = "FREE_17",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_PRO_WORKSTATION",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "installed_parts.GPU.pcie_power_plugged",
				op = "SET",
				value = false,
			},
		},
		root_cause_id = "MISSING_PCIE_6PLUS2PIN_POWER",
		diagnostic_readings = {
			post_code = "POST_d6",
			multimeter = {
				ATX_24pin_12V = 12.05,
				EPS_8pin_12V = 12.04,
				GPU_PCIe_6plus2pin_cable = 12.05,
				GPU_board_vcore = 0.0,
			},
			stress_test = {
				display_out = false,
				cpu_temp_load = 42.0,
				gpu_temp_load = 30.0,
				system_watt = 55.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_17_CUE",
				wrong_action = "REPLACE_HEALTHY_PSU",
				penalty = 10,
				feedback_key = "RH_FREE_17_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 480,
				},
			},
		},
		title_key = "SCEN_FREE_17_TITLE",
		symptom_key = "SCEN_FREE_17_SYMPTOM",
		edu_summary_key = "SCEN_FREE_17_EDU",
	},
	FREE_18 = {
		scenario_id = "FREE_18",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 3,
		base_build_id = "BUILD_PRO_WORKSTATION",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "installed_parts.Cooler.plastic_removed",
				op = "SET",
				value = false,
			},
			{
				path = "installed_parts.Cooler.paste_applied",
				op = "SET",
				value = false,
			},
		},
		root_cause_id = "COOLER_PLASTIC_UNREMOVED",
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = true,
				cpu_temp_load = 100.0,
				gpu_temp_load = 66.0,
				system_watt = 250.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_18_CUE",
				wrong_action = "REPLACE_HEALTHY_CPU",
				penalty = 10,
				feedback_key = "RH_FREE_18_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 480,
				},
			},
		},
		title_key = "SCEN_FREE_18_TITLE",
		symptom_key = "SCEN_FREE_18_SYMPTOM",
		edu_summary_key = "SCEN_FREE_18_EDU",
	},
	FREE_19 = {
		scenario_id = "FREE_19",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 2,
		base_build_id = "BUILD_ENTRY_IGPU",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "installed_parts.RAM_A2.seated_ok",
				op = "SET",
				value = false,
			},
		},
		root_cause_id = "LOOSE_RAM_MODULE",
		diagnostic_readings = {
			post_code = "POST_55",
			multimeter = "ALL_NOMINAL",
			stress_test = {
				display_out = false,
				cpu_temp_load = 36.0,
				gpu_temp_load = 0.0,
				system_watt = 32.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_19_CUE",
				wrong_action = "REPLACE_HEALTHY_STORAGE",
				penalty = 10,
				feedback_key = "RH_FREE_19_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 360,
				},
			},
		},
		title_key = "SCEN_FREE_19_TITLE",
		symptom_key = "SCEN_FREE_19_SYMPTOM",
		edu_summary_key = "SCEN_FREE_19_EDU",
	},
	FREE_20 = {
		scenario_id = "FREE_20",
		scenario_type = "TROUBLESHOOT",
		assembly_scope = "NONE",
		tier = "FREE",
		difficulty = 3,
		base_build_id = "BUILD_PRO_WORKSTATION",
		mutations = {
			{
				path = "psu_switch_on",
				op = "SET",
				value = true,
			},
			{
				path = "ac_cord_plugged",
				op = "SET",
				value = true,
			},
			{
				path = "installed_parts.PSU.id",
				op = "SET",
				value = "psu_350w_basic",
			},
		},
		root_cause_id = "PSU_UNDER_WATTAGE",
		diagnostic_readings = {
			post_code = "POST_00",
			multimeter = {
				ATX_24pin_12V = 11.2,
				EPS_8pin_12V = 11.15,
				GPU_PCIe_6plus2pin_cable = 11.08,
			},
			stress_test = {
				display_out = false,
				cpu_temp_load = 78.0,
				gpu_temp_load = 66.0,
				system_watt = 295.0,
			},
		},
		red_herrings = {
			{
				cue_key = "RH_FREE_20_CUE",
				wrong_action = "REPLACE_HEALTHY_GPU",
				penalty = 10,
				feedback_key = "RH_FREE_20_FEEDBACK",
			},
		},
		scoring_config = {
			base_score = 100,
			min_score_floor = 0,
			repeat_penalty_allowed = true,
			pass_criteria = {
				min_sop_score = 80,
			},
			mode_overrides = {
				PRACTICE = {
					instant_fail_on_fatal = false,
				},
				EXAM = {
					instant_fail_on_fatal = true,
					time_limit_sec = 600,
				},
			},
		},
		title_key = "SCEN_FREE_20_TITLE",
		symptom_key = "SCEN_FREE_20_SYMPTOM",
		edu_summary_key = "SCEN_FREE_20_EDU",
	},
}
