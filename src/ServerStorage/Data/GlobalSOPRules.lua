-- AUTO-GENERATED from data_schema_master.json (v2.6)
return {
	state_preconditions = {
		{
			applies_when = "ActionRegistry[action].internal == true",
			require_state = {
				psu_switch_on = false,
			},
			violation = "FATAL",
			penalty = 50,
			msg_key = "SOP_ERR_LIVE_PSU_TOUCH",
		},
		{
			applies_when = "ActionRegistry[action].internal == true",
			require_state = {
				ac_cord_plugged = false,
			},
			violation = "FATAL",
			penalty = 50,
			msg_key = "SOP_ERR_STANDBY_5VSB",
		},
	},
	sequence_rules = {
		{
			required_prior_action = "INSTALL_STANDOFFS",
			before_action = "INSTALL_MOBO",
			violation = "MAJOR",
			penalty = 25,
			msg_key = "SOP_ERR_MISSING_STANDOFFS",
		},
		{
			required_prior_action = "APPLY_THERMAL_PASTE",
			before_action = "INSTALL_COOLER",
			violation = "MAJOR",
			penalty = 25,
			msg_key = "SOP_ERR_MISSING_PASTE",
		},
		{
			required_prior_action = "REMOVE_COOLER_PLASTIC",
			before_action = "INSTALL_COOLER",
			violation = "MAJOR",
			penalty = 25,
			msg_key = "SOP_ERR_COOLER_PLASTIC_ON",
		},
		{
			required_prior_action = "PSU_OFF",
			before_action = "UNPLUG_AC",
			violation = "MINOR",
			penalty = 10,
			msg_key = "SOP_ERR_PSU_OFF_BEFORE_AC",
			only_if_state = {
				psu_switch_on = true,
			},
		},
		{
			required_prior_action = "PLUG_AC",
			before_action = "PSU_ON",
			violation = "MINOR",
			penalty = 10,
			msg_key = "SOP_ERR_PLUG_AC_BEFORE_ON",
		},
		{
			required_prior_action = "PSU_ON",
			before_action = "RUN_STRESS_TEST",
			violation = "MINOR",
			penalty = 10,
			msg_key = "SOP_ERR_POWER_BEFORE_TEST",
		},
	},
	generic_minor_rules = {
		unchecked_healthy_replace = {
			violation = "MINOR",
			penalty = 10,
			msg_key = "SOP_ERR_UNCHECKED_REPLACE",
		},
	},
}
