-- AUTO-GENERATED from data_schema_master.json (v2.6)
return {
	DISPLAY_CABLE_IN_MOBO = {
		target_slot = "DISPLAY_PORT",
		requires_internal_power_off = false,
		expected_mutation_paths = {
			"display_cable_port",
		},
		required_actions = {
			"CONNECT_DISPLAY",
		},
		required_order_pairs = {},
		goal_state = {
			display_cable_port = "GPU_HDMI",
		},
		post_fix_criteria = {
			display_out = true,
			require_stress_test = true,
		},
	},
	MISSING_PCIE_6PLUS2PIN_POWER = {
		target_slot = "GPU",
		requires_internal_power_off = true,
		expected_mutation_paths = {
			"installed_parts.GPU.pcie_power_plugged",
		},
		required_actions = {
			"PLUG_PCIE_6PLUS2PIN",
		},
		required_order_pairs = {},
		goal_state = {
			["installed_parts.GPU.pcie_power_plugged"] = true,
		},
		post_fix_criteria = {
			display_out = true,
			max_gpu_temp_c = 75,
			require_stress_test = true,
		},
	},
	COOLER_PLASTIC_UNREMOVED = {
		target_slot = "Cooler",
		requires_internal_power_off = true,
		expected_mutation_paths = {
			"installed_parts.Cooler.plastic_removed",
			"installed_parts.Cooler.paste_applied",
		},
		required_actions = {
			"REMOVE_COOLER",
			"REMOVE_COOLER_PLASTIC",
			"APPLY_THERMAL_PASTE",
			"INSTALL_COOLER",
		},
		required_order_pairs = {
			{
				"REMOVE_COOLER",
				"REMOVE_COOLER_PLASTIC",
			},
			{
				"REMOVE_COOLER",
				"APPLY_THERMAL_PASTE",
			},
			{
				"REMOVE_COOLER_PLASTIC",
				"INSTALL_COOLER",
			},
			{
				"APPLY_THERMAL_PASTE",
				"INSTALL_COOLER",
			},
		},
		goal_state = {
			["installed_parts.Cooler.installed"] = true,
			["installed_parts.Cooler.plastic_removed"] = true,
			["installed_parts.Cooler.paste_applied"] = true,
		},
		post_fix_criteria = {
			display_out = true,
			max_cpu_temp_c = 75,
			require_stress_test = true,
		},
	},
	LOOSE_RAM_MODULE = {
		target_slot = "RAM_A2",
		requires_internal_power_off = true,
		expected_mutation_paths = {
			"installed_parts.RAM_A2.seated_ok",
		},
		required_actions = {
			"REMOVE_RAM",
			"INSTALL_RAM",
		},
		required_order_pairs = {
			{
				"REMOVE_RAM",
				"INSTALL_RAM",
			},
		},
		goal_state = {
			["installed_parts.RAM_A2.seated_ok"] = true,
		},
		post_fix_criteria = {
			display_out = true,
			require_stress_test = true,
		},
	},
	PSU_UNDER_WATTAGE = {
		target_slot = "PSU",
		requires_internal_power_off = true,
		expected_mutation_paths = {
			"installed_parts.PSU.id",
		},
		required_actions = {
			"UNPLUG_ATX_24PIN",
			"UNPLUG_EPS_8PIN",
			"UNPLUG_PCIE_6PLUS2PIN",
			"REMOVE_PSU",
			"INSTALL_PSU",
			"PLUG_ATX_24PIN",
			"PLUG_EPS_8PIN",
			"PLUG_PCIE_6PLUS2PIN",
		},
		required_order_pairs = {
			{
				"UNPLUG_ATX_24PIN",
				"REMOVE_PSU",
			},
			{
				"UNPLUG_EPS_8PIN",
				"REMOVE_PSU",
			},
			{
				"UNPLUG_PCIE_6PLUS2PIN",
				"REMOVE_PSU",
			},
			{
				"REMOVE_PSU",
				"INSTALL_PSU",
			},
			{
				"INSTALL_PSU",
				"PLUG_ATX_24PIN",
			},
			{
				"INSTALL_PSU",
				"PLUG_EPS_8PIN",
			},
			{
				"INSTALL_PSU",
				"PLUG_PCIE_6PLUS2PIN",
			},
		},
		goal_state = {
			psu_wattage_tdp_rule = {
				multiplier = 1.5,
				base_overhead_watt = 50,
			},
		},
		post_fix_criteria = {
			display_out = true,
			require_stress_test = true,
		},
	},
}
