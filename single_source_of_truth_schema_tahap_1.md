{
  "schema_version": "1.0.0",
  "components": {
    "cpu_r5_5600": {
      "category": "CPU",
      "name": "AMD Ryzen 5 5600",
      "socket": "AM4",
      "supported_ram_types": ["DDR4"],
      "tdp_watt": 65,
      "has_igpu": false,
      "base_temp_c": 42,
      "load_temp_c": 68,
      "benchmark_score": 82,
      "asset_id": "rbxassetid://00000001",
      "tooltip_key": "TOOLTIP_CPU_R5_5600"
    },
    "cpu_r5_5600g": {
      "category": "CPU",
      "name": "AMD Ryzen 5 5600G",
      "socket": "AM4",
      "supported_ram_types": ["DDR4"],
      "tdp_watt": 65,
      "has_igpu": true,
      "base_temp_c": 40,
      "load_temp_c": 65,
      "benchmark_score": 76,
      "asset_id": "rbxassetid://00000011",
      "tooltip_key": "TOOLTIP_CPU_R5_5600G"
    },
    "cpu_r7_5800x": {
      "category": "CPU",
      "name": "AMD Ryzen 7 5800X",
      "socket": "AM4",
      "supported_ram_types": ["DDR4"],
      "tdp_watt": 105,
      "has_igpu": false,
      "base_temp_c": 46,
      "load_temp_c": 78,
      "benchmark_score": 92,
      "asset_id": "rbxassetid://00000012",
      "tooltip_key": "TOOLTIP_CPU_R7_5800X"
    },
    "mobo_b550m_pro": {
      "category": "Motherboard",
      "name": "B550M Micro-ATX Pro",
      "socket": "AM4",
      "ram_type": "DDR4",
      "ram_slots": ["A1", "A2", "B1", "B2"],
      "dual_channel_pairs": [["A2", "B2"], ["A1", "B1"]],
      "recommended_ram_pair": ["A2", "B2"],
      "form_factor": "mATX",
      "video_outputs": ["HDMI", "DisplayPort"],
      "fan_headers": { "CPU_FAN": 1, "SYS_FAN": 2 },
      "front_panel_header": ["POWER_SW", "RESET_SW", "POWER_LED", "HDD_LED"],
      "vrm_tier": "MID",
      "tdp_watt": 35,
      "asset_id": "rbxassetid://00000002",
      "tooltip_key": "TOOLTIP_MOBO_B550M"
    },
    "ram_ddr4_8gb_3200": {
      "category": "RAM",
      "name": "DDR4 8GB 3200MHz Stick",
      "ram_type": "DDR4",
      "capacity_gb": 8,
      "speed_mhz": 3200,
      "tdp_watt": 4,
      "asset_id": "rbxassetid://00000003",
      "tooltip_key": "TOOLTIP_RAM_DDR4_8GB"
    },
    "gpu_rx6600_8gb": {
      "category": "GPU",
      "name": "Radeon RX 6600 8GB",
      "pcie_interface": "PCIe_x16",
      "video_outputs": ["HDMI", "DisplayPort_1", "DisplayPort_2"],
      "length_mm": 240,
      "tdp_watt": 132,
      "required_power_connectors": { "PCIe_6plus2pin": 1 },
      "base_temp_c": 40,
      "load_temp_c": 66,
      "benchmark_score": 78,
      "asset_id": "rbxassetid://00000004",
      "tooltip_key": "TOOLTIP_GPU_RX6600"
    },
    "ssd_nvme_512gb": {
      "category": "Storage",
      "name": "NVMe Gen3 SSD 512GB",
      "interface": "M2_NVMe",
      "capacity_gb": 512,
      "tdp_watt": 5,
      "has_os_installed": true,
      "asset_id": "rbxassetid://00000005",
      "tooltip_key": "TOOLTIP_SSD_NVME_512"
    },
    "cooler_tower_120": {
      "category": "Cooler",
      "name": "Single-Tower Air Cooler 120mm",
      "supported_sockets": ["AM4", "AM5", "LGA1700", "LGA1200"],
      "max_tdp_rating": 150,
      "height_mm": 154,
      "tdp_watt": 3,
      "requires_thermal_paste": true,
      "asset_id": "rbxassetid://00000006",
      "tooltip_key": "TOOLTIP_COOLER_TOWER_120"
    },
    "cooler_dual_tower": {
      "category": "Cooler",
      "name": "Dual-Tower Air Cooler 120mm Pro",
      "supported_sockets": ["AM4", "AM5", "LGA1700", "LGA1200"],
      "max_tdp_rating": 240,
      "height_mm": 158,
      "tdp_watt": 6,
      "requires_thermal_paste": true,
      "asset_id": "rbxassetid://00000013",
      "tooltip_key": "TOOLTIP_COOLER_DUAL_TOWER"
    },
    "psu_350w_basic": {
      "category": "PSU",
      "name": "350W Non-80+ Entry PSU",
      "wattage": 350,
      "form_factor": "ATX",
      "connectors": { "ATX_24pin": 1, "EPS_8pin": 1, "PCIe_6plus2pin": 1, "SATA": 2 },
      "nominal_rails": { "rail_12v": 11.75, "rail_5v": 4.95, "rail_3v3": 3.25 },
      "asset_id": "rbxassetid://00000014",
      "tooltip_key": "TOOLTIP_PSU_350W"
    },
    "psu_550w_bronze": {
      "category": "PSU",
      "name": "550W 80+ Bronze PSU",
      "wattage": 550,
      "form_factor": "ATX",
      "connectors": { "ATX_24pin": 1, "EPS_8pin": 1, "PCIe_6plus2pin": 2, "SATA": 4 },
      "nominal_rails": { "rail_12v": 12.05, "rail_5v": 5.02, "rail_3v3": 3.31 },
      "asset_id": "rbxassetid://00000007",
      "tooltip_key": "TOOLTIP_PSU_550W"
    },
    "psu_750w_gold": {
      "category": "PSU",
      "name": "750W 80+ Gold Modular PSU",
      "wattage": 750,
      "form_factor": "ATX",
      "connectors": { "ATX_24pin": 1, "EPS_8pin": 2, "PCIe_6plus2pin": 3, "SATA": 6 },
      "nominal_rails": { "rail_12v": 12.02, "rail_5v": 5.01, "rail_3v3": 3.30 },
      "asset_id": "rbxassetid://00000015",
      "tooltip_key": "TOOLTIP_PSU_750W"
    },
    "case_matx_airflow": {
      "category": "Case",
      "name": "Micro-ATX Mesh Airflow Case",
      "supported_mobo_form_factors": ["mATX", "ITX"],
      "supported_psu_form_factors": ["ATX"],
      "max_gpu_length_mm": 310,
      "max_cooler_height_mm": 160,
      "included_standoffs": 6,
      "has_fan_hub": true,
      "fan_hub_ports": 4,
      "fan_mounts": [
        { "mount_id": "FRONT_1", "size_mm": 120, "expected_orientation": "INTAKE" },
        { "mount_id": "FRONT_2", "size_mm": 120, "expected_orientation": "INTAKE" },
        { "mount_id": "REAR_1",  "size_mm": 120, "expected_orientation": "EXHAUST" },
        { "mount_id": "TOP_1",   "size_mm": 120, "expected_orientation": "EXHAUST" }
      ],
      "front_panel_cables": ["POWER_SW", "RESET_SW", "POWER_LED", "HDD_LED"],
      "asset_id": "rbxassetid://00000008",
      "tooltip_key": "TOOLTIP_CASE_MATX"
    },
    "fan_120mm_pwm": {
      "category": "CaseFan",
      "name": "120mm PWM Airflow Fan",
      "size_mm": 120,
      "connector": "SYS_FAN",
      "supported_orientations": ["INTAKE", "EXHAUST"],
      "airflow_cfm": 58,
      "tdp_watt": 3,
      "asset_id": "rbxassetid://00000009",
      "tooltip_key": "TOOLTIP_FAN_120MM"
    }
  },
  "base_builds": {
    "BUILD_EMPTY_BENCH": {
      "psu_switch_on": false,
      "ac_cord_plugged": false,
      "display_cable_port": "UNPLUGGED",
      "tray_parts": [],
      "installed_parts": {},
      "bench_spare_parts": []
    },
    "BUILD_MID_AM4": {
      "psu_switch_on": false,
      "ac_cord_plugged": false,
      "display_cable_port": "GPU_HDMI",
      "tray_parts": [],
      "installed_parts": {
        "Case":        { "id": "case_matx_airflow", "health": "HEALTHY", "installed": true, "fan_hub_plugged": true, "front_panel_plugged": true },
        "Motherboard": { "id": "mobo_b550m_pro",    "health": "HEALTHY", "installed": true, "standoffs_ok": true },
        "CPU":         { "id": "cpu_r5_5600",       "health": "HEALTHY", "installed": true },
        "Cooler":      { "id": "cooler_tower_120",  "health": "HEALTHY", "installed": true, "paste_applied": true, "plastic_removed": true },
        "RAM_A2":      { "id": "ram_ddr4_8gb_3200", "health": "HEALTHY", "installed": true, "seated_ok": true },
        "RAM_B2":      { "id": "ram_ddr4_8gb_3200", "health": "HEALTHY", "installed": true, "seated_ok": true },
        "GPU":         { "id": "gpu_rx6600_8gb",    "health": "HEALTHY", "installed": true, "pcie_power_plugged": true, "vram_pad_ok": true },
        "Storage":     { "id": "ssd_nvme_512gb",    "health": "HEALTHY", "installed": true },
        "PSU":         { "id": "psu_550w_bronze",   "health": "HEALTHY", "installed": true, "atx24_plugged": true, "eps8_plugged": true },
        "Fan_FRONT_1": { "id": "fan_120mm_pwm",     "health": "HEALTHY", "installed": true, "orientation": "INTAKE" },
        "Fan_REAR_1":  { "id": "fan_120mm_pwm",     "health": "HEALTHY", "installed": true, "orientation": "EXHAUST" }
      },
      "bench_spare_parts": ["gpu_rx6600_8gb", "ram_ddr4_8gb_3200", "psu_550w_bronze"]
    },
    "BUILD_ENTRY_IGPU": {
      "psu_switch_on": false,
      "ac_cord_plugged": false,
      "display_cable_port": "MOBO_HDMI",
      "tray_parts": [],
      "installed_parts": {
        "Case":        { "id": "case_matx_airflow", "health": "HEALTHY", "installed": true, "fan_hub_plugged": true, "front_panel_plugged": true },
        "Motherboard": { "id": "mobo_b550m_pro",    "health": "HEALTHY", "installed": true, "standoffs_ok": true },
        "CPU":         { "id": "cpu_r5_5600g",      "health": "HEALTHY", "installed": true },
        "Cooler":      { "id": "cooler_tower_120",  "health": "HEALTHY", "installed": true, "paste_applied": true, "plastic_removed": true },
        "RAM_A2":      { "id": "ram_ddr4_8gb_3200", "health": "HEALTHY", "installed": true, "seated_ok": true },
        "Storage":     { "id": "ssd_nvme_512gb",    "health": "HEALTHY", "installed": true },
        "PSU":         { "id": "psu_550w_bronze",   "health": "HEALTHY", "installed": true, "atx24_plugged": true, "eps8_plugged": true },
        "Fan_REAR_1":  { "id": "fan_120mm_pwm",     "health": "HEALTHY", "installed": true, "orientation": "EXHAUST" }
      },
      "bench_spare_parts": ["ram_ddr4_8gb_3200", "psu_550w_bronze"]
    },
    "BUILD_PRO_WORKSTATION": {
      "psu_switch_on": false,
      "ac_cord_plugged": false,
      "display_cable_port": "GPU_HDMI",
      "tray_parts": [],
      "installed_parts": {
        "Case":        { "id": "case_matx_airflow", "health": "HEALTHY", "installed": true, "fan_hub_plugged": true, "front_panel_plugged": true },
        "Motherboard": { "id": "mobo_b550m_pro",    "health": "HEALTHY", "installed": true, "standoffs_ok": true },
        "CPU":         { "id": "cpu_r7_5800x",      "health": "HEALTHY", "installed": true },
        "Cooler":      { "id": "cooler_tower_120",  "health": "HEALTHY", "installed": true, "paste_applied": true, "plastic_removed": true },
        "RAM_A2":      { "id": "ram_ddr4_8gb_3200", "health": "HEALTHY", "installed": true, "seated_ok": true },
        "RAM_B2":      { "id": "ram_ddr4_8gb_3200", "health": "HEALTHY", "installed": true, "seated_ok": true },
        "GPU":         { "id": "gpu_rx6600_8gb",    "health": "HEALTHY", "installed": true, "pcie_power_plugged": true, "vram_pad_ok": true },
        "Storage":     { "id": "ssd_nvme_512gb",    "health": "HEALTHY", "installed": true },
        "PSU":         { "id": "psu_550w_bronze",   "health": "HEALTHY", "installed": true, "atx24_plugged": true, "eps8_plugged": true },
        "Fan_FRONT_1": { "id": "fan_120mm_pwm",     "health": "HEALTHY", "installed": true, "orientation": "INTAKE" },
        "Fan_FRONT_2": { "id": "fan_120mm_pwm",     "health": "HEALTHY", "installed": true, "orientation": "INTAKE" },
        "Fan_REAR_1":  { "id": "fan_120mm_pwm",     "health": "HEALTHY", "installed": true, "orientation": "EXHAUST" }
      },
      "bench_spare_parts": ["psu_750w_gold", "gpu_rx6600_8gb", "cooler_dual_tower"]
    }
  },
  "action_registry": {
    "PSU_OFF":               { "internal": false, "category": "POWER" },
    "PSU_ON":                { "internal": false, "category": "POWER" },
    "UNPLUG_AC":             { "internal": false, "category": "POWER" },
    "PLUG_AC":               { "internal": false, "category": "POWER" },
    "CONNECT_DISPLAY":       { "internal": false, "category": "DISPLAY" },
    "RUN_STRESS_TEST":       { "internal": false, "category": "TEST" },
    "REMOVE_COOLER_PLASTIC": { "internal": false, "category": "PREP" },
    "INSTALL_STANDOFFS":     { "internal": true,  "category": "CASE" },
    "INSTALL_MOBO":          { "internal": true,  "category": "MOBO" },
    "INSTALL_CPU":           { "internal": true,  "category": "CPU" },
    "REMOVE_CPU":            { "internal": true,  "category": "CPU" },
    "APPLY_THERMAL_PASTE":   { "internal": true,  "category": "THERMAL" },
    "INSTALL_COOLER":        { "internal": true,  "category": "THERMAL" },
    "REMOVE_COOLER":         { "internal": true,  "category": "THERMAL" },
    "INSTALL_RAM":           { "internal": true,  "category": "RAM" },
    "REMOVE_RAM":            { "internal": true,  "category": "RAM" },
    "INSTALL_GPU":           { "internal": true,  "category": "GPU" },
    "REMOVE_GPU":            { "internal": true,  "category": "GPU" },
    "INSTALL_STORAGE":       { "internal": true,  "category": "STORAGE" },
    "REMOVE_STORAGE":        { "internal": true,  "category": "STORAGE" },
    "INSTALL_PSU":           { "internal": true,  "category": "PSU" },
    "REMOVE_PSU":            { "internal": true,  "category": "PSU" },
    "INSTALL_CASE_FAN":      { "internal": true,  "category": "COOLING" },
    "PLUG_FAN_HUB":          { "internal": true,  "category": "CABLE" },
    "PLUG_ATX_24PIN":        { "internal": true,  "category": "CABLE" },
    "UNPLUG_ATX_24PIN":      { "internal": true,  "category": "CABLE" },
    "PLUG_EPS_8PIN":         { "internal": true,  "category": "CABLE" },
    "UNPLUG_EPS_8PIN":       { "internal": true,  "category": "CABLE" },
    "PLUG_PCIE_6PLUS2PIN":   { "internal": true,  "category": "CABLE" },
    "UNPLUG_PCIE_6PLUS2PIN": { "internal": true,  "category": "CABLE" },
    "PLUG_FRONT_PANEL":      { "internal": true,  "category": "CABLE" }
  },
  "wrong_actions": [
    "REPLACE_HEALTHY_GPU",
    "REPLACE_HEALTHY_CPU",
    "REPLACE_HEALTHY_RAM",
    "REPLACE_HEALTHY_PSU",
    "REPLACE_HEALTHY_STORAGE",
    "REPLACE_HEALTHY_COOLER"
  ],
  "global_sop_rules": {
    "state_preconditions": [
      {
        "applies_when_internal": true,
        "require_state": { "psu_switch_on": false },
        "violation": "FATAL",
        "penalty": 50,
        "msg_key": "SOP_ERR_LIVE_PSU_TOUCH"
      },
      {
        "applies_when_internal": true,
        "require_state": { "ac_cord_plugged": false },
        "violation": "FATAL",
        "penalty": 50,
        "msg_key": "SOP_ERR_STANDBY_5VSB"
      }
    ],
    "sequence_rules": [
      { "required_prior_action": "INSTALL_STANDOFFS",     "before_action": "INSTALL_MOBO",    "violation": "MAJOR", "penalty": 25, "msg_key": "SOP_ERR_MISSING_STANDOFFS" },
      { "required_prior_action": "APPLY_THERMAL_PASTE",   "before_action": "INSTALL_COOLER",  "violation": "MAJOR", "penalty": 25, "msg_key": "SOP_ERR_MISSING_PASTE" },
      { "required_prior_action": "REMOVE_COOLER_PLASTIC", "before_action": "INSTALL_COOLER",  "violation": "MAJOR", "penalty": 25, "msg_key": "SOP_ERR_COOLER_PLASTIC_ON" },
      { "required_prior_action": "PSU_OFF",               "before_action": "UNPLUG_AC",       "violation": "MINOR", "penalty": 10, "msg_key": "SOP_ERR_PSU_OFF_BEFORE_AC", "only_if_state": { "psu_switch_on": true } },
      { "required_prior_action": "PLUG_AC",               "before_action": "PSU_ON",          "violation": "MINOR", "penalty": 10, "msg_key": "SOP_ERR_PLUG_AC_BEFORE_ON" },
      { "required_prior_action": "PSU_ON",                "before_action": "RUN_STRESS_TEST", "violation": "MINOR", "penalty": 10, "msg_key": "SOP_ERR_POWER_BEFORE_TEST" }
    ],
    "generic_minor_rules": {
      "unchecked_healthy_replace": { "violation": "MINOR", "penalty": 10, "msg_key": "SOP_ERR_UNCHECKED_REPLACE" }
    }
  },
  "assembly_checks": {
    "standoffs":              { "fail_msg_key": "CHK_FAIL_STANDOFFS",              "requires_category": "Case" },
    "mobo_mounted":           { "fail_msg_key": "CHK_FAIL_MOBO_MOUNTED",           "requires_category": "Motherboard" },
    "cpu_seated":             { "fail_msg_key": "CHK_FAIL_CPU_SEATED",             "requires_category": "CPU" },
    "cooler_plastic_removed": { "fail_msg_key": "CHK_FAIL_COOLER_PLASTIC_REMOVED", "requires_category": "Cooler" },
    "thermal_paste_applied":  { "fail_msg_key": "CHK_FAIL_THERMAL_PASTE_APPLIED",  "requires_category": "Cooler" },
    "cooler_mounted":         { "fail_msg_key": "CHK_FAIL_COOLER_MOUNTED",         "requires_category": "Cooler" },
    "dual_channel_ram":       { "fail_msg_key": "CHK_FAIL_DUAL_CHANNEL_RAM",       "requires_category": "RAM", "min_count": 2 },
    "gpu_seated":             { "fail_msg_key": "CHK_FAIL_GPU_SEATED",             "requires_category": "GPU" },
    "storage_installed":      { "fail_msg_key": "CHK_FAIL_STORAGE_INSTALLED",      "requires_category": "Storage" },
    "psu_mounted":            { "fail_msg_key": "CHK_FAIL_PSU_MOUNTED",            "requires_category": "PSU" },
    "atx24_plugged":          { "fail_msg_key": "CHK_FAIL_ATX24_PLUGGED",          "requires_category": "PSU" },
    "eps8_plugged":           { "fail_msg_key": "CHK_FAIL_EPS8_PLUGGED",           "requires_category": "PSU" },
    "pcie_gpu_plugged":       { "fail_msg_key": "CHK_FAIL_PCIE_GPU_PLUGGED",       "requires_category": "GPU" },
    "fan_airflow":            { "fail_msg_key": "CHK_FAIL_FAN_AIRFLOW",            "requires_category": "CaseFan" },
    "fan_hub_connected":      { "fail_msg_key": "CHK_FAIL_FAN_HUB_CONNECTED",      "requires_category": "Case" },
    "front_panel_wired":      { "fail_msg_key": "CHK_FAIL_FRONT_PANEL_WIRED",      "requires_category": "Case" },
    "display_cable_gpu":      { "fail_msg_key": "CHK_FAIL_DISPLAY_CABLE_GPU",      "requires_category": "GPU" },
    "post_boot_ok":           { "fail_msg_key": "CHK_FAIL_POST_BOOT_OK",           "requires_category": "PSU" }
  },
  "root_causes": {
    "DISPLAY_CABLE_IN_MOBO": {
      "target_slot": "DISPLAY_PORT",
      "expected_mutation_paths": ["display_cable_port"],
      "requires_internal_power_off": false,
      "required_actions": ["CONNECT_DISPLAY"],
      "required_order_pairs": [],
      "goal_state": { "display_cable_port": "GPU_HDMI" },
      "post_fix_criteria": { "display_out": true, "require_stress_test": true }
    },
    "MISSING_PCIE_6PLUS2PIN_POWER": {
      "target_slot": "GPU",
      "expected_mutation_paths": ["installed_parts.GPU.pcie_power_plugged"],
      "requires_internal_power_off": true,
      "required_actions": ["PLUG_PCIE_6PLUS2PIN"],
      "required_order_pairs": [],
      "goal_state": { "installed_parts.GPU.pcie_power_plugged": true },
      "post_fix_criteria": { "display_out": true, "max_gpu_temp_c": 75, "require_stress_test": true }
    },
    "COOLER_PLASTIC_UNREMOVED": {
      "target_slot": "Cooler",
      "expected_mutation_paths": [
        "installed_parts.Cooler.plastic_removed",
        "installed_parts.Cooler.paste_applied"
      ],
      "requires_internal_power_off": true,
      "required_actions": [
        "REMOVE_COOLER",
        "REMOVE_COOLER_PLASTIC",
        "APPLY_THERMAL_PASTE",
        "INSTALL_COOLER"
      ],
      "required_order_pairs": [
        ["REMOVE_COOLER", "REMOVE_COOLER_PLASTIC"],
        ["REMOVE_COOLER", "APPLY_THERMAL_PASTE"],
        ["REMOVE_COOLER_PLASTIC", "INSTALL_COOLER"],
        ["APPLY_THERMAL_PASTE", "INSTALL_COOLER"]
      ],
      "goal_state": {
        "installed_parts.Cooler.installed": true,
        "installed_parts.Cooler.plastic_removed": true,
        "installed_parts.Cooler.paste_applied": true
      },
      "post_fix_criteria": { "display_out": true, "max_cpu_temp_c": 75, "require_stress_test": true }
    },
    "LOOSE_RAM_MODULE": {
      "target_slot": "RAM_A2",
      "expected_mutation_paths": ["installed_parts.RAM_A2.seated_ok"],
      "requires_internal_power_off": true,
      "required_actions": ["REMOVE_RAM", "INSTALL_RAM"],
      "required_order_pairs": [
        ["REMOVE_RAM", "INSTALL_RAM"]
      ],
      "goal_state": { "installed_parts.RAM_A2.seated_ok": true },
      "post_fix_criteria": { "display_out": true, "require_stress_test": true }
    },
    "PSU_UNDER_WATTAGE": {
      "target_slot": "PSU",
      "expected_mutation_paths": ["installed_parts.PSU.id"],
      "requires_internal_power_off": true,
      "required_actions": [
        "UNPLUG_ATX_24PIN",
        "UNPLUG_EPS_8PIN",
        "UNPLUG_PCIE_6PLUS2PIN",
        "REMOVE_PSU",
        "INSTALL_PSU",
        "PLUG_ATX_24PIN",
        "PLUG_EPS_8PIN",
        "PLUG_PCIE_6PLUS2PIN"
      ],
      "required_order_pairs": [
        ["UNPLUG_ATX_24PIN", "REMOVE_PSU"],
        ["UNPLUG_EPS_8PIN", "REMOVE_PSU"],
        ["UNPLUG_PCIE_6PLUS2PIN", "REMOVE_PSU"],
        ["REMOVE_PSU", "INSTALL_PSU"],
        ["INSTALL_PSU", "PLUG_ATX_24PIN"],
        ["INSTALL_PSU", "PLUG_EPS_8PIN"],
        ["INSTALL_PSU", "PLUG_PCIE_6PLUS2PIN"]
      ],
      "goal_state": {
        "psu_wattage_tdp_rule": {
          "multiplier": 1.5,
          "base_overhead_watt": 50
        }
      },
      "post_fix_criteria": { "display_out": true, "require_stress_test": true }
    }
  },
  "mutation_schema": {
    "root_keys": {
      "psu_switch_on":      { "type": "bool", "deletable": false },
      "ac_cord_plugged":    { "type": "bool", "deletable": false },
      "display_cable_port": { "type": "enum", "values": ["UNPLUGGED", "MOBO_HDMI", "GPU_HDMI"], "deletable": false },
      "tray_parts":         { "type": "component_list", "deletable": false },
      "bench_spare_parts":  { "type": "component_list", "deletable": false }
    },
    "installed_part_props": {
      "id":                  { "type": "component_id", "deletable": false },
      "health":              { "type": "enum", "values": ["HEALTHY", "FAULTY"], "deletable": false },
      "installed":           { "type": "bool", "deletable": false },
      "standoffs_ok":        { "type": "bool", "deletable": false },
      "paste_applied":       { "type": "bool", "deletable": false },
      "plastic_removed":     { "type": "bool", "deletable": false },
      "seated_ok":           { "type": "bool", "deletable": false },
      "pcie_power_plugged":  { "type": "bool", "deletable": false },
      "vram_pad_ok":         { "type": "bool", "deletable": false },
      "atx24_plugged":       { "type": "bool", "deletable": false },
      "eps8_plugged":        { "type": "bool", "deletable": false },
      "fan_hub_plugged":     { "type": "bool", "deletable": false },
      "front_panel_plugged": { "type": "bool", "deletable": false },
      "orientation":         { "type": "enum", "values": ["INTAKE", "EXHAUST"], "deletable": false }
    },
    "slot_category_map": {
      "Case": "Case",
      "Motherboard": "Motherboard",
      "CPU": "CPU",
      "Cooler": "Cooler",
      "RAM_A2": "RAM",
      "RAM_B2": "RAM",
      "GPU": "GPU",
      "Storage": "Storage",
      "PSU": "PSU",
      "Fan_FRONT_1": "CaseFan",
      "Fan_FRONT_2": "CaseFan",
      "Fan_REAR_1": "CaseFan",
      "Fan_TOP_1": "CaseFan"
    }
  },
  "required_ui_loc_keys": [
    "UI_DISCLAIMER_NOT_CERT",
    "UI_BTN_VERIFY_ASSEMBLY",
    "UI_STATUS_PASSED",
    "UI_STATUS_FAILED",
    "UI_STATUS_FAILED_EXAM"
  ],
  "forbidden_internal_tokens_in_text": [
    "ALL_NOMINAL",
    "POST_00",
    "POST_d6",
    "POST_NONE"
  ]
}