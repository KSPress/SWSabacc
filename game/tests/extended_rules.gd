extends "res://tests/run_tests.gd"


func _init() -> void:
	lib.load_file("res://ip/data/cards.json")
	lib.load_file("res://data/custom_cards.json", true)
	preload("res://tests/catalog_rules.gd").run(self)
	run_card_case(test_one_lane_printed_targets, ["ASH_259", "LOF_259", "SOR_132"])
	test_upgrade_targets()
	run_card_case(test_disclosure, ["SEC_127", "SEC_181", "SEC_184", "SOR_176"])
	test_continuous_printed_rules()
	run_card_case(test_next_unit_and_copy_limit, ["ASH_248", "JTL_256"])
	run_card_case(test_commanded_attacks, ["LOF_124", "TWI_224"])
	run_card_case(test_variable_disclosure, ["SEC_004", "SEC_133", "SEC_219"])
	run_card_case(test_group_power_choices, ["HMW_094", "HMW_253", "LOF_202", "TWI_089"])
	run_card_case(test_opposing_hand_choices, ["HMW_188", "LAW_217", "TS26_080"])
	run_card_case(test_previous_action_and_diversion, ["SEC_194", "TS26_031"])
	run_card_case(test_local_capture_and_defeat, ["ASH_128", "JTL_041", "LAW_053", "SHD_088", "SHD_170"])
	run_card_case(test_reactive_damage_and_tokens, ["JTL_133", "LAW_017", "SEC_002", "SHD_014", "SHD_250"])
	run_card_case(test_drawn_and_searched_cards, ["JTL_014", "LOF_148", "TWI_201"])
	run_card_case(test_conditioned_attack_events, ["JTL_127", "JTL_156", "JTL_174", "JTL_227", "JTL_250"])
	run_card_case(test_bounty_and_group_return, ["SHD_031", "SOR_187", "TWI_204"])
	run_card_case(test_shared_unit_actions, ["LAW_156", "SHD_256", "TS26_015"])
	run_card_case(test_max_rebo_regroup, ["LAW_072"])
	run_card_case(test_search_and_resource_replacement, ["ASH_090", "ASH_235", "SEC_242", "SHD_109"])
	run_card_case(test_granted_and_repeated_abilities, ["LAW_256", "SHD_001", "TWI_047"])
	run_card_case(test_entry_copy_and_exploit, ["HMW_048", "TS26_034", "TWI_138"])
	run_card_case(test_phantom_and_lightspeed, ["JTL_050", "JTL_232"])
	run_card_case(test_poe_choices_and_forced_attack, ["SHD_144", "SHD_153"])
	run_card_case(test_discount_sacrifices, ["HMW_049", "HMW_125", "TWI_005"])
	run_card_case(test_reassigned_damage_and_upgrades, ["ASH_137", "ASH_230", "HMW_105", "SHD_142"])
	run_card_case(test_smuggle_variants, ["SHD_036", "SHD_248"])
	run_card_case(test_vermillion_and_faces, ["LAW_215", "TWI_017"])
	run_card_case(test_scaled_payment_and_copied_form, ["JTL_105", "TWI_116"])
	run_card_case(test_damage_replacement_amounts, ["ASH_150", "HMW_088", "LOF_108", "SEC_042", "SEC_050", "SEC_067", "SHD_224"])
	run_card_case(test_optional_damage_replacements, ["ASH_062", "HMW_185", "SEC_101"])
	run_card_case(test_attack_and_timed_damage_replacements, ["JTL_074", "LOF_220", "SHD_090", "TWI_053"])
	run_card_case(test_production_and_base_upgrade_replacement, ["ASH_094", "HMW_060"])
	run_card_case(test_credit_and_droid_payments, ["LAW_015", "LAW_T01", "SEC_122"])
	run_card_case(test_leader_and_attacker_restrictions, ["SEC_038", "SOR_153", "TWI_135", "TWI_255"])
	run_card_case(test_cross_arena_attacks, ["SOR_212", "JTL_259", "ASH_037"])
	run_card_case(test_red_leader_pilots, ["JTL_101"])
	run_card_case(test_relentless, ["SOR_089"])
	run_card_case(test_bo_katan_each_arena, ["ASH_010"])
	run_card_case(test_ive_found_them, ["IBH_009", "IBH_025"])
	run_card_case(test_sentinel_suppression, ["ASH_030", "ASH_040"])
	run_card_case(test_thrawn_unit_counts, ["ASH_004"])
	run_card_case(test_timed_ability_loss, ["JTL_244", "LAW_132"])
	run_card_case(test_resource_choices, ["ASH_216", "HMW_228", "SEC_216", "SEC_235", "SHD_221", "TS26_056", "TWI_186"])
	run_card_case(test_opponent_token_rules, ["HMW_152", "HMW_237", "LAW_006", "LAW_116", "LAW_121", "TWI_145"])
	run_card_case(test_conditional_arena_effects, ["ASH_072", "HMW_270", "JTL_080", "SEC_187", "SEC_188", "TS26_024", "TS26_043", "TS26_069"])
	run_card_case(test_group_target_rules, ["ASH_233", "JTL_077", "JTL_170", "LOF_126", "LOF_262", "TS26_053", "TS26_082"])
	run_card_case(test_damage_threshold_rules, ["IBH_031", "JTL_042", "JTL_180", "SEC_170", "TS26_067", "TWI_150"])
	run_card_case(test_full_hand_discards, ["HMW_161", "LOF_012", "SOR_147"])
	run_card_case(test_temporary_control, ["ASH_200"])
	run_card_case(test_bounty_and_keyword_rules, ["ASH_064", "ASH_214", "LOF_152", "SHD_117", "SHD_139", "SHD_140", "SHD_186", "TWI_013"])
	run_card_case(test_initiative_and_followup_targets, ["LAW_085", "SEC_180", "TWI_074", "TWI_085"])
	run_card_case(test_leader_arena_rules, ["ASH_003", "HMW_018", "SOR_001"])
	run_card_case(test_token_and_trait_batch, ["ASH_127", "ASH_260", "HMW_008", "HMW_150", "JTL_261", "LAW_106", "LOF_033"])
	run_card_case(test_enter_play_triggers, ["ASH_017", "ASH_041", "HMW_225"])
	run_card_case(test_base_attack_triggers, ["ASH_160", "SHD_241", "TWI_166"])
	run_card_case(test_static_ability_filters, ["ASH_100", "ASH_206", "HMW_141", "IC27_038", "SEC_054", "SHD_072"])
	run_card_case(test_host_upgrade_removal, ["LOF_147", "SEC_149", "SOR_170"])
	run_card_case(test_vehicle_and_attack_choices, ["JTL_147", "JTL_206", "SEC_207", "SHD_171", "SOR_142"])
	run_card_case(test_raid_and_rebel_discount, ["HMW_173", "LOF_186"])
	run_card_case(test_player_choice_effects, ["LAW_048", "SOR_045", "SOR_129", "TS26_054", "TWI_078"])
	run_card_case(test_owned_unit_recovery, ["LAW_002"])
	run_card_case(test_credits_ambush_and_initiative, ["HMW_053", "LAW_117", "LAW_221", "LOF_203"])
	run_card_case(test_captive_and_replay_choices, ["SHD_076", "SHD_161", "SHD_226", "SHD_243"])
	run_card_case(test_all_unit_selectors, ["SOR_039", "SEC_078", "TS26_016", "ASH_083"])
	run_card_case(test_fetts_firespray, ["SOR_184"])
	run_card_case(test_occupation_officer, ["HMW_242"])
	run_card_case(test_boba_disintegrator, ["SOR_179"])
	run_card_case(test_scaled_printed_effects, ["HMW_123", "JTL_104", "LAW_051", "LOF_121", "SEC_035", "SOR_097", "TS26_058"])
	run_card_case(test_ambush_combat_auras, ["ASH_207", "SHD_219"])
	run_card_case(test_unit_departure, ["JTL_096"])
	run_card_case(test_attached_printed_rules, ["LAW_077", "SHD_069", "SHD_073", "TWI_152", "TWI_169", "TWI_220"])
	test_continuous_rules()
	test_capture_and_bounty()
	run_card_case(test_plot_and_fortify, ["SEC_034"])
	run_card_case(test_fortifications, ["HMW_037", "HMW_070", "HMW_081", "HMW_095", "HMW_112", "HMW_113",
		"HMW_126", "HMW_147", "HMW_160", "HMW_171", "HMW_172", "HMW_216", "HMW_271"])
	run_card_case(test_reported_card_abilities, ["ASH_172", "LOF_191", "LOF_016"])
	run_card_case(test_tie_advanced, ["SOR_231"])
	test_early_combat_and_tokens()
	run_card_case(test_shared_unit_triggers, ["JTL_090", "LOF_137", "SOR_040"])
	run_card_case(test_attack_end_results, ["ASH_031", "SHD_122", "SOR_149"])
	test_multiword_traits()
	test_support_and_recovery()
	test_coordinate_triggers()
	run_card_case(test_card_play_triggers, ["ASH_060", "SHD_113", "SHD_148", "TWI_080"])
	run_card_case(test_defeat_and_deploy_triggers, ["LOF_130", "TWI_025"])
	run_card_case(test_base_epic_actions, ["SOR_019"])
	test_attack_timing()
	test_play_sequence_choices()
	run_card_case(test_resource_and_return_costs, ["SEC_093", "SOR_083"])
	test_granted_ambush_on_play()
	run_card_case(test_staged_audit_cases, ["JTL_128", "SOR_125", "SOR_215"])
	run_card_case(test_variable_printed_stats, ["SOR_118", "TS26_050"])
	run_card_case(test_optional_card_choices, ["LAW_236", "SHD_044"])
	test_campaign_krayt_call()
	test_campaign_attack_pressure()
	run_card_case(test_piloting, ["JTL_245"])
	test_pilot_catalog()
	run_card_case(test_special_bases, ["JTL_024", "JTL_025", "JTL_028", "LOF_025", "LAW_029", "LAW_026", "LAW_019"])
	run_card_case(test_pilot_replacements, ["JTL_049", "JTL_094", "JTL_100"])
	test_base_and_fortify_catalog()
	test_indirect_damage()
	run_card_case(test_multi_mode_events, ["SOR_058"])
	run_card_case(test_printed_event_rules, ["SOR_043", "SOR_075", "SOR_127", "SOR_139", "SOR_154", "SOR_171", "SOR_173",
		"SOR_186", "SOR_200", "SOR_201", "SOR_221", "SOR_233"])
	run_card_case(test_play_discounts, ["SEC_064", "SEC_110", "SOR_248"])
	run_card_case(test_advantage_and_weakness, ["ASH_T01", "ASH_T02"])
	run_card_case(test_ability_usage_limits, ["LOF_022", "JTL_157"])
	run_card_case(test_optional_trigger_limit, ["ASH_047"])
	run_card_case(test_hands_and_force_events, ["LOF_054", "LOF_175", "LOF_176", "SEC_232", "SOR_091", "SOR_174", "TS26_070"])
	run_card_case(test_next_regroup_effects, ["HMW_054", "SEC_145", "SHD_203", "SHD_208"])
	run_card_case(test_deck_search_filters, ["LAW_145", "LAW_166", "SHD_127", "SHD_253"])
	run_card_case(test_play_units_from_deck, ["ASH_245", "HMW_043", "HMW_265", "LOF_100", "SOR_087", "SOR_104"])
	run_card_case(test_play_from_discard, ["LAW_245", "SHD_094", "SOR_219", "TS26_057", "TWI_189"])
	run_card_case(test_delayed_search_play, ["SHD_194", "LAW_074"])
	run_card_case(test_discard_selection_followups, ["LOF_103", "LOF_104", "LOF_219"])
	run_card_case(test_immediate_replays, ["HMW_215", "TS26_068"])
	run_card_case(test_resources_and_action_start, ["SOR_017", "SHD_107"])
	run_card_case(test_combat_order_and_modifiers, ["LAW_086", "LAW_219", "LOF_205", "SHD_230", "SOR_085"])
	run_card_case(test_phase_damage_history, ["ASH_188", "HMW_078", "SEC_077", "SEC_144"])
	run_card_case(test_search_and_bounty_payoffs, ["JTL_089", "SHD_105", "SHD_123", "SHD_228"])
	test_attack_trigger_order()
	test_entry_trigger_order()
	run_card_case(test_damage_and_heal_triggers, ["LAW_047", "SEC_041"])
	test_jabba_action_play_requirements()
	run_card_case(test_rebel_attack_sequences, ["SOR_103", "SOR_240"])
	run_card_case(test_upgrade_defeat_and_ready_aura, ["ASH_161", "SEC_104"])
	run_card_case(test_unit_control_changes, ["HMW_110", "SOR_224"])
	test_upgrade_search_filters()
	test_spotlight_rules()
	test_campaign_redesign()
	test_death_star_saga()
	test_saga_choice_and_leader_state()
	run_card_case(test_campaign_anakin, ["KYB_005"])
	run_card_case(test_death_star_chewbacca, ["SOR_003", "SOR_196"])
	test_cantina_war()
	run_card_case(test_campaign_rule_fixes, ["JTL_092", "LAW_171", "TWI_041"])
	run_card_case(test_additional_campaign_rules, ["ASH_229", "HMW_180", "LAW_088", "LAW_200", "LOF_197", "LOF_222", "SHD_017", "SOR_088", "SOR_199", "SOR_234"])
	run_card_case(test_host_upgrade_prices, ["ASH_262", "ASH_263", "LAW_129", "ASH_075", "LOF_058", "SOR_061"])
	run_card_case(test_divided_enemy_damage, ["LOF_213", "SOR_135"])
	run_card_case(test_first_clone_aspect, ["SHD_198"])
	run_card_case(test_conditional_defenses, ["ASH_035", "ASH_070"])
	run_card_case(test_base_attack_leaders, ["ASH_013", "ASH_016"])
	run_card_case(test_heal_outcomes, ["ASH_044", "SEC_005"])
	run_card_case(test_mandalorian_defeat_cause, ["ASH_028"])
	run_card_case(test_next_unit_shielded, ["ASH_006"])
	run_card_case(test_arena_and_unit_count_rules, ["ASH_007", "ASH_015", "ASH_049"])
	run_card_case(test_divided_healing, ["SHD_054", "SOR_052"])
	run_card_case(test_unit_divides_own_damage, ["ASH_139", "SOR_092", "SHD_177"])
	run_card_case(test_exhaustion_payments, ["ASH_088", "JTL_192", "SHD_227"])
	run_card_case(test_inspecting_decks, ["ASH_045", "LAW_125", "SOR_016", "SOR_119"])
	run_card_case(test_playing_deck_top, ["LAW_242", "SOR_192", "SOR_246", "TS26_008"])
	run_card_case(test_keyword_and_cost_auras, ["HMW_007", "SHD_008"])
	run_card_case(test_shield_and_opponent_damage, ["LOF_037", "TS26_066"])
	run_card_case(test_beast_pair, ["HMW_195"])
	run_card_case(test_named_card_restrictions, ["ASH_077", "LAW_243", "SEC_046", "SHD_202", "SOR_062"])
	run_card_case(test_named_card_resolutions, ["LOF_204", "SEC_186", "SEC_210", "SEC_260", "SOR_185", "TWI_068"])
	run_card_case(test_continuous_combat_rules, ["ASH_149", "ASH_196", "LOF_073"])
	run_card_case(test_unrestricted_capture, ["SEC_018", "TS26_027"])
	run_card_case(test_variable_damage_and_tokens, ["ASH_027", "ASH_191", "ASH_195", "HMW_071"])
	run_card_case(test_targeted_damage_additions, ["ASH_012", "ASH_123", "ASH_147", "ASH_168", "ASH_187"])
	run_card_case(test_state_based_additions, ["ASH_009", "ASH_042", "ASH_112", "ASH_119", "ASH_144", "HMW_091"])
	run_card_case(test_opponent_draw_and_play, ["HMW_169", "JTL_111", "HMW_040", "HMW_103"])
	run_card_case(test_planet_and_unit_conditions, ["HMW_247", "HMW_100", "JTL_125", "JTL_135", "JTL_158", "JTL_191"])
	run_card_case(test_selecting_unit_pairs, ["ASH_052", "HMW_263", "LAW_099", "JTL_173"])
	run_card_case(test_conditional_combat_actions, ["ASH_102", "ASH_115", "ASH_163", "ASH_203", "HMW_042", "LAW_064"])
	run_card_case(test_card_zone_sequences, ["JTL_155", "JTL_181", "JTL_182", "JTL_200", "JTL_201", "LAW_084", "LAW_094", "LAW_103"])
	run_card_case(test_discount_timings, ["ASH_212", "JTL_032", "SEC_009"])
	run_card_case(test_resource_upgrade_hosts, ["ASH_001"])
	run_card_case(test_attack_followups, ["ASH_109", "ASH_184", "JTL_228"])
	run_card_case(test_enemy_choices_and_costs, ["HMW_197", "HMW_214", "HMW_244", "HMW_248"])
	run_card_case(test_hand_and_deck_effects, ["IC27_168", "SEC_017", "SHD_184", "HMW_223", "LAW_076"])
	run_card_case(test_costed_effect_options, ["ASH_219", "LAW_080", "IC27_146", "SEC_190"])
	run_card_case(test_repeat_bounty, ["SHD_010"])
	run_card_case(test_repeat_printed_abilities, ["JTL_002", "JTL_039", "JTL_169", "LAW_014"])
	run_card_case(test_defeat_ability_grants, ["ASH_063", "SOR_105", "TWI_001", "TWI_103", "TS26_013", "LAW_141"])
	run_card_case(test_search_and_leader_upgrades, ["ASH_084", "ASH_135"])
	run_card_case(test_attached_card_lifecycles, ["ASH_055", "ASH_199", "ASH_208", "HMW_218"])
	run_card_case(test_combined_board_choices, ["ASH_053", "JTL_233", "SEC_106", "TWI_187"])
	run_card_case(test_discard_play_permissions, ["HMW_109", "HMW_122", "JTL_221", "SHD_053"])
	run_card_case(test_discard_play_selections, ["LOF_117", "SEC_205", "SHD_115", "TS26_026"])
	run_card_case(test_credit_token_rules, ["LAW_016", "LAW_018", "LAW_032", "LAW_040", "LAW_140", "LAW_169", "LAW_191", "LAW_247"])
	run_card_case(test_traits_and_names, ["HMW_098", "HMW_148", "HMW_266", "JTL_106", "SEC_220", "TWI_225"])
	run_card_case(test_arena_upgrades_and_attack_history, ["HMW_066", "JTL_004", "JTL_175", "LAW_112", "LAW_130", "LAW_185", "LAW_195", "LAW_228"])
	run_card_case(test_damage_and_defeat_filters, ["JTL_176", "LAW_178", "LAW_216", "LOF_039"])
	run_card_case(test_discard_costs_and_card_conditions, ["LAW_179", "LAW_203", "LAW_231", "LOF_252", "SEC_033", "SEC_095", "SEC_185"])
	run_card_case(test_attack_power_scaling, ["ASH_234", "SEC_179", "TS26_084"])
	run_card_case(test_attack_protection_and_triggers, ["JTL_193", "TWI_096", "LOF_067", "LAW_001", "JTL_177", "SOR_150"])
	run_card_case(test_capture_constraints_and_regroup, ["SEC_056", "SEC_253", "SEC_256", "SEC_195"])
	run_card_case(test_repeatable_modes_and_rewards, ["HMW_035", "LAW_069", "SOR_145", "TS26_049"])
	run_card_case(test_stat_and_payment_effects, ["LOF_078", "LOF_128", "LOF_211", "LOF_246", "LOF_255", "SEC_130"])
	run_card_case(test_disclosure_and_icon_conditions, ["SEC_014", "SEC_027", "SEC_065", "SEC_223", "SEC_247"])
	run_card_case(test_linked_stats_and_officials, ["TWI_110", "SEC_081", "TWI_122", "LOF_244", "HMW_212"])
	run_card_case(test_attack_bonuses_and_discounts, ["HMW_130", "TWI_246", "SHD_151", "TWI_134", "TWI_179", "SEC_257"])
	run_card_case(test_group_selections_and_aphra, ["TWI_153", "TWI_178", "SHD_015"])
	run_card_case(test_purrgil_crix_justifier_and_ambition, ["ASH_038", "ASH_108", "ASH_146", "ASH_182"])
	run_card_case(test_keeper_and_ima_gun_di, ["HMW_041", "HMW_044"])
	run_card_case(test_log_trap_and_qimir, ["HMW_149", "HMW_196"])
	run_card_case(test_phasma_and_clear_skies, ["JTL_010", "JTL_055"])
	run_card_case(test_spectre_aspect_variants, ["LAW_035", "LAW_045", "LAW_055", "LAW_089"])
	run_card_case(test_aphra_underworld_recovery, ["LAW_194"])
	run_card_case(test_sabine_and_all_sides, ["LAW_078", "LAW_207"])
	run_card_case(test_cat_and_mouse, ["JTL_195"])
	run_card_case(test_separate_heals_and_training, ["IBH_001", "SEC_040"])
	run_card_case(test_comparative_unit_effects, ["LAW_041", "SHD_051", "TS26_028", "TWI_039", "TWI_052", "TWI_099", "TWI_198"])
	run_card_case(test_base_and_hand_effects, ["SHD_156", "SHD_157", "SHD_159", "SHD_180", "SOR_235", "TS26_041", "TWI_154"])
	run_card_case(test_attack_and_top_deck_effects, ["SEC_090", "SHD_041", "SOR_245", "TWI_007", "TWI_010", "TWI_183", "TWI_195"])
	run_card_case(test_board_and_upgrade_effects, ["LAW_224", "LOF_150", "SHD_087", "TWI_044", "TWI_191", "TWI_194"])
	run_card_case(test_aspects_and_spies, ["LAW_101", "LOF_070", "SEC_082", "SEC_231"])
	run_card_case(test_token_upgrade_choices, ["LOF_082", "SHD_003", "SHD_039", "SHD_045", "SHD_099", "SHD_189"])
	run_card_case(test_discard_and_deck_cards, ["LOF_184", "SEC_153", "SEC_233", "SOR_190", "SOR_252", "TWI_088", "TWI_252"])
	run_card_case(test_clone_and_damage_cards, ["SHD_012", "TS26_029", "TS26_055", "TS26_062", "TWI_125", "TWI_129"])
	run_card_case(test_damage_dispatch_cards, ["HMW_011", "HMW_013", "HMW_045", "SEC_143", "SHD_084", "SOR_013"])
	run_card_case(test_battle_triggers, ["JTL_188", "SEC_013", "SEC_150", "SEC_158", "TS26_078"])
	run_card_case(test_discard_and_defeat_listeners, ["HMW_062", "LAW_176", "LAW_206", "SHD_137", "SHD_163", "SOR_115"])
	run_card_case(test_forced_and_followup_attacks, ["HMW_050", "SEC_006", "TS26_025"])
	run_card_case(test_bounce_replays, ["LAW_093", "LOF_185", "SHD_207"])
	run_card_case(test_force_combat_and_survival, ["LOF_043", "LOF_218", "LOF_227", "SOR_004"])
	run_card_case(test_capture_eligibility_cards, ["SHD_124", "SHD_197", "SHD_251", "TWI_213"])
	run_card_case(test_card_costs_and_discard_actions, ["JTL_138", "SHD_016", "SHD_038", "SHD_135", "SHD_182"])
	run_card_case(test_aspect_penalty_and_tokens, ["HMW_015", "SHD_046", "SHD_141", "TS26_022"])
	run_card_case(test_separate_choice_cards, ["JTL_154", "TS26_038", "TWI_055", "TWI_151"])
	run_card_case(test_choice_players_and_consequences, ["HMW_051", "LOF_015", "SEC_010", "SEC_193", "TS26_033", "TS26_051", "TWI_222"])
	run_card_case(test_damage_accounting, ["ASH_148", "ASH_179", "HMW_036", "LAW_039", "LAW_102", "SEC_169", "TS26_019", "TS26_046", "TWI_156"])
	run_card_case(test_mill_reveal_and_discard, ["ASH_132", "ASH_133", "JTL_208", "LAW_011", "TWI_004"])
	run_card_case(test_deck_battle_and_captures, ["HMW_099", "LOF_140", "SEC_137", "SEC_212", "SHD_002", "SHD_006", "SHD_106", "SHD_232", "TWI_115"])
	run_card_case(test_unit_pairs_and_board_resets, ["LAW_044", "LAW_096", "LAW_170", "LOF_177", "SHD_132", "TWI_238"])
	run_card_case(test_exhaustion_and_cost_choices, ["ASH_231", "JTL_194", "JTL_235", "LAW_226", "SOR_138", "TWI_177", "TWI_185", "TWI_234"])
	run_card_case(test_upgrade_moves, ["JTL_038", "JTL_056", "JTL_070", "JTL_126", "JTL_242", "LOF_248", "SHD_064", "SHD_077"])
	run_card_case(test_dynamic_prices, ["HMW_145", "SHD_126", "TWI_034", "TWI_098", "TWI_236"])
	run_card_case(test_phase_conditions, ["ASH_039", "HMW_005", "HMW_138", "JTL_178", "SEC_053", "SEC_126", "SEC_244"])
	run_card_case(test_bounties_and_tokens, ["HMW_057", "HMW_058", "JTL_130", "SHD_033", "SHD_071", "SHD_165", "SHD_173", "SHD_206", "SHD_225", "TWI_069", "TWI_227"])
	run_card_case(test_trigger_sources_and_cost_limits, ["ASH_032", "JTL_223", "SHD_133", "SHD_172", "SHD_217", "SHD_239", "TS26_063", "TWI_018", "TWI_184"])
	run_card_case(test_new_leader_rules, ["JTL_007", "LOF_006", "TS26_001", "TS26_002", "TS26_003", "TS26_004", "TS26_005", "TWI_249"])
	run_card_case(test_attack_grants_and_followups, ["ASH_162", "LAW_062", "LAW_205", "SHD_145", "TS26_059", "SEC_103"])
	run_card_case(test_more_card_plays_and_captures, ["LOF_042", "LOF_188", "SEC_131", "SEC_218", "SHD_092", "SHD_191", "SHD_242", "TWI_199"])
	run_card_case(test_arena_effects_and_delayed_taxes, ["ASH_186", "JTL_129", "JTL_131", "SEC_073", "TWI_176", "TWI_239"])
	run_card_case(test_deck_ordering_rules, ["LAW_119", "LAW_237", "SOR_031", "SOR_047", "SOR_152", "TWI_188"])
	run_card_case(test_temporary_control_links, ["JTL_083", "JTL_213", "LAW_054", "SEC_192", "SHD_213", "SOR_122"])
	run_card_case(test_plays_from_other_zones, ["HMW_017", "LAW_066", "LOF_001", "SHD_192"])
	run_card_case(test_dynamic_traits_and_keywords, ["ASH_008", "HMW_134", "JTL_047", "JTL_053", "LAW_036", "LAW_212", "LOF_098", "LOF_105", "SEC_012", "SEC_061"])
	run_card_case(test_new_card_play_and_departure_triggers, ["ASH_211", "ASH_224", "SOR_055", "TWI_016", "TWI_064", "TWI_210"])
	test_bot_combined_cost_targets()
	print("EXTENDED RULES: %d passed, %d failed" % [passes, failures])
	quit(1 if failures else 0)


func test_campaign_anakin() -> void:
	var m := funded_match()
	var previous_ally := add_unit(m, 0, "SOR_095")
	previous_ally.entered_phase = m.phase_serial - 1
	var anakin := add_unit(m, 0, "KYB_005")
	var new_ally := add_unit(m, 0, "SEC_111")
	var enemy := add_unit(m, 1, "SOR_128")
	check(m.attack_targets(enemy) == [anakin.uid], "Campaign Anakin's Sentinel screens other ground targets")
	check(m.do_action({"a": "attack", "uid": anakin.uid, "target": m.players[1].base.uid})
		and m.pending.get("options", []) == [new_ally.uid] and m.submit_choice([new_ally.uid])
		and new_ally.shield_count() == 1 and anakin.shield_count() == 0 and previous_ally.shield_count() == 0,
		"Campaign Anakin shields another friendly unit that entered this phase when he attacks")


func test_campaign_redesign() -> void:
	var episode: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/ep4.json"))
	var pack_sizes := {}
	for chapter in episode["chapters"]:
		for seed_value in range(24):
			var saga := CampaignRun.start(chapter, chapter["leader_options"][0], seed_value)
			var count := CampaignRun.completion_pack_size(saga, chapter)
			pack_sizes[count] = true
			check(count == CampaignRun.completion_pack_size(saga.duplicate(true), chapter), "Saga pack size survives a save reload")
		var saga := CampaignRun.start(chapter, chapter["leader_options"][0], 52)
		for node in chapter["nodes"]:
			if not node.has("enemy"):
				continue
			var config := CampaignRun.match_config(saga, chapter, node, {})
			var original := CampaignRun.encounter_enemy(saga, node)
			var extra := 2 if config["objective"].get("type", "standard") == "standard" else 0
			check(config["players"][1]["base_hp"] == int(original.get("hp", 12)) + extra,
				"Saga raises enemy base HP only in standard encounters")
	check(pack_sizes.size() == 5 and pack_sizes.has(8) and pack_sizes.has(12), "Saga completion rewards span 8–12 cards")

	var spots := spotlight_pool().filter(func(deck): return "traditional" in deck["modes"])
	var spot: Dictionary = spots.filter(func(deck): return deck["id"] == "twi_ahsoka")[0]
	var first := SpotlightRun.start(spot, lib, 1718, spots)
	check(first["map"] == SpotlightRun.start(spot, lib, 1718, spots)["map"]
		and first["map"] != SpotlightRun.start(spot, lib, 1719, spots)["map"], "Spotlight maps are seeded and vary between runs")
	var factions := {}
	var missions := {}
	for chapter in 4:
		var faction := SpotlightRun.chapter_faction(first)
		factions[faction["name"]] = true
		for node in first["map"]["nodes"].values():
			if not node.has("enemy"):
				continue
			var enemy: Dictionary = node["enemy"]
			if node["type"] == "boss":
				check(enemy["deck"].size() == 50 and enemy["preplaced"].is_empty() and enemy["leader"] != spot["leader"],
					"The chapter boss has a full deck and uses another leader")
			else:
				check(enemy["deck"].size() >= 17 and enemy["deck"].all(func(id):
					return faction["traits"].any(func(tag): return tag in lib.get_card(id).get("traits", []))),
					"The patrol deck is playable and every card fits the chapter theme")
			if node["type"] == "objective":
				missions[node["objective"]["type"]] = true
				check(node["title"] in faction["missions"], "Special missions use faction-specific titles")
		SpotlightRun.next_sector(first, lib, spots)
	check(factions.size() == 4 and missions.size() >= 2, "The first four chapters cycle all factions and vary objectives")

	var run := SpotlightRun.start(spot, lib, 42, spots)
	var starter: String = run["deck"].keys()[0]
	check(SpotlightRun.deck_size(run) == 20 and not SpotlightRun.remove_card(run, starter), "Run starts with 20 cards and cannot sell below the minimum")
	for row in run["map"]["rows"]:
		var available := SpotlightRun.available_nodes(run)
		check(not available.is_empty() and available[0] in row, "A themed route remains connected")
		var id: String = available[0]
		var node := SpotlightRun.node(run, id)
		if node.has("enemy"):
			var reward := SpotlightRun.on_battle_end(run, id, true, 0, lib)
			check(reward["reward"]["recovered"] > 0, "Winning a first-chapter battle recovers more of the Spotlight list")
		else:
			run["current"] = id
			run["visited"].append(id)
	var complete: bool = spot["cards"].keys().all(func(id): return int(run["owned"].get(id, 0)) == int(spot["cards"][id]))
	check(run["locked"].is_empty() and complete and SpotlightRun.deck_size(run) == 50,
		"Clearing the first boss recovers every original copy even without loot picks")
	var stock := SpotlightRun.shop_stock(run, lib, "test_market")
	var offer: String = stock.filter(func(id): return int(run["deck"].get(id, 0)) < 3 and id != starter).front()
	check(SpotlightRun.trade_card(run, starter, offer) and SpotlightRun.deck_size(run) == 50
		and not SpotlightRun.trade_card(run, offer, offer), "A market trade exchanges one active card without shrinking the deck")
	check(SpotlightRun.shop_stock(run, lib, "test_market") == stock, "Market stock stays fixed after a trade")


func test_death_star_saga() -> void:
	var episode: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/ep4.json"))
	var tatooine: Dictionary = episode["chapters"][0]
	var chapter: Dictionary = episode["chapters"][1]
	var raid_run := CampaignRun.start(tatooine, "SEC_015", 101)
	var raid_node := CampaignRun.node_by_id(tatooine, "tusken_raid")
	var raid := Match.new()
	raid.setup(lib, CampaignRun.match_config(raid_run, tatooine, raid_node, {}))
	while not raid.pending.is_empty():
		AiBot.choose(raid)
	var luke: CardInst = raid.objective.protected_unit
	check(luke.exhausted and not luke.can_ready() and luke.max_hp() == 11 and luke.shield_count() == 1
		and raid.players[0].ready_resources() == raid.rules.starting_resources + 1,
		"Tusken Raid opens with shielded, unconscious Luke and an extra player resource")
	var raider: CardInst = raid.players[1].units[0]
	check(raid.deal_damage(luke, 3, raider) == 0 and luke.shield_count() == 0,
		"Luke's opening Shield absorbs one hit")
	for _round in 4:
		raid.end_round()
		while not raid.pending.is_empty():
			AiBot.choose(raid)
	check(not raid.is_over(), "Tusken Raid requires four full rounds plus round five")
	raid.end_round()
	check(raid.winner == 0 and raid.round_num == 5, "Keeping Luke alive through round five clears Tusken Raid")
	for leader in ["SOR_017", "SOR_003"]:
		var run := CampaignRun.start(chapter, leader, 555)
		var companion := "SOR_196" if leader == "SOR_017" else "SOR_198"
		check(run["deck"].size() == 20 and companion in run["deck"] and "SOR_189" not in run["deck"],
			"Death Star starts with 20 cards, the other smuggler, and no Leia")
	var started := CampaignRun.start(chapter, "SOR_017", 570)
	check(CampaignRun.scene_for(started, tatooine, CampaignRun.node_by_id(tatooine, "cantina_duel")) == "saga_cantina"
		and CampaignRun.scene_for(started, tatooine, CampaignRun.node_by_id(tatooine, "docking_bay")) == "saga_docking_94",
		"The Tatooine story locks the Cantina and Docking Bay backgrounds")
	check(CampaignRun.scene_for(started, chapter, CampaignRun.node_by_id(chapter, "falcon_armor")) == "saga_falcon_halls"
		and CampaignRun.scene_for(started, chapter, CampaignRun.node_by_id(chapter, "prison_escape")) == "saga_deathstar_cell_block"
		and CampaignRun.scene_for(started, chapter, CampaignRun.node_by_id(chapter, "boss")) == "saga_deathstar_hangar",
		"The Death Star route uses the Falcon, detention and Hangar artwork")
	var granted: Array = []
	for _i in chapter["background_rewards"].size():
		var background := CampaignRun.remaining_background(started, chapter, granted)
		check(not background.is_empty() and not "background:" + background in granted, "Each replay selects a new unearned chapter background")
		granted.append("background:" + background)
	check(CampaignRun.remaining_background(started, chapter, granted).is_empty(), "Completed background pools do not give duplicates")

	for route in ["rescue_choices", "isb_choices"]:
		var node := CampaignRun.node_by_id(chapter, route)
		for choice in node["event"]["choices"]:
			var effect: Dictionary = choice["effect"]
			var run := started.duplicate(true)
			CampaignRun.apply_effect(run, chapter, effect)
			check(run["deck"].size() == 20 + effect["add_cards"].size() and effect["add_cards"].size() in [5, 6]
				and effect["add_cards"].all(func(id): return lib.has(id)), "The %s route recruits all five or six supplied cards" % route)
		var combined := started.duplicate(true)
		combined["deck"].append("TWI_168")
		CampaignRun.apply_effect(combined, chapter, {"remove_id": "TWI_168", "add_cards": node["combined_recruit"]})
		check("TWI_168" not in combined["deck"] and combined["deck"].size() == 31, "Old Access Codes recruits both groups once")
	var prison := CampaignRun.node_by_id(chapter, "prison_escape")
	check(prison["pickups"] == ["SOR_189"] and CampaignRun.available_nodes({"current": "prison_escape"}, chapter) == ["garbage_compactor"],
		"Leia's mandatory pickup comes immediately before the compactor")

	var compactor := _saga_test_match(started, chapter, "garbage_compactor")
	var dianoga: CardInst = compactor.players[1].base
	check(dianoga == compactor.objective.target and dianoga.is_commander() and dianoga.id == "HMW_155" \
		and dianoga.max_hp() == 13 and dianoga.power() == 2, "The Dianoga opens as the commander with Experience")
	compactor.end_round()
	compactor.end_round()
	check(not compactor.is_over() and compactor.objective.tentacles.size() == 2 and dianoga.max_hp() == 14,
		"The Dianoga spawns tentacles and gains another Experience token during the encounter")
	compactor.return_to_hand(dianoga)
	check(dianoga.in_play(), "The Dianoga cannot be removed from the commander slot")
	compactor.defeat(compactor.objective.tentacles[0])
	compactor.pump()
	check(not compactor.is_over(), "Defeating a tentacle leaves the encounter active")
	compactor.deal_damage(dianoga, dianoga.remaining_hp(), null)
	compactor.pump()
	check(compactor.winner == 0, "Defeating the Dianoga wins the compactor encounter")

	var finale := _saga_test_match(started, chapter, "boss")
	var obi_wan: CardInst = finale.objective.obi_wan
	var vader: CardInst = finale.objective.vader
	check(obi_wan.zone == "space" and vader.zone == "space" and finale.attack_targets(obi_wan).is_empty(),
		"Finale duel is separate from normal Hangar actions")
	check(finale.deal_damage(obi_wan, 12, null) == 0 and not Effects.matches(finale, obi_wan, {"kind": "unit"}, {"ctl": 0}),
		"Hangar card effects cannot interfere with the story duel")
	for rounds in 7:
		finale.end_round()
	check(finale.winner < 0 and finale.round_num == 8 and obi_wan.remaining_hp() == 2,
		"Obi-Wan survives the first seven rounds")
	finale.end_round()
	check(finale.winner == 0 and obi_wan.zone == "discard" and finale.round_num == 8,
		"Obi-Wan's sacrifice ends the fight exactly on round eight")
	var loss := _saga_test_match(started, chapter, "boss")
	loss.deal_damage(loss.players[0].base, loss.players[0].base_remaining(), null)
	loss.pump()
	check(loss.winner == 1, "The Hangar finale is lost if the crew's base falls")


func test_saga_choice_and_leader_state() -> void:
	var episode_iv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/ep4.json"))
	for chapter in episode_iv["chapters"].slice(0, 2):
		var run := CampaignRun.start(chapter, chapter["leader_options"][0], 103)
		var map := CampaignRun.route(chapter, run)
		var choices: Array = map["nodes"].filter(func(node): return node.get("optional_choice", false))
		check(choices.size() == 3 and map == CampaignRun.route(chapter, run.duplicate(true)),
			"Three random events and their places survive a save reload")
		check(choices.all(func(node): return map["map"]["edges"].has("bypass_" + node["id"])),
			"Every optional event has an alternate route")
	var death_star: Dictionary = episode_iv["chapters"][1]
	var run := CampaignRun.start(death_star, "SOR_017", 17)
	CampaignRun.apply_effect(run, death_star, {"disabled_cards": ["SOR_236"], "disabled_battles": 3, "next_enemy_card": "ASH_237"})
	var config := CampaignRun.match_config(run, death_star, CampaignRun.node_by_id(death_star, "inner_patrol"), {})
	check("SOR_236" in run["deck"] and "SOR_236" not in config["players"][0]["deck"]
		and config["players"][1]["preplaced"].back()["id"] == "ASH_237",
		"Event effects change the next match without removing R2-D2 from the run")

	var vi: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/ep6.json"))
	var endor: Dictionary = vi["chapters"][1]
	run = CampaignRun.start(endor, "SOR_017", 53)
	run["support_leader"] = "HMW_014"
	run["leader_mods"] = {"HMW_014": ["early_deploy", "leader_armor", "leader_weapon"]}
	var battle := _saga_test_match(run, endor, "forest")
	var support: CardInst = battle.players[0].support_leader
	check(battle.trigger_sources().has(support) and not battle.rules.aspect_penalties,
		"Two leaders are active in Saga and retain campaign cost rules")
	check(int(support.data["epic_cost"]) == int(lib.get_card(support.id)["epic_cost"]) - 1, "Shop threshold remains local to the chosen leader")
	var commander: CardInst = battle.players[0].base
	battle.active = 0
	for _resource in maxi(0, int(support.data["epic_cost"])):
		var card := battle._new_inst("SOR_237", 0)
		card.zone = "resource"
		battle.players[0].resources.append(card)
	check(battle.do_action({"a": "deploy", "uid": support.uid}) and support.in_play()
		and battle.players[0].base == commander and battle.players[0].leader == commander and commander.in_play() and not commander.deployed
		and support.max_hp() == int(lib.get_card(support.id)["leader_unit"]["hp"]) + 2,
		"The supporting leader deploys with the purchased stats while the commander stays in place")


func test_death_star_chewbacca() -> void:
	var episode: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/ep4.json"))
	var chapter: Dictionary = episode["chapters"][1]
	for leader in chapter["leader_options"]:
		var deck := CampaignRun.starting_deck(chapter, leader)
		check(deck.size() == 20 and deck.all(func(id): return deck.count(id) == 1) and not "SOR_067" in deck,
			"Death Star starters contain 20 distinct cards without Rugged Survivors")
	var m := funded_match()
	var leader := m._new_inst("SOR_003", 0)
	m.players[0].leader = leader
	leader.zone = "leader"
	m.players[0].hand.clear()
	var recruit := put_in_hand(m, "SOR_095")
	var expensive := put_in_hand(m, "SOR_067")
	var action := {"a": "ability", "uid": leader.uid, "idx": 0}
	for resource in m.players[0].resources:
		resource.exhausted = true
	check(action not in m.legal_actions(0) and not leader.exhausted, "Chewbacca cannot waste the action on an unaffordable hand")
	for resource in m.players[0].resources:
		resource.exhausted = false
	var funds: int = m.players[0].ready_resources()
	check(m.do_action(action) and m.pending.get("options") == [recruit.uid] and not m.submit_choice([expensive.uid]),
		"Chewbacca offers only legal units of printed cost three or less")
	check(m.submit_choice([recruit.uid]) and recruit.in_play() and recruit.has_kw("sentinel") and leader.exhausted
		and m.players[0].ready_resources() == funds - m.play_cost(0, recruit), "Chewbacca pays for and grants Sentinel to the played unit")
	var companion := add_unit(m, 0, "SOR_196")
	companion.exhausted = true
	var enemy := add_unit(m, 1, "SOR_095")
	m.begin_attack(enemy, companion)
	m.pump()
	check(companion.in_play() and not companion.exhausted, "Loyal Companion readies on defense")


func test_cantina_war() -> void:
	var rules := preload("res://engine/cantina_war.gd")
	var win: Dictionary = rules.resolve([5, 1], [3, 2])
	check(win["delta"] == 10 and win["decks"][1] == [2] and win["decks"][0].size() == 3
		and 3 in win["decks"][0], "Win captures the opposing card and credits it once")
	var loss: Dictionary = rules.resolve([2], [4])
	check(loss["delta"] == 0 and loss["winner"] == 1 and loss["decks"][0].is_empty()
		and loss["decks"][1].size() == 2, "Loss transfers the cards without a payout")
	check(rules.resolve([8], [7])["reveals"].size() == 1, "Circle and lines resolve as ordinary highest ranks")
	var war: Dictionary = rules.resolve([8, 4, 5, 6, 7], [8, 1, 2, 3, 6])
	check(war["delta"] == 50 and war["reveals"].size() == 5 and war["reveals"][3]["cards"] == [9, 9]
		and war["reveals"][4]["cards"] == [7, 6] and war["decks"][0].size() == 10
		and war["decks"][1].is_empty(), "Equal ranks put the entire War pile at stake and pay for all opposing cards")
	var short: Dictionary = rules.resolve([4, 2], [4, 1, 2, 3, 6])
	check(short["winner"] == 1 and short["decks"][0].is_empty() and short["decks"][1].size() == 7,
		"A player with fewer than four cards saves one face-up card and cannot lose cards outside the pot")
	var tie: Dictionary = rules.resolve([4], [4])
	check(tie["winner"] == -1 and tie["decks"] == [[4], [4]], "Simultaneous exhaustion returns the cards in a stalemate")
	check(rules.deal(103) == rules.deal(103), "Cantina hands are reproducible across save reloads")


func test_campaign_rule_fixes() -> void:
	var m := funded_match()
	var resource_event := put_in_hand(m, "LAW_171")
	var before: int = m.players[0].resources.size()
	check(m.do_action({"a": "play", "uid": resource_event.uid}) and resource_event.zone == "resource"
		and m.players[0].resources.size() == before + 2, "Stockpile resources itself and the top card")
	m = funded_match()
	var resupply := put_in_hand(m, "JTL_092")
	check(m.do_action({"a": "play", "uid": resupply.uid}) and m.players[0].units.size() == 8,
		"Scramble Fighters creates all eight TIEs")
	check(m.players[0].units.all(func(unit): return (
		not unit.exhausted and unit.is_token and m.players[1].base.uid not in m.attack_targets(unit))),
		"Scrambled fighters enter ready and cannot attack a base")
	m = funded_match()
	var target := add_unit(m, 1, "SOR_095")
	var target_power := target.power()
	var removal := put_in_hand(m, "TWI_041")
	check(m.do_action({"a": "play", "uid": removal.uid}) and m.submit_choice([target.uid])
		and not target.in_play() and m.players[0].base.damage == target_power, "Lethal Crackdown deals the defeated unit's power to the friendly base")


func test_additional_campaign_rules() -> void:
	var m := funded_match()
	var host := add_unit(m, 0, "SOR_095")
	m.attach_upgrade(m._new_inst("ASH_229", 0), host, {"ctl": 0})
	var top := m._new_inst("SOR_095", 0)
	top.zone = "deck"
	m.players[0].deck.push_front(top)
	var funds: int = m.players[0].ready_resources()
	check(m.do_action({"a": "attack", "uid": host.uid, "target": m.players[1].base.uid})
		and m.pending.get("options") == [top.uid] and m.submit_choice([top.uid]) and top.in_play()
		and top not in m.players[0].deck and m.players[0].ready_resources() == funds, "Camtono can play an eligible top card for free")

	m = funded_match()
	var disaster := put_in_hand(m, "HMW_240")
	var storm := put_in_hand(m, "HMW_180")
	check(m.do_action({"a": "play", "uid": storm.uid}) and m.pending.get("options") == [disaster.uid]
		and m.submit_choice([disaster.uid]) and disaster.zone == "hand"
		and m.cards_drawn_this_phase[0] == 1, "Stormchaser reveals a Disaster without discarding it and draws")

	m = funded_match()
	add_unit(m, 0, "LAW_088")
	host = add_unit(m, 0, "SOR_095")
	m.players[0].base.damage = 4
	check(m.do_action({"a": "attack", "uid": host.uid, "target": m.players[1].base.uid})
		and m.submit_choice([1]) and host.zone == "hand" and m.players[0].base.damage == 2,
		"Anakin returns the first attacker to hand and heals the player base")

	m = funded_match()
	host = add_unit(m, 0, "SOR_095")
	var blaster := put_in_hand(m, "LAW_200")
	m.discard_from_hand_or_deck(0, blaster)
	check(m.do_action({"a": "play", "uid": blaster.uid}) and m.submit_choice([host.uid])
		and blaster.attached_to == host, "Salvaged Blaster can be paid for and attached from discard this phase")

	m = funded_match()
	var sprite := add_unit(m, 0, "LOF_197")
	check(m.do_action({"a": "attack", "uid": sprite.uid, "target": m.players[1].base.uid}),
		"Aethersprite schedules one repeat")
	m.active = 0
	var cache := put_in_hand(m, "TWI_107")
	check(m.do_action({"a": "play", "uid": cache.uid}) and m.pending.get("kind") == "yesno"
		and m.submit_choice([1]) and m.cards_drawn_this_phase[0] == 2
		and m.players[0].repeat_when_played_count == 0, "Aethersprite repeats and consumes the next When Played trigger")

	m = funded_match()
	var target := add_unit(m, 1, "SOR_095")
	var worse := m._new_inst("LOF_264", 0)
	m.move_to_resources(0, worse)
	var event := put_in_hand(m, "LOF_222")
	check(m.do_action({"a": "play", "uid": event.uid}) and m.submit_choice([target.uid])
		and m.pending.get("player") == 1 and m.submit_choice([1]) and m.submit_choice([worse.uid])
		and m.submit_choice([target.uid]) and target.zone == "discard" and worse not in m.players[0].resources,
		"Predicament lets the defender speak, then plays It's Worse from resources for free")

	m = funded_match()
	var lando := m._new_inst("SHD_017", 0)
	lando.zone = "leader"
	m.players[0].leader = lando
	var smuggled := m._new_inst("SHD_097", 0)
	m.move_to_resources(0, smuggled)
	var sacrifice: CardInst = m.players[0].resources[0]
	var cost := m.play_cost(0, smuggled, true, {"discount": 2})
	funds = m.players[0].ready_resources()
	check(m.do_action({"a": "ability", "uid": lando.uid, "idx": 0}) and m.submit_choice([smuggled.uid])
		and m.submit_choice([sacrifice.uid]) and smuggled.in_play() and sacrifice.zone == "discard"
		and m.players[0].ready_resources() == funds - maxi(1, cost) - int(not sacrifice.exhausted),
		"Lando discounts Smuggle and defeats a resource he owns")

	m = funded_match()
	var walker := add_unit(m, 0, "SOR_088")
	var defender := add_unit(m, 1, "SOR_095")
	target = add_unit(m, 1, "SOR_087")
	var excess := walker.power(true) - defender.remaining_hp()
	check(m.do_action({"a": "attack", "uid": walker.uid, "target": defender.uid})
		and defender.zone == "discard" and m.submit_choice([target.uid]) and target.damage == excess,
		"Blizzard Assault AT-AT deals excess damage to a second enemy ground unit")

	m = funded_match()
	target = add_unit(m, 1, "SOR_095")
	var upgrade := m._new_inst("SHD_174", 1)
	m.attach_upgrade(upgrade, target, {"ctl": 1})
	event = put_in_hand(m, "SOR_199")
	var payment := put_in_hand(m, "SOR_205")
	funds = m.players[0].ready_resources()
	check(m.do_action({"a": "play_alt", "uid": event.uid}) and m.pending.get("options") == [payment.uid]
		and m.submit_choice([payment.uid]) and m.submit_choice([target.uid]) and target.exhausted
		and upgrade.zone == "hand" and m.players[0].ready_resources() == funds,
		"Bamboozle can discard a Cunning card instead of resources and returns the upgrades")

	m = funded_match()
	var first := add_unit(m, 0, "SOR_128")
	var second := add_unit(m, 0, "SOR_083")
	target = add_unit(m, 1, "SOR_088")
	event = put_in_hand(m, "SOR_234")
	check(m.do_action({"a": "play", "uid": event.uid}) and m.submit_choice([first.uid])
		and m.submit_choice([target.uid]) and m.pending.get("options") == [second.uid] and m.submit_choice([second.uid])
		and target.damage == first.power() + second.power(), "Maximum Firepower requires two distinct Imperials and damages the same unit twice")


func _saga_test_match(run: Dictionary, chapter: Dictionary, node_id: String) -> Match:
	var config := CampaignRun.match_config(run, chapter, CampaignRun.node_by_id(chapter, node_id), {})
	config["rules"].allow_mulligan = false
	config["rules"].starting_resources = 0
	config["players"][0]["extra_resources"] = 0
	var battle := Match.new()
	battle.setup(lib, config)
	return battle


func run_card_case(test: Callable, ids: Array[String]) -> void:
	var passed_before := passes
	var failed_before := failures
	test.call()
	if failures == failed_before and passes > passed_before:
		for id in ids:
			print("CARD_RULE_CASE ", id)


func test_one_lane_printed_targets() -> void:
	for id in ["ASH_259", "LOF_259", "SOR_132"]:
		var m := funded_match()
		m.rules = RuleSet.quick_mode("one_lane")
		m.rules.aspect_penalties = false
		var ground := add_unit(m, 1, "SOR_095")
		var space := add_unit(m, 1, "SOR_237")
		var source := put_in_hand(m, id)
		var expected := space if id == "SOR_132" else ground
		var ineligible := ground if id == "SOR_132" else space
		var expected_damage := 3 if id == "SOR_132" else 1
		check(ground.zone == "ground" and space.zone == "ground", "%s shares the One Lane battlefield" % id)
		check(m.do_action({"a": "play", "uid": source.uid}) and expected.uid in m.pending.get("options", [])
			and ineligible.uid not in m.pending.get("options", []), "%s targets units by their printed arena in One Lane" % id)
		var old_hp := expected.remaining_hp()
		check(m.submit_choice([expected.uid]) and (expected.damage == expected_damage or
			(expected_damage >= old_hp and expected.zone == "discard")) and ineligible.damage == 0,
			"%s resolves its printed damage on the eligible unit" % id)

	var mixed := funded_match()
	mixed.rules = RuleSet.quick_mode("one_lane")
	mixed.rules.aspect_penalties = false
	var fighter := add_unit(mixed, 1, "SOR_237")
	var soldier := add_unit(mixed, 1, "SOR_095")
	var aggressor := add_unit(mixed, 0, "SOR_158")
	var leader: CardInst = mixed.players[0].leader
	leader.deployed = true
	mixed._put_in_play(leader, "ground", false)
	var base: CardInst = mixed.players[1].base
	check(mixed.do_action({"a": "attack", "uid": aggressor.uid, "target": base.uid})
		and base.uid in mixed.pending.get("options", []) and soldier.uid in mixed.pending.get("options", [])
		and fighter.uid not in mixed.pending.get("options", [])
		and mixed.submit_choice([soldier.uid]) and soldier.damage == 2,
		"Jedha Agitator retains its base or printed ground-unit options in One Lane")

	var battery := funded_match()
	battery.rules = RuleSet.quick_mode("one_lane")
	battery.rules.aspect_penalties = false
	var allied_ship := add_unit(battery, 0, "SOR_237")
	var rival_ship := add_unit(battery, 1, "SOR_237")
	var infantry := add_unit(battery, 1, "SOR_095")
	var turret := put_in_hand(battery, "KYB_002")
	check(battery.do_action({"a": "play", "uid": turret.uid}) and allied_ship.uid in battery.pending.get("options", [])
		and rival_ship.uid in battery.pending.get("options", []) and infantry.uid not in battery.pending.get("options", [])
		and battery.submit_choice([allied_ship.uid]) and allied_ship.damage == 1,
		"The scenario Turbolaser can target either player's printed space unit in One Lane")


func apply_printed_rule(m: Match, id: String, trigger: String, deployed := false) -> CardInst:
	var card := m._new_inst(id, 0)
	card.deployed = deployed
	var abilities := card.abilities_with(trigger)
	check(not abilities.is_empty(), "%s has its printed %s ability" % [id, trigger])
	for ability in abilities:
		m.push_ability(card, ability)
	m.pump()
	return card


func trigger_played_unit_rule(m: Match, id: String, trigger: String) -> CardInst:
	var unit := add_unit(m, 0, id)
	m.push_ability(unit, unit.abilities_with(trigger)[0])
	m.pump()
	return unit


func test_variable_disclosure() -> void:
	var m := funded_match()
	m.players[0].hand.clear()
	var revealed := put_in_hand(m, "SOR_095")
	var matching := add_unit(m, 0, "SOR_095")
	var different := add_unit(m, 1, "SOR_231")
	apply_printed_rule(m, "SEC_004", "action")
	check(m.submit_choice([revealed.uid]) and m.submit_choice([]), "Leia can disclose one qualifying card")
	check(matching.uid not in m.pending.get("options", []) and different.uid in m.pending.get("options", [])
		and m.submit_choice([different.uid]) and different.power() == different.printed_power() + 1,
		"Leia gives Experience to a unit sharing no aspect with the revealed card")

	m = funded_match()
	var red_one := put_in_hand(m, "HMW_041")
	var red_two := put_in_hand(m, "SHD_141")
	var victim := add_unit(m, 1, "HMW_188")
	trigger_played_unit_rule(m, "SEC_133", "on_attack")
	check(m.submit_choice([red_one.uid, red_two.uid]) and m.submit_choice([]), "Syril discloses two Aggression and one Villainy")
	check(m.submit_choice([victim.uid]) and m.pending.get("player") == 1 and m.submit_choice([])
		and victim.damage == 2, "Syril deals two damage when the chosen unit's controller declines to discard")

	m = funded_match()
	var heroic := put_in_hand(m, "SOR_095")
	var villainous := put_in_hand(m, "SOR_231")
	var hawk := add_unit(m, 0, "SEC_219")
	var defender := add_unit(m, 1, "SOR_231")
	defender.data = defender.data.merged({"hp": 8}, true)
	var defender_power := defender.power()
	m.begin_attack(hawk, defender)
	m.pump()
	check(m.submit_choice([heroic.uid, villainous.uid]) and m.submit_choice([]), "Ebon Hawk discloses both aspects in one choice")
	check(hawk.damage == maxi(0, defender_power - 4) and defender.damage == hawk.printed_power() + 2,
		"Ebon Hawk applies both modifiers to combat")


func test_group_power_choices() -> void:
	var m := funded_match()
	m.players[0].base.data = m.players[0].base.data.merged({"traits": ["naboo"]}, true)
	var small := add_unit(m, 1, "SOR_095")
	var large := add_unit(m, 1, "HMW_188")
	var monster := trigger_played_unit_rule(m, "HMW_094", "when_played")
	check(not m.submit_choice([large.uid]) and m.submit_choice([small.uid]) and small.zone == "discard"
		and monster.damage == small.printed_power(), "Sando Aqua Monster enforces its power budget and takes the defeated power in damage")

	m = funded_match()
	var friendly := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	var second_enemy := add_unit(m, 1, "SOR_095")
	var third_enemy := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "HMW_253", "event")
	check(m.submit_choice([friendly.uid]) and m.pending.get("max") == 2 and m.submit_choice([enemy.uid, second_enemy.uid])
		and friendly.zone == "discard" and enemy.exhausted and second_enemy.exhausted and not third_enemy.exhausted,
		"Forced Pacification exhausts exactly twice the number of defeated friendly units")

	m = funded_match()
	add_unit(m, 0, "SHD_141")
	var first := add_unit(m, 1, "SOR_095")
	var second := add_unit(m, 1, "SOR_095")
	first.data = first.data.merged({"power": 2}, true)
	second.data = second.data.merged({"power": 2}, true)
	var heavy := add_unit(m, 1, "HMW_188")
	apply_printed_rule(m, "LOF_202", "event")
	check(not m.submit_choice([heavy.uid]) and m.submit_choice([first.uid, second.uid])
		and first.exhausted and second.exhausted and first.abilities_blanked() and second.abilities_blanked(),
		"Mind Trick exhausts and blanks the chosen units with a friendly Force unit and within its power budget")

	m = funded_match()
	var sacrifice := add_unit(m, 0, "HMW_188")
	var recruit := put_in_hand(m, "SOR_095")
	var resources: int = m.players[0].ready_resources()
	apply_printed_rule(m, "TWI_089", "event")
	check(m.submit_choice([sacrifice.uid]) and sacrifice.zone == "ground" and m.submit_choice([recruit.uid])
		and sacrifice.zone == "discard" and recruit.zone == "ground" and m.players[0].ready_resources() == resources,
		"Consolidation of Power plays a unit within budget without paying before defeating the selected units")


func test_opposing_hand_choices() -> void:
	var m := funded_match()
	m.players[0].base.data = m.players[0].base.data.merged({"traits": ["endor"]}, true)
	var enemy := add_unit(m, 1, "HMW_188")
	trigger_played_unit_rule(m, "HMW_188", "on_attack")
	check(m.pending.get("player") == 1 and m.submit_choice([0]) and m.pending.get("player") == 0
		and m.submit_choice([enemy.uid]) and enemy.damage == 3,
		"Giant Gorax lets the opponent choose the mode and its controller choose the damage target")
	var before: int = m.players[1].hand.size()
	var resources: int = m.players[1].resources.size()
	trigger_played_unit_rule(m, "HMW_188", "when_defeated")
	check(m.pending.get("player") == 1 and m.submit_choice([1])
		and m.submit_choice([m.players[1].hand[0].uid]) and m.submit_choice([m.players[1].resources[0].uid])
		and m.players[1].hand.size() == before - 1 and m.players[1].resources.size() == resources - 1,
		"Giant Gorax's other mode lets the opponent discard a card and defeat one of their resources")

	m = funded_match()
	m.players[1].hand.clear()
	var suspect := add_unit(m, 1, "SOR_231")
	var match_card := m._new_inst("SOR_231", 1)
	var nonmatch := m._new_inst("SOR_095", 1)
	for card in [match_card, nonmatch]:
		card.zone = "hand"
		m.players[1].hand.append(card)
	apply_printed_rule(m, "LAW_217", "event")
	check(m.submit_choice([suspect.uid]) and suspect.exhausted and m.pending.get("player") == 0
		and m.pending.get("options") == [match_card.uid] and m.submit_choice([match_card.uid]) and match_card.zone == "discard",
		"Hold For Questioning lets its player discard an enemy card sharing an aspect with the exhausted unit")

	m = funded_match()
	var intentions := put_in_hand(m, "TS26_080")
	var own := put_in_hand(m, "SOR_095")
	var opposing: CardInst = m.players[1].hand[0]
	var initial_sizes := [m.players[0].hand.size() - 1, m.players[1].hand.size()]
	m.initiative = 1
	m._play_card(0, intentions, false)
	m.pump()
	check(m.pending.get("player") == 1 and own.uid in m.pending.get("reveal", []) and m.submit_choice([])
		and m.pending.get("player") == 0 and opposing.uid in m.pending.get("reveal", []) and m.submit_choice([]),
		"Reveal Intentions shows both hands to the respective opponent")
	check(m.pending.get("player") == 1 and m.submit_choice([own.uid]) and m.pending.get("player") == 0
		and m.submit_choice([opposing.uid]) and own.zone == "discard" and opposing.zone == "discard"
		and m.players[0].hand.size() == initial_sizes[0] and m.players[1].hand.size() == initial_sizes[1],
		"Reveal Intentions makes the initiative holder discard from the opposing hand first, then both players draw")


func test_previous_action_and_diversion() -> void:
	var m := funded_match()
	var recruit := put_in_hand(m, "SOR_095")
	apply_printed_rule(m, "SEC_194", "event")
	check(m.pending.is_empty() and recruit.zone == "hand", "Fully Armed and Operational requires an enemy base attack on their last action")
	var raider := add_unit(m, 1, "HMW_188")
	m.active = 1
	check(m.do_action({"a": "attack", "uid": raider.uid, "target": m.players[0].base.uid}),
		"The enemy attacks the player's base")
	apply_printed_rule(m, "SEC_194", "event")
	check(recruit.uid in m.pending.get("options", []) and m.submit_choice([recruit.uid])
		and recruit.zone == "ground" and recruit.has_kw("ambush"), "Fully Armed and Operational plays a unit and gives it Ambush")

	m = funded_match()
	var threat := add_unit(m, 1, "SOR_095", false)
	var ally := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "TS26_031", "event")
	check(m.submit_choice([threat.uid]) and m.submit_choice([ally.uid]) and not threat.exhausted
		and m.attack_targets(threat).is_empty() and ally.shield_count() == 1,
		"Chaotic Diversion readies an enemy, prevents normal attacks, and shields a friendly unit")


func test_local_capture_and_defeat() -> void:
	var m := funded_match()
	var bothan := add_unit(m, 0, "ASH_128")
	var ally := add_unit(m, 0, "SOR_095")
	m.defeat(ally)
	m.pump()
	check(m.submit_choice([1]) and ally.zone == "captured" and ally.flags.get("guard") == bothan.uid
		and ally not in m.players[0].discard, "Bothan-5 captures the defeated friendly unit from the discard pile")
	var second := add_unit(m, 0, "SOR_095")
	m.defeat(second)
	m.pump()
	check(m.pending.is_empty() and second.zone == "discard", "Bothan-5 may capture this way only once each round")

	m = funded_match()
	var defending_unit := add_unit(m, 1, "SOR_095")
	var copies: Array[CardInst] = [m._new_inst("SOR_095", 1), m._new_inst("SOR_095", 1)]
	copies[0].zone = "hand"
	m.players[1].hand.append(copies[0])
	copies[1].zone = "deck"
	m.players[1].deck.push_back(copies[1])
	trigger_played_unit_rule(m, "JTL_041", "when_played")
	check(m.submit_choice([defending_unit.uid]) and defending_unit.zone == "discard"
		and copies.all(func(card): return card.zone == "discard"),
		"Annihilator defeats an enemy and discards all cards with its name from the controller's hand and deck")

	m = funded_match()
	add_unit(m, 0, "LAW_053")
	var credits: int = m.players[0].credits
	var costly := add_unit(m, 1, "HMW_188")
	m.defeat(add_unit(m, 1, "SOR_095"))
	m.pump()
	check(m.players[0].credits == credits, "Dengar creates no Credit for a defeat while a costlier enemy is in play")
	m.defeat(costly)
	m.pump()
	check(m.players[0].credits == credits + 1, "Dengar creates a Credit when the highest cost enemy is defeated")
	m.defeat(add_unit(m, 1, "HMW_188"))
	m.pump()
	check(m.players[0].credits == credits + 1, "Dengar creates a Credit only once each round")

	m = funded_match()
	var raider := add_unit(m, 1, "SOR_095")
	add_unit(m, 1, "SOR_095")
	var captor := add_unit(m, 0, "HMW_188")
	var ship := add_unit(m, 0, "SOR_231")
	m.begin_attack(raider, m.players[0].base)
	m.pump()
	trigger_played_unit_rule(m, "SHD_088", "on_attack")
	check(m.pending.get("options") == [raider.uid] and m.submit_choice([raider.uid]) and not ship.uid in m.pending.get("options", [])
		and m.submit_choice([captor.uid]) and raider.zone == "captured", "Ephant Mon captures a base attacker using a unit in its arena")

	m = funded_match()
	var droid := add_unit(m, 1, "SHD_170")
	var guard := add_unit(m, 0, "HMW_188")
	var space_ally := add_unit(m, 0, "SOR_231")
	check(not m.capture(guard, droid, 0, false), "IG-11 replaces its capture")
	m.pump()
	check(droid.zone == "discard" and guard.damage == 3 and space_ally.damage == 0,
		"IG-11 is defeated and deals three damage to enemy ground units")


func test_reactive_damage_and_tokens() -> void:
	var m := funded_match()
	var damaged := add_unit(m, 1, "HMW_188")
	var eligible := m.attach_token(damaged, "experience")
	var unrelated := m.attach_token(add_unit(m, 0, "SOR_095"), "experience")
	var pryde := add_unit(m, 0, "JTL_133")
	m.push_ability(pryde, pryde.abilities_with("indirect_damage_to_unit")[0], {"subject": damaged.uid})
	m.pump()
	check(m.pending.get("options") == [eligible.uid] and m.submit_choice([eligible.uid])
		and eligible not in damaged.upgrades and unrelated.zone == "upgrade",
		"Pryde can defeat a non-unique upgrade only on the unit dealt indirect damage")

	m = funded_match()
	m.players[0].credits = 2
	var shield := m.attach_token(add_unit(m, 0, "SOR_095"), "shield")
	var target := add_unit(m, 1, "HMW_188")
	apply_printed_rule(m, "LAW_017", "on_attack", true)
	check(m.submit_choice([2]) and m.submit_choice([shield.uid]) and m.submit_choice([target.uid])
		and m.players[0].credits == 0 and shield.zone == "removed" and target.damage == 3,
		"Han Solo counts Credit and attached tokens together when dealing damage")

	m = funded_match()
	var shooter := add_unit(m, 0, "HMW_188")
	var enemy := add_unit(m, 1, "HMW_188")
	shooter.damage = 3
	apply_printed_rule(m, "SEC_002", "action")
	check(m.submit_choice([shooter.uid]) and m.submit_choice([enemy.uid]) and enemy.damage == 2,
		"Jabba's leader action lets a damaged friendly unit deal two with at least three damage")
	var jabba := add_unit(m, 0, "SEC_002")
	jabba.deployed = true
	m.deal_damage(shooter, 1, enemy)
	m.pump()
	check(m.submit_choice([enemy.uid]) and enemy.damage == 3,
		"Deployed Jabba can make a surviving friendly unit return the amount it received")

	m = funded_match()
	var victim := add_unit(m, 1, "HMW_188")
	var cad := m._new_inst("SHD_014", 0)
	cad.zone = "leader"
	m.players[0].leader = cad
	m.push_ability(cad, cad.abilities_with("friendly_card_played")[0])
	m.pump()
	check(m.submit_choice([1]) and cad.exhausted and m.pending.get("player") == 1 and m.submit_choice([victim.uid])
		and victim.damage == 1, "Cad Bane exhausts and lets the enemy choose who takes damage")
	cad = apply_printed_rule(m, "SHD_014", "friendly_card_played", true)
	check(m.submit_choice([1]) and m.submit_choice([victim.uid]) and victim.damage == 3,
		"Deployed Cad Bane deals two to the enemy unit its controller chooses")
	m.push_ability(cad, cad.abilities_with("friendly_card_played")[0])
	m.pump()
	check(m.pending.is_empty(), "Deployed Cad Bane can use this ability only once each round")

	m = funded_match()
	var wookiee := add_unit(m, 0, "SHD_250")
	var attacker := add_unit(m, 1, "HMW_188")
	m.deal_damage(wookiee, 2, attacker, false, true)
	m.pump()
	check(m.submit_choice([attacker.uid]) and attacker.damage == 2,
		"Tarfful's surviving Wookiee deals the amount of combat damage received to an enemy ground unit")


func test_drawn_and_searched_cards() -> void:
	var m := funded_match()
	m.players[0].hand.clear()
	var cheap := put_in_hand(m, "SOR_095")
	var pricey := put_in_hand(m, "HMW_188")
	apply_printed_rule(m, "JTL_014", "action")
	check(m.pending.get("options") == [pricey.uid] and m.submit_choice([pricey.uid])
		and cheap.zone == "hand" and pricey.zone == "discard" and m.players[0].hand.size() == 2,
		"Admiral Trench's action requires a discard costing at least three and then draws a card")

	m = funded_match()
	m.players[0].base.data = m.players[0].base.data.merged({"aspects": ["aggression"]}, true)
	var rey := m._new_inst("LOF_148", 0)
	rey.zone = "deck"
	m.players[0].deck.push_front(rey)
	var victim := add_unit(m, 1, "HMW_188")
	var enemy_base: CardInst = m.players[1].base
	m.draw(0, 1)
	m.pump()
	check(m.pending.get("options") == [rey.uid] and m.submit_choice([rey.uid]) and m.submit_choice([])
		and m.submit_choice([victim.uid]) and m.submit_choice([enemy_base.uid])
		and victim.damage == 2 and enemy_base.damage == 2 and rey.zone == "hand",
		"Rey can reveal herself when drawn in the action phase and deals two to both chosen targets")

	m = funded_match()
	var upgrade := m._new_inst("SOR_053", 0)
	upgrade.data = upgrade.data.merged({"aspects": ["heroism"], "type": "upgrade"}, true)
	upgrade.zone = "deck"
	m.players[0].deck.push_front(upgrade)
	apply_printed_rule(m, "TWI_201", "event")
	check(m.submit_choice([upgrade.uid]) and upgrade.zone == "discard"
		and m.discard_play_options(0, upgrade).get("discount") == 2,
		"Aid from the Innocent finds Heroism non-units and grants play from discard with a two-resource discount")


func test_conditioned_attack_events() -> void:
	var m := funded_match()
	var friendly := add_unit(m, 0, "SOR_231")
	var enemy := add_unit(m, 1, "SEC_219")
	enemy.data = enemy.data.merged({"hp": 10}, true)
	apply_printed_rule(m, "JTL_127", "event")
	check(m.submit_choice([friendly.uid]) and m.submit_choice([enemy.uid]) and enemy.damage == 3
		and friendly.zone == "discard" and m.pending.get("player") == 1, "Lightspeed Assault deals the defeated ship's power and assigns indirect damage to the enemy")
	for i in enemy.power():
		m.submit_choice([m.players[1].base.uid])
	check(m.players[1].base.damage == enemy.power(), "Lightspeed Assault's indirect damage equals the chosen enemy's power")

	m = funded_match()
	var fighter := add_unit(m, 0, "SOR_231")
	fighter.data = fighter.data.merged({"hp": 10}, true)
	m.attach_token(fighter, "shield")
	var first := m._new_inst("HMW_188", 1)
	var second := m._new_inst("SOR_095", 1)
	for next in [first, second]:
		next.zone = "deck"
		m.players[1].deck.push_front(next)
	apply_printed_rule(m, "JTL_156", "event")
	check(m.submit_choice([fighter.uid]) and m.submit_choice([m.players[1].base.uid])
		and first.zone == "discard" and second.zone == "discard" and fighter.damage == 5
		and fighter.shield_count() == 1 and m.players[1].base.damage == 7,
		"Trench Run grants +4 power, mills two opposing cards, and ignores the fighter's Shield for the cost difference")

	m = funded_match()
	var attacker := add_unit(m, 0, "JTL_250")
	attacker.mods.append({"kw": "restore", "v": 1, "dur": "phase"})
	var target_one := add_unit(m, 1, "HMW_188")
	var target_two := add_unit(m, 1, "HMW_188")
	apply_printed_rule(m, "JTL_174", "event")
	check(m.submit_choice([attacker.uid]) and m.pending.get("min") == 2
		and m.submit_choice([target_one.uid, target_two.uid]) and target_one.damage == 2 and target_two.damage == 2
		and m.submit_choice([m.players[1].base.uid]) and attacker.exhausted,
		"Hotshot Maneuver deals two to a different enemy for each attack trigger and then attacks")
	while not m.pending.is_empty():
		m.submit_choice(m.pending["options"].slice(0, m.pending["min"]))

	m = funded_match()
	var cannon := m._new_inst("JTL_227", 0)
	var ship := add_unit(m, 0, "SOR_231")
	var target := add_unit(m, 1, "HMW_188")
	m.attach_upgrade(cannon, ship)
	m.begin_attack(ship, m.players[1].base)
	m.pump()
	check(m.submit_choice([target.uid]) and target.exhausted, "Superheavy Ion Cannon can exhaust a non-leader controlled by the defender")
	for i in target.power():
		m.submit_choice([m.players[1].base.uid])
	check(m.players[1].base.damage == target.power() + ship.power(),
		"Superheavy Ion Cannon deals indirect damage equal to the exhausted unit's power before combat")

	m = funded_match()
	var masterpiece := add_unit(m, 0, "JTL_250")
	var multi := add_unit(m, 0, "SOR_095")
	multi.data = multi.data.merged({"aspects": ["vigilance", "command", "aggression", "cunning"]}, true)
	var resource: CardInst = m.players[0].resources[0]
	resource.exhausted = false
	m.players[0].base.damage = 2
	m.push_ability(masterpiece, masterpiece.abilities_with("on_attack")[0])
	m.pump()
	check(m.submit_choice([m.players[0].base.uid]) and m.players[0].base.damage == 0
		and m.submit_choice([multi.uid]) and multi.power() == multi.printed_power() + 1
		and m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage == 1
		and m.submit_choice([resource.uid]) and resource.exhausted, "Sabine's Masterpiece resolves all four matching aspect effects")


func test_bounty_and_group_return() -> void:
	var m := funded_match()
	var bounty := add_unit(m, 0, "SOR_095")
	m.players[1].base.damage = 5
	apply_printed_rule(m, "SHD_031", "action")
	check(m.submit_choice([bounty.uid]) and not bounty.abilities_with("bounty").is_empty(), "The Client grants its printed bounty for this phase")
	m.defeat(bounty)
	m.pump()
	check(m.pending.get("player") == 1 and m.submit_choice([0]) and m.submit_choice([m.players[1].base.uid])
		and m.players[1].base.damage == 0, "The opponent can collect The Client's bounty and heal a base")

	m = funded_match()
	var first := add_unit(m, 0, "SOR_095")
	var next := add_unit(m, 1, "SOR_231")
	apply_printed_rule(m, "SOR_187", "event")
	check(m.submit_choice([first.uid, next.uid]) and m.pending.get("player") == 1 and m.submit_choice([next.uid])
		and next.zone == "hand" and m.players[0].deck.back() == first,
		"I Had No Choice lets the opponent decide which chosen unit goes to hand and puts the other on the bottom")

	m = funded_match()
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_231")
	var exhausted := add_unit(m, 1, "HMW_188", false)
	apply_printed_rule(m, "TWI_204", "event")
	check(m.submit_choice([ally.uid]) and m.pending.get("options") == [enemy.uid]
		and m.submit_choice([enemy.uid]) and ally.controller == 1 and enemy.controller == 0 and exhausted.controller == 1,
		"Impropriety Among Thieves swaps the chosen ready units without touching the exhausted unit")
	m._enter_regroup()
	m.pump()
	check(ally.controller == 0 and enemy.controller == 1, "Impropriety Among Thieves restores both units to their owners at regroup")


func test_shared_unit_actions() -> void:
	var m := funded_match()
	var gunship := add_unit(m, 1, "SHD_256")
	var actions := {"a": "ability", "uid": gunship.uid, "idx": 0}
	var before: int = m.players[0].ready_resources()
	check(m.do_action(actions) and gunship.controller == 0 and m.players[0].ready_resources() == before - 4,
		"Either player can pay four to take control of Mercenary Gunship")

	m = funded_match()
	var hunter := add_unit(m, 1, "LAW_156")
	m.players[0].credits = 1
	check(m.do_action({"a": "ability", "uid": hunter.uid, "idx": 0}) and hunter.controller == 0 and m.players[0].credits == 0,
		"Either player can defeat their Credit to take control of Hunter For Hire")

	m = funded_match()
	var protocol := add_unit(m, 1, "TS26_015")
	var target := add_unit(m, 1, "HMW_188")
	var action := {"a": "ability", "uid": protocol.uid, "idx": 0}
	check(m.do_action(action) and m.pending.get("player") == 0 and protocol.uid not in m.pending.get("options", [])
		and m.submit_choice([target.uid]) and target.damage == protocol.power(), "An opponent may exhaust C-3PO and damage another ground unit")
	protocol.exhausted = false
	m.active = 1
	check(not m.do_action(action), "C-3PO's controller cannot use the opponent-only action")


func test_max_rebo_regroup() -> void:
	var m := blank_match()
	add_unit(m, 0, "LAW_072")
	var round_number := m.round_num
	var hand_size: int = m.players[0].hand.size()
	var phases := 0
	m._enter_regroup()
	m.pump()
	while not m.pending.is_empty():
		m.submit_choice(m.pending["options"].slice(0, m.pending["min"]))
	for event in m.events:
		if event.get("t") == "phase" and event.get("phase") == "regroup":
			phases += 1
	check(phases == 2 and m.round_num == round_number + 1 and m.players[0].hand.size() == hand_size + 4,
		"Max Rebo adds one complete regroup to the round")


func test_search_and_resource_replacement() -> void:
	var m := funded_match()
	var host := add_unit(m, 0, "SOR_095")
	var original := m.attach_token(host, "experience")
	var upgrade := m._new_inst("SOR_053", 0)
	upgrade.data = upgrade.data.merged({"type": "upgrade", "cost": 5, "text": "", "abilities": []}, true)
	upgrade.zone = "deck"
	m.players[0].deck.push_front(upgrade)
	var resources: int = m.players[0].ready_resources()
	apply_printed_rule(m, "ASH_090", "event")
	check(m.submit_choice([original.uid]) and m.submit_choice([upgrade.uid]) and original.zone == "removed"
		and upgrade.attached_to == host and m.players[0].ready_resources() == resources - 1,
		"Reforge replaces the upgrade on the same unit at a discount of four")

	m = funded_match()
	var force_unit := add_unit(m, 0, "SHD_141")
	var drawn := m._new_inst("HMW_188", 0)
	drawn.zone = "deck"
	m.players[0].deck.push_front(drawn)
	apply_printed_rule(m, "ASH_235", "event")
	check(m.submit_choice([7]) and m.submit_choice([drawn.uid]) and m.submit_choice([force_unit.uid])
		and drawn.zone == "hand" and force_unit.upgrades.filter(func(card): return card.name() == "Advantage").size() == 3,
		"Sense Through the Force grants three Advantage when the drawn card matches the chosen cost")

	m = funded_match()
	for i in 2:
		m.move_to_resources(1, m.players[1].deck[0], true)
	var revealed: Array = m.players[1].resources.slice(0, 3).map(func(resource): return resource.uid)
	var replacement: CardInst = m.players[1].deck[0]
	var defeated := m.card(revealed[0])
	trigger_played_unit_rule(m, "SEC_242", "when_played")
	check(m.pending.get("hidden_cards", false) and m.submit_choice(revealed) and m.pending.get("reveal") == revealed
		and m.submit_choice([defeated.uid]) and defeated.zone == "discard" and replacement.zone == "resource" and not replacement.exhausted,
		"Elia Kane inspects three enemy resources and may replace a defeated one with the ready top card")

	m = funded_match()
	var muster: CardInst = m.players[0].resources[0]
	var kept := m._new_inst("ASH_235", 0)
	m.move_to_resources(0, kept)
	var deck_size: int = m.players[0].deck.size()
	apply_printed_rule(m, "SHD_109", "event")
	check(m.submit_choice([muster.uid, kept.uid]) and muster.zone == "ground" and kept.zone == "resource"
		and m.players[0].deck.size() == deck_size, "Endless Legions freely plays revealed unit resources without replacing them")


func test_granted_and_repeated_abilities() -> void:
	var m := funded_match()
	var spectre := add_unit(m, 0, "SOR_095")
	spectre.data = spectre.data.merged({"traits": ["spectre"], "abilities": [{
		"trigger": "when_played", "text": "When Played: Draw a card.", "effects": [{"op": "draw"}]}]}, true)
	var hand_size: int = m.players[0].hand.size()
	apply_printed_rule(m, "LAW_256", "event")
	check(m.pending.get("options") == [0] and m.submit_choice([0])
		and m.players[0].hand.size() == hand_size + 1, "Fire Across the Galaxy invokes the chosen friendly Spectre's When Played ability")

	m = funded_match()
	var saxon := m._new_inst("SHD_001", 0)
	saxon.deployed = true
	m._put_in_play(saxon, "ground")
	m.players[0].leader = saxon
	var unit := add_unit(m, 0, "SOR_095")
	var upgrade := m._new_inst("SOR_053", 0)
	upgrade.data = upgrade.data.merged({"type": "upgrade", "power": 0, "hp": 0, "abilities": []}, true)
	m.attach_upgrade(upgrade, unit)
	check(unit.power() == unit.printed_power() + 1, "Gar Saxon adds one power to upgraded friendly units")
	m.defeat(unit)
	m.pump()
	check(m.pending.get("options") == [upgrade.uid] and m.submit_choice([upgrade.uid]) and upgrade.zone == "hand",
		"Gar Saxon can recover an upgrade that was attached to the defeated unit")

	m = funded_match()
	add_unit(m, 1, "TWI_047")
	var support := add_unit(m, 0, "HMW_188")
	support.damage = 2
	var remaining: int = m.players[1].deck.size()
	check(m.do_action({"a": "ability", "uid": support.uid, "idx": 0}) and support.exhausted
		and m.players[1].deck.size() == remaining - 3,
		"Satine Kryze grants her exhaust action to both sides and rounds up half the remaining HP")


func test_entry_copy_and_exploit() -> void:
	var m := funded_match()
	var template := add_unit(m, 1, "SOR_095")
	template.data = template.data.merged({"abilities": [{"trigger": "when_played", "effects": [{"op": "draw"}]}]}, true)
	var fives := put_in_hand(m, "TS26_034")
	var hand_size: int = m.players[0].hand.size()
	check(m.do_action({"a": "play", "uid": fives.uid}) and fives.zone == "hand" and m.submit_choice([template.uid])
		and fives.in_play() and m.players[0].hand.size() == hand_size,
		"Fives chooses and resolves an existing unit's When Played ability as he enters play")

	m = funded_match()
	var first := m._new_inst("SOR_095", 0)
	var second := m._new_inst("SOR_231", 0)
	var pricey := m._new_inst("HMW_188", 0)
	for unit in [first, second, pricey]:
		unit.data = unit.data.merged({"abilities": [{"trigger": "when_played", "effects": [{"op": "draw"}]}]}, true)
		unit.zone = "discard"
		m.players[0].discard.append(unit)
	var vernestra := put_in_hand(m, "HMW_048")
	hand_size = m.players[0].hand.size()
	check(m.do_action({"a": "play", "uid": vernestra.uid}) and pricey.uid not in m.pending.get("options", [])
		and m.submit_choice([first.uid, second.uid]) and vernestra.in_play(),
		"Vernestra accepts only eligible units to pay her additional cost")
	while not m.pending.is_empty():
		m.submit_choice(m.pending["options"].slice(0, m.pending["min"]))
	check(
		first.zone == "deck" and second.zone == "deck" and m.players[0].hand.size() == hand_size + 1,
		"Vernestra puts only eligible units on the bottom and gains both When Played abilities")

	m = funded_match()
	var dooku := put_in_hand(m, "TWI_138")
	var strong := add_unit(m, 0, "SOR_095")
	var weak := add_unit(m, 0, "SOR_095")
	strong.mods.append({"p": 2, "dur": "phase"})
	var enemy := add_unit(m, 1, "HMW_188")
	var available: int = m.players[0].ready_resources()
	check(m.do_action({"a": "play", "uid": dooku.uid}) and m.submit_choice([strong.uid, weak.uid])
		and m.submit_choice([enemy.uid]) and m.submit_choice([]) and enemy.damage == 5
		and strong.zone == "discard" and weak.zone == "discard" and m.players[0].ready_resources() == available - (dooku.cost() - 4),
		"Count Dooku uses the individual last-known powers of the units exploited to play him")


func test_phantom_and_lightspeed() -> void:
	var m := funded_match()
	var ghost_id := ""
	for id in lib.cards:
		if lib.cards[id].get("name") == "The Ghost":
			ghost_id = id
			break
	var ghost := add_unit(m, 0, ghost_id)
	var phantom := add_unit(m, 0, "JTL_050")
	var upgrade := m.attach_token(phantom, "experience")
	phantom.damage = 2
	var initial_power := ghost.power()
	var initial_hp := ghost.max_hp()
	check(m.do_action({"a": "ability", "uid": phantom.uid, "idx": 0}) and m.submit_choice([ghost.uid])
		and phantom.attached_to == ghost and phantom.card_type() == "upgrade" and phantom.damage == 0
		and upgrade.zone == "removed" and ghost.power() == initial_power + 3
		and ghost.max_hp() == initial_hp + 3 and ghost.has_kw("grit"),
		"Phantom II becomes a +3/+3 Grit upgrade on The Ghost and loses old damage and upgrades")

	m = funded_match()
	var ship := add_unit(m, 0, "SOR_231")
	var equipment := m._new_inst("SOR_053", 0)
	equipment.data = equipment.data.merged({"type": "upgrade", "abilities": []}, true)
	m.attach_upgrade(equipment, ship)
	var initial_resources: int = m.players[0].ready_resources()
	apply_printed_rule(m, "JTL_232", "event")
	check(m.submit_choice([ship.uid]) and m.submit_choice([equipment.uid]) and ship.zone == "hand" and equipment.zone == "hand",
		"Jump to Lightspeed returns the selected friendly space unit and its chosen upgrade")
	check(m.do_action({"a": "play", "uid": ship.uid}) and m.submit_choice([1]) and ship.in_play()
		and m.players[0].ready_resources() == initial_resources and m.players[0].free_copies.is_empty(),
		"Jump to Lightspeed allows a free replay once during that phase")


func test_poe_choices_and_forced_attack() -> void:
	var m := funded_match()
	var first := put_in_hand(m, "SOR_095")
	var second := put_in_hand(m, "SOR_231")
	var target := add_unit(m, 1, "HMW_188")
	var upgrade := m.attach_token(target, "experience")
	trigger_played_unit_rule(m, "SHD_153", "on_attack")
	check(m.submit_choice([first.uid, second.uid]) and m.submit_choice([0]) and not 0 in m.pending.get("options", [])
		and m.submit_choice([1]) and m.submit_choice([target.uid]) and m.submit_choice([upgrade.uid])
		and target.damage == 2 and upgrade.zone == "removed",
		"Poe Dameron resolves one distinct mode for every card discarded")

	m = funded_match()
	var angry := add_unit(m, 1, "HMW_188")
	var defender := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "SHD_144", "event")
	check(m.submit_choice([angry.uid]) and angry.damage == 1, "Give In to Your Anger deals one damage")
	m.active = 1
	var attack := {"a": "attack", "uid": angry.uid, "target": defender.uid}
	check(m.legal_actions(1) == [attack] and AiBot.act(m) == attack and defender.zone == "discard",
		"Give In to Your Anger forces the opponent to attack with that unit on their next action and target a unit if able")


func test_discount_sacrifices() -> void:
	var m := funded_match()
	var sarlacc := put_in_hand(m, "HMW_049")
	var sacrificed: CardInst = m.players[0].resources[0]
	sacrificed.exhausted = false
	var resources: int = m.players[0].ready_resources()
	check(m.do_action({"a": "play", "uid": sarlacc.uid}) and m.pending.get("kind") == "resource"
		and m.submit_choice([sacrificed.uid]) and sarlacc.in_play() and sacrificed.zone == "discard"
		and m.players[0].ready_resources() == resources - sarlacc.cost() + 2,
		"Greater Sarlacc defeats a chosen ready resource and reduces its cost by three")

	m = funded_match()
	var shuttle := put_in_hand(m, "HMW_125")
	var ally := add_unit(m, 0, "SOR_095")
	var opponent := add_unit(m, 1, "SOR_095")
	resources = m.players[0].ready_resources()
	check(m.do_action({"a": "play", "uid": shuttle.uid}) and not opponent.uid in m.pending.get("options", [])
		and m.submit_choice([ally.uid]) and shuttle.in_play() and ally.damage == 1 and opponent.damage == 0
		and m.players[0].ready_resources() == resources - shuttle.cost() + 1,
		"The Marauder deals one to the chosen friendly unit and reduces its cost by one")

	m = funded_match()
	var leader := m._new_inst("TWI_005", 0)
	leader.zone = "leader"
	m.players[0].leader = leader
	var unit := put_in_hand(m, "TWI_180")
	var fodder := add_unit(m, 0, "SOR_095")
	resources = m.players[0].ready_resources()
	check(m.do_action({"a": "ability", "uid": leader.uid, "idx": 0}) and m.submit_choice([unit.uid])
		and m.pending.get("max") == 1 and m.submit_choice([fodder.uid]) and unit.in_play()
		and unit.has_kw("exploit") and fodder.zone == "discard" and m.players[0].ready_resources() == resources - maxi(0, unit.cost() - 2),
		"Dooku plays a Separatist card from hand with Exploit 1 and keeps the keyword for the phase")
	m.active = 0
	apply_printed_rule(m, "TWI_005", "on_attack", true)
	var another := put_in_hand(m, "TWI_180")
	for i in 3:
		add_unit(m, 0, "SOR_095")
	check(m.do_action({"a": "play", "uid": another.uid}) and m.pending.get("max") == 3 and m.submit_choice([])
		and another.in_play() and m.players[0].next_exploit.is_empty(),
		"Dooku grants Exploit 3 to the next Separatist play and spends the grant on that card")


func test_reassigned_damage_and_upgrades() -> void:
	var m := funded_match()
	var attacker := add_unit(m, 0, "HMW_188")
	var weakest := add_unit(m, 1, "SOR_095")
	var other := add_unit(m, 1, "HMW_188")
	apply_printed_rule(m, "ASH_137", "event")
	check(m.submit_choice([attacker.uid]) and m.submit_choice([weakest.uid]) and m.submit_choice([other.uid])
		and weakest.zone == "discard" and other.damage == 4 and m.players[1].base.damage == 0,
		"Wipe Them Out redirects the attack's four excess damage to another unit in its arena")

	m = funded_match()
	var spy := add_unit(m, 0, "SOR_095")
	var identity := m._new_inst("ASH_230", 0)
	m.attach_upgrade(identity, spy)
	var copied := m._new_inst("SOR_095", 0)
	copied.data = copied.data.merged({"abilities": [{"trigger": "on_attack", "effects": [{"op": "draw"}]}]}, true)
	copied.zone = "deck"
	m.players[0].deck.push_front(copied)
	var hand: int = m.players[0].hand.size()
	check(m.do_action({"a": "ability", "uid": spy.uid, "idx": 0}) and m.submit_choice([copied.uid])
		and m.submit_choice([1]) and m.submit_choice([m.players[1].base.uid])
		and copied.zone == "discard" and m.players[0].hand.size() == hand + 1 and spy.abilities_with("on_attack").is_empty(),
		"Improvised Identity copies the discarded ground unit's abilities for one attack")

	m = funded_match()
	var leader := add_unit(m, 0, "HMW_105")
	var friendly := add_unit(m, 0, "SOR_095")
	var first := add_unit(m, 1, "HMW_188")
	var second := add_unit(m, 1, "HMW_188")
	m.push_ability(leader, leader.abilities_with("when_played")[0])
	m.pump()
	check(m.submit_choice([first.uid]) and m.pending.get("options") == [second.uid] and m.submit_choice([second.uid])
		and first.damage == 1 and second.damage == 1 and friendly.damage == 0,
		"Nute Gunray assigns one hit from each friendly unit to a different enemy")

	m = funded_match()
	var other_unit := add_unit(m, 1, "SOR_095")
	var item := m._new_inst("SOR_053", 1)
	item.data = item.data.merged({"type": "upgrade", "cost": 3, "text": "", "abilities": []}, true)
	m.attach_upgrade(item, other_unit)
	var available: int = m.players[0].ready_resources()
	var vizsla := trigger_played_unit_rule(m, "SHD_142", "when_played")
	check(m.submit_choice([item.uid]) and item.attached_to == vizsla and item.controller == 0
		and m.players[0].ready_resources() == available - 3,
		"Pre Vizsla can pay the upgrade's cost and take it from another non-Vehicle unit")


func test_smuggle_variants() -> void:
	var m := funded_match()
	var first_light := m._new_inst("SHD_036", 0)
	m.move_to_resources(0, first_light)
	var smuggle := {"a": "smuggle", "uid": first_light.uid}
	check(smuggle not in m.legal_actions(0), "First Light's printed Smuggle requires a friendly unit to take damage")
	var ally := add_unit(m, 0, "HMW_188")
	check(m.do_action(smuggle) and m.pending.get("options") == [ally.uid] and m.submit_choice([ally.uid])
		and ally.damage == 4 and first_light.in_play(), "First Light pays its printed Smuggle damage before entering play")

	m = funded_match()
	var tech := add_unit(m, 0, "SHD_248")
	var granted := m._new_inst("SOR_095", 0)
	m.move_to_resources(0, granted)
	var play := {"a": "smuggle", "uid": granted.uid}
	check(granted.has_kw("smuggle") and m.play_cost(0, granted, true) == granted.cost() + 2
		and m.do_action(play) and granted.in_play(), "Tech grants a playable Smuggle cost of printed cost plus two to resources")
	m.active = 0
	m.move_to_resources(0, granted)
	m.defeat(tech)
	m.pump()
	check(not granted.has_kw("smuggle") and play not in m.legal_actions(0), "Tech's granted Smuggle disappears when he leaves play")


func test_vermillion_and_faces() -> void:
	var m := funded_match()
	var vermillion := add_unit(m, 0, "LAW_215")
	var revealed := m._new_inst("SOR_095", 0)
	revealed.zone = "deck"
	m.players[0].deck.push_front(revealed)
	var credits: int = m.players[0].credits
	m.begin_attack(vermillion, m.players[1].base)
	m.pump()
	check(m.submit_choice([0]) and m.submit_choice([1]) and m.pending.get("player") == 1 and m.submit_choice([1])
		and revealed.in_play() and revealed.controller == 1 and revealed not in m.players[0].deck
		and m.players[0].credits == credits + revealed.cost(), "Vermillion offers the revealed card to the chosen player and gives its cost in Credits to the other player")

	m = funded_match()
	var leader := m._new_inst("TWI_017", 0)
	leader.zone = "leader"
	m.players[0].leader = leader
	var action := {"a": "ability", "uid": leader.uid, "idx": 0}
	check(leader.name() == "Chancellor Palpatine" and leader.aspects() == ["cunning", "heroism"]
		and m.do_action(action) and leader.leader_face == 0 and leader.exhausted,
		"Palpatine starts with the Heroism face and remains on it when the trigger condition is missing")
	m.active = 0
	leader.exhausted = false
	m.players[0].base.damage = 5
	m.defeat(add_unit(m, 0, "SOR_095"))
	m.pump()
	check(m.do_action(action) and leader.name() == "Darth Sidious" and leader.exhausted
		and leader.aspects() == ["cunning", "villainy"] and m.players[0].base.damage == 3,
		"Palpatine draws, heals, and flips to an exhausted Sidious after a friendly Heroism defeat")
	m.active = 0
	leader.exhausted = false
	m.played_aspect_counts[0]["villainy"] = 1
	check(m.do_action(action) and leader.leader_face == 0 and leader.exhausted
		and m.players[0].units.any(func(unit): return unit.is_token and unit.has_trait("clone"))
		and m.players[1].base.damage == 2, "Sidious creates his token, damages the enemy base, and flips back after a Villainy play")


func test_scaled_payment_and_copied_form() -> void:
	var m := funded_match()
	var starhawk := add_unit(m, 0, "JTL_105")
	var waiting := put_in_hand(m, "HMW_188")
	var before: int = m.players[0].ready_resources()
	check(m.play_cost(0, waiting) == 4 and m.do_action({"a": "play", "uid": waiting.uid})
		and waiting.in_play() and m.players[0].ready_resources() == before - 4,
		"The Starhawk halves an odd play cost and pays once at the rounded-up amount")
	m.active = 0
	var ship := add_unit(m, 1, "SHD_256")
	check(m.do_action({"a": "ability", "uid": ship.uid, "idx": 0}) and ship.controller == 0
		and m.players[0].ready_resources() == before - 6, "The Starhawk also halves resource costs on activated abilities")
	m.defeat(starhawk)
	m.pump()
	check(m.play_cost(0, waiting) == 7, "The Starhawk's reduction ends when it leaves play")

	m = funded_match()
	var original := add_unit(m, 1, "SHD_141")
	var vehicle := add_unit(m, 1, "SOR_231")
	var clone := put_in_hand(m, "TWI_116")
	check(m.do_action({"a": "play", "uid": clone.uid}) and vehicle.uid not in m.pending.get("options", [])
		and m.submit_choice([original.uid]) and clone.in_play() and clone.name() == original.name()
		and clone.printed_hp() == original.printed_hp() and clone.printed_power() == original.printed_power()
		and clone.has_trait("clone") and not clone.unique() and original.unique(),
		"Clone copies a non-Vehicle unit's printed form, gains Clone, and lacks uniqueness")
	m.return_to_hand(clone)
	check(clone.name() == "Clone" and clone.zone == "hand", "Clone restores its printed form after leaving play")


func deal_test_damage(m: Match, target: CardInst, amount: int, source: CardInst, unpreventable := false) -> void:
	Effects.queue_damage(m, [Effects.damage_packet(target, amount, source, unpreventable)])
	m.pump()


func test_damage_replacement_amounts() -> void:
	var m := funded_match()
	var attacker := add_unit(m, 1, "HMW_188")
	var numa := add_unit(m, 0, "HMW_088")
	numa.data = numa.data.merged({"hp": 9}, true)
	deal_test_damage(m, numa, 3, attacker)
	deal_test_damage(m, numa, 2, attacker, true)
	check(numa.damage == 4, "Numa prevents one from normal damage and takes all unpreventable damage")

	m = funded_match()
	attacker = add_unit(m, 1, "HMW_188")
	var cassian := add_unit(m, 0, "SEC_042")
	var friendly := add_unit(m, 0, "SOR_095")
	cassian.data = cassian.data.merged({"hp": 10}, true)
	deal_test_damage(m, cassian, 3, attacker)
	deal_test_damage(m, cassian, 2, friendly)
	check(cassian.damage == 3, "Cassian prevents only damage from enemy card abilities")

	m = funded_match()
	attacker = add_unit(m, 1, "HMW_188")
	var guard := add_unit(m, 0, "SEC_050")
	var protected := add_unit(m, 0, "HMW_188")
	guard.data = guard.data.merged({"hp": 10}, true)
	deal_test_damage(m, protected, 3, attacker)
	deal_test_damage(m, guard, 2, attacker)
	check(protected.damage == 2 and guard.damage == 3, "Vigil reduces damage to another ally and increases damage from other cards to itself")

	m = funded_match()
	attacker = add_unit(m, 1, "HMW_188")
	var cannon := add_unit(m, 0, "SEC_067")
	deal_test_damage(m, cannon, 2, attacker)
	deal_test_damage(m, cannon, 2, attacker)
	m.phase_serial += 1
	deal_test_damage(m, cannon, 2, attacker)
	check(cannon.damage == 2, "Umbaran Mobile Cannon prevents the first damage in each phase")

	m = funded_match()
	var creature := add_unit(m, 0, "HMW_188")
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "HMW_188")
	add_unit(m, 0, "LOF_108")
	deal_test_damage(m, ally, 2, creature)
	deal_test_damage(m, enemy, 2, creature)
	check(ally.damage == 0 and enemy.damage == 2, "Malakili prevents a friendly Creature from damaging a friendly unit")

	m = funded_match()
	var defender := add_unit(m, 1, "HMW_188")
	var vulnerable := m._new_inst("ASH_150", 0)
	m.attach_upgrade(vulnerable, defender)
	var foe := add_unit(m, 0, "HMW_188")
	deal_test_damage(m, defender, 2, foe)
	check(defender.damage == 4, "Deadly Vulnerability doubles damage to its host")
	m.begin_attack(foe, defender)
	m.pump()
	check(defender.zone == "discard" and m.players[1].base.damage == 0,
		"Deadly Vulnerability suppresses Overwhelm while the attached unit defends")

	m = funded_match()
	var boba := add_unit(m, 0, "SOR_179")
	attacker = add_unit(m, 1, "HMW_188")
	m.attach_upgrade(m._new_inst("SHD_224", 0), boba)
	deal_test_damage(m, boba, 3, attacker)
	check(boba.damage == 1, "Boba Fett's Armor prevents two damage to Boba Fett")


func test_optional_damage_replacements() -> void:
	var m := funded_match()
	var mando := add_unit(m, 0, "ASH_062")
	var victim := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "HMW_188")
	m.attach_token(mando, "shield")
	m.attach_token(victim, "shield")
	deal_test_damage(m, victim, 4, enemy)
	var indices: Array = m.pending.get("options", [])
	var labels: Array = m.pending.get("labels", [])
	var protection := labels.find_custom(func(label): return "Mandalorian" in label)
	check(indices.size() == 2 and protection >= 0 and m.submit_choice([indices[protection]])
		and victim.damage == 0 and victim.shield_count() == 1 and mando.shield_count() == 0,
		"The Mandalorian can spend his Shield before the target's Shield and prevent all damage")

	m = funded_match()
	add_unit(m, 0, "HMW_185")
	var dealer := add_unit(m, 0, "SOR_095")
	victim = add_unit(m, 1, "HMW_188")
	deal_test_damage(m, victim, 2, dealer)
	check(m.pending.get("player") == 0 and m.submit_choice([0]) and victim.damage == 3,
		"Ty Yorrick's controller may add one to friendly ability damage")
	deal_test_damage(m, victim, 2, dealer)
	check(m.submit_choice([-1]) and victim.damage == 5, "Ty Yorrick may decline the replacement without changing damage")

	m = funded_match()
	var queen := add_unit(m, 0, "SEC_101")
	var eligible := add_unit(m, 0, "SOR_095")
	eligible.data = eligible.data.merged({"traits": queen.traits()}, true)
	var ineligible := add_unit(m, 0, "SOR_231")
	enemy = add_unit(m, 1, "HMW_188")
	deal_test_damage(m, queen, 4, enemy)
	check(m.submit_choice([0]) and m.pending.get("options") == [eligible.uid] and m.submit_choice([eligible.uid])
		and queen.damage == 0 and eligible.zone == "discard" and ineligible.in_play(),
		"Queen Amidala may sacrifice another friendly unit sharing a trait to prevent damage")


func test_attack_and_timed_damage_replacements() -> void:
	var m := funded_match()
	var base: CardInst = m.players[0].base
	var origin := add_unit(m, 1, "HMW_188")
	apply_printed_rule(m, "JTL_074", "event")
	check(m.submit_choice([base.uid]), "Close the Shield Gate chooses a base")
	deal_test_damage(m, base, 4, origin)
	check(base.damage == 0, "Close the Shield Gate prevents the chosen base's next damage")
	deal_test_damage(m, base, 4, origin)
	check(base.damage == 4, "Close the Shield Gate only prevents damage once")

	m = funded_match()
	var force_unit := put_in_hand(m, "SHD_141")
	origin = add_unit(m, 1, "HMW_188")
	apply_printed_rule(m, "LOF_220", "event")
	check(m.submit_choice([force_unit.uid]) and force_unit.has_kw("ambush"), "Shien Flurry plays a Force unit with Ambush")
	while not m.pending.is_empty():
		m.submit_choice([0] if m.pending.get("kind") == "yesno" else m.pending["options"].slice(0, m.pending["min"]))
	deal_test_damage(m, force_unit, 3, origin)
	deal_test_damage(m, force_unit, 1, origin)
	check(force_unit.damage == 2, "Shien Flurry prevents two damage only from the first hit")

	m = funded_match()
	var maul := add_unit(m, 0, "SHD_090")
	var guard := add_unit(m, 0, "HMW_188")
	guard.data = guard.data.merged({"traits": ["creature", "underworld"]}, true)
	var defender := add_unit(m, 1, "SOR_095")
	m.begin_attack(maul, defender)
	m.pump()
	check(m.submit_choice([guard.uid]) and maul.damage == 0 and guard.damage == defender.printed_power(),
		"Maul redirects incoming attack damage to the chosen other friendly Underworld unit")

	m = funded_match()
	var finn := add_unit(m, 0, "TWI_053")
	var unique := add_unit(m, 0, "SHD_141")
	origin = add_unit(m, 1, "HMW_188")
	m.begin_attack(finn, m.players[1].base)
	m.pump()
	check(m.submit_choice([unique.uid]), "Finn can choose a unique unit after completing an attack")
	deal_test_damage(m, unique, 2, origin)
	deal_test_damage(m, unique, 2, origin)
	check(unique.damage == 2, "Finn's mitigation applies to each incoming hit that phase")


func test_production_and_base_upgrade_replacement() -> void:
	var m := funded_match()
	var jerjerrod := add_unit(m, 0, "ASH_094")
	m.push_frame([{"op": "token", "name": "clone_trooper", "n": 2}], {"ctl": 0})
	m.pump()
	check(m.submit_choice([jerjerrod.uid]) and jerjerrod.zone == "discard"
		and m.players[0].units.filter(func(unit): return unit.is_token).size() == 4,
		"Moff Jerjerrod can be defeated to double the number of created unit tokens")
	jerjerrod = add_unit(m, 0, "ASH_094")
	var credits: int = m.players[0].credits
	m.push_frame([{"op": "token", "name": "credit", "n": 3}], {"ctl": 0})
	m.pump()
	check(m.submit_choice([]) and jerjerrod.in_play() and m.players[0].credits == credits + 3,
		"Declining Jerjerrod keeps the original number of Credit tokens")

	m = funded_match()
	var rampart := add_unit(m, 0, "HMW_060")
	var upgrade := m._new_inst("SOR_053", 0)
	m.attach_upgrade(upgrade, m.players[0].base)
	var event := m._new_inst("SOR_218", 1)
	m.push_frame([{"op": "defeat", "t": {"s": "choose", "kind": "upgrade"}}], {"ctl": 1, "src": event.uid})
	m.pump()
	check(m.submit_choice([upgrade.uid]) and m.pending.get("player") == 0 and m.submit_choice([rampart.uid])
		and rampart.zone == "discard" and upgrade.attached_to == m.players[0].base,
		"Rampart's controller can defeat him instead of losing an upgrade on their base")
	m.defeat(upgrade)
	m.pump()
	check(upgrade.zone == "discard", "The base upgrade can be defeated once Rampart is gone")


func test_credit_and_droid_payments() -> void:
	var m := funded_match()
	var jabba := m._new_inst("LAW_015", 0)
	jabba.deployed = true
	m._put_in_play(jabba, "ground")
	m.players[0].leader = jabba
	m.players[0].credits = 2
	var underworld := put_in_hand(m, "SOR_095")
	underworld.data = underworld.data.merged({"traits": ["underworld"]}, true)
	var ready: int = m.players[0].ready_resources()
	check(m.do_action({"a": "ability", "uid": jabba.uid, "idx": 0, "payment_choices": {"credits": 1}})
		and m.submit_choice([underworld.uid]) and underworld.in_play() and underworld.has_kw("ambush")
		and m.players[0].credits == 1 and m.players[0].ready_resources() == ready - 1,
		"One selected Credit pays one resource and grants Ambush through Jabba's Underworld play action")

	m = funded_match()
	jabba = m._new_inst("LAW_015", 0)
	jabba.deployed = true
	m._put_in_play(jabba, "ground")
	m.players[0].leader = jabba
	m.players[0].credits = 2
	underworld = put_in_hand(m, "SOR_095")
	underworld.data = underworld.data.merged({"traits": ["underworld"]}, true)
	check(m.do_action({"a": "ability", "uid": jabba.uid, "idx": 0})
		and m.submit_choice([underworld.uid]) and underworld.in_play() and not underworld.has_kw("ambush")
		and m.players[0].credits == 2, "Jabba grants no Ambush when the player pays entirely with resources")

	m = funded_match()
	var ship := add_unit(m, 0, "SEC_122")
	var droid := add_unit(m, 0, "HMW_041")
	var recruit := put_in_hand(m, "SOR_095")
	ready = m.players[0].ready_resources()
	check(droid.uid in m.payment_droids(0).map(func(unit): return unit.uid)
		and m.do_action({"a": "play", "uid": recruit.uid, "payment_choices": {"droids": [droid.uid]}})
		and droid.exhausted and m.players[0].ready_resources() == ready - 1,
		"Vuutun Palaa lets a player exhaust a chosen ready Droid toward a card's cost")
	m.defeat(ship)
	m.pump()
	check(m.payment_droids(0).is_empty(), "Droid resource payments end when Vuutun Palaa leaves play")


func test_leader_and_attacker_restrictions() -> void:
	var m := funded_match()
	var attacker := add_unit(m, 0, "HMW_188")
	attacker.data = attacker.data.merged({"abilities": [{"trigger": "on_attack", "effects": [{"op": "draw"}]}]}, true)
	m.attach_upgrade(m._new_inst("SEC_038", 1), attacker)
	var disclosure := m._new_inst("SOR_231", 1)
	disclosure.data = disclosure.data.merged({"aspects": ["vigilance", "villainy"]}, true)
	disclosure.zone = "hand"
	m.players[1].hand.append(disclosure)
	var hand_count: int = m.players[0].hand.size()
	m.begin_attack(attacker, m.players[1].base)
	m.pump()
	check(m.pending.get("player") == 1 and m.submit_choice([disclosure.uid]) and m.submit_choice([])
		and m.players[1].base.damage == 1 and m.players[0].hand.size() == hand_count
		and not attacker.abilities_with("on_attack").is_empty(),
		"Condemn offers disclosure to the defender, suppresses the original attack ability, and reduces the attack by six")

	m = funded_match()
	add_unit(m, 1, "SOR_153")
	var event := put_in_hand(m, "SOR_126")
	var base: CardInst = m.players[0].base
	check(m.do_action({"a": "play", "uid": event.uid}) and event.zone == "resource" and base.damage == 2,
		"Saw Gerrera damages the event player's base as an additional play cost")

	m = funded_match()
	var maul := add_unit(m, 0, "TWI_135")
	maul.grant_modifier({"kw": "overwhelm", "v": 1, "dur": "phase"})
	var first := add_unit(m, 1, "SOR_095")
	var second := add_unit(m, 1, "SOR_095")
	second.data = second.data.merged({"power": 1}, true)
	m.begin_attack(maul, first)
	m.pump()
	check(m.pending.get("options") == [second.uid] and m.submit_choice([second.uid])
		and first.zone == "discard" and second.zone == "discard" and maul.damage == 4
		and m.players[1].base.damage == 4 and m.attacked_with[0].size() == 1,
		"Darth Maul can strike both defenders simultaneously and apply their combined Overwhelm excess")

	m = funded_match()
	var vader := m._new_inst("SOR_010", 0)
	vader.zone = "leader"
	m.players[0].leader = vader
	var invaders := add_unit(m, 1, "TWI_255")
	check(vader.abilities_with("action").is_empty() and {"a": "deploy"} in m.legal_actions(0),
		"Brain Invaders suppresses the leader's action and preserves Epic deployment")
	m._deploy_leader(0)
	m.pump()
	vader.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
	check(vader.deployed and vader.abilities_with("on_attack").is_empty() and not vader.has_kw("sentinel"),
		"A deployed leader also loses abilities and cannot gain new ones")
	m.defeat(invaders)
	m.pump()
	check(not vader.abilities_with("on_attack").is_empty() and not vader.has_kw("sentinel"),
		"The leader regains its original abilities when Brain Invaders leaves")


func test_linked_stats_and_officials() -> void:
	var m := funded_match()
	var marine := add_unit(m, 0, "SOR_095")
	var huyang := add_unit(m, 0, "TWI_110")
	m.push_ability(huyang, huyang.abilities_with("when_played")[0])
	m.pump()
	check(m.submit_choice([marine.uid]) and marine.power() == marine.printed_power() + 2
		and marine.max_hp() == marine.printed_hp() + 2, "Huyang gives the chosen unit +2/+2")
	m.defeat(huyang)
	m.pump()
	check(marine.power() == marine.printed_power() and marine.max_hp() == marine.printed_hp(),
		"Huyang's bonus ends when he leaves play")
	var senator := add_unit(m, 0, "TWI_157")
	var partagaz := add_unit(m, 0, "SEC_081")
	m.begin_attack(senator, m.players[1].base)
	m.pump()
	check(partagaz.power() == partagaz.printed_power() + 2 and partagaz.max_hp() == partagaz.printed_hp() + 2,
		"Another friendly Official attacking gives Partagaz +2/+2")
	var support := m._new_inst("TWI_122", 0)
	m.attach_upgrade(support, marine)
	var supported_power := marine.power()
	var supported_hp := marine.max_hp()
	var clone := add_unit(m, 0, "TWI_241")
	check(marine.power() == supported_power + 1 and marine.max_hp() == supported_hp + 1,
		"Squad Support grows with each friendly Trooper")
	var vector := add_unit(m, 0, "LOF_244")
	var jedi := add_unit(m, 0, "TWI_110")
	check(vector.power() == vector.printed_power() + 1, "Jedi Vector gains power from another Jedi")
	m.attach_upgrade(m._new_inst("SOR_136", 0), clone)
	check(vector.power() == vector.printed_power() + 2, "Jedi Vector counts the Lightsaber separately")
	m.defeat(jedi)
	m.pump()
	check(vector.power() == vector.printed_power() + 1, "Jedi Vector keeps the Lightsaber bonus after losing the Jedi")
	var chieftain := add_unit(m, 0, "HMW_212")
	var tusken := add_unit(m, 0, "HMW_225")
	tusken.mods.append({"kw": "raid", "v": 2, "dur": "phase"})
	var raider_power := tusken.power()
	var attacker := add_unit(m, 1, "SOR_095")
	m.attack = {"a": attacker.uid, "t": tusken.uid}
	check(tusken.has_trait("tusken") and chieftain.kw("raid") == 1
		and tusken.power() == raider_power + tusken.kw("raid"), "The Chieftain turns defending Tusken Raid into power")


func test_attack_bonuses_and_discounts() -> void:
	var m := funded_match()
	var marine := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	var transport := put_in_hand(m, "SOR_231")
	apply_printed_rule(m, "HMW_130", "when_played")
	check(m.submit_choice([enemy.uid]) and enemy.damage == 1 and m.play_cost(0, transport) == 4,
		"Emerie damages an enemy without earning a discount")
	apply_printed_rule(m, "HMW_130", "when_played")
	check(m.submit_choice([marine.uid]) and marine.damage == 1 and m.play_cost(0, transport) == 3,
		"Emerie discounts a unit after damaging a friendly ground unit")
	m = funded_match()
	apply_printed_rule(m, "TWI_246", "on_attack")
	transport = put_in_hand(m, "SOR_231")
	check(m.play_cost(0, transport) == 4, "Tranquility only discounts Republic cards")
	m._play_card(0, transport, false)
	m.pump()
	for index in 4:
		var clone := put_in_hand(m, "TWI_241")
		check(m.play_cost(0, clone) == (1 if index < 3 else 2), "Tranquility discounts Republic purchase %d of 4 correctly" % (index + 1))
		m._play_card(0, clone, false)
		m.pump()
	m = blank_match()
	var ship := trigger_played_unit_rule(m, "SHD_151", "on_attack")
	check(ship.power() == ship.printed_power(), "Valiant Assault Ship earns no bonus against equal resources")
	m.move_to_resources(1, m.players[1].deck[0])
	ship = trigger_played_unit_rule(m, "SHD_151", "on_attack")
	check(ship.power() == ship.printed_power() + 2, "Valiant Assault Ship gains power against more resources")
	var ventress := trigger_played_unit_rule(m, "TWI_134", "on_attack")
	check(ventress.power() == ventress.printed_power(), "Asajj gains no power before another Separatist attacks")
	m.attacked_with[0].append(add_unit(m, 0, "TWI_079").uid)
	ventress = trigger_played_unit_rule(m, "TWI_134", "on_attack")
	check(ventress.power() == ventress.printed_power() + 3, "Asajj gains power after another Separatist attacks")
	var grievous := m._new_inst("TWI_015", 0)
	grievous.zone = "leader"
	m.players[0].leader = grievous
	var soulless := trigger_played_unit_rule(m, "TWI_179", "on_attack")
	check(m.submit_choice([grievous.uid]) and grievous.exhausted and soulless.power() == soulless.printed_power() + 2,
		"Soulless One can exhaust an undeployed General Grievous for its attack bonus")
	m = funded_match()
	add_unit(m, 0, "SOR_095")
	add_unit(m, 0, "SOR_095")
	transport = put_in_hand(m, "SOR_231")
	var ready_resources: int = m.players[0].ready_resources()
	apply_printed_rule(m, "SEC_257", "event")
	check(m.submit_choice([transport.uid]) and transport.in_play()
		and ready_resources - m.players[0].ready_resources() == 2, "Restore Freedom discounts the unit for both Heroism icons")


func test_group_selections_and_aphra() -> void:
	var m := funded_match()
	var first := add_unit(m, 0, "SOR_095", false)
	var second := add_unit(m, 0, "TWI_241", false)
	var ship := add_unit(m, 1, "TWI_079", false)
	apply_printed_rule(m, "TWI_153", "event")
	check(not m.submit_choice([first.uid, ship.uid]) and m.submit_choice([first.uid, second.uid])
		and first.power() == first.printed_power() + 2 and second.power() == second.printed_power() + 2,
		"Bold Resistance rejects a mixed-trait group and buffs each selected Trooper")
	apply_printed_rule(m, "TWI_178", "event")
	check(m.submit_choice([second.uid, ship.uid]) and not second.exhausted and not ship.exhausted and first.exhausted
		and second.power() == second.printed_power() + 3 and ship.power() == ship.printed_power() + 1
		and second.has_kw("overwhelm") and ship.has_kw("overwhelm"),
		"Planetary Invasion readies and buffs both selected units")
	m = funded_match()
	var discarded: Array[int] = []
	for id in ["TWI_240", "TWI_240", "SOR_095", "TWI_110", "SOR_231", "TWI_246"]:
		var card := put_in_hand(m, id)
		m.discard_from_hand_or_deck(0, card)
		discarded.append(card.uid)
	var hand_size: int = m.players[0].hand.size()
	var aphra := m._new_inst("SHD_015", 0)
	aphra.deployed = true
	m.players[0].leader = aphra
	m._put_in_play(aphra, "ground")
	m.push_ability(aphra, aphra.abilities_with("when_deployed")[0])
	m.pump()
	var power_before := aphra.power()
	var chosen := [discarded[0], discarded[2], discarded[3]]
	check(not m.submit_choice([discarded[0], discarded[1], discarded[2]]) and m.submit_choice(chosen)
		and m.players[0].hand.size() == hand_size + 1 and m.players[0].hand.any(func(card): return card.uid in chosen),
		"Doctor Aphra requires three different names and recovers exactly one of the selected cards")
	check(power_before == aphra.printed_power() + 3, "Doctor Aphra gains power with five distinct discarded costs")


func test_purrgil_crix_justifier_and_ambition() -> void:
	var m := funded_match()
	var friendly := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	enemy.mods.append({"h": 5})
	apply_printed_rule(m, "ASH_038", "when_defeated")
	check(m.submit_choice([friendly.uid]) and friendly.zone == "hand" and m.submit_choice([enemy.uid])
		and enemy.damage == friendly.cost(), "Purrgil Ultra deals damage equal to the returned unit's cost")
	apply_printed_rule(m, "ASH_038", "when_played")
	check(m.pending.is_empty() and enemy.damage == 2, "Purrgil Ultra skips damage if there is no unit to return")
	m = funded_match()
	add_unit(m, 0, "SOR_095")
	add_unit(m, 0, "TWI_079")
	add_unit(m, 1, "TWI_079")
	var hero := put_in_hand(m, "TWI_246")
	var villain := put_in_hand(m, "SOR_231")
	var resources: int = m.players[0].ready_resources()
	apply_printed_rule(m, "ASH_108", "when_played")
	check(villain.uid not in m.pending.get("options", []) and m.submit_choice([hero.uid]) and hero.in_play()
		and resources - m.players[0].ready_resources() == 5, "Crix Madine discounts Heroism units only for arenas with a strict majority")
	m = funded_match()
	friendly = add_unit(m, 0, "SOR_095")
	enemy = add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "ASH_146", "on_attack")
	check(m.submit_choice([enemy.uid]) and enemy.in_play() and m.pending.is_empty(),
		"Justifier does not grant Advantage when its target survives")
	enemy.damage = enemy.max_hp() - 1
	apply_printed_rule(m, "ASH_146", "when_played")
	check(m.submit_choice([enemy.uid]) and enemy.zone == "discard" and m.submit_choice([friendly.uid])
		and friendly.upgrades.any(func(upgrade): return upgrade.name() == "Advantage"),
		"Justifier grants Advantage after defeating the target")
	m.attach_token(friendly, "shield")
	m.attach_upgrade(m._new_inst("ASH_182", 0), friendly)
	m.pump()
	check(friendly.upgrades.filter(func(upgrade): return upgrade.name() == "Advantage").size() == 3,
		"Unfettered Ambition counts itself and the Shield but excludes existing Advantage")


func test_keeper_and_ima_gun_di() -> void:
	var m := funded_match()
	var copy_one := put_in_hand(m, "HMW_041")
	var keeper := trigger_played_unit_rule(m, "HMW_041", "on_attack")
	check(m.pending.is_empty() and copy_one.zone == "hand" and keeper.power() == keeper.printed_power(),
		"Keeper cannot pay with only one copy")
	var copy_two := put_in_hand(m, "HMW_041")
	m.push_ability(keeper, keeper.abilities_with("on_attack")[0])
	m.pump()
	check(not m.submit_choice([copy_one.uid]) and m.submit_choice([copy_one.uid, copy_two.uid])
		and copy_one.zone == "discard" and copy_two.zone == "discard"
		and keeper.power() == keeper.printed_power() + 15 and keeper.has_kw("overwhelm"),
		"Keeper gets the attack bonuses only after discarding two named copies")
	copy_one = put_in_hand(m, "HMW_041")
	copy_two = put_in_hand(m, "HMW_041")
	m.push_ability(keeper, keeper.abilities_with("on_attack")[0])
	m.pump()
	check(AiBot.choose(m).size() == 2 and copy_one.zone == "discard" and copy_two.zone == "discard",
		"The bot selects both copies when paying for Keeper's attack bonus")
	m = blank_match()
	var hand_card := put_in_hand(m, "SOR_095")
	apply_printed_rule(m, "HMW_044", "when_defeated")
	check(m.pending.is_empty() and hand_card.zone == "hand", "Ima-Gun Di requires fewer resources")
	m.move_to_resources(1, m.players[1].deck[0])
	var top: CardInst = m.players[0].deck[0]
	apply_printed_rule(m, "HMW_044", "when_defeated")
	check(m.submit_choice([hand_card.uid]) and hand_card.zone == "resource" and top.zone == "resource",
		"Ima-Gun Di resources a hand card and then the top card of the deck")


func test_log_trap_and_qimir() -> void:
	var m := funded_match()
	var marine := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	marine.mods.append({"h": 6})
	apply_printed_rule(m, "HMW_149", "event")
	check(m.submit_choice([marine.uid]) and m.submit_choice([m.players[1].base.uid])
		and m.pending.get("options", []) == [enemy.uid] and marine.exhausted and m.submit_choice([enemy.uid])
		and enemy.zone == "discard" and marine.damage == 3, "Log Trap attacks a base first and then a unit with the same attacker")
	m = funded_match()
	enemy = add_unit(m, 1, "SOR_095")
	var villain := put_in_hand(m, "SOR_231")
	m.players[0].hand.erase(villain)
	villain.zone = "deck"
	m.players[0].deck.push_front(villain)
	apply_printed_rule(m, "HMW_196", "when_defeated")
	check(m.submit_choice([0]) and villain.zone == "discard" and m.pending.is_empty(),
		"Qimir discards Villainy without giving Weakness")
	apply_printed_rule(m, "HMW_196", "when_defeated")
	check(m.submit_choice([0]) and m.submit_choice([enemy.uid])
		and enemy.upgrades.any(func(upgrade): return upgrade.name() == "Weakness"),
		"Qimir gives Weakness after discarding a non-Villainy card")


func test_phasma_and_clear_skies() -> void:
	var m := funded_match()
	var enemy := add_unit(m, 1, "SOR_095")
	var phasma := apply_printed_rule(m, "JTL_010", "on_attack", true)
	m.played_this_phase[0].append(phasma)
	m.push_ability(phasma, phasma.abilities_with("on_attack")[0])
	m.pump()
	check(m.pending.is_empty(), "Phasma does not count her own card")
	var ally := add_unit(m, 0, "SOR_095")
	m.played_this_phase[0].append(m._new_inst("JTL_010", 0))
	m.push_ability(phasma, phasma.abilities_with("on_attack")[0])
	m.pump()
	check(m.submit_choice([enemy.uid]) and m.submit_choice([m.players[1].base.uid])
		and enemy.damage == 1 and m.players[1].base.damage == 1,
		"Phasma damages a unit and a base after another First Order card is played")
	var ship := add_unit(m, 1, "TWI_079")
	var last_ship := add_unit(m, 1, "TWI_079")
	apply_printed_rule(m, "JTL_055", "event")
	check(m.submit_choice([ship.uid]) and ship.zone == "discard" and m.pending.is_empty(),
		"You're All Clear, Kid skips Experience if the enemy has another ship")
	apply_printed_rule(m, "JTL_055", "event")
	check(m.submit_choice([last_ship.uid]) and last_ship.zone == "discard" and m.submit_choice([ally.uid])
		and ally.upgrades.any(func(upgrade): return upgrade.name() == "Experience"),
		"You're All Clear, Kid offers Experience after clearing the last enemy ship")


func test_spectre_aspect_variants() -> void:
	var m := funded_match()
	var target := add_unit(m, 1, "HMW_041")
	target.damage = 5
	apply_printed_rule(m, "LAW_035", "when_played")
	check(m.pending.get("options") == [0] and m.submit_choice([0]) and m.submit_choice([target.uid])
		and target.damage == 3, "Ezra offers only two healing without a qualifying ally")
	add_unit(m, 0, "HMW_041")
	apply_printed_rule(m, "LAW_035", "when_played")
	check(m.pending.get("options") == [0, 1] and m.submit_choice([1]) and m.submit_choice([target.uid])
		and target.damage == 0, "Ezra offers four healing with an Aggression ally")
	apply_printed_rule(m, "LAW_045", "when_played")
	check(m.pending.get("options") == [0] and m.submit_choice([0]) and m.submit_choice([target.uid])
		and target.damage == 3, "Zeb offers only three damage without Command or Cunning")
	add_unit(m, 0, "TWI_110")
	apply_printed_rule(m, "LAW_045", "when_played")
	check(m.submit_choice([1]) and m.submit_choice([target.uid]) and target.zone == "discard",
		"Zeb deals five damage with a Command ally")
	target = add_unit(m, 1, "SOR_231")
	apply_printed_rule(m, "LAW_089", "when_played")
	check(m.submit_choice([1]) and m.submit_choice([target.uid]) and target.zone == "hand",
		"Kanan can return a cost-four unit with a qualifying ally")
	var chopper := trigger_played_unit_rule(m, "LAW_055", "when_played")
	check(chopper.upgrades.filter(func(upgrade): return upgrade.name() == "Experience").size() == 2,
		"Chopper gains two Experience with a Vigilance ally")
	m = funded_match()
	chopper = trigger_played_unit_rule(m, "LAW_055", "when_played")
	check(chopper.upgrades.filter(func(upgrade): return upgrade.name() == "Experience").size() == 1,
		"Chopper gains one Experience without a qualifying ally")


func test_aphra_underworld_recovery() -> void:
	var m := blank_match()
	var earlier := put_in_hand(m, "LAW_194")
	m.discard_from_hand_or_deck(0, earlier)
	var milled := put_in_hand(m, "LAW_194")
	m.players[0].hand.erase(milled)
	milled.zone = "deck"
	m.players[0].deck.push_front(milled)
	var deck_count: int = m.players[0].deck.size()
	apply_printed_rule(m, "LAW_194", "on_attack")
	check(m.players[0].deck.size() == deck_count - 3 and m.pending.get("options") == [milled.uid]
		and m.submit_choice([milled.uid]) and milled.zone == "hand" and earlier.zone == "discard",
		"Doctor Aphra recovers only an Underworld card discarded by this attack")


func test_sabine_and_all_sides() -> void:
	var m := funded_match()
	var target := add_unit(m, 1, "HMW_041")
	var unique_upgrade := m._new_inst("SOR_136", 1)
	var other_upgrade := m._new_inst("TWI_122", 1)
	m.attach_upgrade(unique_upgrade, target)
	m.attach_upgrade(other_upgrade, target)
	m.pump()
	apply_printed_rule(m, "LAW_078", "when_played")
	check(m.pending.get("options") == [0] and m.submit_choice([0]) and m.pending.get("options") == [other_upgrade.uid]
		and m.submit_choice([other_upgrade.uid]) and unique_upgrade.zone == "upgrade",
		"Sabine cannot defeat a unique upgrade without Command or Vigilance")
	add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "LAW_078", "when_played")
	check(m.submit_choice([1]) and m.submit_choice([unique_upgrade.uid]) and unique_upgrade.zone == "discard",
		"Sabine can defeat a unique upgrade with Command")
	apply_printed_rule(m, "LAW_207", "event")
	check(m.pending.get("options") == [0] and m.submit_choice([0]) and m.submit_choice([target.uid])
		and target.damage == 3, "Attack From All Sides offers three damage with only two aspects")
	add_unit(m, 0, "HMW_041")
	apply_printed_rule(m, "LAW_207", "event")
	check(m.pending.get("options") == [0, 1] and m.submit_choice([1]) and m.submit_choice([target.uid])
		and target.zone == "discard", "Attack From All Sides offers five damage with four distinct aspects")


func test_cat_and_mouse() -> void:
	var m := funded_match()
	var enemy := add_unit(m, 1, "TWI_079")
	var eligible := add_unit(m, 0, "LOF_244", false)
	var stronger := add_unit(m, 0, "TWI_079", false)
	stronger.mods.append({"p": 5})
	var ground_unit := add_unit(m, 0, "SOR_095", false)
	apply_printed_rule(m, "JTL_195", "event")
	check(m.submit_choice([enemy.uid]) and enemy.exhausted and m.pending.get("options") == [eligible.uid]
		and m.submit_choice([eligible.uid]) and not eligible.exhausted and stronger.exhausted and ground_unit.exhausted,
		"Cat and Mouse can only ready a friendly unit in the same arena with no more power")


func test_separate_heals_and_training() -> void:
	var m := funded_match()
	var first := add_unit(m, 0, "SOR_095")
	var second := add_unit(m, 0, "SOR_095")
	first.damage = 2
	second.damage = 2
	apply_printed_rule(m, "IBH_001", "on_attack", true)
	check(m.submit_choice([first.uid]) and not m.submit_choice([first.uid]) and m.submit_choice([second.uid])
		and first.damage == 1 and second.damage == 1, "Both friendly units receive their own point of healing")
	var before: int = m.players[0].ready_resources()
	apply_printed_rule(m, "SEC_040", "event")
	check(m.submit_choice([second.uid]) and m.submit_choice([7]) and second.upgrades.size() == 7
		and first.upgrades.is_empty() and m.players[0].ready_resources() == before - 7,
		"Training grants the chosen unit one Experience for each of seven paid resources")


func test_comparative_unit_effects() -> void:
	var m := funded_match()
	var ally := add_unit(m, 0, "SOR_095")
	var weak := add_unit(m, 1, "SOR_095")
	var strong := add_unit(m, 1, "SOR_095")
	strong.mods.append({"p": 6})
	var ship := add_unit(m, 1, "TWI_079")
	apply_printed_rule(m, "LAW_041", "event")
	check(m.submit_choice([ally.uid]) and ally.power() == 5 and not m.submit_choice([strong.uid])
		and m.submit_choice([weak.uid]) and weak.zone == "discard", "Nothing Left to Fear compares power after the buff")
	weak = add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "TS26_028", "when_played")
	check(m.submit_choice([ally.uid]) and weak.exhausted and not strong.exhausted and not ship.exhausted,
		"Almec exhausts only weaker enemies in the selected unit's arena")
	apply_printed_rule(m, "TWI_039", "when_played")
	check(m.submit_choice([strong.uid]) and strong.power() == 5 and m.attack_targets(strong).is_empty(),
		"Malevolence reduces power and prevents attacks")
	apply_printed_rule(m, "SHD_051", "event")
	check(m.submit_choice([strong.uid]) and strong.power() == 3 and strong.max_hp() == strong.printed_hp(),
		"Mystic Reflection normally affects only power")
	add_unit(m, 0, "SOR_061")
	apply_printed_rule(m, "SHD_051", "event")
	check(m.submit_choice([strong.uid]) and strong.power() == 1 and strong.max_hp() == strong.printed_hp() - 2,
		"Mystic Reflection also reduces HP with a friendly Force unit")
	weak.entered_phase = m.phase_serial - 1
	apply_printed_rule(m, "TWI_052", "event")
	check(not m.submit_choice([weak.uid]) and m.submit_choice([ship.uid]) and ship.zone == "discard",
		"Hello There can only choose a unit that entered this phase")
	weak.mods.append({"h": 8})
	apply_printed_rule(m, "TWI_099", "event")
	check(m.submit_choice([weak.uid]) and weak.damage == 2, "Synchronized Strike counts friendly units only in the target's arena")
	strong.mods.append({"p": 10})
	var enfys := trigger_played_unit_rule(m, "TWI_198", "on_attack")
	check(not m.submit_choice([strong.uid]) and m.submit_choice([weak.uid])
		and weak.zone == "hand" and enfys.in_play(), "Enfys Nest can return only a weaker enemy non-leader")


func test_base_and_hand_effects() -> void:
	var m := blank_match()
	m.move_to_resources(1, m.players[1].deck[0])
	var old_hand: int = m.players[0].hand.size()
	var enemy_card: CardInst = m.players[1].hand[0]
	apply_printed_rule(m, "SHD_156", "event")
	check(m.players[0].hand.size() == old_hand + 1 and m.submit_choice([enemy_card.uid])
		and enemy_card.zone == "discard", "Cripple Authority draws and only the opponent with more resources discards")
	m.players[0].base.damage = 15
	m.players[1].base.damage = 14
	old_hand = m.players[0].hand.size()
	apply_printed_rule(m, "SHD_157", "when_defeated")
	check(m.players[0].hand.size() == old_hand + 1, "Bo-Katan draws for the one base with fifteen damage")
	var enemy_hand: int = m.players[1].hand.size()
	apply_printed_rule(m, "SHD_159", "event")
	check(m.players[0].base.damage == 16 + old_hand and m.players[1].base.damage == 14 + enemy_hand,
		"The Chaos of War uses a separate hand count for each base")
	m = funded_match()
	var guard := add_unit(m, 1, "HMW_041")
	var prisoner := add_unit(m, 0, "SOR_095")
	var regular := add_unit(m, 1, "HMW_041")
	regular.mods.append({"h": 4})
	m.capture(guard, prisoner, 1, true)
	apply_printed_rule(m, "SHD_180", "event")
	check(m.submit_choice([guard.uid]) and guard.damage == 6, "Detention Block Rescue deals six damage to a captor")
	apply_printed_rule(m, "SHD_180", "event")
	check(m.submit_choice([regular.uid]) and regular.damage == 3, "Detention Block Rescue deals three to an ordinary unit")
	var villain := put_in_hand(m, "SOR_231")
	var hero := put_in_hand(m, "SOR_095")
	var resources: int = m.players[0].ready_resources()
	apply_printed_rule(m, "SOR_235", "event")
	check(not m.submit_choice([hero.uid]) and m.submit_choice([villain.uid]) and villain.in_play()
		and m.players[0].base.damage == 4 and m.players[0].ready_resources() == resources,
		"Galactic Ambition plays only non-Heroism for free and still damages your base")
	m.players[0].base.damage = 8
	for index in 5:
		m.discard_from_hand_or_deck(0, put_in_hand(m, "SOR_095"))
	apply_printed_rule(m, "TS26_041", "when_played")
	check(m.players[0].base.damage == 5, "Twilight heals the base at five discarded cards")
	for card in m.players[0].hand.duplicate():
		m.discard_from_hand_or_deck(0, card)
	apply_printed_rule(m, "TWI_154", "on_attack")
	check(m.submit_choice([regular.uid]) and regular.damage == 6, "Mister Bones can deal damage with an empty hand")
	put_in_hand(m, "SOR_095")
	apply_printed_rule(m, "TWI_154", "on_attack")
	check(m.pending.is_empty() and regular.damage == 6, "Mister Bones cannot deal that damage while holding a card")


func test_attack_and_top_deck_effects() -> void:
	var m := blank_match()
	var milled: CardInst = m.players[0].deck[0]
	apply_printed_rule(m, "SEC_090", "when_attacked")
	check(milled.zone == "discard" and m.submit_choice([milled.uid]) and milled.zone == "hand",
		"Krennic can recover the unit discarded by his attack trigger")
	var aspect_match := put_in_hand(m, "HMW_041")
	m.players[0].hand.erase(aspect_match)
	aspect_match.zone = "deck"
	m.players[0].deck.push_front(aspect_match)
	apply_printed_rule(m, "SHD_041", "on_attack")
	check(aspect_match.zone == "hand" and m.pending.is_empty(), "Kuiil returns the top card sharing his base's aspect")
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "HMW_041")
	var bystander := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "TWI_007", "action")
	check(m.players[0].units.size() == 2, "Rex cannot create a token before an ally attacks")
	m.attacked_with[0].append(ally.uid)
	apply_printed_rule(m, "TWI_007", "action")
	check(m.players[0].units.any(func(unit): return unit.is_token and unit.has_trait("clone")), "Rex creates a Clone after an ally attacks")
	apply_printed_rule(m, "SOR_245", "event")
	check(not m.submit_choice([bystander.uid]) and m.submit_choice([ally.uid])
		and ally.upgrades.any(func(upgrade): return upgrade.name() == "Experience"), "Medal Ceremony rewards the Rebel that attacked")
	m.draw(0, 2)
	var cards_drawn: int = m.cards_drawn_this_phase[0]
	apply_printed_rule(m, "TWI_010", "action")
	check(m.submit_choice([enemy.uid]) and enemy.damage == cards_drawn, "Pre Vizsla deals damage equal to this phase's draws")
	for resource in m.players[1].resources:
		m.exhaust(resource, true)
	apply_printed_rule(m, "TWI_183", "on_attack")
	check(m.players[0].units.any(func(unit): return unit.is_token and unit.has_trait("droid")), "Clovis creates a Battle Droid against an opponent without ready resources")
	apply_printed_rule(m, "TWI_195", "on_attack")
	check(m.submit_choice([1]) and m.submit_choice([enemy.uid]) and enemy.damage == cards_drawn + 2,
		"Sabine deals two damage after discarding a card that doesn't match her base's aspect")


func test_board_and_upgrade_effects() -> void:
	var m := funded_match()
	var enemy := add_unit(m, 1, "HMW_041")
	var cheap := m._new_inst("TWI_122", 1)
	var expensive := m._new_inst("SOR_136", 1)
	expensive.data = expensive.data.merged({"cost": 5}, true)
	m.attach_upgrade(cheap, enemy)
	m.attach_upgrade(expensive, enemy)
	apply_printed_rule(m, "LAW_224", "on_attack")
	check(m.submit_choice([enemy.uid]) and enemy.exhausted and cheap.zone == "hand" and expensive.zone == "upgrade",
		"Liberty exhausts the enemy and returns only upgrades costing four or less")
	var sword := put_in_hand(m, "SOR_136")
	var drallig := add_unit(m, 0, "LOF_150", false)
	m.push_ability(drallig, drallig.abilities_with("when_played")[0])
	m.pump()
	check(m.submit_choice([sword.uid]) and m.pending.get("options") == [drallig.uid]
		and m.submit_choice([drallig.uid]) and sword.attached_to == drallig and not drallig.exhausted,
		"Cin Drallig plays the Lightsaber on himself and readies")
	var crosshair := add_unit(m, 0, "SHD_087")
	m.push_ability(crosshair, crosshair.abilities_with("action")[1])
	m.pump()
	check(m.submit_choice([enemy.uid]) and enemy.damage == crosshair.power(), "Crosshair deals his own power to an enemy ground unit")
	var defender := trigger_played_unit_rule(m, "TWI_044", "when_played")
	check(m.submit_choice([enemy.uid]) and m.submit_choice([1]) and defender.damage == 1
		and enemy.damage == crosshair.power() - 1, "Kashyyyk Defender takes the amount it healed")
	var vehicle := add_unit(m, 0, "TWI_079")
	apply_printed_rule(m, "TWI_191", "when_played")
	check(not m.submit_choice([vehicle.uid]) and m.submit_choice([defender.uid]) and defender.zone == "hand",
		"Wolf Pack Escort can only return a friendly non-leader non-Vehicle")
	var ahsoka := add_unit(m, 0, "TWI_194")
	var upgrade := m._new_inst("TWI_122", 1)
	m.attach_upgrade(upgrade, ahsoka)
	m.push_ability(ahsoka, ahsoka.abilities_with("action")[0])
	m.pump()
	check(ahsoka.zone == "hand" and upgrade.zone == "hand" and m.players[1].hand.has(upgrade),
		"Ahsoka and the attached upgrade return to their separate owners")


func test_aspects_and_spies() -> void:
	var m := funded_match()
	var ally := add_unit(m, 0, "HMW_041")
	var enemy := add_unit(m, 1, "HMW_041")
	var marine := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "LAW_101", "on_attack")
	check(m.submit_choice([0]) and enemy.power() == 3 and enemy.max_hp() == 6
		and marine.power() == 3 and ally.power() == 5, "Lawbringer reduces only enemies with the chosen aspect")
	m.discard_from_hand_or_deck(0, put_in_hand(m, "SOR_095"))
	apply_printed_rule(m, "LOF_070", "when_played")
	check(m.submit_choice([enemy.uid]) and enemy.power() == 0 and enemy.max_hp() == 3 and m.pending.is_empty(),
		"Anakin gets a debuff for Heroism and a separate one only with Villainy")
	apply_printed_rule(m, "SEC_082", "when_played")
	check(m.players[0].units.size() == 1, "Palpatine requires a deployed leader")
	var leader: CardInst = m.players[0].leader
	leader.deployed = true
	m._put_in_play(leader, "ground")
	apply_printed_rule(m, "SEC_082", "when_played")
	check(m.players[0].units.filter(func(unit): return unit.name() == "Spy" and unit.has_kw("sentinel")).size() == 2,
		"Palpatine grants Sentinel to both of his Spy tokens")
	apply_printed_rule(m, "SEC_231", "event")
	check(m.submit_choice([ally.uid]) and ally.has_kw("sentinel") and ally.abilities_with("when_attacked").size() == 1,
		"Implicate gives the same unit Sentinel and the attacked trigger")
	var before: int = m.players[0].units.size()
	m.begin_attack(marine, ally)
	m.pump()
	check(m.players[0].units.size() == before + 1, "Implicate creates a Spy when the unit is attacked")


func test_token_upgrade_choices() -> void:
	var m := funded_match()
	var donor := add_unit(m, 0, "SOR_095")
	var recipient := add_unit(m, 0, "SOR_095", false)
	var enemy := add_unit(m, 1, "SOR_095")
	m.attach_token(donor, "experience")
	var original: CardInst = donor.upgrades[0]
	apply_printed_rule(m, "LOF_082", "on_attack")
	check(m.submit_choice([original.uid]) and m.submit_choice([recipient.uid]) and donor.upgrades.is_empty()
		and recipient.upgrades.size() == 1, "Vanee trades a friendly Experience for one on a chosen ally")
	apply_printed_rule(m, "SHD_003", "action")
	check(m.submit_choice([recipient.upgrades[0].uid]) and recipient.shield_count() == 1,
		"Finn gives a Shield to the former host of the defeated upgrade")
	var shield: CardInst = recipient.upgrades[0]
	apply_printed_rule(m, "SHD_045", "on_attack")
	check(m.submit_choice([shield.uid]) and recipient.shield_count() == 0 and recipient.upgrades.size() == 2,
		"Rose replaces the selected Shield with two Experience on its host")
	m.attach_token(enemy, "experience")
	m.attach_token(enemy, "shield")
	apply_printed_rule(m, "SHD_039", "event")
	check(m.submit_choice([enemy.uid]) and m.submit_choice([donor.uid]) and enemy.zone == "discard"
		and donor.upgrades.size() == 2, "Calculated Lethality grants Experience for the defeated unit's former upgrades")
	var discarded := put_in_hand(m, "SOR_095")
	apply_printed_rule(m, "SHD_099", "when_played")
	check(m.submit_choice([discarded.uid]) and m.submit_choice([donor.uid]) and donor.upgrades.size() == 4,
		"Echo grants two Experience to a unit that shares the discarded card's name")
	enemy = add_unit(m, 1, "HMW_041")
	for index in 5:
		m.attach_token(enemy, "experience")
	apply_printed_rule(m, "SHD_189", "when_played")
	check(recipient.uid in m.pending.get("options", []) and donor.uid not in m.pending.get("options", [])
		and m.submit_choice([recipient.uid]) and not recipient.exhausted, "Slaver's Freighter checks the enemy upgrade count against power")


func test_discard_and_deck_cards() -> void:
	var m := blank_match()
	var force_card := put_in_hand(m, "SOR_061")
	m.players[0].hand.erase(force_card)
	force_card.zone = "deck"
	m.players[0].deck.push_front(force_card)
	var resource: CardInst = m.players[0].resources[0]
	m.exhaust(resource, true)
	var deck_size: int = m.players[0].deck.size()
	apply_printed_rule(m, "LOF_184", "on_attack")
	check(m.submit_choice([1]) and m.players[0].deck.size() == deck_size - 2 and m.submit_choice([resource.uid])
		and not resource.exhausted, "Second Sister readies for the Force card among her two discards")
	var a := put_in_hand(m, "HMW_041")
	var b := put_in_hand(m, "LAW_078")
	var enemy_size: int = m.players[1].hand.size()
	apply_printed_rule(m, "SEC_153", "when_defeated")
	check(m.submit_choice([a.uid, b.uid]) and m.submit_choice([]) and m.submit_choice(m.pending.get("options", []).slice(0, 2))
		and m.players[1].hand.size() == enemy_size - 2, "Luthen's Haulcraft makes the opponent choose two discards after disclosure")
	var enemy := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "SEC_233", "event")
	check(m.pending.get("reveal", []).size() == enemy_size - 2 and m.submit_choice([])
		and m.submit_choice([enemy.uid]) and enemy.zone == "hand", "Beguile shows the opponent's hand before returning a unit")
	enemy_size = m.players[1].hand.size()
	deck_size = m.players[1].deck.size()
	var insurgent := apply_printed_rule(m, "SOR_190", "when_played")
	check(m.players[1].deck.size() == deck_size, "Lothal Insurgent requires another card played this phase")
	m.played_this_phase[0].append(put_in_hand(m, "SOR_095"))
	m.push_ability(insurgent, insurgent.abilities_with("when_played")[0])
	m.pump()
	check(m.players[1].deck.size() == deck_size - 1 and m.players[1].hand.size() == enemy_size,
		"Lothal Insurgent makes the opponent draw and discard")
	var discard_before: int = m.players[1].discard.size()
	var enemy_discard: CardInst = m.players[1].discard[0]
	apply_printed_rule(m, "SOR_252", "event")
	check(m.submit_choice([1]) and m.submit_choice([enemy_discard.uid]) and m.players[1].deck.back() == enemy_discard
		and m.players[1].discard.size() == discard_before - 1, "Restock can return cards from the opponent's discard pile")
	apply_printed_rule(m, "TWI_252", "when_played")
	check(m.players[1].discard.is_empty() and m.players[1].deck.size() == deck_size - 1 + discard_before,
		"Parliamentarian puts the entire opposing discard pile on the bottom")
	apply_printed_rule(m, "TWI_088", "event")
	check(m.submit_choice([force_card.uid]) and m.players[0].deck.back() == force_card
		and m.players[0].units.any(func(unit): return unit.is_token and unit.has_trait("droid")),
		"Reprocess puts the selected unit on the bottom and creates one Battle Droid")


func test_clone_and_damage_cards() -> void:
	var m := funded_match()
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "HMW_041")
	var bo := apply_printed_rule(m, "SHD_012", "on_attack", true)
	check(m.submit_choice([enemy.uid]) and enemy.damage == 1 and m.pending.is_empty(),
		"Bo-Katan offers one damage before another Mandalorian attacks")
	m.attacked_with[0].append(bo.uid)
	m.attacked_with[0].append(add_unit(m, 0, "LAW_078").uid)
	m.push_ability(bo, bo.abilities_with("on_attack")[0])
	m.pump()
	check(m.submit_choice([]) and m.submit_choice([enemy.uid]) and enemy.damage == 2,
		"Bo-Katan's second damage is independent of the first choice")
	apply_printed_rule(m, "TS26_029", "on_attack")
	check(m.submit_choice([ally.uid]) and m.submit_choice([enemy.uid]) and ally.damage == 1 and enemy.damage == 3,
		"Ziton damages one unit for each player")
	var hand_before: int = m.players[1].hand.size()
	apply_printed_rule(m, "TS26_062", "when_played")
	check(m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage == 2
		and m.players[1].hand.size() == hand_before + 1, "R2-D2 gives the draw to the damaged base's controller")
	var rex := m._new_inst("TWI_007", 0)
	rex.zone = "leader"
	m.players[0].leader = rex
	apply_printed_rule(m, "TS26_055", "when_played")
	check(m.players[0].units.filter(func(unit): return unit.is_token and unit.has_trait("clone") and unit.upgrades.size() == 1).size() == 1,
		"Jedi General gives Experience to the token it creates for Rex")
	apply_printed_rule(m, "TWI_125", "event")
	check(m.submit_choice([2]) and m.players[0].units.filter(func(unit): return unit.is_token and unit.has_trait("clone")).size() == 3
		and m.players[1].units.filter(func(unit): return unit.is_token and unit.has_trait("droid")).size() == 2,
		"The Clone Wars creates the paid number of Clone Troopers and opposing Battle Droids")
	var clone := add_unit(m, 0, "TWI_241")
	apply_printed_rule(m, "TWI_129", "event")
	var before: int = m.players[0].units.size()
	check(clone.kw("restore") == 2 and ally.kw("restore") == 0, "In Defense of Kamino grants Restore only to Republic units")
	m.defeat(clone)
	m.pump()
	check(m.players[0].units.size() == before and m.players[0].units.filter(func(unit): return unit.is_token and unit.has_trait("clone")).size() == 4,
		"In Defense of Kamino creates a clone when the Republic unit is defeated")


func test_damage_dispatch_cards() -> void:
	var m := funded_match()
	var sidious := m._new_inst("HMW_011", 0)
	sidious.zone = "leader"
	m.players[0].leader = sidious
	var dealer := add_unit(m, 0, "SOR_095")
	var enemy_base: CardInst = m.players[1].base
	m.deal_damage(enemy_base, 4, dealer)
	m.pump()
	check(m.submit_choice([1]) and not m.submit_choice([enemy_base.uid]) and m.submit_choice([m.players[0].base.uid])
		and sidious.exhausted and m.players[0].base.damage == 1, "Sidious responds to four damage and cannot choose the same base")
	m = funded_match()
	var cham := m._new_inst("HMW_013", 0)
	cham.zone = "leader"
	m.players[0].leader = cham
	var logray := add_unit(m, 0, "HMW_045")
	var marine := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "HMW_041")
	m.deal_damage(logray, 1, enemy)
	m.pump()
	check(m.submit_choice([1]) and m.submit_choice([enemy.uid]) and cham.exhausted and enemy.damage == 1,
		"Cham can retaliate with a ping after non-combat damage")
	m.deal_damage(marine, 1, enemy, false, true)
	m.pump()
	check(m.submit_choice([enemy.uid]) and enemy.damage == 2, "Logray retaliates after another low-cost friendly unit is damaged")
	m.defeat(logray)
	m.pump()
	var trooper := add_unit(m, 0, "SHD_084")
	m.deal_damage(trooper, 1, enemy)
	m.pump()
	check(trooper.upgrades.is_empty(), "Phase-III Dark Trooper ignores non-combat damage for its trigger")
	m.deal_damage(trooper, 1, enemy, false, true)
	m.pump()
	check(trooper.upgrades.any(func(upgrade): return upgrade.name() == "Experience"), "Phase-III Dark Trooper gains Experience from combat damage")
	var squad := add_unit(m, 0, "SEC_143")
	m.deal_damage(squad, 1, enemy)
	m.pump()
	check(m.submit_choice([enemy.uid]) and enemy.damage == 4, "The Elite Squad damages a different unique unit when damaged")
	var cassian := m._new_inst("SOR_013", 0)
	cassian.deployed = true
	m.players[0].leader = cassian
	m._put_in_play(cassian, "ground")
	var hand_before: int = m.players[0].hand.size()
	m.deal_damage(m.players[1].base, 1, marine)
	m.pump()
	check(m.submit_choice([1]) and m.players[0].hand.size() == hand_before + 1, "Cassian draws after another friendly source damages the enemy base")
	m.deal_damage(m.players[1].base, 1, marine)
	m.pump()
	check(m.pending.is_empty(), "Cassian's draw triggers only once each round")


func test_battle_triggers() -> void:
	var m := funded_match()
	var gideon := add_unit(m, 0, "JTL_188")
	var unit := m._new_inst("SOR_095", 1)
	var event := m._new_inst("SOR_245", 1)
	m.begin_attack(gideon, m.players[1].base)
	m.pump()
	check(m.play_cost(1, unit) == unit.cost() + 1 and m.play_cost(1, event) == event.cost(),
		"Gideon surcharges the defender's units while leaving events at their normal cost")
	var commando := add_unit(m, 0, "SEC_150")
	var before: int = m.players[1].base.damage
	m.begin_attack(commando, m.players[1].base)
	m.pump()
	check(m.submit_choice([1]) and commando.zone == "discard" and m.players[1].base.damage == before + 6,
		"Valiant Commando can sacrifice itself for three additional damage to its attacked base")
	m = blank_match()
	var luthen := m._new_inst("SEC_013", 0)
	luthen.zone = "leader"
	m.players[0].leader = luthen
	var doomed := add_unit(m, 0, "SOR_095")
	var defender := add_unit(m, 1, "HMW_041")
	m.begin_attack(doomed, defender)
	m.pump()
	check(m.submit_choice([1]) and m.submit_choice([defender.uid]) and doomed.zone == "discard"
		and defender.damage == 4 and luthen.exhausted, "Luthen can exhaust after losing his own attacker")
	var hand_before: int = m.players[0].hand.size()
	apply_printed_rule(m, "SEC_158", "event")
	check(m.players[0].hand.size() == hand_before + 3, "Oppression Breeds Rebellion draws after a friendly attacker is defeated")
	add_unit(m, 0, "TS26_078")
	var raider := add_unit(m, 1, "SOR_095")
	m.begin_attack(raider, m.players[0].base)
	m.pump()
	check(m.submit_choice([1]) and raider.upgrades.any(func(upgrade): return upgrade.name() == "Experience"),
		"Barriss offers Experience to the enemy unit that attacked")


func test_discard_and_defeat_listeners() -> void:
	var m := funded_match()
	var vindi := add_unit(m, 0, "HMW_062")
	var punishing := add_unit(m, 0, "SHD_137", false)
	var kallus := add_unit(m, 0, "SOR_115")
	var enemy := add_unit(m, 1, "HMW_041")
	var ally := add_unit(m, 0, "SOR_095")
	m.attach_token(enemy, "weakness")
	# Keep the triggers separate so each branch is exercised with its own legal choice.
	m.exhaust(punishing, false)
	m.defeat(enemy)
	m.pump()
	for step in 3:
		if m.pending.is_empty():
			break
		if m.pending.get("kind") == "yesno":
			m.submit_choice([1])
		else:
			if not m.submit_choice([ally.uid]):
				break
	check(ally.upgrades.any(func(upgrade): return upgrade.name() == "Weakness") and vindi.in_play(),
		"Nuvo Vindi passes Weakness on after a unit with that token is defeated")
	check(kallus.in_play() and m.cards_drawn_this_phase[0] == 1, "Kallus draws when a different unique unit is defeated")
	m = funded_match()
	punishing = add_unit(m, 0, "SHD_137", false)
	enemy = add_unit(m, 1, "SOR_095")
	m.attach_token(enemy, "experience")
	m.defeat(enemy)
	m.pump()
	check(m.submit_choice([1]) and not punishing.exhausted, "Punishing One readies after an upgraded enemy is defeated")
	var podracer := add_unit(m, 0, "LAW_176", false)
	var top: CardInst = m.players[0].deck[0]
	m.discard_from_hand_or_deck(0, top)
	m.pump()
	check(m.submit_choice([1]) and not podracer.exhausted, "Sebulba's Podracer readies after a deck discard")
	enemy = add_unit(m, 1, "HMW_041")
	var rock := put_in_hand(m, "LAW_206")
	m.discard_from_hand_or_deck(0, rock)
	m.pump()
	check(m.submit_choice([enemy.uid]) and enemy.damage == 1, "That's a Rock offers one damage when it is discarded")
	add_unit(m, 0, "SHD_163")
	m.discard_from_hand_or_deck(0, put_in_hand(m, "SOR_095"))
	m.pump()
	check(m.submit_choice([enemy.uid]) and enemy.damage == 3, "Migs reacts to a player's hand discard")


func test_forced_and_followup_attacks() -> void:
	var m := funded_match()
	var ship := add_unit(m, 0, "TWI_079")
	apply_printed_rule(m, "HMW_050", "event")
	check(m.submit_choice([ship.uid]) and ship.zone == "ground" and m.submit_choice([ship.uid])
		and m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage == ship.printed_power() + 2,
		"Low Altitude Combat moves a ship and boosts the ensuing ground attack")
	m = funded_match()
	var first := add_unit(m, 0, "SOR_231")
	var cheap := add_unit(m, 0, "SOR_095")
	var equal := add_unit(m, 0, "SOR_231")
	apply_printed_rule(m, "SEC_006", "action")
	check(m.submit_choice([first.uid]) and m.submit_choice([m.players[1].base.uid])
		and not m.submit_choice([equal.uid]) and m.submit_choice([cheap.uid])
		and m.submit_choice([m.players[1].base.uid]) and first.exhausted and cheap.exhausted,
		"Yularen's second attack must use a different cheaper unit")
	var ally := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "TS26_025", "when_played")
	check(m.submit_choice([ally.uid]) and ally.damage == 1 and m.submit_choice([m.players[1].base.uid]) and ally.exhausted,
		"Fiery Alliance damages the selected ally and attacks with it")


func test_bounce_replays() -> void:
	for spec in [["LAW_093", "when_played"], ["LOF_185", "when_played"], ["SHD_207", "event"]]:
		var m := funded_match()
		var enemy := add_unit(m, 1, "SOR_095")
		var before: int = m.players[1].ready_resources()
		m.players[0].force_token = true
		apply_printed_rule(m, spec[0], spec[1])
		if spec[0] == "LOF_185":
			check(m.submit_choice([1]) and not m.players[0].force_token, "Baylan spends the Force before returning the unit")
		check(m.submit_choice([enemy.uid]) and enemy.zone == "hand" and m.pending.get("player") == 1
			and m.submit_choice([enemy.uid]) and enemy.in_play() and m.players[1].ready_resources() == before,
			"%s offers the returned unit's owner the free replay" % spec[0])
		if spec[0] == "LAW_093":
			check(enemy.shield_count() == 1, "Rio's replay grants Shielded")


func test_force_combat_and_survival() -> void:
	var m := funded_match()
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "HMW_041")
	apply_printed_rule(m, "LOF_043", "event")
	check(m.submit_choice([enemy.uid]) and enemy.zone == "discard" and m.submit_choice([ally.uid]),
		"Plagueis has the opponent choose their loss and grants survival to the chosen ally")
	m.deal_damage(ally, 5, null)
	m.pump()
	check(ally.in_play() and ally.remaining_hp() < 1, "The chosen ally survives having no remaining HP")
	ally.mods.clear()
	m.pump()
	check(ally.zone == "discard", "The ally is defeated after its survival effect expires")
	var chirrut := m._new_inst("SOR_004", 0)
	chirrut.deployed = true
	m.players[0].leader = chirrut
	m._put_in_play(chirrut, "ground")
	m.deal_damage(chirrut, chirrut.max_hp(), null)
	m.pump()
	check(chirrut.in_play(), "Chirrut survives zero HP in the action phase")
	m.phase = "regroup"
	m.pump()
	check(chirrut.zone == "leader", "Chirrut's survival expires at regroup")
	m = funded_match()
	ally = add_unit(m, 0, "SOR_095")
	enemy = add_unit(m, 1, "HMW_041")
	var before: int = m.players[0].hand.size()
	apply_printed_rule(m, "LOF_218", "event")
	check(m.submit_choice([0]) and m.submit_choice([ally.uid]) and m.submit_choice([enemy.uid])
		and ally.exhausted and enemy.exhausted and m.players[0].hand.size() == before + 1,
		"Impossible Escape exhausts the chosen ally to exhaust an enemy and draw")
	m.players[0].force_token = true
	before = m.players[1].hand.size()
	apply_printed_rule(m, "LOF_227", "event")
	check(m.submit_choice([enemy.uid]) and m.submit_choice([1]) and not m.players[0].force_token
		and m.players[1].hand.size() == before, "The Will of the Force makes the returned card's owner discard")


func test_capture_eligibility_cards() -> void:
	var m := funded_match()
	var guard := add_unit(m, 0, "HMW_041")
	var prey := add_unit(m, 1, "TWI_079")
	var strong := add_unit(m, 1, "HMW_041")
	strong.mods.append({"p": 6})
	m.attach_upgrade(m._new_inst("SHD_124", 0), guard)
	m.pump()
	check(not m.submit_choice([strong.uid]) and m.submit_choice([prey.uid]) and prey.zone == "captured",
		"Legal Authority can capture a weaker victim across arenas through its host")
	var l3 := trigger_played_unit_rule(m, "SHD_197", "when_played")
	check(m.submit_choice([]) and l3.shield_count() == 1 and prey.zone == "captured", "L3-37 gains a Shield when declining rescue")
	m.push_ability(l3, l3.abilities_with("when_played")[0])
	m.pump()
	check(m.submit_choice([prey.uid]) and prey.in_play() and l3.shield_count() == 1, "L3-37 can rescue instead of gaining a Shield")
	var mando := add_unit(m, 0, "LAW_052")
	var ready_enemy := add_unit(m, 1, "SOR_095")
	m.attach_upgrade(m._new_inst("SHD_251", 0), mando)
	m.pump()
	check(not m.submit_choice([ready_enemy.uid]) and m.submit_choice([prey.uid]) and prey.flags.get("guard") == mando.uid,
		"The Mandalorian's Rifle enables the named host to capture an exhausted enemy")
	var shuttle := trigger_played_unit_rule(m, "TWI_213", "when_played")
	check(not m.submit_choice([strong.uid]) and m.submit_choice([ready_enemy.uid])
		and ready_enemy.flags.get("guard") == shuttle.uid, "Sanctioner's Shuttle captures a cheap unit with Coordinate active")


func test_card_costs_and_discard_actions() -> void:
	var m := funded_match()
	var decimator := put_in_hand(m, "JTL_138")
	var source := add_unit(m, 0, "SOR_095")
	var before := m.play_cost(0, decimator)
	m.push_frame([{"op": "indirect_damage", "n": 1}], {"ctl": 0, "src": source.uid})
	m.pump()
	check(m.players[1].base.damage == 1 and m.play_cost(0, decimator) == before - 1,
		"Decimator discounts after indirect damage lands")
	var fennec := apply_printed_rule(m, "SHD_016", "action", true)
	var expensive := put_in_hand(m, "HMW_041")
	check(not m.submit_choice([expensive.uid]) and m.submit_choice([decimator.uid])
		and decimator.in_play() and decimator.has_kw("ambush") and fennec.is_leader(), "Fennec plays an eligible unit with Ambush")
	if not m.pending.is_empty():
		m.submit_choice([0])
	var tradition := put_in_hand(m, "SHD_038")
	m.discard_from_hand_or_deck(0, tradition)
	var enemy := add_unit(m, 1, "SOR_095")
	var bravado := put_in_hand(m, "SHD_182")
	var ability := {"a": "ability", "uid": tradition.uid, "idx": 0}
	var cost := m.play_cost(0, bravado)
	check(ability not in m.legal_actions(0), "Brutal Traditions is unavailable before an enemy unit is defeated")
	m.deal_damage(enemy, 4, source)
	m.pump()
	check(m.play_cost(0, bravado) == cost - 2, "Bravado costs two less after your unit defeats an enemy")
	check(m.do_action(ability) and m.submit_choice([tradition.uid]) and m.submit_choice([source.uid]) and tradition.attached_to == source,
		"Brutal Traditions can be played from discard through its action")
	m.active = 0
	check(ability not in m.legal_actions(0), "Brutal Traditions' discard action is unavailable while attached")
	var silencer := put_in_hand(m, "SHD_135")
	m.discard_from_hand_or_deck(0, silencer)
	m.pump()
	check(m.do_action({"a": "ability", "uid": silencer.uid, "idx": 0}) and m.submit_choice([silencer.uid])
		and silencer.in_play(), "Kylo's Silencer can replay after being discarded from the hand")
	m.active = 0
	check({"a": "ability", "uid": silencer.uid, "idx": 0} not in m.legal_actions(0),
		"Kylo's Silencer cannot repeat its discard action while in play")


func test_aspect_penalty_and_tokens() -> void:
	var m := blank_match()
	var rey := put_in_hand(m, "SHD_046")
	var kylo := put_in_hand(m, "SHD_141")
	var leader: CardInst = m.players[0].leader
	leader.data = leader.data.merged({"aspects": []}, true)
	var rey_cost := m.play_cost(0, rey)
	var kylo_cost := m.play_cost(0, kylo)
	var kylo_unit := add_unit(m, 0, "LOF_229")
	check(m.play_cost(0, rey) == rey_cost - 2, "Rey ignores her Heroism penalty while controlling Kylo")
	add_unit(m, 0, "LAW_149")
	check(m.play_cost(0, kylo) == kylo_cost - 2, "Kylo ignores his Villainy penalty while controlling Rey")
	kylo_unit.damage = 2
	apply_printed_rule(m, "SHD_046", "on_attack")
	check(m.submit_choice([kylo_unit.uid]) and kylo_unit.damage == 0 and kylo_unit.shield_count() == 1,
		"Rey heals and shields a non-Heroism target")
	var ally := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "SHD_141", "on_attack")
	check(m.submit_choice([ally.uid]) and ally.power() == 6 and ally.upgrades.size() == 1,
		"Kylo buffs a non-Villainy target and grants one Experience")
	var enemy := add_unit(m, 1, "HMW_041")
	enemy.damage = 2
	apply_printed_rule(m, "HMW_015", "action")
	check(m.submit_choice([enemy.uid]) and enemy.damage == 1 and enemy.upgrades.any(func(upgrade): return upgrade.name() == "Weakness"),
		"Bossk heals an enemy and gives that same enemy Weakness")
	apply_printed_rule(m, "HMW_015", "on_attack", true)
	check(m.submit_choice([enemy.uid]) and enemy.damage == 3, "Bossk can damage a unit with a token upgrade")
	m.exhaust(ally, true)
	for keyword in ["raid", "grit", "saboteur"]:
		ally.mods.append({"kw": keyword, "v": 1, "dur": "phase"})
	m.attach_upgrade(m._new_inst("TS26_022", 0), ally)
	m.pump()
	check(not ally.exhausted and ally.has_kw("sentinel"), "The Darksaber grants Sentinel and readies its host at four keywords")


func test_separate_choice_cards() -> void:
	var m := blank_match()
	m.players[0].hand.clear()
	var hand_before: int = m.players[1].hand.size()
	apply_printed_rule(m, "JTL_154", "when_played")
	check(m.submit_choice([1]) and m.pending.get("player") == 1
		and m.submit_choice([m.pending["options"][0]]) and m.submit_choice([m.pending["options"][0]])
		and m.players[1].hand.size() == hand_before - 2, "Profundity makes the selected player discard again if they still have more cards")
	var ally := add_unit(m, 0, "TWI_079")
	apply_printed_rule(m, "TS26_038", "when_played")
	check(m.pending.is_empty(), "The Solar Sailer requires a base to have healed")
	m.players[1].base.damage = 2
	m.heal(m.players[1].base, 1)
	apply_printed_rule(m, "TS26_038", "on_attack")
	check(m.submit_choice([ally.uid]) and ally.upgrades.size() == 1, "The Solar Sailer grants Experience after a base heals")
	var enemy := add_unit(m, 1, "HMW_041")
	var namesake := add_unit(m, 1, "HMW_041")
	var third := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "TWI_055", "event")
	check(m.submit_choice([enemy.uid]) and not m.submit_choice([enemy.uid]) and m.submit_choice([namesake.uid])
		and enemy.power() == 3 and namesake.power() == 3, "Equalize can weaken a second unit when outnumbered")
	apply_printed_rule(m, "TWI_151", "on_attack")
	check(m.submit_choice([enemy.uid]) and enemy.damage == 2 and namesake.damage == 2 and third.damage == 0,
		"Resolute damages the target and every enemy namesake")


func test_choice_players_and_consequences() -> void:
	var m := funded_match()
	var friendly := add_unit(m, 0, "HMW_041")
	var enemy := add_unit(m, 1, "HMW_041")
	apply_printed_rule(m, "HMW_051", "when_played")
	check(m.submit_choice([enemy.uid]) and m.pending.get("player") == 1
		and m.submit_choice([friendly.uid]) and m.pending.get("player") == 0 and m.submit_choice([enemy.uid])
		and friendly.damage == 3 and enemy.damage == 6, "Third Sister passes each optional damage choice to the previous target's controller")
	apply_printed_rule(m, "LOF_015", "on_attack", true)
	check(m.pending.get("player") == 1 and m.submit_choice([enemy.uid]) and enemy.exhausted, "Cal lets the opponent choose their ready unit to exhaust")
	var hand_before: int = m.players[0].hand.size()
	apply_printed_rule(m, "SEC_010", "action")
	check(m.submit_choice([enemy.uid]) and m.pending.get("player") == 1 and m.submit_choice([0])
		and m.players[0].hand.size() == hand_before + 1 and enemy.damage == 6, "Dedra draws when the target's controller declines damage")
	var thrawn := add_unit(m, 0, "SEC_193", false)
	m.push_ability(thrawn, thrawn.abilities_with("when_played")[0])
	m.pump()
	check(m.pending.get("player") == 1 and m.submit_choice([enemy.uid]) and enemy.zone == "captured" and thrawn.exhausted,
		"Thrawn captures the opponent's chosen unit and only readies if they decline")
	var enemy_hand: int = m.players[1].hand.size()
	var victim := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "TS26_033", "event")
	check(m.pending.get("player") == 1 and m.submit_choice([m.pending["options"][0]]) and m.submit_choice([victim.uid])
		and m.players[1].hand.size() == enemy_hand - 1 and victim.zone == "discard",
		"Kouhun Assassination debuffs a non-Vehicle when the opponent discards")
	m.players[1].base.damage = 6
	apply_printed_rule(m, "TS26_051", "when_played")
	check(m.pending.get("player") == 1 and m.submit_choice([1]) and m.submit_choice([friendly.uid])
		and m.players[1].base.damage == 1 and friendly.upgrades.size() == 2,
		"Lom Pyke grants two Experience after the opponent chooses to heal")
	apply_printed_rule(m, "TWI_222", "event")
	check(m.pending.get("player") == 1 and m.submit_choice([0])
		and m.players[0].units.filter(func(unit): return unit.is_token and unit.has_trait("droid")).size() == 2,
		"Political Pressure creates two Battle Droids when the opponent keeps their hand")


func test_damage_accounting() -> void:
	var m := funded_match()
	var friendly := add_unit(m, 0, "SOR_095")
	friendly.mods.append({"h": 10})
	var enemy := add_unit(m, 1, "HMW_041")
	var discarded: CardInst = m.players[1].hand[0]
	apply_printed_rule(m, "ASH_148", "when_played")
	check(m.submit_choice([discarded.uid]) and m.submit_choice([enemy.uid]) and m.submit_choice([friendly.uid])
		and enemy.damage == 1 and friendly.damage == 1, "Ninth Sister divides damage from the discarded card's cost")
	m.players[0].base.damage = 7
	apply_printed_rule(m, "ASH_179", "on_attack")
	check(m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage == 1, "Rancor uses complete groups of five damage on its own base")
	enemy.mods.append({"h": 10})
	apply_printed_rule(m, "ASH_179", "when_played")
	check(m.submit_choice([enemy.uid]) and enemy.damage == 11 and m.players[0].base.damage == 12,
		"Rancor damages its own base and hits the same surviving unit twice")
	var kelnacca := trigger_played_unit_rule(m, "HMW_036", "when_played")
	var enemy_two := add_unit(m, 1, "SOR_095")
	enemy_two.mods.append({"h": 10})
	check(m.submit_choice([7]) and m.submit_choice([enemy_two.uid]) and m.submit_choice([enemy.uid])
		and enemy_two.damage == kelnacca.power() and enemy.damage == 11 + kelnacca.power(),
		"Kelnacca deals two separate hits after paying seven resources")
	apply_printed_rule(m, "LAW_102", "event")
	check(m.submit_choice([friendly.uid]) and m.submit_choice([4]) and friendly.damage == 5 and m.players[0].base.damage == 8,
		"Choke on Aspirations heals only the damage its chosen ally survived")
	m.attach_token(friendly, "shield")
	apply_printed_rule(m, "SEC_169", "when_played")
	check(m.submit_choice([friendly.uid, enemy_two.uid]) and friendly.shield_count() == 0 and m.players[0].base.damage == 10,
		"AAT Incinerator hits its base when the only friendly damage was prevented")
	apply_printed_rule(m, "TS26_019", "when_played")
	check(m.players[0].base.damage == 9 and m.players[1].base.damage == 2, "Coleman Trebor heals one after damaging the enemy base")
	var hand_before: int = m.players[0].hand.size()
	apply_printed_rule(m, "TS26_046", "event")
	check(m.submit_choice([friendly.uid, enemy_two.uid]) and friendly.shield_count() == 1
		and enemy_two.shield_count() == 1 and m.players[0].hand.size() == hand_before + 1,
		"Secret Marriage draws when it actually gives the enemy a Shield")
	m = funded_match()
	enemy = add_unit(m, 1, "HMW_041")
	var latts := trigger_played_unit_rule(m, "LAW_039", "when_played")
	check(m.submit_choice([1]) and m.submit_choice([enemy.uid]) and latts.upgrades.size() == 1
		and enemy.damage == latts.printed_power() + 1, "Latts can gain Experience before dealing damage equal to her resulting power")
	m = funded_match()
	var targets: Array[CardInst] = []
	for index in 4:
		targets.append(add_unit(m, index % 2, "HMW_041"))
	apply_printed_rule(m, "TWI_156", "event")
	check(m.submit_choice([targets[0].uid]) and not m.submit_choice([targets[0].uid])
		and m.submit_choice([targets[1].uid]) and m.submit_choice([targets[2].uid]) and m.submit_choice([targets[3].uid])
		and targets.map(func(unit): return unit.damage) == [4, 3, 2, 1], "Unlimited Power assigns decreasing damage to four distinct units")


func test_mill_reveal_and_discard() -> void:
	var m := blank_match()
	var reveal := put_in_hand(m, "HMW_041")
	var right_cost := add_unit(m, 1, "HMW_041")
	var wrong_cost := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "ASH_132", "when_played")
	check(m.submit_choice([reveal.uid]) and m.submit_choice([]) and not m.submit_choice([wrong_cost.uid])
		and m.submit_choice([right_cost.uid]) and right_cost.damage == 3 and reveal.zone == "hand",
		"Queen Soruna reveals without discarding and only damages an equal-cost unit")
	m.discard_from_hand_or_deck(0, reveal)
	m.players[0].base.damage = 5
	apply_printed_rule(m, "ASH_133", "on_attack")
	check(m.submit_choice([reveal.uid]) and m.submit_choice([0]) and m.players[0].deck.back() == reveal
		and m.players[0].base.damage == 2, "Trask Walker can place a chosen unit on the bottom to heal")
	var counts: Array[int] = [m.players[0].deck.size(), m.players[1].deck.size()]
	for side in 2:
		var odd := m._new_inst("TWI_240", side)
		odd.zone = "deck"
		m.players[side].deck.push_front(odd)
	apply_printed_rule(m, "JTL_208", "event")
	check(m.submit_choice([right_cost.uid]) and right_cost.damage == 5
		and m.players[0].deck.size() == counts[0] - 2 and m.players[1].deck.size() == counts[1] - 2,
		"Never Tell Me the Odds mills both decks and counts odd costs from both")
	apply_printed_rule(m, "LAW_011", "on_attack", true)
	check(m.submit_choice(m.players[0].hand.slice(0, 2).map(func(card): return card.uid))
		and m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage == 2,
		"Darth Vader damages a base for the exact number of cards discarded")
	apply_printed_rule(m, "TWI_004", "action")
	check(m.pending.is_empty(), "Yoda's action requires a prior unit departure")
	m.defeat(add_unit(m, 0, "SOR_095"))
	var hand_before: int = m.players[0].hand.size()
	apply_printed_rule(m, "TWI_004", "action")
	var moved: CardInst = m.players[0].hand.back()
	check(m.submit_choice([moved.uid]) and m.submit_choice([1]) and m.players[0].deck.back() == moved
		and m.players[0].hand.size() == hand_before, "Yoda draws and allows the chosen card to be put on the bottom")
	apply_printed_rule(m, "TWI_004", "when_deployed", true)
	check(m.submit_choice([1]) and not m.submit_choice([right_cost.uid]) and m.submit_choice([wrong_cost.uid])
		and wrong_cost.zone == "discard", "Deployed Yoda uses the milled card to limit an enemy defeat")


func test_deck_battle_and_captures() -> void:
	var m := funded_match()
	var food := add_unit(m, 0, "ASH_068")
	var beast := put_in_hand(m, "SOR_164")
	apply_printed_rule(m, "HMW_099", "event")
	check(m.submit_choice([food.uid]) and food.zone == "discard" and m.submit_choice([beast.uid]) and beast.in_play()
		and m.players[0].ready_resources() == 14, "Always a Bigger Fish defeats a Creature to play one costing up to three more")
	var maul := add_unit(m, 0, "TWI_135")
	var enemy := add_unit(m, 1, "SOR_095")
	var saber := m._new_inst("LOF_140", 0)
	m.attach_upgrade(saber, maul)
	m.pump()
	check(m.submit_choice([1]) and m.pending.get("options") == [enemy.uid]
		and m.submit_choice([enemy.uid]) and maul.exhausted and enemy.zone == "discard"
		and m.players[1].base.damage > 0, "Maul's Lightsaber grants a unit-only Overwhelm attack")
	m = funded_match()
	var dryden := add_unit(m, 0, "SEC_137")
	var power := dryden.power(true)
	m.begin_attack(dryden, m.players[1].base)
	m.pump()
	check(m.submit_choice([1]) and m.players[1].base.damage == power * 2 and dryden.flags.get("skip_regroup_ready", false),
		"Dryden doubles attack power in exchange for skipping the next regroup ready")
	var bounty_hunter := add_unit(m, 0, "SOR_179")
	enemy = add_unit(m, 1, "SOR_095")
	var enemy_two := add_unit(m, 1, "TWI_079")
	apply_printed_rule(m, "SEC_212", "when_played")
	check(m.submit_choice([enemy_two.uid]) and m.submit_choice([bounty_hunter.uid])
		and bounty_hunter.flags.get("guard") == enemy_two.uid, "Libertine makes an enemy unit capture your chosen non-leader")
	bounty_hunter = add_unit(m, 0, "SOR_179")
	apply_printed_rule(m, "SHD_232", "event")
	check(m.submit_choice([bounty_hunter.uid]) and m.submit_choice([enemy.uid])
		and enemy.flags.get("guard") == bounty_hunter.uid and bounty_hunter.shield_count() == 1,
		"Relentless Pursuit shields a Bounty Hunter after it captures a cheap enemy")
	apply_printed_rule(m, "SHD_002", "when_deployed", true)
	check(dryden.damage == floori(dryden.max_hp() / 2.0) and enemy_two.damage == floori(enemy_two.max_hp() / 2.0),
		"Qi'ra heals units then deals half of each unit's own HP")
	var jabba := apply_printed_rule(m, "SHD_006", "action")
	check(m.submit_choice([enemy_two.uid]) and enemy_two.abilities_with("bounty").size() == 1 and jabba.is_leader(),
		"Jabba gives the chosen unit the temporary Bounty")
	m.defeat(enemy_two)
	m.pump()
	check(m.play_cost(0, m._new_inst("SOR_095", 0)) == 1, "Jabba's Bounty discounts the collector's next unit")
	var prior := add_unit(m, 1, "SOR_095")
	var unmarked := add_unit(m, 1, "SOR_095")
	m.begin_attack(prior, m.players[0].base)
	m.pump()
	apply_printed_rule(m, "SHD_106", "event")
	check(m.submit_choice([dryden.uid]) and prior.zone == "captured" and unmarked.in_play(),
		"Rule with Respect captures only enemies that attacked your base")
	var expensive := add_unit(m, 1, "HMW_041")
	var osi := add_unit(m, 0, "TWI_115")
	m.push_ability(osi, osi.abilities_with("when_played")[0], {"resources_paid": 3})
	m.pump()
	check(not m.submit_choice([expensive.uid]) and m.submit_choice([unmarked.uid])
		and unmarked.flags.get("guard") == osi.uid, "Osi captures only a ground unit affordable with the resources paid")


func test_unit_pairs_and_board_resets() -> void:
	for id in ["LAW_170", "SHD_132"]:
		var m := funded_match()
		var cheap := add_unit(m, 0, "SOR_095")
		var expensive := add_unit(m, 1, "HMW_041")
		apply_printed_rule(m, id, "event")
		check(m.submit_choice([cheap.uid]) and m.submit_choice([expensive.uid])
			and cheap.controller == 1 and expensive.controller == 0
			and m.players[1].credits == (4 if id == "LAW_170" else 0), "%s swaps both units and awards credits only if printed" % id)
	var reset := funded_match()
	var first := add_unit(reset, 0, "SOR_095")
	var second := add_unit(reset, 1, "SOR_095")
	var remaining := add_unit(reset, 1, "HMW_041")
	apply_printed_rule(reset, "LOF_177", "event")
	check(reset.submit_choice([first.uid]) and reset.pending.get("player") == 1 and reset.submit_choice([second.uid])
		and first.damage == 0 and second.damage == 0 and remaining.damage == 3, "Time of Crisis spares each player's selected unit")
	apply_printed_rule(reset, "TWI_238", "event")
	check(reset.submit_choice([first.uid]) and reset.pending.get("player") == 1 and reset.submit_choice([second.uid])
		and first.zone == "discard" and second.zone == "discard" and remaining.in_play(), "Merciless Contest defeats both selected units")
	first = add_unit(reset, 0, "SOR_095")
	second = add_unit(reset, 1, "SOR_095")
	apply_printed_rule(reset, "LAW_096", "event")
	check(reset.submit_choice([first.uid]) and reset.pending.get("player") == 1 and reset.submit_choice([second.uid])
		and first.zone == "hand" and second.zone == "hand" and remaining.zone == "discard", "Rhydonium Detonation lets each player save one")
	add_unit(reset, 0, "SOR_095")
	add_unit(reset, 1, "SOR_095")
	add_unit(reset, 1, "SOR_095")
	apply_printed_rule(reset, "LAW_044", "event")
	check(reset.all_units().is_empty() and reset.players[1].base.damage == 2 and reset.players[0].base.damage == 0,
		"Single Reactor Ignition counts enemy defeats only")


func test_exhaustion_and_cost_choices() -> void:
	var m := funded_match()
	var friendly := add_unit(m, 0, "HMW_041")
	var enemy := add_unit(m, 1, "SOR_095")
	var second := add_unit(m, 1, "SOR_095")
	var ship := add_unit(m, 1, "TWI_079", false)
	apply_printed_rule(m, "ASH_231", "event")
	check(m.submit_choice([friendly.uid]) and m.submit_choice([enemy.uid]) and m.submit_choice([friendly.uid])
		and friendly.exhausted and enemy.exhausted and friendly.upgrades.size() == 2,
		"Diplomatic Pageantry rewards successfully exhausting a friendly and an enemy unit")
	m.exhaust(friendly, false)
	m.exhaust(enemy, false)
	apply_printed_rule(m, "LAW_226", "event")
	check(m.submit_choice([friendly.uid]) and not m.submit_choice([ship.uid])
		and m.submit_choice([enemy.uid, second.uid]) and enemy.exhausted and second.exhausted,
		"Secret Battle of Pretend exhausts enemies in the same arena based on distinct aspects")
	ship.mods.append({"p": -4})
	apply_printed_rule(m, "JTL_194", "event")
	check(m.submit_choice([ship.uid]) and m.submit_choice([1]) and ship.zone == "hand", "Heartless Tactics can return the already exhausted zero-power unit")
	ship = add_unit(m, 1, "TWI_079", false)
	apply_printed_rule(m, "JTL_235", "event")
	check(m.submit_choice([ship.uid]) and ship.controller == 0 and not ship.exhausted and m.next_regroup_effects.size() == 1,
		"Commandeer readies the stolen Vehicle and schedules its return")
	m.push_frame(m.next_regroup_effects[0]["effects"], m.next_regroup_effects[0]["context"])
	m.next_regroup_effects.clear()
	m.pump()
	check(ship.zone == "hand" and m.players[1].hand.has(ship), "Commandeer returns the Vehicle to its owner")
	add_unit(m, 0, "SOR_061")
	apply_printed_rule(m, "SOR_138", "event")
	check(m.submit_choice([friendly.uid]) and friendly.abilities().is_empty() and m.submit_choice([2]) and friendly.damage == 4,
		"Force Lightning blanks the target and deals twice the resources paid")
	m.exhaust(enemy, false)
	var resource: CardInst = m.players[1].resources[0]
	apply_printed_rule(m, "TWI_185", "when_played")
	check(m.submit_choice([enemy.uid]) and enemy.exhausted, "Ziro can exhaust an opponent's unit")
	apply_printed_rule(m, "TWI_185", "on_attack")
	check(m.submit_choice([resource.uid]) and resource.exhausted, "Ziro can exhaust an opponent's resource")
	var separatist := add_unit(m, 0, "TWI_079")
	apply_printed_rule(m, "TWI_234", "on_attack")
	check(m.submit_choice([separatist.uid]) and separatist.exhausted and m.players[1].base.damage == 1,
		"The Invisible Hand pings the defending base for each Separatist exhausted")
	var own_resource: CardInst = m.players[0].resources[0]
	friendly.mods.append({"h": 10})
	apply_printed_rule(m, "TWI_177", "event")
	check(m.submit_choice([own_resource.uid]), "Guerilla Insurgency defeats your selected resource")
	if m.pending.get("kind") == "hand":
		m.submit_choice(m.pending["options"].slice(0, 2))
	check(m.pending.get("player") == 1 and m.submit_choice([resource.uid])
		and m.submit_choice(m.pending["options"].slice(0, 2)) and own_resource.zone == "discard" and resource.zone == "discard"
		and friendly.damage == 8 and separatist.damage == 0, "Guerilla Insurgency makes both players discard, then damages ground units only")


func test_upgrade_moves() -> void:
	var m := funded_match()
	var corvus := trigger_played_unit_rule(m, "JTL_038", "when_played")
	check(m.pending.is_empty(), "Corvus may enter without a friendly Pilot available")
	var pilot := add_unit(m, 0, "JTL_108")
	m.push_ability(corvus, corvus.abilities_with("when_played")[0])
	m.pump()
	check(m.submit_choice([pilot.uid]) and m.submit_choice([corvus.uid]) and pilot.attached_to == corvus,
		"Corvus can attach an existing friendly Pilot unit without playing it again")
	var hand_size: int = m.players[0].hand.size()
	apply_printed_rule(m, "JTL_126", "event")
	check(m.submit_choice([pilot.uid]) and pilot.zone == "ground" and pilot.exhausted and pilot.attached_to == null
		and m.players[0].hand.size() == hand_size + 1, "Eject detaches a Pilot to ground exhausted and draws")
	for row in [["JTL_056", "on_attack", true, false], ["JTL_242", "when_defeated", true, true],
			["LOF_248", "when_played", false, false], ["SHD_064", "on_attack", false, false], ["SHD_077", "event", true, false]]:
		m = funded_match()
		var enemy_upgrade: bool = row[2]
		var host := add_unit(m, int(enemy_upgrade), "SOR_095")
		var destination := add_unit(m, 0, "SOR_095")
		var upgrade: CardInst
		if row[3]:
			upgrade = m.attach_token(host, "experience")
		else:
			upgrade = m._new_inst("TWI_122", host.controller)
			m.attach_upgrade(upgrade, host)
		apply_printed_rule(m, row[0], row[1])
		check(m.submit_choice([upgrade.uid]) and m.submit_choice([destination.uid])
			and not host.upgrades.has(upgrade) and upgrade.attached_to == destination
			and destination.upgrades.count(upgrade) == 1 and upgrade.controller == 0,
			"%s moves the upgrade to the selected eligible host exactly once" % row[0])
	m = funded_match()
	var lander := add_unit(m, 0, "JTL_070")
	var drop := m.attach_token(lander, "shield")
	var ship := add_unit(m, 0, "TWI_079")
	var non_vehicle := add_unit(m, 0, "SOR_095")
	m.push_ability(lander, lander.abilities_with("attack_complete")[0])
	m.pump()
	check(m.submit_choice([drop.uid]) and not m.submit_choice([non_vehicle.uid]) and m.submit_choice([ship.uid])
		and drop.attached_to == ship, "U-Wing Lander only moves its own upgrade to another friendly Vehicle")


func test_dynamic_prices() -> void:
	var m := blank_match()
	var saber := put_in_hand(m, "SHD_126")
	var mando := add_unit(m, 0, "SHD_049")
	var marine := add_unit(m, 0, "SOR_095")
	check(m.play_cost(0, saber, false, {"target": mando}) == saber.cost()
		and m.play_cost(0, saber, false, {"target": marine}) == saber.cost() + 2,
		"The Darksaber ignores its aspect penalty on a Mandalorian")
	var grievous := add_unit(m, 0, "TWI_034")
	var wheel := put_in_hand(m, "TWI_236")
	check(m.play_cost(0, wheel, false, {"target": grievous}) + 2 == m.play_cost(0, wheel, false, {"target": marine}),
		"Grievous's Wheel Bike discounts exactly two on Grievous")
	var lightsaber := put_in_hand(m, "SOR_136")
	check(m.play_cost(0, lightsaber, false, {"target": grievous}) == lightsaber.cost(),
		"Grievous waives a Lightsaber upgrade's aspect penalties")
	for index in 4:
		m.attach_upgrade(m._new_inst("SOR_136", 0), grievous)
	m.pump()
	for index in 4:
		add_unit(m, 1, "SOR_095")
	m.push_ability(grievous, grievous.abilities_with("on_attack")[0])
	m.pump()
	check(m.pending.get("min") == 4 and m.submit_choice(m.pending["options"].duplicate()) and m.players[1].units.is_empty(),
		"Four Lightsabers let Grievous defeat four enemy units")
	m = funded_match()
	var carrier := put_in_hand(m, "TWI_098")
	add_unit(m, 1, "SOR_095")
	add_unit(m, 1, "TWI_079")
	check(m.play_cost(0, carrier) == carrier.cost() - 2 and carrier.has_kw("sentinel"),
		"Republic Defense Carrier discounts for opponent units and keeps Sentinel")
	var base: CardInst = m.players[0].base
	base.data = base.data.merged({"traits": ["kashyyyk"]}, true)
	add_unit(m, 0, "HMW_145")
	for cost in [4, 3, 2, 5]:
		var purchase := put_in_hand(m, "SOR_164")
		check(m.play_cost(0, purchase) == cost - 1, "Origin Tree Shyyyo applies the correct ordinal discount")
		m._play_card(0, purchase, false)
		m.pump()


func test_phase_conditions() -> void:
	var m := funded_match()
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "HMW_041")
	apply_printed_rule(m, "ASH_039", "when_played")
	check(m.pending.is_empty(), "Baylan needs enemy base damage or a friendly upgrade defeat")
	m.deal_damage(m.players[1].base, 1, ally)
	m.defeat(m.attach_token(ally, "shield"))
	apply_printed_rule(m, "ASH_039", "when_played")
	check(m.submit_choice([ally.uid]) and m.submit_choice([enemy.uid]) and ally.upgrades.size() == 1 and enemy.exhausted,
		"Baylan resolves both eligible effects independently")
	m.players[0].base.damage = 2
	apply_printed_rule(m, "HMW_005", "action")
	check(m.submit_choice([enemy.uid]) and m.submit_choice([m.players[0].base.uid])
		and enemy.damage == 1 and m.players[0].base.damage == 1, "Jar Jar damages and heals after giving a token upgrade")
	var gree := add_unit(m, 0, "HMW_138")
	var command := m._new_inst("TWI_122", 0)
	command.data = command.data.merged({"aspects": ["command", "command"]}, true)
	var before := gree.kw("raid")
	m.attach_upgrade(command, ally)
	check(gree.kw("raid") == 4 and before < 4, "Gree counts Command icons on units and upgrades")
	m.exhaust(ally)
	apply_printed_rule(m, "JTL_178", "event")
	check(m.submit_choice([enemy.uid]) and m.submit_choice([ally.uid]) and not ally.exhausted and not enemy.exhausted,
		"Face Off readies both units in the same arena before initiative is taken")
	m.tokens_claimed["initiative"] = 0
	apply_printed_rule(m, "JTL_178", "event")
	check(m.pending.is_empty(), "Face Off has no choice after initiative is taken")
	var event := put_in_hand(m, "SEC_053")
	check(m.card_play_prohibited(0, event), "One in a Million is unavailable from hand")
	var ready: int = m.players[0].ready_resources()
	enemy.mods.append({"p": ready - enemy.power(), "h": ready - enemy.remaining_hp()})
	apply_printed_rule(m, "SEC_053", "event")
	check(m.submit_choice([enemy.uid]) and enemy.zone == "discard", "One in a Million matches both stats to ready resources")
	apply_printed_rule(m, "SEC_126", "event")
	check(m.card_play_prohibited(1, m._new_inst("SOR_245", 1)), "Trade Route Taxation bans opponent events when outnumbered")
	m.phase_serial += 1
	check(not m.card_play_prohibited(1, m._new_inst("SOR_245", 1)), "The event ban expires at phase change")
	var small := add_unit(m, 1, "SOR_095")
	small.damage = 2
	var nihilus := trigger_played_unit_rule(m, "SEC_244", "when_played")
	check(m.pending.get("options") == [small.uid] and m.submit_choice([small.uid]) and small.zone == "discard"
		and nihilus.upgrades.size() == 1, "Nihilus damages the lowest-HP other unit and gains Experience for a non-Vehicle")


func test_bounties_and_tokens() -> void:
	var m := funded_match()
	var unit := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	var shield := m.attach_token(unit, "shield")
	apply_printed_rule(m, "HMW_057", "when_played")
	check(m.submit_choice([shield.uid]) and unit.shield_count() == 2, "Boss Lyonie makes a copy of the chosen token on its host")
	apply_printed_rule(m, "HMW_058", "event")
	check(m.submit_choice([1]) and m.pending.get("player") == 1 and m.submit_choice([enemy.uid])
		and m.pending.get("player") == 0 and m.submit_choice([1]) and enemy.zone == "discard"
		and m.players[1].units.any(func(card): return card.is_token and card.has_trait("creature")),
		"Mysterious Disappearance lets the player choose a victim and grants that player a Beast")
	for i in 3:
		m.move_to_resources(1, m.players[1].deck[0])
	apply_printed_rule(m, "JTL_130", "event")
	check(m.players[0].units.filter(func(card): return card.is_token and card.zone == "space" and card.has_kw("sentinel")).size() == 2,
		"Timely Reinforcements grants Sentinel to the two X-Wings made from five opposing resources")
	for row in [["SHD_033", false], ["SHD_165", true]]:
		m = funded_match()
		var hunted := add_unit(m, 1, row[0])
		check(hunted.abilities_with("bounty").is_empty(), "The conditional Bounty is absent while ready")
		m.exhaust(hunted)
		m.players[0].base.damage = 7
		m.defeat(hunted)
		m.pump()
		if row[1]:
			check(m.players[0].base.damage == 2, "Exhausted hunter's Bounty heals the collector's base")
		else:
			check(m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage == 5, "Exhausted Synara's Bounty deals five damage")
	m = funded_match()
	var unique := add_unit(m, 1, "HMW_041")
	m.attach_upgrade(m._new_inst("SHD_071", 0), unique)
	m.players[0].base.damage = 8
	m.defeat(unique)
	m.pump()
	check(m.submit_choice([m.players[0].base.uid]) and m.players[0].base.damage == 2, "Top Target's Bounty heals six from a unique host")
	var common := add_unit(m, 1, "SOR_095")
	m.attach_upgrade(m._new_inst("SHD_173", 0), common)
	apply_printed_rule(m, "SHD_206", "event")
	check(m.submit_choice([common.uid]) and common.zone == "hand" and m.submit_choice([m.players[1].base.uid])
		and m.players[1].base.damage == 2, "Spare the Target collects the non-unique host's Guild Target Bounty while returning it")
	unit = add_unit(m, 0, "SOR_095")
	shield = m.attach_token(unit, "shield")
	m.attach_upgrade(m._new_inst("SHD_225", 0), unit)
	m.pump()
	check(unit.shield_count() == 2 and m.next_regroup_effects.size() == 1, "Jetpack creates one temporary Shield")
	m.push_frame(m.next_regroup_effects[0]["effects"], m.next_regroup_effects[0]["context"])
	m.next_regroup_effects.clear()
	m.pump()
	check(unit.shield_count() == 1 and shield.attached_to == unit, "Jetpack removes its own Shield and preserves the earlier Shield")
	m = funded_match()
	unit = add_unit(m, 0, "HMW_041")
	enemy = add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "TWI_227", "event")
	check(m.submit_choice([unit.uid]) and m.submit_choice([enemy.uid]) and enemy.zone == "captured"
		and m.players[0].units.filter(func(card): return card.is_token and card.has_trait("droid")).size() == 2,
		"Prisoner of War makes two Droid tokens after capturing a cheaper non-Vehicle")
	var droid: CardInst = m.players[0].units[1]
	var roger := m._new_inst("TWI_069", 0)
	m.attach_upgrade(roger, droid)
	var spare: CardInst = m.players[0].units[2]
	m.defeat(droid)
	m.pump()
	check(m.submit_choice([spare.uid]) and roger.attached_to == spare and roger.zone == "upgrade",
		"Roger Roger reattaches to a surviving Battle Droid after being defeated")


func test_trigger_sources_and_cost_limits() -> void:
	var m := funded_match()
	var keeper := add_unit(m, 0, "ASH_032")
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "HMW_041")
	m.deal_damage(ally, 1, enemy)
	m.pump()
	check(m.submit_choice([m.players[0].base.uid, m.players[1].base.uid])
		and m.players[0].base.damage == 1 and m.players[1].base.damage == 1, "Rancor Keeper can damage both bases when an ally survives")
	m.deal_damage(ally, 1, keeper)
	m.pump()
	check(m.pending.is_empty(), "Rancor Keeper only uses its ability once in a round")
	var razor := add_unit(m, 0, "JTL_223")
	var low := add_unit(m, 1, "SOR_095")
	var pricey := add_unit(m, 1, "SOR_164", false)
	var other_pricey := add_unit(m, 1, "SOR_164")
	m.attach_upgrade(m._new_inst("JTL_108", 0), razor)
	m.pump()
	check(low.uid in m.pending.get("options", []) and not m.submit_choice([other_pricey.uid])
		and m.submit_choice([pricey.uid]) and pricey.zone == "hand",
		"Razor Crest's Pilot trigger can bounce an exhausted cost-four unit")
	m = funded_match()
	add_unit(m, 0, "SHD_133")
	ally = add_unit(m, 0, "SOR_095")
	var upgrade := put_in_hand(m, "TWI_122")
	m._play_card(0, upgrade, false, {"target": ally})
	m.pump()
	check(m.submit_choice([1]) and ally.damage == 1, "Dengar can ping the unit a friendly upgrade was played on")
	add_unit(m, 0, "SHD_172")
	var expensive := m._new_inst("HMW_041", 1)
	m._on_card_played(1, expensive, false, false)
	m.pump()
	check(m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage == expensive.cost(),
		"Krayt Dragon damages the opponent's base for the cost of their played card")
	add_unit(m, 0, "SHD_217")
	var victim := add_unit(m, 1, "SOR_095")
	var played := put_in_hand(m, "SOR_136")
	m._on_card_played(0, played, false, false)
	m.pump()
	check(m.submit_choice([victim.uid]) and victim.exhausted, "Tobias Beckett exhausts a unit capped by the non-unit card's cost")
	var toro := add_unit(m, 0, "SHD_239", false)
	var hunter := add_unit(m, 0, "SOR_179")
	m._on_card_played(0, hunter, false, false)
	m.pump()
	check(m.submit_choice([1]) and hunter.damage == 1 and not toro.exhausted, "Toro pings the Bounty Hunter played to ready himself")
	m = funded_match()
	ally = add_unit(m, 0, "SOR_095", false)
	enemy = add_unit(m, 1, "SOR_095", false)
	m.attach_upgrade(m._new_inst("TS26_063", 0), ally)
	m.exhaust(enemy, false)
	m.pump()
	check(not ally.exhausted, "Rex's DC-17s ready the host when an enemy readies")
	var quinlan := m._new_inst("TWI_018", 0)
	quinlan.zone = "leader"
	m.players[0].leader = quinlan
	m._on_card_played(0, ally, false, false)
	m.pump()
	check(m.submit_choice([1]) and m.submit_choice([enemy.uid]) and enemy.damage == 1,
		"Quinlan exhausts to damage an enemy matching the played unit's cost")
	var commander := add_unit(m, 0, "TWI_184")
	var separ := add_unit(m, 0, "TWI_079")
	m._on_card_played(0, separ, false, false)
	m.pump()
	check(m.submit_choice([enemy.uid]) and enemy.exhausted and commander.in_play(),
		"Tactical Droid Commander exhausts a unit costing no more than the Separatist played")


func test_new_leader_rules() -> void:
	var m := funded_match()
	var ship := add_unit(m, 0, "TWI_079")
	m.attach_upgrade(m._new_inst("JTL_145", 0), ship)
	var marine := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "JTL_007", "action")
	check(not m.submit_choice([marine.uid]) and m.submit_choice([ship.uid]) and ship.power() >= ship.printed_power() + 2,
		"Holdo can buff a unit carrying a Resistance upgrade")
	var villain := add_unit(m, 0, "SHD_141")
	apply_printed_rule(m, "LOF_006", "action")
	check(not m.submit_choice([ship.uid]) and m.submit_choice([villain.uid]) and villain.upgrades.size() == 1,
		"Snoke grants Experience to a highest-power Villainy unit")
	m.players[0].base.damage = 3
	m.players[1].base.damage = 2
	apply_printed_rule(m, "TS26_001", "action")
	check(m.players[0].base.damage == 2 and m.players[1].base.damage == 1
		and m.players.all(func(player): return player.units.any(func(candidate): return candidate.is_token and candidate.has_trait("droid"))),
		"Dooku heals both bases and creates each player a Battle Droid")
	apply_printed_rule(m, "TS26_002", "action")
	check(m.submit_choice([marine.uid]) and marine.shield_count() == 1, "Anakin shields a friendly entrant after two entries")
	apply_printed_rule(m, "TS26_003", "when_deployed", true)
	var power := villain.power()
	check(m.submit_choice([villain.uid]) and villain.power() == power, "Maul skips the effect when the selected unit lacks enough keywords")
	for key in ["grit", "raid", "sentinel"]:
		villain.mods.append({"kw": key, "v": 1, "dur": "phase"})
	apply_printed_rule(m, "TS26_003", "on_attack", true)
	check(m.submit_choice([villain.uid]) and villain.upgrades.size() == 2 and villain.damage == 1,
		"Maul grants Experience and damages a unit when its keywords outnumber its Experience")
	var opposing := add_unit(m, 1, "HMW_041")
	m.exhaust(marine)
	apply_printed_rule(m, "TS26_004", "action")
	check(m.submit_choice([marine.uid]) and m.players[1].base.uid not in m.pending.get("options", [])
		and m.submit_choice([opposing.uid]) and opposing.damage == marine.power(), "Padme orders an exhausted new unit to attack a unit")
	var savage := m._new_inst("TS26_005", 0)
	savage.zone = "leader"
	m.players[0].leader = savage
	check(villain.has_kw("overwhelm") and not ship.has_kw("overwhelm"),
		"Savage grants Overwhelm to the highest-power ally")
	var clone := add_unit(m, 0, "TWI_241")
	var clone_power := clone.power()
	var ship_power := ship.power()
	apply_printed_rule(m, "TWI_249", "event")
	check(m.submit_choice([clone.uid]) and m.submit_choice([ship.uid])
		and clone.power() == clone_power + 2 and ship.power() == ship_power + 2
		and clone.has_kw("saboteur") and ship.has_kw("saboteur"), "Heroes on Both Sides buffs a Republic and a Separatist")


func test_attack_grants_and_followups() -> void:
	var m := funded_match()
	var marine := add_unit(m, 0, "SOR_095")
	var hand_size: int = m.players[1].hand.size()
	apply_printed_rule(m, "ASH_162", "event")
	check(m.submit_choice([marine.uid]) and m.submit_choice([m.players[1].base.uid])
		and m.submit_choice([m.pending["options"][0]]) and m.players[1].base.damage == 4
		and m.players[1].hand.size() == hand_size - 1, "Rash Action buffs an attack and makes the damaged opponent discard")
	var fresh := add_unit(m, 0, "SOR_095")
	var target := add_unit(m, 1, "SOR_095")
	fresh.mods.append({"h": 10})
	apply_printed_rule(m, "LAW_205", "event")
	check(m.submit_choice([fresh.uid]) and m.submit_choice([target.uid]) and fresh.zone == "discard"
		and m.players[1].base.damage == 6, "Flash the Vents defeats its attacker after Overwhelm damages the base")
	var hammer := add_unit(m, 0, "LAW_062")
	var enemy_ship := add_unit(m, 1, "TWI_079")
	m.begin_attack(hammer, enemy_ship)
	m.pump()
	check(m.submit_choice([1]) and hammer.zone == "discard" and enemy_ship.zone == "discard",
		"Defiant Hammerhead's chosen boost defeats it after combat")
	for row in [["SHD_145", "event", "SOR_179"], ["TS26_059", "event", "SOR_179"], ["SEC_103", "when_played", "SOR_095"]]:
		m = funded_match()
		var attacker := add_unit(m, 0, row[2], row[0] != "SEC_103")
		var enemy := add_unit(m, 1, "HMW_041")
		enemy.mods.append({"h": 20})
		apply_printed_rule(m, row[0], row[1])
		var base_allowed: bool = m.players[1].base.uid in m.attack_targets(attacker, true)
		var before := attacker.power()
		check(m.submit_choice([attacker.uid]) and (m.players[1].base.uid in m.pending.get("options", [])) == (row[0] == "TS26_059" and base_allowed)
			and m.submit_choice([enemy.uid]), "%s orders the selected legal attack" % row[0])
		if row[0] == "SHD_145":
			check(enemy.damage == before + 2, "Hunter's attack from the group gains two power")
		if row[0] == "TS26_059":
			check(attacker.in_play() and attacker.damage == 0, "The chosen attacker takes no combat damage")


func test_more_card_plays_and_captures() -> void:
	var m := funded_match()
	var sith := add_unit(m, 0, "TWI_135")
	var sith_two := add_unit(m, 0, "LOF_086")
	sith_two.data = sith_two.data.merged({"traits": ["sith"], "unique": true}, true)
	var bystander := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "LOF_042", "event")
	check(not m.submit_choice([sith.uid]) and m.submit_choice([sith.uid, sith_two.uid])
		and sith.shield_count() == 2 and sith_two.upgrades.size() == 4 and bystander.zone == "discard",
		"Only two chosen unique Sith receive the upgrades and the other ally is defeated")
	var reveal: CardInst = m.players[0].deck[0]
	m.players[0].force_token = true
	var available: int = m.players[0].ready_resources()
	apply_printed_rule(m, "LOF_188", "event")
	check(m.pending.get("reveal") == [reveal.uid] and m.submit_choice([]) and m.submit_choice([1])
		and m.submit_choice([reveal.uid]) and reveal.in_play() and m.players[0].ready_resources() == available,
		"As I Have Foreseen inspects and plays the exact top card at a discount after using the Force")
	var later: CardInst = m.players[0].deck[0]
	apply_printed_rule(m, "SEC_218", "on_attack")
	check(m.pending.get("player") == 1 and m.submit_choice([0]) and later.zone == "hand",
		"Vizago draws the revealed top card if the opponent declines payment")
	for row in [["SEC_131", "event", false], ["SHD_092", "when_played", true]]:
		m = funded_match()
		var ground_unit := add_unit(m, 0, "SOR_095")
		var space_unit := add_unit(m, 0, "TWI_079")
		var enemy_ground := add_unit(m, 1, "SOR_095")
		var enemy_space := add_unit(m, 1, "TWI_079")
		apply_printed_rule(m, row[0], row[1])
		if row[2]:
			check(m.submit_choice([ground_unit.uid, space_unit.uid]), "Both friendly captors can be chosen")
		check(m.submit_choice([enemy_ground.uid]) and m.submit_choice([enemy_space.uid])
			and enemy_ground.flags.get("guard") == ground_unit.uid and enemy_space.flags.get("guard") == space_unit.uid,
			"%s assigns each captor a target in its own arena" % row[0])
	m = funded_match()
	var underworld := add_unit(m, 0, "SOR_179")
	var enemy := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "SHD_191", "on_attack")
	check(m.submit_choice([underworld.uid]) and m.submit_choice([0]) and m.submit_choice([enemy.uid])
		and underworld.zone == "hand" and enemy.exhausted, "Xanadu Blood returns an Underworld unit to exhaust an enemy")
	var gideon := add_unit(m, 0, "JTL_188")
	var villain := put_in_hand(m, "SOR_231")
	villain.data = villain.data.merged({"cost": 3}, true)
	m.discard_from_hand_or_deck(0, villain)
	available = m.players[0].ready_resources()
	apply_printed_rule(m, "SHD_242", "when_played")
	check(m.submit_choice([villain.uid]) and villain.in_play() and m.players[0].ready_resources() == available,
		"Gideon's Light Cruiser can play a cheap Villainy unit from discard for free")
	m.submit_choice([gideon.uid])
	var friend := add_unit(m, 0, "SOR_095")
	var namesake := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "TWI_199", "event")
	check(m.submit_choice([friend.uid]) and friend.zone == "hand" and enemy.zone == "hand" and namesake.zone == "hand",
		"Clear the Field returns the selected ally and both enemy namesakes")


func test_arena_effects_and_delayed_taxes() -> void:
	var m := funded_match()
	var ground_unit := add_unit(m, 0, "SOR_095")
	var ship := add_unit(m, 0, "TWI_079")
	var enemy := add_unit(m, 1, "HMW_041")
	var enemy_ship := add_unit(m, 1, "TWI_079")
	enemy.mods.append({"h": 10})
	apply_printed_rule(m, "ASH_186", "event")
	check(m.submit_choice([0]) and ship.abilities_with("on_attack").is_empty()
		and ground_unit.abilities_with("on_attack").size() == 1, "Treacherous Minefield grants the trigger in the chosen arena only")
	m.begin_attack(ground_unit, m.players[1].base)
	m.pump()
	check(ground_unit.damage == 2, "A unit in the minefield takes two damage when attacking")
	var vehicle := add_unit(m, 0, "HMW_041")
	apply_printed_rule(m, "JTL_129", "event")
	check(m.submit_choice([enemy.uid]) and enemy.damage == vehicle.power(), "Focus Fire counts the Vehicle in the selected unit's arena")
	apply_printed_rule(m, "JTL_131", "event")
	check(m.submit_choice([0]) and m.submit_choice([ship.uid]) and enemy.damage == vehicle.power() + ship.power()
		and enemy_ship.damage == 0, "Turbolaser Salvo uses a space unit's power against the chosen arena")
	var enemy_two := add_unit(m, 1, "SOR_095")
	enemy_two.mods.append({"h": 10})
	apply_printed_rule(m, "TWI_176", "event")
	check(m.submit_choice([enemy.uid]) and not m.submit_choice([enemy_ship.uid]) and m.submit_choice([enemy_two.uid])
		and enemy_two.damage == enemy.power() and enemy.damage == vehicle.power() + ship.power() + enemy_two.power(),
		"Caught in the Crossfire exchanges power between two enemies in the same arena")
	m = funded_match()
	var jedi := add_unit(m, 0, "TWI_110")
	var opposing_jedi := add_unit(m, 1, "TWI_110")
	var survivor := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "TWI_239", "event")
	check(jedi.zone == "discard" and opposing_jedi.zone == "discard" and survivor.damage == 0
		and m.players.all(func(player): return player.units.any(func(unit): return unit.is_token and unit.has_trait("clone"))),
		"Execute Order 66 creates a Clone for each defeated Jedi's controller")
	apply_printed_rule(m, "SEC_073", "event")
	check(m.next_action_effects.size() == 1 and not survivor.exhausted, "The Eye of Aldhani waits until the next action phase")
	m.push_frame(m.next_action_effects[0]["effects"], m.next_action_effects[0]["context"])
	m.next_action_effects.clear()
	m.pump()
	check(m.pending.get("player") == 1 and m.submit_choice([0]) and survivor.exhausted,
		"Each affected unit's controller can decline the tax and exhaust it")


func test_deck_ordering_rules() -> void:
	for row in [["LAW_119", "friendly_unit_defeated"], ["SOR_031", "when_defeated"]]:
		var m := funded_match()
		var first: CardInst = m.players[0].deck[0]
		var second: CardInst = m.players[0].deck[1]
		apply_printed_rule(m, row[0], row[1])
		check(m.submit_choice([first.uid]) and m.submit_choice([second.uid])
			and m.players[0].deck[0] == second and m.players[0].deck.back() == first,
			"%s lets the player put one inspected card on the bottom" % row[0])
	var m := blank_match()
	var first: CardInst = m.players[0].deck[0]
	var second: CardInst = m.players[0].deck[1]
	var third: CardInst = m.players[0].deck[2]
	apply_printed_rule(m, "LAW_237", "on_attack")
	check(m.submit_choice([first.uid]) and m.submit_choice([third.uid, second.uid])
		and first.zone == "discard" and m.players[0].deck.slice(0, 2) == [third, second],
		"Qui-Gon discards one inspected card and permits the other two to be reordered")
	apply_printed_rule(m, "SOR_152", "event")
	var inspected: Array = m.pending.get("options", []).duplicate()
	check(inspected.size() == 4 and m.players[1].base.damage == 4 and m.submit_choice([inspected.pop_front()])
		and m.submit_choice(inspected), "For a Cause reveals four Heroism cards, deals four damage, and reorders the undiscarded cards")
	var deck_card: CardInst = m.players[1].deck[0]
	add_unit(m, 0, "LAW_078")
	m.players[0].base.damage = 6
	apply_printed_rule(m, "SOR_047", "on_attack")
	check(m.submit_choice([1]) and deck_card.zone == "discard" and m.players[0].base.damage == 4,
		"Kanan mills for a friendly Spectre and heals for the milled card's two different aspects")
	m.defeat(add_unit(m, 0, "SOR_095"))
	m.defeat(add_unit(m, 1, "SOR_095"))
	var to_draw: CardInst = m.players[0].deck[1]
	apply_printed_rule(m, "TWI_188", "event")
	check(m.pending.get("options", []).size() == 2 and m.submit_choice([to_draw.uid]) and to_draw.zone == "hand",
		"Wartime Profiteering looks at one card per defeated unit")


func test_temporary_control_links() -> void:
	var m := funded_match()
	var tarkin := add_unit(m, 0, "SEC_192")
	var vehicle := add_unit(m, 1, "TWI_079")
	m.push_ability(tarkin, tarkin.abilities_with("when_played")[0])
	m.pump()
	check(m.submit_choice([vehicle.uid]) and vehicle.controller == 0, "Tarkin takes the enemy Vehicle")
	m.move_unit_arena(vehicle, "ground")
	m.return_to_hand(tarkin)
	m.pump()
	check(vehicle.controller == 1 and vehicle.zone == "ground", "Tarkin releases the same Vehicle after either unit changes arena")
	var traitorous := m._new_inst("SOR_122", 0)
	m.attach_upgrade(traitorous, vehicle)
	m.pump()
	check(vehicle.controller == 0, "Traitorous takes a cheap unit when attached")
	m.defeat(traitorous)
	m.pump()
	check(vehicle.controller == 1, "Traitorous returns control when detached")
	var thief := add_unit(m, 0, "JTL_083")
	var ready: int = m.players[0].ready_resources()
	m.push_ability(thief, thief.abilities_with("when_played")[0])
	m.pump()
	check(m.submit_choice([vehicle.uid]) and thief.attached_to == vehicle and vehicle.controller == 0
		and m.players[0].ready_resources() == ready - 3, "Pantoran Starship Thief pays three to pilot and take over a Fighter")
	m.return_to_hand(thief)
	m.pump()
	check(vehicle.controller == 1, "Pantoran Starship Thief returns the Fighter on detachment")
	var pirate := trigger_played_unit_rule(m, "JTL_213", "when_played")
	check(m.submit_choice([vehicle.uid]) and pirate.attached_to == vehicle and vehicle.controller == 1,
		"Sidon Ithano attaches to an enemy Vehicle without taking control")
	var dj := add_unit(m, 0, "SHD_213")
	var resource: CardInst = m.players[1].resources[0]
	m.push_ability(dj, dj.abilities_with("when_smuggled")[0])
	m.pump()
	check(m.submit_choice([resource.uid]) and resource.controller == 0 and resource.zone == "resource",
		"Smuggled DJ transfers a resource without exposing it as a hand card")
	m.defeat(dj)
	m.pump()
	check(resource.controller == 1 and m.players[1].resources.has(resource), "DJ's departure restores the resource owner")
	var maul := add_unit(m, 0, "LAW_054")
	var victim := add_unit(m, 1, "SOR_095")
	m.begin_attack(maul, m.players[1].base)
	m.pump()
	check(m.submit_choice([victim.uid]) and victim.controller == 0, "Maul takes a unit after combat damage to its base")
	m.defeat(maul)
	m.pump()
	check(victim.controller == 1, "Maul's defeat releases his captured control")


func test_plays_from_other_zones() -> void:
	var m := funded_match()
	var enemy_resource: CardInst = m.players[1].resources[0]
	var resource_count: int = m.players[1].resources.size()
	apply_printed_rule(m, "LAW_066", "event")
	check(enemy_resource.uid in m.pending.get("reveal", []) and m.submit_choice([enemy_resource.uid])
		and enemy_resource.in_play() and enemy_resource.controller == 0
		and m.players[1].resources.size() == resource_count and not m.players[1].resources.has(enemy_resource),
		"Tear This Ship Apart plays an inspected enemy resource and replaces it")
	var captive := add_unit(m, 1, "SOR_095")
	m.capture(enemy_resource, captive, 0, true)
	apply_printed_rule(m, "SHD_192", "when_played")
	check(m.submit_choice([captive.uid]) and captive.in_play() and captive.controller == 0
		and enemy_resource.flags.get("captives", []).is_empty(), "Dryden Vos plays a friendly guarded captive for free")
	var villain := put_in_hand(m, "SOR_231")
	m.move_to_resources(0, villain)
	apply_printed_rule(m, "HMW_017", "action")
	check(m.pending.is_empty() and villain.zone == "resource", "Osha needs a friendly Heroism defeat before deploying")
	m.defeat(captive)
	m.pump()
	var replace: CardInst = m.players[0].hand[0]
	apply_printed_rule(m, "HMW_017", "action")
	check(m.submit_choice([villain.uid]) and villain.in_play() and m.submit_choice([replace.uid])
		and replace.zone == "resource", "Osha plays a Villainy unit from resources then offers a replacement")
	var kylo := m._new_inst("LOF_001", 0)
	kylo.deployed = true
	m.players[0].leader = kylo
	m._put_in_play(kylo, "ground")
	var upgrade := put_in_hand(m, "SOR_136")
	m.discard_from_hand_or_deck(0, upgrade)
	m.push_ability(kylo, kylo.abilities_with("when_deployed")[0])
	m.pump()
	check(m.submit_choice([upgrade.uid]) and m.submit_choice([kylo.uid]) and upgrade.attached_to == kylo,
		"Kylo's deploy plays a discard upgrade on Kylo")


func test_dynamic_traits_and_keywords() -> void:
	var m := funded_match()
	var gideon := m._new_inst("ASH_008", 0)
	gideon.deployed = true
	m.players[0].leader = gideon
	m._put_in_play(gideon, "ground")
	var imperial := put_in_hand(m, "SHD_084")
	imperial.data = imperial.data.merged({"keywords": [{"k": "ambush"}, {"k": "hidden"}]}, true)
	m.discard_from_hand_or_deck(0, imperial)
	check(gideon.has_kw("ambush") and gideon.has_kw("hidden") and not gideon.has_kw("sentinel"),
		"Gideon borrows only the listed keywords on Imperial units in discard")
	m.return_to_hand(imperial)
	check(not gideon.has_kw("ambush"), "Gideon loses the borrowed keyword when the card leaves discard")
	var rex := m._new_inst("TWI_007", 0)
	rex.zone = "leader"
	m.players[0].leader = rex
	var zam := put_in_hand(m, "HMW_134")
	check(zam.has_trait("clone") and zam.has_trait("republic") and not zam.has_trait("force"), "Zam copies the leader's traits from hand, excluding Force")
	var malakili := add_unit(m, 0, "LAW_212")
	var beast := put_in_hand(m, "SOR_164")
	check(beast.has_trait("underworld") and not m._new_inst("SOR_164", 1).has_trait("underworld"),
		"Malakili gives Underworld to owned Creatures outside play")
	m.defeat(malakili)
	check(not beast.has_trait("underworld"), "Malakili's trait grant ends when he leaves")
	var yularen := trigger_played_unit_rule(m, "JTL_047", "when_played")
	var vehicle := add_unit(m, 0, "TWI_079")
	check(m.submit_choice([2]) and vehicle.has_kw("sentinel"), "Yularen grants the chosen keyword to friendly Vehicles including later entrants")
	m.defeat(yularen)
	check(not vehicle.has_kw("sentinel"), "Vehicle aura ends when Yularen leaves play")
	var ghost := add_unit(m, 0, "JTL_053")
	var spectre := add_unit(m, 0, "LAW_078")
	var oppo := add_unit(m, 0, "LOF_105")
	ghost.mods.append({"kw": "raid", "v": 3, "dur": "phase"})
	check(spectre.kw("raid") == 3 and oppo.kw("raid") == 2 and not vehicle.has_kw("raid"),
		"The Ghost lends its Raid value to a Spectre and Oppo gains the printed Raid 2")
	m.defeat(ghost)
	check(spectre.kw("raid") == 0 and oppo.kw("raid") == 0, "Oppo and the Spectre lose Raid when the original source leaves")
	var obi := add_unit(m, 0, "LAW_036")
	var weak := add_unit(m, 0, "SOR_095")
	while m.players[0].units.size() < 7:
		add_unit(m, 0, "SOR_095")
	check(weak.printed_power() == 7 and weak.printed_hp() == 7, "Obi-Wan changes printed stats when seven units are in play")
	m.defeat(obi)
	check(weak.printed_power() == 3 and weak.printed_hp() == 3, "Obi-Wan's printed stat change expires")
	m = funded_match()
	var leia := add_unit(m, 0, "LOF_098", false)
	m.move_unit_arena(leia, "space")
	m.players[0].force_token = true
	var ally := add_unit(m, 0, "SOR_095")
	check(not leia.can_ready() and m.do_action({"a": "ability", "uid": leia.uid, "idx": 0}) and leia.zone == "ground"
		and leia.can_ready() and ally.power() == 5 and not m.players[0].force_token,
		"Leia can spend the Force only in space to move to ground and buff Heroism units")
	m = funded_match()
	var cassian := m._new_inst("SEC_012", 0)
	cassian.zone = "leader"
	m.players[0].leader = cassian
	ally = add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	m.deal_damage(m.players[1].base, 1, ally)
	check(ally.uid not in m.attack_targets(enemy), "Cassian shields a friendly unit from attacks after it damages the enemy base")
	cassian.deployed = true
	m._put_in_play(cassian, "ground")
	m.initiative = 0
	m.deal_damage(cassian, cassian.max_hp(), enemy)
	m.pump()
	check(cassian.in_play(), "Deployed Cassian survives zero HP with initiative")
	m.initiative = 1
	m.pump()
	check(cassian.zone == "leader", "Cassian loses that protection without initiative")
	var hood := add_unit(m, 1, "SEC_061")
	var shield := m.attach_token(hood, "shield")
	m.push_frame([{"op": "defeat", "t": {"s": "choose", "kind": "upgrade"}}], {"ctl": 0})
	m.pump()
	check(m.pending.is_empty() and shield.attached_to == hood, "Willrow Hood protects his only friendly upgrade from hostile defeat")


func test_new_card_play_and_departure_triggers() -> void:
	var m := funded_match()
	var leader: CardInst = m.players[0].leader
	leader.deployed = true
	m._put_in_play(leader, "ground")
	var ally := add_unit(m, 0, "SOR_095")
	m.defeat(leader)
	m.pump()
	apply_printed_rule(m, "ASH_211", "event")
	for index in 5:
		check(m.submit_choice([ally.uid]), "Fateful Goodbye allocates an additional Advantage")
	check(ally.upgrades.size() == 5 and m.pending.is_empty(), "Fateful Goodbye grants five Advantage after a friendly leader leaves")
	m = funded_match()
	ally = add_unit(m, 0, "SOR_095")
	var event := m._new_inst("SOR_245", 1)
	event.zone = "deck"
	m.players[1].deck.push_front(event)
	apply_printed_rule(m, "ASH_224", "when_played")
	check(m.submit_choice([ally.uid]) and m.submit_choice([ally.uid]) and m.submit_choice([])
		and m.pending.get("player") == 1 and m.pending.get("reveal", []).size() == 4
		and m.submit_choice([event.uid]) and event.zone == "hand", "Elzar lets the opponent search twice the number of assigned Advantage")
	add_unit(m, 0, "SOR_061")
	apply_printed_rule(m, "SOR_055", "event")
	check(m.submit_choice([ally.uid]) and ally.upgrades.size() == 5 and m.submit_choice([1])
		and m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage >= 5,
		"The Force Is With Me gives Experience and Shield before its optional attack")
	var jango := m._new_inst("TWI_016", 0)
	jango.zone = "leader"
	m.players[0].leader = jango
	var enemy := add_unit(m, 1, "SOR_095")
	m.deal_damage(enemy, 1, ally)
	m.pump()
	check(m.submit_choice([1]) and jango.exhausted and enemy.exhausted, "Jango exhausts to exhaust an enemy damaged by a friendly unit")
	add_unit(m, 0, "TWI_064")
	var hand_before: int = m.players[0].hand.size()
	var first := m._new_inst("SOR_245", 1)
	var second := m._new_inst("SOR_245", 1)
	m.played_this_phase[1].append(first)
	m._on_card_played(1, first, false, false)
	m.pump()
	check(m.pending.is_empty(), "Ki-Adi-Mundi does not trigger on the first opposing card")
	m.played_this_phase[1].append(second)
	m._on_card_played(1, second, false, false)
	m.pump()
	check(m.submit_choice([1]) and m.players[0].hand.size() == hand_before + 2, "With Coordinate, Ki-Adi-Mundi may draw on the second opposing card")
	add_unit(m, 0, "TWI_210")
	second.flags["last_resources_paid"] = second.cost() - 1
	m.played_this_phase[1].append(second)
	m._on_card_played(1, second, false, false)
	m.pump()
	check(m.submit_choice([0]) and m.submit_choice([enemy.uid]) and not enemy.exhausted,
		"Lux can ready a unit after an opposing card is played at a discount")


func test_resource_choices() -> void:
	for rule in [["ASH_216", "when_defeated", "friendly", 1], ["SEC_216", "action", "any", 1],
			["SEC_235", "event", "enemy", 2]]:
		var m := funded_match()
		var friendly: CardInst = m.players[0].resources[0]
		var enemy: Array = m.players[1].resources.slice(0, 2)
		apply_printed_rule(m, rule[0], rule[1])
		var options: Array = m.pending.get("options", [])
		check(m.pending.get("hidden_cards", false) and m.pending.get("min") == rule[3],
			"%s requires the printed number without revealing resources" % rule[0])
		check((friendly.uid in options) == (rule[2] != "enemy")
			and (enemy[0].uid in options) == (rule[2] != "friendly"), "%s offers resources on the correct side" % rule[0])
		var chosen := enemy.map(func(resource): return resource.uid) if rule[2] == "enemy" else [friendly.uid]
		check(m.submit_choice(chosen) and chosen.all(func(uid): return m.card(uid).exhausted), "%s exhausts the selected resources" % rule[0])
	for rule in [["HMW_228", "when_played", 1], ["TWI_186", "on_attack", 2], ["SHD_221", "bounty", 2]]:
		var m := funded_match()
		var resources: Array = m.players[0].resources.slice(0, 2)
		for resource in resources:
			resource.exhausted = true
		m.defeated_this_phase[0] = 2
		var source := m._new_inst(rule[0], 0)
		var abilities := source.upgrade_abilities() if rule[2] == 2 and rule[1] == "bounty" else source.abilities_with(rule[1])
		check(not abilities.is_empty(), "%s has the ready-resource ability" % rule[0])
		if abilities.is_empty():
			continue
		m.push_ability(source, abilities[0])
		m.pump()
		if rule[1] == "bounty":
			check(m.submit_choice([0]), "Wanted offers a bounty choice")
		var chosen := resources.slice(0, rule[2]).map(func(resource): return resource.uid)
		check(m.pending.get("min") == rule[2] and m.submit_choice(chosen)
			and chosen.all(func(uid): return not m.card(uid).exhausted), "%s readies the printed number of resources" % rule[0])
	var m := funded_match()
	var top: Array = [m.players[0].deck[0], m.players[1].deck[0]]
	apply_printed_rule(m, "TS26_056", "event")
	for p in 2:
		check(top[p] in m.players[p].resources and top[p].exhausted, "Galactic Escalation resources each player's own top card")


func test_opponent_token_rules() -> void:
	for rule in [["HMW_152", "when_played", "beast", 1], ["TWI_145", "when_played", "battle_droid", 2]]:
		var m := funded_match()
		apply_printed_rule(m, rule[0], rule[1])
		check(m.players[0].units.is_empty() and m.players[1].units.size() == rule[3]
			and m.players[1].units.all(func(unit): return unit.id == lib.token_ids[rule[2]]), "%s creates tokens for the opponent" % rule[0])
	var prey := funded_match()
	var event := prey._new_inst("HMW_237", 0)
	var abilities := event.abilities_with("event")
	check(abilities.size() == 2, "Easy Prey has both printed choices")
	if abilities.size() == 2:
		prey.push_ability(event, abilities[1])
		prey.pump()
		check(prey.players[0].units.is_empty() and prey.players[1].units.size() == 1
			and prey.players[1].units[0].upgrades[0].id == lib.token_ids["weakness"], "Easy Prey puts Weakness on the opposing Beast")
	for rule in [["LAW_116", "when_defeated", 1], ["LAW_121", "when_attacked", 0]]:
		var m := funded_match()
		apply_printed_rule(m, rule[0], rule[1])
		check(m.players[0].credits == 1 and m.players[1].credits == rule[2], "%s gives Credits to the prescribed players" % rule[0])
	var m := funded_match()
	var ally := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "LAW_006", "on_attack", true)
	check(m.submit_choice([]) and m.players[1].credits == 0, "Declining Vel Sartha's Experience grants no Credit")
	apply_printed_rule(m, "LAW_006", "on_attack", true)
	check(m.submit_choice([ally.uid]) and ally.upgrades.size() == 1 and m.players[1].credits == 1,
		"Accepting Vel Sartha's Experience also grants the opponent a Credit")


func test_conditional_arena_effects() -> void:
	var m := funded_match()
	var doctor := add_unit(m, 0, "ASH_072")
	var hand: int = m.players[0].hand.size()
	var attacks := doctor.abilities_with("on_attack")
	check(attacks.size() == 1, "Doctor Pershing has his printed attack ability")
	if not attacks.is_empty():
		doctor.damage = doctor.max_hp() - 2
		m.push_ability(doctor, attacks[0])
		m.pump()
		check(m.players[0].hand.size() == hand, "Doctor Pershing won't draw at two remaining HP")
		doctor.damage -= 1
		m.push_ability(doctor, attacks[0])
		m.pump()
		check(m.players[0].hand.size() == hand + 1, "Doctor Pershing draws at three remaining HP")
	var base_upgrade := m._new_inst("SOR_069", 0)
	m.attach_upgrade(base_upgrade, m.players[0].base)
	m.attach_token(doctor, "experience")
	apply_printed_rule(m, "HMW_270", "when_played")
	check(m.pending.get("options") == [base_upgrade.uid] and m.submit_choice([base_upgrade.uid])
		and base_upgrade.zone == "discard", "Wild Space Wanderer can defeat only upgrades on bases")
	var unupgraded := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "JTL_080", "event")
	check(unupgraded.zone == "discard" and doctor.in_play(), "Nebula Ignition leaves upgraded units in play")
	var grievous := add_unit(m, 0, "SEC_187")
	var defenses := grievous.abilities_with("when_attacked")
	check(defenses.size() == 1, "General Grievous has his printed defense trigger")
	if not defenses.is_empty():
		m.push_ability(grievous, defenses[0])
		m.pump()
		check(grievous in m.players[0].hand, "General Grievous returns to his owner's hand")
	var leaders: Array = [m.players[0].leader, m.players[1].leader]
	leaders[0].exhausted = true
	apply_printed_rule(m, "SEC_188", "on_attack")
	check(m.pending.get("options", []).all(func(uid): return m.card(uid) in leaders)
		and m.submit_choice([leaders[0].uid]) and not leaders[0].exhausted, "Darth Traya readies a non-unit leader")
	apply_printed_rule(m, "TS26_024", "when_attacked")
	check(m.players[0].base.damage == 1 and m.players[1].base.damage == 0, "Sundari Gauntlet damages its controller's base")
	m.players[1].base.damage = 3
	apply_printed_rule(m, "TS26_043", "on_attack")
	check(m.players[0].base.damage == 1 and m.players[1].base.damage == 2, "Wartime Refugee heals the opposing base")
	var clone := add_unit(m, 0, "TWI_064", false)
	clone.data = clone.data.duplicate()
	clone.data["hp"] = 5
	clone.data["traits"] = ["clone"]
	apply_printed_rule(m, "TS26_069", "event")
	check(m.submit_choice([clone.uid]) and clone.damage == 2 and not clone.exhausted, "Remove the Chip damages and readies a Clone")


func test_group_target_rules() -> void:
	var m := funded_match()
	var ally := add_unit(m, 0, "SOR_095")
	var foe := add_unit(m, 1, "SOR_095")
	var costly := add_unit(m, 1, "SOR_231")
	costly.data = costly.data.duplicate()
	costly.data["cost"] = 4
	apply_printed_rule(m, "ASH_233", "event")
	check(m.pending.get("options") == [ally.uid, foe.uid] and m.submit_choice([ally.uid, foe.uid])
		and ally.exhausted and foe.exhausted and not costly.exhausted, "Keep Them Talking exhausts up to two low-cost units")
	apply_printed_rule(m, "TS26_082", "event")
	check(m.pending.get("max") == 3 and m.submit_choice([costly.uid]) and costly.exhausted, "Evade Arrest allows any number of non-unique units")
	ally.mods.append({"kw": "saboteur", "dur": "phase"})
	apply_printed_rule(m, "JTL_077", "event")
	check(m.all_units().all(func(unit): return unit.has_kw("sentinel") and not unit.has_kw("saboteur")),
		"In the Heat of Battle changes both keywords for every unit")
	apply_printed_rule(m, "JTL_170", "when_played")
	check(m.pending.get("max") == 3 and m.submit_choice([ally.uid, foe.uid])
		and ally.damage == 1 and foe.damage == 1 and costly.damage == 0, "War Juggernaut deals one damage to each selected unit")
	var power := ally.power()
	var health := ally.max_hp()
	apply_printed_rule(m, "LOF_126", "event")
	check(m.submit_choice([ally.uid]) and ally.power() == power + 3 and ally.max_hp() == health + 3
		and ally.has_kw("overwhelm") and not foe.has_kw("overwhelm"), "Overpower applies both effects to the same target")
	m._expire("phase")
	foe.exhausted = false
	check(ally.uid in m.attack_targets(foe), "The unit can be attacked before Go Into Hiding")
	apply_printed_rule(m, "LOF_262", "event")
	check(m.submit_choice([ally.uid]) and not ally.uid in m.attack_targets(foe), "Go Into Hiding prevents attacks on the selected unit")
	m.players[0].base.damage = 4
	m.players[1].base.damage = 6
	apply_printed_rule(m, "TS26_053", "when_played")
	check(m.submit_choice([m.players[0].base.uid, m.players[1].base.uid])
		and m.players[0].base.damage == 2 and m.players[1].base.damage == 4, "Coruscanti Spy heals both selected bases")


func test_damage_threshold_rules() -> void:
	var m := funded_match()
	var scout := add_unit(m, 0, "IBH_031", false)
	var played := scout.abilities_with("when_played")
	check(played.size() == 1, "The Hoth unit has its printed when-played ability")
	if not played.is_empty():
		m.push_ability(scout, played[0])
		m.pump()
		check(scout.exhausted, "Equal base damage does not ready the unit")
		m.players[0].base.damage = 1
		m.push_ability(scout, played[0])
		m.pump()
		check(not scout.exhausted, "The unit readies when its base is more damaged")
	var scout2 := add_unit(m, 0, "SEC_170", false)
	check(not scout2.exhausted, "The unit enters ready without opposing ground units")
	var foe := add_unit(m, 1, "ASH_030")
	var scout3 := add_unit(m, 0, "SEC_170", false)
	check(scout3.exhausted, "An opposing ground unit prevents the ready entry")
	foe.damage = 2
	var power := foe.power()
	apply_printed_rule(m, "JTL_042", "event")
	check(m.submit_choice([foe.uid]) and foe.power() == power + 2, "Damage-based power uses the chosen unit's own damage")
	m.attach_token(foe, "shield")
	m.attach_token(foe, "shield")
	m.attach_token(foe, "experience")
	apply_printed_rule(m, "JTL_180", "event")
	check(m.submit_choice([foe.uid]) and foe.shield_count() == 0 and foe.damage == 5 and foe.upgrades.size() == 1,
		"The event defeats all Shield tokens before damaging the same unit and leaves Experience attached")
	m.players[1].base.damage = 15
	m.players[0].base.damage = 14
	apply_printed_rule(m, "TS26_067", "when_played")
	check(m.pending.is_empty() and m.players[1].base.damage == 15, "Only friendly base damage qualifies for the fifteen-damage threshold")
	m.players[0].base.damage = 15
	apply_printed_rule(m, "TS26_067", "when_played")
	check(m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage == 17, "The fifteen-damage threshold enables the base hit")
	var ship := add_unit(m, 1, "SOR_231")
	apply_printed_rule(m, "TWI_150", "on_attack")
	check(foe.damage == 6 and ship.damage == 0 and scout.damage == 0, "The attack hits only enemy ground units at the threshold")


func test_full_hand_discards() -> void:
	for rule in [["LOF_012", "when_deployed", 2], ["SOR_147", "when_played", 3], ["SOR_147", "when_defeated", 3]]:
		var m := blank_match()
		var original: Array = m.players[0].hand.duplicate()
		apply_printed_rule(m, rule[0], rule[1], rule[1] == "when_deployed")
		check(m.submit_choice([0]) and m.players[0].hand == original, "%s can decline its hand replacement" % rule[0])
		apply_printed_rule(m, rule[0], rule[1], rule[1] == "when_deployed")
		check(m.submit_choice([1]) and m.players[0].hand.size() == rule[2]
			and original.all(func(card): return card in m.players[0].discard), "%s discards the old hand before drawing" % rule[0])
	var m := funded_match()
	apply_printed_rule(m, "HMW_161", "event")
	for p in 2:
		var options: Array = m.pending.get("options", [])
		var count := int(m.pending.get("min", 0))
		check(m.pending.get("player") == p and count == m.players[p].hand.size() - 3
			and m.submit_choice(options.slice(0, count)) and m.players[p].hand.size() == 3, "Each player chooses which three cards to keep")


func test_temporary_control() -> void:
	var m := funded_match()
	var foe := add_unit(m, 1, "SOR_095")
	var before := foe.power()
	apply_printed_rule(m, "ASH_200", "event")
	check(m.submit_choice([foe.uid]) and foe.power() == maxi(0, before - 3)
		and foe.controller == 0 and foe.owner == 1, "The unit loses power and changes controllers without changing owners")
	m._end_action_phase()
	m.pump()
	check(foe.controller == 1 and foe.power() == before, "Regroup returns the unit to its owner and restores its power")


func test_bounty_and_keyword_rules() -> void:
	var m := funded_match()
	var reputable := m._new_inst("SHD_117", 0)
	var krrsantan := add_unit(m, 0, "SHD_139", false)
	var hunters := add_unit(m, 0, "SHD_140")
	var haxion := add_unit(m, 0, "SHD_186")
	var discount_cost := m.play_cost(0, reputable)
	add_unit(m, 0, "SHD_195")
	check(m.play_cost(0, reputable) == discount_cost and not haxion.has_kw("shielded"), "Friendly Bounties do not count")
	var bounty := add_unit(m, 1, "SHD_195")
	check(m.play_cost(0, reputable) == discount_cost - 1 and haxion.has_kw("shielded"),
		"An opposing Bounty discounts Reputable Hunter and grants Shielded to the Haxion Hunter")
	var played := krrsantan.abilities_with("when_played")
	var attack := krrsantan.abilities_with("on_attack")
	var hunter_played := hunters.abilities_with("when_played")
	check(played.size() == 1 and attack.size() == 1 and hunter_played.size() == 1, "The two printed Bounty-dependent units have their complete abilities")
	if not played.is_empty() and not attack.is_empty() and not hunter_played.is_empty():
		m.push_ability(krrsantan, played[0])
		m.pump()
		check(m.submit_choice([1]) and not krrsantan.exhausted, "Krrsantan may ready when the opponent has a Bounty")
		m.push_ability(hunters, hunter_played[0])
		m.pump()
		check(hunters.upgrades.size() == 1 and hunters.upgrades[0].id == lib.token_ids["experience"],
			"Trandoshan Hunters receive Experience for the opposing Bounty")
		krrsantan.damage = 2
		var ground := add_unit(m, 1, "ASH_030")
		m.push_ability(krrsantan, attack[0])
		m.pump()
		check(m.submit_choice([ground.uid]) and m.submit_choice([1]) and ground.damage == 2,
			"Krrsantan can deal damage equal to his own damage to the chosen ground unit")
	apply_printed_rule(m, "ASH_064", "when_played")
	check(haxion.shield_count() == 1 and hunters.shield_count() == 0, "The Armorer gives Shield to friendly units with Shielded")
	var vanilla := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "ASH_214", "when_played")
	var candidates: Array = m.pending.get("options", [])
	check(haxion.uid in candidates and not vanilla.uid in candidates and m.submit_choice([haxion.uid]) and haxion.exhausted,
		"Amnesty Officer targets a unit with a keyword")
	m.return_to_hand(bounty)
	check(m.play_cost(0, reputable) == discount_cost and not haxion.has_kw("shielded") and haxion.shield_count() == 1,
		"Removing the Bounty ends the discount and the keyword while the Shield token remains")

	m = funded_match()
	var friendly_force := add_unit(m, 0, "ASH_030")
	var enemy_force := add_unit(m, 1, "ASH_030")
	var marine := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "LOF_152", "event")
	check(friendly_force.kw("raid") == 1 and friendly_force.has_kw("saboteur")
		and not enemy_force.has_kw("saboteur") and not marine.has_kw("saboteur"),
		"Focus Determines Reality grants both keywords to friendly Force units only")
	for damage in [3, 4]:
		enemy_force.damage = damage
		enemy_force.data = enemy_force.data.duplicate()
		enemy_force.data["hp"] = 10
		apply_printed_rule(m, "TWI_013", "action")
		check(m.submit_choice([enemy_force.uid]) and enemy_force.damage == (4 if damage == 3 else 6),
			"Mace checks the target's accumulated damage after the first point")


func test_initiative_and_followup_targets() -> void:
	for has_initiative in [false, true]:
		var m := funded_match()
		m.initiative = 0 if has_initiative else 1
		var ally := add_unit(m, 0, "ASH_030")
		var first := add_unit(m, 1, "ASH_030")
		var second := add_unit(m, 1, "ASH_030")
		var ship := add_unit(m, 1, "SOR_231")
		var power := ally.power()
		apply_printed_rule(m, "TWI_074", "event")
		check(m.submit_choice([ally.uid]) and ally.has_kw("sentinel") and ally.power() == power + (2 if has_initiative else 0),
			"The selected unit always gains Sentinel, with a stat bonus only while you hold initiative")
		var source := add_unit(m, 0, "TWI_085")
		var attacks := source.abilities_with("on_attack")
		check(attacks.size() == 1, "Clone Commander Cody has his printed attack ability")
		if not attacks.is_empty():
			m.push_ability(source, attacks[0])
			m.pump()
			check(m.pending.get("max") == (2 if has_initiative else 1) and not source.uid in m.pending.get("options", [])
				and m.submit_choice([first.uid, second.uid] if has_initiative else [first.uid]), "Cody offers other units, with a second pick at initiative")
		apply_printed_rule(m, "SEC_180", "event")
		check(m.submit_choice([first.uid]) and first.damage == 3, "The event always deals three damage to its first target")
		if has_initiative:
			var followups: Array = m.pending.get("options", [])
			check(second.uid in followups and not ship.uid in followups and not first.uid in followups
				and m.submit_choice([second.uid]) and second.damage == 2, "The follow-up is optional and stays in the original arena")
		else:
			check(m.pending.is_empty() and second.damage == 0, "Without initiative, there is no follow-up")
	var m := funded_match()
	var gift := add_unit(m, 0, "SOR_095")
	var foe := add_unit(m, 1, "ASH_030")
	var ship := add_unit(m, 1, "SOR_231")
	apply_printed_rule(m, "LAW_085", "event")
	check(m.submit_choice([gift.uid]) and gift.controller == 1 and m.pending.get("options") == [foe.uid]
		and not ship.uid in m.pending.get("options", []) and m.submit_choice([foe.uid]) and foe.damage == 4,
		"The trade changes controllers and damages a different unit in the same arena")


func test_leader_arena_rules() -> void:
	var m := funded_match()
	var baylan := m._new_inst("ASH_003", 0)
	var first := add_unit(m, 0, "SOR_095")
	add_unit(m, 0, "SOR_128")
	var ship := add_unit(m, 0, "SOR_231")
	var ability := baylan.abilities_with("action")
	check(ability.size() == 1, "Baylan has his printed leader action")
	if not ability.is_empty():
		var power := ship.power()
		m.push_ability(baylan, ability[0])
		m.pump()
		check(m.pending.get("options") == [ship.uid] and m.submit_choice([ship.uid])
			and ship.power() == power + 2 and not ship.has_kw("sentinel"), "Baylan's leader action buffs a lone unit")
	m = funded_match()
	baylan = m._new_inst("ASH_003", 0)
	baylan.deployed = true
	m._put_in_play(baylan, "ground", false)
	first = add_unit(m, 0, "SOR_095")
	ability = baylan.abilities_with("on_attack")
	check(ability.size() == 1, "Deployed Baylan has his printed attack ability")
	if not ability.is_empty():
		m.push_ability(baylan, ability[0])
		m.pump()
		check(m.pending.get("options") == [first.uid] and m.submit_choice([first.uid]) and first.has_kw("sentinel"),
			"Deployed Baylan ignores other leaders when counting units and grants Sentinel to the only non-leader")
	var warrior := m._new_inst("HMW_018", 0)
	check(not warrior.has_kw("ambush"), "The Warrior's command face has no Ambush")
	warrior.deployed = true
	check(warrior.has_kw("ambush") and warrior.kw("raid") == 1, "The Warrior's deployed face has both printed keywords")
	m = funded_match()
	var krennic := m._new_inst("SOR_001", 0)
	krennic.deployed = true
	m._put_in_play(krennic, "ground", false)
	var damaged := add_unit(m, 0, "SOR_095")
	var fresh := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	damaged.damage = 1
	enemy.damage = 1
	check(krennic.kw("restore") == 2 and damaged.power() == damaged.printed_power() + 1
		and fresh.power() == fresh.printed_power() and enemy.power() == enemy.printed_power(),
		"Deployed Krennic has Restore and buffs only damaged friendly units")


func test_token_and_trait_batch() -> void:
	var m := funded_match()
	var healer := add_unit(m, 0, "ASH_127")
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	m.players[0].base.damage = 4
	m.defeat(enemy)
	m.pump()
	check(m.players[0].base.damage == 4, "The heal ignores an enemy defeat")
	m.defeat(ally)
	m.pump()
	check(m.players[0].base.damage == 3, "Another friendly defeat heals its controller's base")
	m.defeat(healer)
	m.pump()
	check(m.players[0].base.damage == 3, "The healer's own defeat does not trigger its heal")
	m = blank_match()
	var hand: int = m.players[0].hand.size()
	var deck: int = m.players[0].deck.size()
	apply_printed_rule(m, "ASH_260", "when_played")
	check(m.submit_choice([0]) and m.players[0].hand.size() == hand and m.players[0].deck.size() == deck,
		"Declining the optional draw does not discard a card")
	apply_printed_rule(m, "ASH_260", "when_played")
	check(m.submit_choice([1]) and m.players[0].hand.size() == hand + 1
		and m.submit_choice(m.pending.get("options", []).slice(0, 1))
		and m.players[0].hand.size() == hand and m.players[0].deck.size() == deck - 1,
		"The when-played effect draws first and then discards a chosen card")
	m = funded_match()
	var first := put_in_hand(m, "SOR_095")
	var second := put_in_hand(m, "SOR_128")
	apply_printed_rule(m, "HMW_008", "action")
	check(m.submit_choice([first.uid]) and m.submit_choice([second.uid]) and first.in_play() and second.in_play(),
		"The commander's action plays two units sequentially")
	var resource_count: int = m.players[0].resources.size()
	var before_units: int = m.players[0].units.size()
	apply_printed_rule(m, "HMW_150", "event")
	check(m.players[0].units.size() == before_units + floori(float(resource_count) / 3),
		"The event creates one Beast per three resources, including exhausted resources")
	m = funded_match()
	var wing1 := add_unit(m, 0, "SOR_231")
	var wing2 := add_unit(m, 0, "SOR_231")
	var marine := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "JTL_261", "event")
	var options: Array = m.pending.get("options", [])
	check(wing1.uid in options and wing2.uid in options and not marine.uid in options, "Only space units can attack for the event")
	var target: int = m.players[1].base.uid
	check(m.submit_choice([wing1.uid]) and m.submit_choice([target]) and m.pending.get("options") == [wing2.uid]
		and m.submit_choice([wing2.uid]) and m.submit_choice([target]) and wing1.exhausted and wing2.exhausted,
		"The event resolves attacks with two distinct space units in sequence")
	m = funded_match()
	m.players[1].credits = 2
	apply_printed_rule(m, "LAW_106", "when_played")
	check(m.submit_choice([0]) and m.players[1].credits == 2, "Defeating the enemy Credit is optional")
	apply_printed_rule(m, "LAW_106", "when_played")
	check(m.submit_choice([1]) and m.players[1].credits == 1 and m.players[0].credits == 0, "The effect defeats one opposing Credit")
	ally = add_unit(m, 0, "ASH_030")
	enemy = add_unit(m, 1, "ASH_030")
	apply_printed_rule(m, "LOF_033", "on_attack")
	var late := add_unit(m, 1, "ASH_030")
	check(ally.has_trait("force") and not enemy.has_trait("force") and late.has_trait("force"),
		"Only enemies in play at resolution lose Force")
	m._expire("phase")
	check(enemy.has_trait("force"), "The suppressed trait returns when the phase ends")


func test_enter_play_triggers() -> void:
	var m := funded_match()
	var greef := m._new_inst("ASH_017", 0)
	m.players[0].leader = greef
	greef.zone = "leader"
	var marine := put_in_hand(m, "SOR_095")
	m._play_card(0, marine, false)
	m.pump()
	check(m.pending.get("kind") == "yesno" and m.submit_choice([1]) and greef.exhausted
		and marine.upgrades.size() == 1 and marine.upgrades[0].id == lib.token_ids["advantage"],
		"Greef exhausts to give Advantage to the unit just played")
	var first_token := m.create_unit_token(0, "beast")
	m.pump()
	check(m.pending.is_empty() and first_token.upgrades.is_empty(), "Exhausted Greef cannot pay to buff a new token")
	m._deploy_leader(0, greef)
	m.pump()
	check(greef.upgrades.is_empty(), "Deployment alone does not trigger Greef's played-or-created ability")
	var second_token := m.create_unit_token(0, "beast")
	m.pump()
	check(second_token.upgrades.size() == 1 and second_token.upgrades[0].id == lib.token_ids["advantage"],
		"Deployed Greef gives Advantage to the created unit without exhausting")
	m = funded_match()
	var outcast := add_unit(m, 0, "ASH_041")
	m.pump()
	marine = add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	m.pump()
	check(outcast.power() == outcast.printed_power() + 1 and marine.power() == marine.printed_power() + 1
		and enemy.power() == enemy.printed_power(), "Outcast buffs each friendly unit as it enters, including itself")
	add_unit(m, 0, "HMW_225")
	m.pump()
	var ambusher := add_unit(m, 0, "LOF_210")
	var enemy_ambusher := add_unit(m, 1, "LOF_210")
	while not m.pending.is_empty():
		m.submit_choice(m.pending.get("options", []).slice(0, m.pending.get("min", 1)))
	m.pump()
	while not m.pending.is_empty():
		m.submit_choice(m.pending.get("options", []).slice(0, m.pending.get("min", 1)))
	check(ambusher.kw("raid") == 1 and ambusher.has_kw("saboteur")
		and not enemy_ambusher.has_kw("saboteur") and not marine.has_kw("saboteur"),
		"Boba Fett buffs only a friendly unit that enters with Ambush")


func test_base_attack_triggers() -> void:
	for id in ["ASH_160", "TWI_166"]:
		var m := funded_match()
		var watcher := add_unit(m, 0, id, false)
		var ship := add_unit(m, 1, "SOR_231")
		m.begin_attack(ship, m.players[0].base)
		m.pump()
		check(watcher.exhausted, "%s ignores space attacks on the base" % id)
		var ground := add_unit(m, 1, "SOR_095")
		m.begin_attack(ground, m.players[0].base)
		m.pump()
		check(not watcher.exhausted, "%s readies on an enemy ground attack against the base" % id)
		watcher.exhausted = true
		ground.exhausted = false
		m.begin_attack(ground, m.players[0].base)
		m.pump()
		check(watcher.exhausted == (id == "ASH_160"), "Kachirho's printed round limit does not affect Aurra")
	var m := funded_match()
	add_unit(m, 0, "SHD_241")
	var guard := add_unit(m, 0, "SOR_231")
	var enemy := add_unit(m, 1, "SOR_231")
	m.begin_attack(enemy, m.players[0].base)
	m.pump()
	check(m.pending.get("options") == [guard.uid] and m.submit_choice([guard.uid]) and guard.shield_count() == 1,
		"Kragan Gorr can shield a friendly unit only in the base attacker's arena")


func test_static_ability_filters() -> void:
	var m := funded_match()
	add_unit(m, 0, "ASH_100")
	add_unit(m, 0, "HMW_141")
	var normal := add_unit(m, 0, "SOR_095")
	var sentinel := add_unit(m, 0, "ASH_030")
	check(normal.power() == normal.printed_power() + 1 and normal.max_hp() == normal.printed_hp() + 1
		and sentinel.power() == sentinel.printed_power(), "Rex buffs units without abilities")
	sentinel.mods.append({"kw": "raid", "v": 2, "dur": "phase"})
	check(sentinel.power() == sentinel.printed_power() + 2 and sentinel.max_hp() == sentinel.printed_hp() + 2,
		"Gallius Rax counts different keywords rather than the total keyword values")
	var imprisoned := m._new_inst("SHD_072", 1)
	m.attach_upgrade(imprisoned, sentinel)
	check(sentinel.abilities().is_empty() and not sentinel.has_kw("sentinel") and not sentinel.has_kw("raid")
		and sentinel.power() == sentinel.printed_power() + imprisoned.printed_power() + 1,
		"Imprisoned removes both printed and gained abilities so Rex replaces Rax's bonus")
	m.defeat(imprisoned)
	var exile := m._new_inst("SEC_054", 1)
	m.attach_upgrade(exile, sentinel)
	check(sentinel.abilities().is_empty() and sentinel.has_kw("grit") and not sentinel.has_kw("sentinel")
		and not sentinel.has_kw("raid") and not sentinel.has_trait("force"), "Exiled from the Force leaves only Grit and removes Force")
	m.defeat(exile)
	check(sentinel.has_trait("force") and sentinel.has_kw("sentinel") and sentinel.has_kw("raid"),
		"Unattaching the ability-suppressing upgrade restores the host's traits and abilities")

	m = funded_match()
	var kelleran := add_unit(m, 0, "ASH_206")
	var zero_ally := add_unit(m, 0, "SOR_095")
	var zero_enemy := add_unit(m, 1, "SOR_095")
	zero_ally.mods.append({"p": -zero_ally.power(), "dur": "phase"})
	zero_enemy.mods.append({"p": -zero_enemy.power(), "dur": "phase"})
	var high := add_unit(m, 1, "SOR_095")
	check(kelleran.power() == kelleran.printed_power() + 2 and high.power() > 0, "Kelleran counts other zero-power units on both sides")
	m._expire("phase")
	check(kelleran.power() == kelleran.printed_power(), "Kelleran recalculates the bonus when other units regain power")

	m = blank_match()
	add_unit(m, 0, "IC27_038")
	var hand0: int = m.players[0].hand.size()
	var hand1: int = m.players[1].hand.size()
	m._end_action_phase()
	m.pump()
	check(m.players[0].hand.size() == hand0 + m.rules.regroup_draw + 1
		and m.players[1].hand.size() == hand1 + m.rules.regroup_draw, "Holdo draws one extra card for her controller during regroup")


func test_host_upgrade_removal() -> void:
	for rule in [["LOF_147", "when_played"], ["SEC_149", "when_played"], ["SOR_170", "event"]]:
		var m := funded_match()
		var host := add_unit(m, 1, "ASH_030")
		var other := add_unit(m, 1, "SOR_095")
		var regular := m._new_inst("SOR_069", 1)
		var unique := m._new_inst("LOF_140", 1)
		m.attach_upgrade(regular, host)
		m.attach_upgrade(unique, host)
		m.attach_token(other, "experience")
		apply_printed_rule(m, rule[0], rule[1])
		check(host.uid in m.pending.get("options", []) and m.submit_choice([host.uid]), "%s chooses an upgrade host" % rule[0])
		if rule[0] != "SEC_149":
			check(m.pending.get("options") == [regular.uid, unique.uid] and m.submit_choice([regular.uid]),
				"%s allows any number of upgrades on only the selected host" % rule[0])
		check(regular.zone == "discard" and unique.attached_to == host and other.upgrades.size() == 1,
			"%s defeats the selected regular upgrade and leaves the others attached" % rule[0])


func test_vehicle_and_attack_choices() -> void:
	var m := funded_match()
	var ship := add_unit(m, 0, "SOR_231", false)
	var enemy_ship := add_unit(m, 1, "SOR_231")
	apply_printed_rule(m, "JTL_206", "event")
	check(m.submit_choice([ship.uid]) and not ship.exhausted and enemy_ship.uid in m.attack_targets(ship)
		and not m.players[1].base.uid in m.attack_targets(ship), "Fly Casual readies a Vehicle and restricts base attacks")
	m._expire("phase")
	check(m.players[1].base.uid in m.attack_targets(ship), "Fly Casual's restriction expires with the phase")
	apply_printed_rule(m, "JTL_147", "on_attack")
	check(m.pending.is_empty(), "Black One cannot deal bonus damage without Poe")
	var poe := m._new_inst("JTL_013", 0)
	poe.zone = "leader"
	m.players[0].leader = poe
	apply_printed_rule(m, "JTL_147", "on_attack")
	check(m.submit_choice([enemy_ship.uid]) and enemy_ship.damage == 1, "Black One can deal bonus damage with Poe on the leader side")
	var ground := add_unit(m, 1, "ASH_030")
	apply_printed_rule(m, "SEC_207", "when_defeated")
	check(m.submit_choice([0]) and ground.exhausted and not enemy_ship.exhausted and not ship.exhausted,
		"Lightmaker exhausts enemy units only in the chosen arena")
	var bounty := add_unit(m, 1, "SHD_195")
	for trigger in ["when_played", "on_attack"]:
		apply_printed_rule(m, "SHD_171", trigger)
		check(m.pending.get("options") == [bounty.uid] and m.submit_choice([]),
			"Covetous Rivals can target only a unit with a Bounty on either printed trigger")
	apply_printed_rule(m, "SHD_171", "when_played")
	check(m.submit_choice([bounty.uid]) and bounty.damage == 2, "Covetous Rivals deals its printed two damage")
	m.attack = {"t": ground.uid}
	apply_printed_rule(m, "SOR_142", "on_attack")
	var options: Array = m.pending.get("options", [])
	check(ground.uid in options and m.players[0].base.uid in options and m.players[1].base.uid in options
		and not bounty.uid in options and m.submit_choice([ground.uid]) and ground.damage == 1,
		"Sabine can target the defender or either base")


func test_raid_and_rebel_discount() -> void:
	var m := funded_match()
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	ally.mods.append({"kw": "raid", "v": 2, "dur": "phase"})
	enemy.mods.append({"kw": "raid", "v": 2, "dur": "phase"})
	var marchion := add_unit(m, 0, "LOF_186")
	check(ally.kw("raid") == 4 and enemy.kw("raid") == 2, "Marchion Ro doubles only friendly Raid")
	m.defeat(marchion)
	check(ally.kw("raid") == 2, "Friendly Raid returns to its original amount after Marchion leaves")
	var operation := m._new_inst("HMW_173", 0)
	m.players[0].leader = null
	var original := m.play_cost(0, operation)
	var leader := m._new_inst("SOR_005", 0)
	leader.zone = "leader"
	m.players[0].leader = leader
	check(m.play_cost(0, operation) == original - 1, "A friendly Rebel leader discounts Rebel Operation")
	m._deploy_leader(0, leader)
	m.pump()
	check(m.play_cost(0, operation) == original - 1, "A deployed Rebel leader is counted once")
	m.return_to_hand(enemy)
	check(m.play_cost(0, operation) == original - 1, "Removing an opposing Rebel does not change the discount")


func test_player_choice_effects() -> void:
	var m := funded_match()
	var hands: Array = [m.players[0].hand.size(), m.players[1].hand.size()]
	apply_printed_rule(m, "LAW_048", "on_attack")
	check(m.submit_choice([0]) and m.players[0].hand.size() == hands[0] and m.players[1].hand.size() == hands[1],
		"Declining the two-player draw changes neither hand")
	apply_printed_rule(m, "LAW_048", "on_attack")
	check(m.submit_choice([1]) and m.players[0].hand.size() == hands[0] + 1 and m.players[1].hand.size() == hands[1] + 1,
		"Accepting the two-player draw draws for both players")
	apply_printed_rule(m, "SOR_045", "when_defeated")
	check(m.submit_choice([1]) and m.players[0].hand.size() == hands[0] + 1 and m.players[1].hand.size() == hands[1] + 2,
		"Choosing only the opponent draws only for the opponent")
	m = funded_match()
	var imperial := put_in_hand(m, "SOR_128")
	var foe := add_unit(m, 1, "SOR_095", false)
	apply_printed_rule(m, "SOR_129", "action")
	check(m.submit_choice([imperial.uid]) and imperial.in_play() and not imperial.exhausted and m.pending.get("player") == 1
		and m.submit_choice([foe.uid]) and not foe.exhausted, "The Imperial unit enters ready and the opponent can ready a unit by choice")
	apply_printed_rule(m, "TS26_054", "when_defeated")
	check(m.pending.get("player") == 1 and m.pending.get("min") == 0 and m.submit_choice([foe.uid]) and foe.upgrades.size() == 1,
		"The opponent chooses whether and where to give Experience")
	var foe2 := add_unit(m, 1, "SOR_231")
	apply_printed_rule(m, "TWI_078", "event")
	check(foe.zone == "discard" and foe2.zone == "discard" and imperial.in_play(),
		"The chosen opponent loses every unit and the event controller keeps theirs")


func test_owned_unit_recovery() -> void:
	var m := funded_match()
	var gifted := add_unit(m, 0, "SOR_095")
	var stolen := add_unit(m, 0, "SOR_128")
	var locally_controlled := add_unit(m, 0, "SOR_095")
	var enemy_owned := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "LAW_002", "action")
	check(m.submit_choice([gifted.uid]) and gifted.controller == 1 and m.players[0].credits == 1,
		"Giving a friendly unit to the opponent creates a Credit for the leader's controller")
	m.take_control(stolen, 1)
	var before: int = m.players[0].hand.size()
	apply_printed_rule(m, "LAW_002", "when_deployed", true)
	var options: Array = m.pending.get("options", [])
	check(options.has(gifted.uid) and options.has(stolen.uid) and options.size() == 2
		and m.submit_choice([gifted.uid, stolen.uid]) and gifted.zone == "discard" and stolen.zone == "discard"
		and m.players[0].credits == 3 and m.players[0].hand.size() == before + 2
		and locally_controlled.in_play() and enemy_owned.in_play(), "Deployment defeats only the chosen owned units controlled by the opponent and pays for each")


func test_credits_ambush_and_initiative() -> void:
	var m := funded_match()
	var captain := add_unit(m, 0, "LAW_117")
	m.players[0].credits = 1
	m.players[1].credits = 2
	var resources: int = m.players[1].ready_resources()
	check(m.players[1].available() == resources and m.players[0].spendable_credits() == 1,
		"Conveyex blocks only enemy Credits from paying costs")
	m.pay(1, resources)
	check(m.players[1].credits == 2, "Paying costs does not consume suppressed Credits")
	apply_printed_rule(m, "LAW_221", "on_attack")
	check(m.players[0].credits == 2 and m.players[1].credits == 1, "Gorn transfers a Credit even if its abilities are suppressed")
	m.defeat(captain)
	check(m.players[1].available() == 1, "The Credit's ability returns when Conveyex leaves")

	m = funded_match()
	add_unit(m, 0, "HMW_053")
	var ambusher := put_in_hand(m, "LOF_210")
	m._play_card(0, ambusher, false)
	m.pump()
	var target: int = m.players[1].base.uid
	check(m.pending.get("options") == [target] and m.submit_choice([target]) and ambusher.exhausted
		and m.players[1].base.damage == ambusher.printed_power(), "Fett's Firespray permits an Ambush attack directly on the base")

	for claimant in 2:
		m = funded_match()
		var ally := add_unit(m, 0, "SOR_095")
		var enemy := add_unit(m, 1, "SOR_095")
		apply_printed_rule(m, "LOF_203", "event")
		check(not ally.exhausted and not enemy.exhausted, "Premonition delays its exhaustion")
		m._claim_token(claimant, "initiative")
		m.pump()
		check(ally.exhausted == (claimant == 0) and enemy.exhausted == (claimant == 0)
			and m.next_initiative_effects.is_empty(), "Premonition resolves only when its controller claims initiative this phase")


func test_captive_and_replay_choices() -> void:
	var m := funded_match()
	var speeder := put_in_hand(m, "SHD_161")
	m._play_card(0, speeder, false)
	m.pump()
	check(speeder.controller == 1 and speeder.owner == 0, "Playing the Landspeeder from hand gives it to the opponent")
	m.defeat(speeder)
	m.pump()
	check(m.pending.get("player") == 0 and m.submit_choice([0]) and speeder.in_play() and speeder.controller == 0
		and speeder.upgrades.size() == 1 and speeder.upgrades[0].id == lib.token_ids["experience"],
		"The owner can collect the Landspeeder's Bounty from discard without gifting it again")
	m.defeat(speeder)
	m.pump()
	check(m.pending.get("player") == 1 and m.submit_choice([0]) and speeder.zone == "discard",
		"The opponent cannot play a Landspeeder they do not own from its Bounty")
	for captured in [false, true]:
		m = funded_match()
		var host := add_unit(m, 0, "SOR_095")
		var offer := m._new_inst("SHD_226", 1)
		m.attach_upgrade(offer, host)
		var guard := add_unit(m, 1, "SOR_095")
		if captured:
			m.capture(guard, host)
		else:
			m.defeat(host)
		m.pump()
		check(m.pending.get("player") == 1 and m.submit_choice([0]) and host.controller == 1
			and host.in_play() and not host.exhausted and not host.uid in guard.flags.get("captives", []),
			"Unrefusable Offer plays the unit ready from either defeat or capture")
		m._end_action_phase()
		m.pump()
		check(host.zone == "discard" and host in m.players[0].discard, "The offered unit is defeated at regroup")
	m = funded_match()
	var own_guard := add_unit(m, 0, "SOR_095")
	var opposing_guard := add_unit(m, 1, "SOR_095")
	var own_captive := add_unit(m, 0, "SOR_128")
	var enemy_captive := add_unit(m, 1, "SOR_128")
	m.capture(own_guard, enemy_captive)
	m.capture(opposing_guard, own_captive)
	apply_printed_rule(m, "SHD_243", "event")
	check(m.pending.get("options") == [enemy_captive.uid] and m.pending.get("hidden_cards", false)
		and m.submit_choice([enemy_captive.uid]) and enemy_captive.zone == "discard"
		and own_guard.flags.get("captives", []).is_empty(), "Only a card held by a friendly guard can be discarded")
	apply_printed_rule(m, "SHD_076", "event")
	check(m.submit_choice([opposing_guard.uid]) and opposing_guard.exhausted and m.pending.get("min") == 0
		and m.submit_choice([own_captive.uid]) and own_captive.in_play() and own_captive.exhausted
		and own_captive.controller == 0 and opposing_guard.flags.get("captives", []).is_empty(),
		"The selected guard exhausts and the rescued captive returns exhausted under its owner")


func test_timed_ability_loss() -> void:
	var m := funded_match()
	var cheap := add_unit(m, 1, "ASH_030")
	var costly := add_unit(m, 1, "ASH_030")
	costly.data = costly.data.duplicate()
	costly.data["cost"] = 4
	var event := m._new_inst("LAW_132", 0)
	var abilities := event.abilities_with("event")
	check(abilities.size() == 1, "The Tree Remembers has its printed ability")
	if abilities.is_empty():
		return
	m.push_ability(event, abilities[0])
	m.pump()
	check(m.submit_choice([cheap.uid]) and cheap.zone == "discard", "The Tree Remembers defeats its target at cost three")
	m.push_ability(event, abilities[0])
	m.pump()
	check(m.submit_choice([costly.uid]) and costly.in_play() and not costly.has_kw("sentinel"),
		"The Tree Remembers blanks a cost-four target without defeating it")
	m._expire("phase")
	check(costly.has_kw("sentinel"), "Ability loss from The Tree Remembers ends with the phase")

	var silence := m._new_inst("JTL_244", 0)
	var silence_abilities := silence.abilities_with("event")
	check(silence_abilities.size() == 1, "There Is No Escape has its printed ability")
	if silence_abilities.is_empty():
		return
	var ally := add_unit(m, 0, "ASH_030")
	m.push_ability(silence, silence_abilities[0])
	m.pump()
	check(m.submit_choice([ally.uid, costly.uid]) and not ally.has_kw("sentinel") and not costly.has_kw("sentinel"),
		"There Is No Escape can blank multiple units on either side")
	ally.mods.append({"kw": "saboteur", "dur": "round"})
	m._expire("phase")
	check(not ally.has_kw("saboteur") and not ally.has_kw("sentinel"), "Round-long blanking blocks gained keywords across phases")
	m._expire("round")
	check(ally.has_kw("sentinel") and costly.has_kw("sentinel"), "Round-long blanking expires at the end of the round")


func test_thrawn_unit_counts() -> void:
	for equal in [false, true]:
		var m := funded_match()
		var thrawn := m._new_inst("ASH_004", 0)
		var ally := add_unit(m, 0, "SOR_095")
		if equal:
			add_unit(m, 1, "SOR_095")
		m.players[0].base.damage = 5
		var actions := thrawn.abilities_with("action")
		check(not actions.is_empty(), "Thrawn has his command action")
		if actions.is_empty():
			continue
		m.push_ability(thrawn, actions[0])
		m.pump()
		check(m.submit_choice([ally.uid]) and m.submit_choice([m.players[1].base.uid]), "Thrawn commands a friendly unit to attack")
		check(m.players[0].base.damage == (3 if equal else 5) and not ally.has_kw("restore"),
			"Thrawn grants Restore only at equal unit counts and only during the attack")
	var m := funded_match()
	var thrawn := m._new_inst("ASH_004", 0)
	thrawn.deployed = true
	var friendly := add_unit(m, 0, "SOR_095")
	var foe := add_unit(m, 1, "SOR_095")
	var attacks := thrawn.abilities_with("on_attack")
	check(not attacks.is_empty(), "Deployed Thrawn has his attack ability")
	if attacks.is_empty():
		return
	m.push_ability(thrawn, attacks[0])
	m.pump()
	check(m.pending.is_empty() and foe.in_play(), "Deployed Thrawn cannot defeat a unit at equal counts")
	add_unit(m, 0, "SOR_128")
	m.push_ability(thrawn, attacks[0])
	m.pump()
	check(m.pending.get("options") == [foe.uid] and m.submit_choice([foe.uid])
		and foe.zone == "discard" and friendly.in_play(), "When ahead in units, deployed Thrawn can defeat an enemy non-leader")


func test_sentinel_suppression() -> void:
	var m := funded_match()
	var marrok := add_unit(m, 0, "ASH_030")
	var enemy := add_unit(m, 1, "ASH_030")
	check(marrok.has_kw("sentinel") and not marrok.has_kw("saboteur"), "Marrok has printed Sentinel without an upgrade")
	var upgrade := put_in_hand(m, "SOR_069")
	check(m.do_action({"a": "play", "uid": upgrade.uid}) and m.submit_choice([marrok.uid]), "Marrok can receive an upgrade")
	check(marrok.has_kw("saboteur") and not marrok.has_kw("sentinel") and enemy.has_kw("sentinel"),
		"Upgraded Marrok trades his own Sentinel for Saboteur")
	m.defeat(upgrade)
	check(marrok.has_kw("sentinel") and not marrok.has_kw("saboteur"), "Removing Marrok's upgrade restores his printed keyword")
	var poe := add_unit(m, 0, "ASH_040")
	check(not marrok.has_kw("sentinel") and not enemy.has_kw("sentinel"), "Poe suppresses Sentinel on both sides")
	m.defeat(poe)
	check(marrok.has_kw("sentinel") and enemy.has_kw("sentinel"), "Poe's suppression ends when he leaves play")


func test_ive_found_them() -> void:
	for id in ["IBH_009", "IBH_025"]:
		var m := funded_match()
		var ps: PlayerState = m.players[0]
		var event := m._new_inst(id, 0)
		var abilities := event.abilities_with("event")
		check(abilities.size() == 1, "I've Found Them has its printed event ability")
		if abilities.is_empty():
			continue
		var unit := m._new_inst("SOR_095", 0)
		var other_unit := m._new_inst("SOR_128", 0)
		var non_unit := m._new_inst("SOR_126", 0)
		var fourth := m._new_inst("SOR_231", 0)
		var cards := [unit, non_unit, other_unit, fourth]
		for card in cards:
			card.zone = "deck"
		ps.deck = cards.duplicate()
		m.push_ability(event, abilities[0])
		m.pump()
		check(m.pending.get("options", []) == [unit.uid, other_unit.uid], "Only revealed units are eligible to draw")
		check(not m.submit_choice([]), "Drawing a revealed unit is required")
		check(m.submit_choice([other_unit.uid]) and other_unit in ps.hand and unit in ps.discard
			and non_unit in ps.discard and ps.deck == [fourth], "Draw the chosen unit and discard the rest of the reveal")
		var misses := [m._new_inst("SOR_126", 0), m._new_inst("SOR_126", 0)]
		for card in misses:
			card.zone = "deck"
		ps.deck = misses.duplicate()
		m.push_ability(event, abilities[0])
		m.pump()
		check(m.pending.is_empty() and ps.deck.is_empty() and misses.all(func(card): return card in ps.discard),
			"All revealed cards are discarded if a short deck reveals no units")


func test_bo_katan_each_arena() -> void:
	for deployed in [false, true]:
		var m := funded_match()
		var leader := m._new_inst("ASH_010", 0)
		leader.deployed = deployed
		var trigger := "on_attack" if deployed else "action"
		var abilities := leader.abilities_with(trigger)
		check(abilities.size() == 1, "Bo-Katan has her printed %s ability" % trigger)
		if abilities.is_empty():
			continue
		add_unit(m, 0, "SOR_095")
		var units: int = m.players[0].units.size()
		m.push_ability(leader, abilities[0])
		m.pump()
		check(m.players[0].units.size() == units, "Bo-Katan produces no token with ground units only")
		add_unit(m, 1, "SOR_231")
		m.push_ability(leader, abilities[0])
		m.pump()
		check(m.players[0].units.size() == units, "An enemy ship does not satisfy Bo-Katan's condition")
		add_unit(m, 0, "SOR_231")
		m.push_ability(leader, abilities[0])
		m.pump()
		check(m.players[0].units.size() == units + 2 and m.players[0].units.back().id == lib.token_ids["mandalorian"],
			"Bo-Katan creates one Mandalorian token with friendly units in both arenas")


func test_attack_trigger_order() -> void:
	var m := funded_match()
	var attacker := add_unit(m, 0, "SOR_095")
	var defender := add_unit(m, 1, "SOR_088")
	var attack_rule := {"trigger": "on_attack", "text": "Draw a card", "effects": [{"op": "draw"}]}
	var defense_rule := {"trigger": "when_attacked", "text": "Defeat the attacker", "effects": [{"op": "defeat", "t": {"s": "it"}}]}
	attacker.mods.append({"kw": "restore", "v": 1, "abilities": [attack_rule]})
	defender.mods.append({"abilities": [defense_rule]})
	m.players[0].base.damage = 3
	check(m.do_action({"a": "attack", "uid": attacker.uid, "target": defender.uid}) and m.pending.get("player") == 0
		and m.pending.get("options", []).size() == 2, "The active player chooses the first controller when both have triggers")
	check(m.submit_choice([1]) and attacker.zone == "discard" and m.pending.get("player") == 0,
		"The defender's trigger defeats the attacker before the attacker's abilities resolve")
	var restore_index: int = m.pending.get("labels", []).find_custom(func(label): return "Restore 1" in label)
	check(restore_index >= 0 and m.submit_choice([m.pending["options"][restore_index]]) and m.players[0].base.damage == 2
		and m.cards_drawn_this_phase[0] == 1 and defender.damage == 0,
		"The attacker controller orders the captured triggers even after the attacker leaves play")


func test_entry_trigger_order() -> void:
	for shield_first in [false, true]:
		var m := funded_match()
		var entering := add_unit(m, 0, "SOR_095", false)
		var defender := add_unit(m, 1, "SOR_095")
		entering.mods.append_array([{"kw": "shielded"}, {"kw": "ambush"}])
		m._on_unit_enters(entering, "when_played")
		m.pump()
		check(m.pending.get("op") == "_ordered_triggers" and m.submit_choice([0 if shield_first else 1]),
			"Shielded and Ambush can be ordered by their controller")
		check(defender.uid in m.pending.get("options", []) and m.submit_choice([defender.uid])
			and entering.in_play() == shield_first, "Resolving Shielded before Ambush prevents the retaliation from defeating the unit")


func test_cross_arena_attacks() -> void:
	var m := funded_match()
	var gunship := add_unit(m, 0, "SOR_212")
	var ground := add_unit(m, 1, "SOR_095")
	var space := add_unit(m, 1, "SOR_225")
	var ground_guard := add_unit(m, 1, "SOR_229")
	check(ground.uid in m.attack_targets(gunship) and space.uid in m.attack_targets(gunship),
		"Strafing Gunship can attack both arenas, even with a Sentinel in the other arena")
	var space_guard := add_unit(m, 1, "SOR_066")
	var screened := m.attack_targets(gunship)
	check(screened.size() == 2 and space_guard.uid in screened and ground_guard.uid in screened,
		"Space Sentinel protects the base and non-Sentinels, including ground units")
	gunship.mods.append({"kw": "saboteur"})
	check(m.do_action({"a": "attack", "uid": gunship.uid, "target": ground.uid}) and gunship.damage == 1,
		"Strafing Gunship with Saboteur attacks a ground unit and reduces its return damage by two")

	var ambush := funded_match()
	var airspeeder := put_in_hand(ambush, "JTL_259")
	var defender := add_unit(ambush, 1, "SOR_066")
	check(ambush.do_action({"a": "play", "uid": airspeeder.uid}) and defender.uid in ambush.pending.get("options", []),
		"Retrofitted Airspeeder can Ambush a space unit")
	check(ambush.submit_choice([defender.uid]) and defender.damage == airspeeder.data["power"] - 1,
		"Retrofitted Airspeeder deals one less combat damage to a space defender")

	var support := funded_match()
	var attacker := add_unit(support, 0, "SOR_095")
	var ship := add_unit(support, 1, "SOR_225")
	var red_leader := put_in_hand(support, "ASH_037")
	check(support.do_action({"a": "play", "uid": red_leader.uid}) and support.submit_choice([attacker.uid]),
		"Red Leader's Support can choose a ground unit")
	check(ship.uid in support.pending.get("options", []) and support.submit_choice([ship.uid]) and ship.zone == "discard",
		"Red Leader grants the ability to attack in either arena before a target is chosen")
	check(attacker.abilities_with("constant").all(func(ability): return ability.get("flag") != "attack_other_arena"),
		"The borrowed cross-arena ability expires after the attack")


func test_red_leader_pilots() -> void:
	var m := funded_match()
	var leader := put_in_hand(m, "JTL_101")
	var friendly_ship := add_unit(m, 0, "SOR_225")
	add_unit(m, 0, "JTL_034")
	add_unit(m, 1, "JTL_034")
	var pilot := m._new_inst("JTL_058", 0)
	m.attach_upgrade(pilot, friendly_ship)
	check(m.play_cost(0, leader) == 2, "Jump to Lightspeed Red Leader counts friendly Pilot units and upgrades only")
	check(m.do_action({"a": "play", "uid": leader.uid}), "Jump to Lightspeed Red Leader can be played at the discounted cost")
	var count: int = m.players[0].units.size()
	m.attach_upgrade(m._new_inst("JTL_058", 0), leader)
	m.pump()
	check(m.players[0].units.size() == count + 1 and m.players[0].units.back().name() == "X-Wing",
		"Attaching a Pilot to Jump to Lightspeed Red Leader creates an X-Wing")


func test_relentless() -> void:
	var m := funded_match()
	add_unit(m, 1, "SOR_089")
	var base: CardInst = m.players[0].base
	base.damage = 5
	var first := put_in_hand(m, "SOR_074")
	var ready: int = m.players[0].available()
	check(m.do_action({"a": "play", "uid": first.uid}) and first.zone == "discard"
		and m.pending.is_empty() and base.damage == 5 and m.players[0].available() == ready - 1
		and first in m.played_this_phase[0], "Relentless suppresses the first event after payment and still counts it as played")
	m.active = 0
	var second := put_in_hand(m, "SOR_074")
	check(m.do_action({"a": "play", "uid": second.uid}) and m.submit_choice([base.uid]) and base.damage == 2,
		"A later event resolves normally against Relentless")
	m.start_action_phase()
	m.active = 0
	var smuggled := m._new_inst("SHD_129", 0)
	m.move_to_resources(0, smuggled)
	var next_resource: CardInst = m.players[0].deck[0]
	ready = m.players[0].available()
	check(m.do_action({"a": "smuggle", "uid": smuggled.uid}) and smuggled.zone == "discard"
		and next_resource.zone == "resource" and next_resource.exhausted
		and m.players[0].available() == ready - 2 and m.pending.is_empty(),
		"The next round's first event is blanked even when smuggled and still pays its full Smuggle cost")

	var late := funded_match()
	base = late.players[0].base
	base.damage = 8
	first = put_in_hand(late, "SOR_074")
	check(late.do_action({"a": "play", "uid": first.uid}) and late.submit_choice([base.uid]) and base.damage == 5,
		"The first event resolves if Relentless has yet to enter play")
	add_unit(late, 0, "SOR_089")
	add_unit(late, 1, "SOR_089")
	late.active = 0
	second = put_in_hand(late, "SOR_074")
	check(late.do_action({"a": "play", "uid": second.uid}) and late.submit_choice([base.uid]) and base.damage == 2,
		"Relentless respects events already played and leaves its controller's events alone")
	late.start_action_phase()
	late.active = 0
	late.defeat(late.players[1].units[0])
	late.pump()
	first = put_in_hand(late, "SOR_074")
	check(late.do_action({"a": "play", "uid": first.uid}) and late.submit_choice([base.uid]) and base.damage == 0,
		"Only a live opposing Relentless blanks the first event")


func test_all_unit_selectors() -> void:
	var m := funded_match()
	var friendly_ground := add_unit(m, 0, "SOR_095")
	var enemy_ground := add_unit(m, 1, "SOR_095")
	var friendly_space := add_unit(m, 0, "SOR_225")
	var enemy_space := add_unit(m, 1, "SOR_225")
	var suppressor := put_in_hand(m, "SOR_039")
	check(m.do_action({"a": "play", "uid": suppressor.uid}) and m.pending.is_empty()
		and friendly_ground.exhausted and enemy_ground.exhausted and not friendly_space.exhausted
		and not enemy_space.exhausted, "AT-AT Suppressor exhausts all ground units on both sides and leaves space ready")
	m = funded_match()
	friendly_ground = add_unit(m, 0, "SOR_095")
	enemy_ground = add_unit(m, 1, "SOR_095")
	friendly_space = add_unit(m, 0, "SOR_225")
	enemy_space = add_unit(m, 1, "SOR_225")
	var disaster := put_in_hand(m, "SEC_078")
	check(m.do_action({"a": "play", "uid": disaster.uid}) and m.pending.is_empty()
		and friendly_space.zone == "discard" and enemy_space.zone == "discard"
		and friendly_ground.in_play() and enemy_ground.in_play(),
		"Hyperspace Disaster defeats allied and enemy space units while leaving ground intact")

	m = funded_match()
	friendly_ground = add_unit(m, 0, "SOR_095")
	enemy_space = add_unit(m, 1, "SOR_225")
	var king := put_in_hand(m, "TS26_016")
	check(m.do_action({"a": "play", "uid": king.uid}) and m.pending.is_empty()
		and friendly_ground.kw("restore") == 1 and enemy_space.kw("restore") == 1
		and king.kw("restore") == 1, "King Katuunko gives Restore to itself and both sides across arenas")
	m._expire("phase")
	check(friendly_ground.kw("restore") == 0 and enemy_space.kw("restore") == 0 and king.kw("restore") == 0,
		"King Katuunko's granted Restore expires with the phase")

	m = funded_match()
	var summa := add_unit(m, 0, "ASH_083")
	friendly_space = add_unit(m, 0, "SOR_225")
	enemy_space = add_unit(m, 1, "SOR_225")
	enemy_ground = add_unit(m, 1, "SOR_095")
	var enemy_base: CardInst = m.players[1].base
	check(m.do_action({"a": "attack", "uid": summa.uid, "target": enemy_base.uid})
		and friendly_space.zone == "discard" and enemy_space.zone == "discard"
		and summa.in_play() and enemy_ground.in_play() and enemy_base.damage == summa.power(),
		"Summa-verminoth defeats every other space unit on attack and still hits the base")


func test_fetts_firespray() -> void:
	for scenario in ["enemy", "hand", "boba_leader", "deployed_leader", "jango_unit", "boba_pilot"]:
		var m := funded_match()
		match scenario:
			"enemy":
				add_unit(m, 1, "SHD_138")
			"hand":
				put_in_hand(m, "SOR_179")
			"boba_leader", "deployed_leader":
				var boba := m._new_inst("SHD_008", 0)
				boba.zone = "leader"
				m.players[0].leader = boba
				if scenario == "deployed_leader":
					boba.deployed = true
					m._put_in_play(boba, "ground")
			"jango_unit":
				add_unit(m, 0, "SHD_138")
			"boba_pilot":
				var ship := add_unit(m, 0, "SOR_225")
				m.attach_upgrade(m._new_inst("JTL_189", 0), ship)
		var firespray := put_in_hand(m, "SOR_184")
		check(m.do_action({"a": "play", "uid": firespray.uid}) and firespray.in_play()
			and firespray.exhausted == (scenario in ["enemy", "hand"]), "Fett's Firespray checks title and control (%s)" % scenario)
	var action_match := funded_match()
	var firespray := add_unit(action_match, 0, "SOR_184", false)
	var unique := add_unit(action_match, 1, "SHD_138")
	var target := add_unit(action_match, 1, "SOR_095")
	var ready: int = action_match.players[0].available()
	check(action_match.do_action({"a": "ability", "uid": firespray.uid, "idx": 0})
		and unique.uid not in action_match.pending.get("options", []) and action_match.submit_choice([target.uid])
		and target.exhausted and action_match.players[0].available() == ready - 2,
		"Fett's Firespray can pay two resources to exhaust a non-unique unit while already exhausted")


func test_occupation_officer() -> void:
	for count in [5, 6, 7]:
		var rules := RuleSet.premier()
		rules.aspect_penalties = false
		var m := blank_match(rules)
		while m.players[0].resources.size() < count:
			m.move_to_resources(0, m.players[0].deck[0], true)
		while m.players[1].resources.size() < 7:
			m.move_to_resources(1, m.players[1].deck[0])
		var ally := add_unit(m, 0, "SOR_095")
		var foe := add_unit(m, 1, "SOR_066")
		var officer := put_in_hand(m, "HMW_242")
		check(m.do_action({"a": "play", "uid": officer.uid}), "Occupation Officer can be played with %d total resources" % count)
		if count == 5:
			check(m.pending.is_empty() and foe.upgrades.is_empty(), "The opponent's seven resources do not meet Occupation Officer's threshold")
			continue
		var targets: Array = m.pending.get("options", [])
		check(targets.size() == 3 and officer.uid in targets and ally.uid in targets and foe.uid in targets
			and m.pending.get("min") == 0, "Occupation Officer can target any unit or pass with %d total resources" % count)
		if count == 6:
			check(m.submit_choice([foe.uid]) and foe.upgrades.size() == 1 and foe.upgrades[0].name() == "Weakness"
				and foe.power() == foe.printed_power() - 1 and m.pending.is_empty(), "Occupation Officer attaches one Weakness at exactly six resources")
		else:
			check(m.submit_choice([]) and m.pending.is_empty() and foe.upgrades.is_empty()
				and ally.upgrades.is_empty() and officer.upgrades.is_empty(), "Passing Occupation Officer adds no token and completes the action")


func test_boba_disintegrator() -> void:
	for scenario in ["ready", "new", "old_exhausted", "base", "boba_first", "vambrace_first"]:
		var m := funded_match()
		var boba := add_unit(m, 0, "SOR_179")
		var target: CardInst = m.players[1].base if scenario == "base" else add_unit(m, 1, "SOR_046")
		if target.in_play():
			target.mods.append({"h": 2})
		if scenario != "new":
			m.end_round()
		m.active = 0
		if scenario in ["new", "old_exhausted"]:
			m.exhaust(target)
		if scenario in ["boba_first", "vambrace_first"]:
			m.attach_upgrade(m._new_inst("SHD_074", 0), boba)
		check(m.do_action({"a": "attack", "uid": boba.uid, "target": target.uid}), "Boba Fett attacks (%s)" % scenario)
		if scenario in ["boba_first", "vambrace_first"]:
			var labels: Array = m.pending.get("labels", [])
			var exhaust_option := labels.find_custom(func(label): return "Exhaust the defender" in label)
			check(exhaust_option >= 0 and m.submit_choice([exhaust_option if scenario == "vambrace_first" else 1 - exhaust_option]),
				"Boba Fett and the Vambrace can resolve in either order")
		var bonus := 3 if scenario in ["old_exhausted", "vambrace_first"] else 0
		check(target.damage == boba.power() + bonus and m.pending.is_empty(), "Boba Fett's conditional attack damage (%s)" % scenario)


func test_scaled_printed_effects() -> void:
	var m := funded_match()
	add_unit(m, 0, "SOR_095")
	add_unit(m, 0, "SOR_244")
	add_unit(m, 0, "SOR_225")
	var target := add_unit(m, 1, "SOR_088")
	var ackbar := put_in_hand(m, "SOR_097")
	check(m.do_action({"a": "play", "uid": ackbar.uid}) and m.submit_choice([target.uid]) and target.damage == 3,
		"Admiral Ackbar counts himself and the other units in the selected target's arena")

	var valance_match := funded_match()
	var valance := add_unit(valance_match, 0, "LAW_051")
	var ground := add_unit(valance_match, 1, "SOR_088")
	var extra_draw := valance_match._new_inst("SOR_095", 0)
	extra_draw.zone = "deck"
	valance_match.players[0].deck.append(extra_draw)
	valance_match.draw(0, 2)
	check(valance_match.do_action({"a": "attack", "uid": valance.uid, "target": valance_match.players[1].base.uid})
		and valance_match.submit_choice([ground.uid]) and ground.damage == 3,
		"Beilert Valance includes the draw from his On Attack together with earlier draws this phase")

	var purrgil_match := funded_match()
	var damaged := add_unit(purrgil_match, 0, "SOR_088")
	damaged.damage = damaged.max_hp() - 6
	add_unit(purrgil_match, 0, "HMW_067")
	var purrgil := put_in_hand(purrgil_match, "LOF_121")
	var original: int = purrgil_match.players[0].hand.size()
	check(purrgil_match.do_action({"a": "play", "uid": purrgil.uid}) and purrgil_match.players[0].hand.size() == original + 1,
		"Purrgil King draws for each friendly unit with seven remaining HP, excluding one with six")

	var sion_match := funded_match()
	var sion := put_in_hand(sion_match, "SEC_035")
	for _i in 2:
		sion_match.defeat(add_unit(sion_match, 1, "SOR_095"))
	sion_match.pump()
	check(sion_match.do_action({"a": "play", "uid": sion.uid}) and sion.power() == 7,
		"Darth Sion gains two Experience for the two enemy defeats this phase")
	sion_match.defeat(sion)
	sion_match.pump()
	check(sion.zone == "hand" and sion.power() == 5, "Darth Sion returns to hand using the power he had before losing upgrades")
	var untrained := add_unit(sion_match, 0, "SEC_035")
	sion_match.defeat(untrained)
	sion_match.pump()
	check(untrained.zone == "discard", "Darth Sion stays defeated below his power threshold")

	var raddus_match := funded_match()
	var raddus := add_unit(raddus_match, 0, "JTL_104")
	check(not raddus.has_kw("sentinel"), "Raddus does not count himself toward Sentinel")
	add_unit(raddus_match, 0, "JTL_102")
	check(raddus.has_kw("sentinel"), "Raddus gains Sentinel with another Resistance card")
	var enemy := add_unit(raddus_match, 1, "SOR_088")
	raddus_match.attach_token(raddus, "experience")
	raddus_match.defeat(raddus)
	raddus_match.pump()
	check(raddus_match.submit_choice([enemy.uid]) and enemy.zone == "discard",
		"Raddus deals nine When Defeated damage from his power with the upgrade")

	var wookiees := funded_match()
	add_unit(wookiees, 0, "SOR_196")
	add_unit(wookiees, 0, "HMW_046")
	var king := put_in_hand(wookiees, "HMW_123")
	var resources: int = wookiees.players[0].resources.size()
	var ready: int = wookiees.players[0].available()
	check(wookiees.do_action({"a": "play", "uid": king.uid}) and wookiees.players[0].resources.size() == resources + 2
		and wookiees.players[0].available() == ready - king.cost() + 2,
		"King Grakchawwaa resources and readies two cards for two other Wookiees")

	var pykes := funded_match()
	var ally := add_unit(pykes, 0, "SOR_095")
	var victim := add_unit(pykes, 1, "SOR_088")
	pykes.attach_token(ally, "experience")
	var backed := put_in_hand(pykes, "TS26_058")
	check(pykes.do_action({"a": "play", "uid": backed.uid}) and pykes.submit_choice([ally.uid])
		and pykes.submit_choice([victim.uid]) and victim.damage == 2,
		"Backed by the Pykes gives Experience before counting the tokens for its damage")


func test_ambush_combat_auras() -> void:
	var m := funded_match()
	add_unit(m, 0, "SHD_219")
	var purrgil := put_in_hand(m, "ASH_207")
	var defender := add_unit(m, 1, "LOF_121")
	check(m.do_action({"a": "play", "uid": purrgil.uid}) and m.submit_choice([defender.uid])
		and defender.damage == 5 and purrgil.damage == 1,
		"Heroic Purrgil gains two power and Enfys Nest weakens the defender during Ambush")
	m.exhaust(purrgil, false)
	m.begin_attack(purrgil, defender)
	m.pump()
	check(defender.damage == 8 and purrgil.damage == 5, "Both Ambush modifiers are absent from a regular attack")


func test_optional_trigger_limit() -> void:
	var m := funded_match()
	var gar := add_unit(m, 0, "ASH_047")
	var first := put_in_hand(m, "SOR_057")
	var second := put_in_hand(m, "SOR_057")
	var third := put_in_hand(m, "SOR_057")
	check(m.do_action({"a": "play", "uid": first.uid}) and m.submit_choice([gar.uid]) and m.pending.get("kind") == "yesno"
		and m.submit_choice([0]) and m.players[0].units.size() == 1,
		"Declining Gar Saxon's Mandalorian token leaves his once-per-round trigger available")
	m.active = 0
	check(m.do_action({"a": "play", "uid": second.uid}) and m.submit_choice([gar.uid]) and m.submit_choice([1])
		and m.players[0].units.size() == 2 and m.players[0].units.back().is_token,
		"Gar Saxon still creates a token after declining earlier in the round")
	m.active = 0
	check(m.do_action({"a": "play", "uid": third.uid}) and m.submit_choice([gar.uid]) and m.pending.is_empty()
		and m.players[0].units.size() == 2, "Gar Saxon's trigger is spent once he creates the token")


func test_hands_and_force_events() -> void:
	for use_force in [false, true]:
		var m := funded_match()
		var event := put_in_hand(m, "LOF_175")
		m.players[0].force_token = true
		check(m.do_action({"a": "play", "uid": event.uid}) and m.submit_choice([int(use_force)]),
			"Do or Do Not lets the player decline or spend their Force token")
		check(m.cards_drawn_this_phase[0] == 1 + int(use_force) and m.players[0].force_token != use_force,
			"Do or Do Not draws one when declined and two when the token is spent")

	var m := funded_match()
	var exhausted := add_unit(m, 0, "SOR_095", false)
	var ready := add_unit(m, 0, "SOR_095")
	var calm := put_in_hand(m, "LOF_054")
	check(m.do_action({"a": "play", "uid": calm.uid}) and m.submit_choice([ready.uid])
		and ready.exhausted and ready.shield_count() == 1 and ready.power() == 5,
		"Calm in the Storm exhausts a friendly unit and grants a Shield and two Experience")
	var second := put_in_hand(m, "LOF_054")
	m.active = 0
	check(m.do_action({"a": "play", "uid": second.uid}) and m.submit_choice([exhausted.uid]) and exhausted.upgrades.is_empty(),
		"Calm in the Storm gives nothing if the target was already exhausted")

	var saber_match := funded_match()
	var saber := put_in_hand(saber_match, "SOR_053")
	var throwing := put_in_hand(saber_match, "LOF_176")
	check(saber_match.do_action({"a": "play", "uid": throwing.uid}) and saber_match.pending.get("options", []) == [saber.uid],
		"Lightsaber Throw only offers Lightsaber cards to discard")
	check(saber_match.submit_choice([saber.uid]) and saber.zone == "discard" and saber_match.cards_drawn_this_phase[0] == 1,
		"Lightsaber Throw still draws if no ground unit can be damaged")

	var discarding := funded_match()
	var smoke := put_in_hand(discarding, "SOR_174")
	check(discarding.do_action({"a": "play", "uid": smoke.uid}) and discarding.pending.get("player") == 0,
		"Smoke and Cinders prompts the active player first")
	check(discarding.submit_choice(discarding.pending["options"].slice(0, discarding.pending["min"])) and discarding.pending.get("player") == 1,
		"Smoke and Cinders gives the second player their own discard choice")
	check(discarding.submit_choice(discarding.pending["options"].slice(0, discarding.pending["min"]))
		and discarding.players[0].hand.size() == 2 and discarding.players[1].hand.size() == 2,
		"Smoke and Cinders leaves both players with two cards")

	var recovery := funded_match()
	var defeated := add_unit(recovery, 0, "SOR_095")
	var kept := add_unit(recovery, 0, "SOR_225")
	var discarded := put_in_hand(recovery, "SOR_095")
	recovery.players[0].hand.erase(discarded)
	discarded.zone = "discard"
	recovery.players[0].discard.append(discarded)
	recovery.defeat(defeated)
	recovery.defeat(kept)
	var legion := put_in_hand(recovery, "SOR_091")
	check(recovery.do_action({"a": "play", "uid": legion.uid}) and defeated.zone == "hand" and kept.zone == "hand"
		and discarded.zone == "discard", "The Emperor's Legion only recovers units defeated this phase")

	var whispers_match := funded_match()
	var top := put_in_hand(whispers_match, "SOR_095")
	var bottom := put_in_hand(whispers_match, "SOR_225")
	var whispers := put_in_hand(whispers_match, "SEC_232")
	check(whispers_match.do_action({"a": "play", "uid": whispers.uid}) and whispers_match.submit_choice([top.uid])
		and not top.uid in whispers_match.pending.get("options", []) and whispers_match.submit_choice([bottom.uid])
		and whispers_match.players[0].deck.front() == top and whispers_match.players[0].deck.back() == bottom,
		"Kreia's Whispers places distinct cards on opposite ends of the deck")

	var black_sun := funded_match()
	var first := add_unit(black_sun, 1, "SOR_095")
	first.damage = 2
	var target := add_unit(black_sun, 1, "SOR_088")
	target.damage = 1
	var backed := put_in_hand(black_sun, "TS26_070")
	check(black_sun.do_action({"a": "play", "uid": backed.uid}) and black_sun.submit_choice([first.uid])
		and not first.uid in black_sun.pending.get("options", []) and black_sun.submit_choice([target.uid])
		and target.damage == 2 and first.zone == "discard",
		"Backed by Black Sun excludes the unit defeated by its first damage from its second effect")


func test_next_regroup_effects() -> void:
	var m := funded_match()
	var friendly := add_unit(m, 0, "SOR_095", false)
	var showdown := put_in_hand(m, "SHD_208")
	check(m.do_action({"a": "play", "uid": showdown.uid}) and not friendly.exhausted and m.winner < 0,
		"Final Showdown readies friendly units without ending the current action phase")
	m._end_action_phase()
	m.pump()
	check(m.winner == 1, "Final Showdown causes loss at the start of regroup")

	var seismic := funded_match()
	var own := add_unit(seismic, 0, "SOR_095")
	var enemy_ground := add_unit(seismic, 1, "SOR_095")
	var enemy_ship := add_unit(seismic, 1, "SOR_066")
	var bomb := put_in_hand(seismic, "HMW_054")
	check(seismic.do_action({"a": "play", "uid": bomb.uid}) and seismic.submit_choice([0]) and enemy_ground.damage == 0,
		"Seismic Detonation records the selected arena for regroup")
	seismic._end_action_phase()
	seismic.pump()
	check(enemy_ground.zone == "discard" and enemy_ship.damage == 0 and own.damage == 0 and seismic.next_regroup_effects.is_empty(),
		"Seismic Detonation hits the enemies in the chosen arena once")

	for contested in [false, true]:
		var confidence := funded_match()
		add_unit(confidence, 0, "SOR_225")
		var winning := put_in_hand(confidence, "SEC_145")
		check(confidence.do_action({"a": "play", "uid": winning.uid}) and confidence.submit_choice([1]) and confidence.winner < 0,
			"Confidence in Victory records the space arena without granting an immediate victory")
		if contested:
			add_unit(confidence, 1, "SOR_225")
		confidence._end_action_phase()
		confidence.pump()
		check(confidence.winner == (-1 if contested else 0), "Confidence in Victory rechecks arena control at regroup")
	var late := funded_match()
	var event := put_in_hand(late, "SEC_145")
	check(not Effects.has_hand_play(late, 0, {"kind": "event", "free": true}),
		"Confidence in Victory cannot be played by another card even on the opening action")
	check(late.do_action({"a": "pass"}), "Passing consumes the opening action")
	late.active = 0
	check(not late.legal_actions(0).any(func(a): return a.get("uid", 0) == event.uid),
		"Confidence in Victory is unavailable after the opening action")

	var delayed_discard := funded_match()
	var zorii := add_unit(delayed_discard, 0, "SHD_203")
	check(delayed_discard.do_action({"a": "attack", "uid": zorii.uid, "target": delayed_discard.players[1].base.uid})
		and delayed_discard.cards_drawn_this_phase[0] == 1 and delayed_discard.pending.is_empty(),
		"Zorii Bliss draws immediately on attack")
	delayed_discard.defeat(zorii)
	delayed_discard._end_action_phase()
	delayed_discard.pump()
	check(delayed_discard.pending.get("kind") == "hand" and delayed_discard.pending.get("player") == 0
		and delayed_discard.submit_choice([delayed_discard.pending["options"][0]]),
		"Zorii Bliss's regroup discard persists if Zorii is defeated")


func test_deck_search_filters() -> void:
	var m := funded_match()
	var deck := stage_search_deck(m, ["SOR_049", "SOR_095", "SOR_053", "SOR_225", "SOR_095", "SOR_095", "SOR_095", "SOR_095", "SOR_049"])
	var team := put_in_hand(m, "LAW_166")
	check(m.do_action({"a": "play", "uid": team.uid}) and m.pending.get("options", []) == [deck[0].uid],
		"Putting a Team Together offers only eligible units among the first eight cards")
	check(m.submit_choice([deck[0].uid]) and deck[0].zone == "hand" and m.players[0].deck.front() == deck[8],
		"Putting a Team Together draws the chosen card and puts the rest below the unsearched cards")

	var commission_match := funded_match()
	var supply := stage_search_deck(commission_match, ["SOR_053", "SOR_095", "SOR_250"])
	var commission := put_in_hand(commission_match, "SHD_127")
	check(commission_match.do_action({"a": "play", "uid": commission.uid})
		and commission_match.pending.get("options", []) == [supply[0].uid, supply[2].uid],
		"Commission offers Item and Transport cards of different types while excluding unrelated units")
	check(commission_match.submit_choice([supply[2].uid]) and supply[2].zone == "hand", "Commission draws the selected Transport")

	var mandalorians := funded_match()
	var found := stage_search_deck(mandalorians, ["ASH_047", "SOR_053", "SOR_095"])
	var event := put_in_hand(mandalorians, "SHD_253")
	check(mandalorians.do_action({"a": "play", "uid": event.uid})
		and mandalorians.pending.get("options", []) == [found[0].uid, found[1].uid],
		"This Is The Way offers a Mandalorian unit and a non-Mandalorian upgrade")
	check(mandalorians.submit_choice([found[0].uid, found[1].uid]) and found[0].zone == "hand" and found[1].zone == "hand"
		and mandalorians.cards_drawn_this_phase[0] == 2, "This Is The Way accepts both eligible types in one search")

	var matching := funded_match()
	var matching_deck := stage_search_deck(matching, ["SOR_053", "SOR_225", "SOR_095"])
	var droid := put_in_hand(matching, "LAW_145")
	check(matching.do_action({"a": "play", "uid": droid.uid}) and matching.pending.get("options", []) == [matching_deck[2].uid],
		"R2-D2 can count his own aspects and offers only units sharing a friendly aspect")
	check(matching.submit_choice([matching_deck[2].uid]) and matching_deck[2].zone == "hand", "R2-D2 draws the matching unit")


func test_play_units_from_deck() -> void:
	var m := funded_match()
	var deck := stage_search_deck(m, ["SOR_049", "SOR_095", "SOR_128", "SOR_225"])
	var u_wing := put_in_hand(m, "SOR_104")
	var ready: int = m.players[0].available()
	check(m.do_action({"a": "play", "uid": u_wing.uid}) and m.pending.get("effect", {}).get("combined_cost") == 7,
		"U-Wing Reinforcement opens a search constrained by the combined printed cost")
	check(not m.submit_choice([deck[0].uid, deck[1].uid]) and m.pending.get("kind") == "search",
		"U-Wing Reinforcement rejects eight combined cost without closing the search")
	check(m.submit_choice([deck[1].uid, deck[2].uid, deck[3].uid])
		and m.players[0].units == deck.slice(1) and deck[0].zone == "deck"
		and m.players[0].available() == ready - u_wing.cost() and m.cards_drawn_this_phase[0] == 0,
		"U-Wing Reinforcement plays the three chosen units in order for free and leaves the other card in the deck")

	var vader_match := funded_match()
	var enemies := stage_search_deck(vader_match, ["SOR_225", "SOR_128", "SOR_231", "SOR_095"])
	var vader := put_in_hand(vader_match, "SOR_087")
	check(vader_match.do_action({"a": "play", "uid": vader.uid})
		and vader_match.pending.get("op") == "_ordered_triggers" and vader_match.submit_choice([0])
		and vader_match.pending.get("options", []) == [enemies[0].uid, enemies[1].uid],
		"Darth Vader's Spark of Rebellion search filters by Villainy and printed cost")
	check(not AiBot.choose(vader_match).is_empty() and enemies[0].in_play() and enemies[1].in_play() and vader_match.pending.is_empty(),
		"The bot picks a legal group for Darth Vader and resolves the search")

	var beq_match := funded_match()
	var candidates := stage_search_deck(beq_match, ["SOR_244", "SOR_172"])
	var beq := put_in_hand(beq_match, "LOF_100")
	var before: int = beq_match.players[0].available()
	check(beq_match.do_action({"a": "play", "uid": beq.uid}) and beq_match.pending.get("options", []) == [candidates[0].uid]
		and beq_match.submit_choice([candidates[0].uid]) and candidates[0].in_play()
		and beq_match.players[0].available() == before - beq.cost() - candidates[0].cost() + 3,
		"Kelleran Beq plays the selected unit from the deck and pays its discounted cost")

	var sion_match := funded_match()
	var ships := stage_search_deck(sion_match, ["SOR_049", "SOR_066"])
	var eye := add_unit(sion_match, 0, "ASH_245")
	check(sion_match.do_action({"a": "ability", "uid": eye.uid, "idx": 0}) and sion_match.pending.get("options", []) == [ships[1].uid]
		and sion_match.submit_choice([ships[1].uid]) and eye.exhausted and ships[1].in_play() and not ships[1].exhausted,
		"Eye of Sion filters against its live power and the selected unit enters ready")

	var homeworlds := funded_match()
	var units := stage_search_deck(homeworlds, ["SOR_231", "JTL_063", "SOR_244"])
	var leader := put_in_hand(homeworlds, "HMW_043")
	check(homeworlds.do_action({"a": "play", "uid": leader.uid}) and homeworlds.pending.get("options", []) == [units[0].uid, units[1].uid]
		and homeworlds.submit_choice([units[1].uid, units[0].uid]) and homeworlds.submit_choice([units[1].uid])
		and units[0].zone == "discard" and units[1].damage == 2 and units[1].upgrades.size() == 2,
		"Homeworlds Vader plays two eligible units, resolves a When Played target, then damages both selections")

	var kalikori_match := funded_match()
	var keepers := stage_search_deck(kalikori_match, ["TWI_108", "SOR_095"])
	var host := add_unit(kalikori_match, 0, "SOR_177")
	var heirloom := put_in_hand(kalikori_match, "HMW_265")
	check(kalikori_match.do_action({"a": "play", "uid": heirloom.uid}) and kalikori_match.submit_choice([host.uid])
		and kalikori_match.pending.get("options", []) == [keepers[0].uid] and kalikori_match.submit_choice([keepers[0].uid])
		and keepers[0].in_play(), "Twi'lek Kalikori reacts to its host and searches for the matching trait")


func test_play_from_discard() -> void:
	var m := funded_match()
	var defeated := add_unit(m, 0, "SOR_095")
	m.defeat(defeated)
	var discarded := stage_discard(m, "SOR_128")
	var event := put_in_hand(m, "TWI_189")
	check(m.do_action({"a": "play", "uid": event.uid}) and m.pending.get("options", []) == [defeated.uid]
		and m.submit_choice([defeated.uid]) and defeated.in_play() and not defeated.exhausted
		and not defeated in m.players[0].discard and discarded.zone == "discard",
		"Unnatural Life plays only a unit defeated this phase and it enters ready")
	m._end_action_phase()
	m.pump()
	check(defeated.zone == "discard", "Unnatural Life defeats that unit at the beginning of regroup")

	var sneaking := funded_match()
	var returned := put_in_hand(sneaking, "SOR_095")
	var sneak := put_in_hand(sneaking, "SOR_219")
	check(sneaking.do_action({"a": "play", "uid": sneak.uid}) and sneaking.submit_choice([returned.uid])
		and returned.in_play() and not returned.exhausted, "Sneak Attack plays the unit ready")
	sneaking.return_to_hand(returned)
	sneaking.active = 0
	check(sneaking.do_action({"a": "play", "uid": returned.uid}), "The returned unit can be played again")
	sneaking._end_action_phase()
	sneaking.pump()
	check(returned.in_play(), "Sneak Attack's earlier regroup defeat leaves the replayed instance in play")

	for example in [["SOR_087", 0], ["SOR_088", 2]]:
		var palpatine := funded_match()
		var target := stage_discard(palpatine, example[0])
		var resurrection := put_in_hand(palpatine, "SHD_094")
		var affordable: int = palpatine.players[0].available()
		check(palpatine.do_action({"a": "play", "uid": resurrection.uid}) and palpatine.submit_choice([target.uid])
			and target.in_play() and palpatine.players[0].available() == affordable - resurrection.cost() - int(example[1]),
			"Palpatine's Return applies the correct discount for each unit's Force trait")

	var materials := funded_match()
	var saber := stage_discard(materials, "SOR_053")
	var guard := add_unit(materials, 0, "SOR_049")
	var repair := put_in_hand(materials, "LAW_245")
	check(materials.do_action({"a": "play", "uid": repair.uid}) and materials.submit_choice([saber.uid])
		and materials.submit_choice([guard.uid]) and saber.attached_to == guard,
		"Salvaged Materials plays a discounted Item from discard and attaches it normally")
	materials._end_action_phase()
	materials.pump()
	check(saber.zone == "discard" and saber.attached_to == null and guard.upgrades.is_empty(),
		"Salvaged Materials removes the temporary attachment at regroup")

	var fixing := funded_match()
	var eligible := stage_discard(fixing, "SOR_095")
	eligible.controller = 1  # The opponent controlled this unit before it went to its owner's discard pile.
	stage_discard(fixing, "SOR_225")
	stage_discard(fixing, "SOR_053")
	var mechanize := put_in_hand(fixing, "TS26_057")
	check(fixing.do_action({"a": "play", "uid": mechanize.uid}) and fixing.pending.get("options", []) == [eligible.uid]
		and fixing.submit_choice([eligible.uid]) and eligible in fixing.players[0].units and eligible.upgrades.size() == 1,
		"Mechanize replays a non-Vehicle unit and gives it Experience")


func test_delayed_search_play() -> void:
	var raid := funded_match()
	var finds := stage_search_deck(raid, ["SOR_095", "SOR_225"])
	var event := put_in_hand(raid, "SHD_194")
	check(raid.do_action({"a": "play", "uid": event.uid}) and raid.pending.get("options", []) == [finds[1].uid]
		and raid.submit_choice([finds[1].uid]) and finds[1].in_play() and not finds[1].exhausted,
		"Triple Dark Raid filters Vehicles and plays the selected unit ready")
	raid.events.clear()
	raid._end_action_phase()
	raid.pump()
	var bounce := raid.events.find_custom(func(e): return e.get("t") == "bounce" and e.get("uid") == finds[1].uid)
	var regroup := raid.events.find_custom(func(e): return e.get("t") == "phase" and e.get("phase") == "regroup")
	check(bounce >= 0 and regroup > bounce and finds[1].zone == "hand", "Triple Dark Raid returns the unit before regroup")

	var bike_match := funded_match()
	var wheel := stage_search_deck(bike_match, ["TWI_236"])[0] as CardInst
	var host := add_unit(bike_match, 0, "SOR_095")
	var raid_for_upgrade := put_in_hand(bike_match, "SHD_194")
	check(bike_match.do_action({"a": "play", "uid": raid_for_upgrade.uid}) and bike_match.submit_choice([wheel.uid])
		and bike_match.submit_choice([host.uid]) and wheel.attached_to == host, "Triple Dark Raid can play a Vehicle upgrade")
	bike_match._end_action_phase()
	bike_match.pump()
	check(wheel.zone == "hand" and host.upgrades.is_empty(), "Triple Dark Raid detaches and returns the Vehicle upgrade")

	var maz_match := funded_match()
	var maz := add_unit(maz_match, 0, "LAW_074")
	var choice := stage_search_deck(maz_match, ["SOR_177", "SOR_095"])[0] as CardInst
	check(maz_match.do_action({"a": "attack", "uid": maz.uid, "target": maz_match.players[1].base.uid})
		and maz_match.submit_choice([choice.uid]) and choice.in_play() and not choice.exhausted,
		"Maz Kanata searches on a survived attack and the Underworld unit enters ready")
	maz_match.attach_token(choice, "experience")
	maz_match.rules.regroup_draw = 0
	maz_match._end_action_phase()
	maz_match.pump()
	check(choice.zone == "deck" and maz_match.players[0].deck.back() == choice and choice.upgrades.is_empty(),
		"Maz Kanata puts the chosen entry on the bottom at regroup and removes its upgrades")

	var recycled := funded_match()
	var flight := put_in_hand(recycled, "SHD_194")
	var ship := stage_search_deck(recycled, ["SOR_225"])[0] as CardInst
	check(recycled.do_action({"a": "play", "uid": flight.uid}) and recycled.submit_choice([ship.uid]), "Triple Dark Raid stages a return")
	recycled.return_to_hand(ship)
	recycled.active = 0
	check(recycled.do_action({"a": "play", "uid": ship.uid}), "The same physical card can be played again")
	recycled._end_action_phase()
	recycled.pump()
	check(ship.in_play(), "The delayed effect leaves the new entry in play")


func test_discard_selection_followups() -> void:
	var m := funded_match()
	var reference := stage_discard(m, "SOR_095")
	var cards := stage_search_deck(m, ["SOR_128", "SOR_095", "SOR_225"])
	var event := put_in_hand(m, "LOF_219")
	check(m.do_action({"a": "play", "uid": event.uid}) and event.uid not in m.pending["options"]
		and m.submit_choice([reference.uid]) and m.pending.get("options", []) == [cards[0].uid, cards[1].uid],
		"Psychometry uses a different discard card and searches for any shared trait")
	check(m.submit_choice([cards[1].uid]) and cards[1].zone == "hand" and reference.zone == "discard",
		"Psychometry leaves the reference card in discard")

	var luminous := funded_match()
	var recovered_first := stage_discard(luminous, "SOR_049")
	var recovered_second := stage_discard(luminous, "SOR_087")
	var friendly := add_unit(luminous, 0, "SOR_095")
	var opposing := add_unit(luminous, 1, "SOR_128")
	var buff := put_in_hand(luminous, "LOF_104")
	check(luminous.do_action({"a": "play", "uid": buff.uid}) and luminous.submit_choice([recovered_first.uid, recovered_second.uid])
		and luminous.pending.get("min") == 2 and not luminous.submit_choice([friendly.uid]),
		"Luminous Beings requires a distinct target for each returned card")
	check(luminous.submit_choice([friendly.uid, opposing.uid]) and friendly.power() == 7 and opposing.power() == 7,
		"Luminous Beings buffs two chosen units")
	check(luminous.players[0].deck.slice(-2).has(recovered_first) and luminous.players[0].deck.slice(-2).has(recovered_second),
		"Luminous Beings puts both Force units at the bottom of the deck")

	var path := funded_match()
	var top := stage_search_deck(path, ["SOR_049", "SOR_095", "SOR_087"])
	var following := put_in_hand(path, "LOF_103")
	check(path.do_action({"a": "play", "uid": following.uid}) and path.submit_choice([top[2].uid, top[0].uid])
		and path.players[0].deck == [top[2], top[0], top[1]] and path.cards_drawn_this_phase[0] == 0,
		"Following the Path preserves the chosen top-deck order without drawing")


func test_immediate_replays() -> void:
	var addition := funded_match()
	var stolen := addition._new_inst("SOR_057", 1)
	stolen.zone = "discard"
	addition.players[1].discard.append(stolen)
	var host := add_unit(addition, 0, "SOR_095")
	addition.defeat(add_unit(addition, 1, "SOR_128"))
	var event := put_in_hand(addition, "TWI_040")
	check(addition.do_action({"a": "play", "uid": event.uid}) and addition.submit_choice([stolen.uid])
		and addition.submit_choice([host.uid]) and stolen.attached_to == host and stolen.controller == 0
		and stolen.owner == 1 and stolen not in addition.players[1].discard,
		"A Fine Addition plays an eligible upgrade from the opponent's discard under the acting player's control")

	var l3_match := funded_match()
	stage_search_deck(l3_match, ["SOR_095", "SOR_095", "SOR_095", "SOR_095"])
	var opponent_deck: Array = l3_match.players[1].deck.slice(0, 4)
	add_unit(l3_match, 0, "HMW_215")
	var arms := put_in_hand(l3_match, "TS26_068")
	stage_discard(l3_match, "TS26_068")
	var before: int = l3_match.players[0].available()
	check(l3_match.do_action({"a": "play", "uid": arms.uid}) and l3_match.pending.get("options", []) == [arms.uid],
		"L3-37 offers the event just played even when another copy is in discard")
	check(l3_match.submit_choice([arms.uid]) and l3_match.pending.is_empty()
		and l3_match.cards_drawn_this_phase == [4, 4] and l3_match.players[0].available() == before - arms.cost()
		and opponent_deck.all(func(c): return c.zone == "hand"), "Each play of Arms Deal draws two for both players")
	stage_search_deck(l3_match, ["SOR_095", "SOR_095", "SOR_095", "SOR_095"])
	l3_match.active = 0
	var second_copy := put_in_hand(l3_match, "TS26_068")
	check(l3_match.do_action({"a": "play", "uid": second_copy.uid}) and l3_match.pending.is_empty()
		and l3_match.cards_drawn_this_phase == [6, 6], "L3-37 does not replay another event in the same phase")
	l3_match.phase_serial += 1
	l3_match.active = 0
	var third_copy := put_in_hand(l3_match, "TS26_068")
	check(l3_match.do_action({"a": "play", "uid": third_copy.uid}) and l3_match.pending.get("options") == [third_copy.uid]
		and l3_match.submit_choice([]), "L3-37 can offer an optional replay again the following phase")

	var expensive_match := funded_match()
	add_unit(expensive_match, 0, "HMW_215")
	var expensive := put_in_hand(expensive_match, "TS26_068")
	expensive.data = expensive.data.merged({"cost": 4}, true)
	check(expensive_match.do_action({"a": "play", "uid": expensive.uid}) and expensive_match.pending.is_empty()
		and expensive_match.cards_drawn_this_phase == [2, 2], "L3-37 excludes events that cost more than three")

	var lama_match := funded_match()
	var lama := lama_match._new_inst("SEC_003", 0)
	lama.zone = "leader"
	lama_match.players[0].leader = lama
	var ground := add_unit(lama_match, 0, "SOR_095")
	var vehicle := add_unit(lama_match, 0, "SOR_225")
	var enemy := add_unit(lama_match, 1, "SOR_128")
	var protector := put_in_hand(lama_match, "SOR_057")
	check(lama_match.do_action({"a": "ability", "uid": lama.uid, "idx": 0}) and lama_match.submit_choice([protector.uid])
		and lama_match.pending.get("options", []) == [ground.uid] and not lama_match.submit_choice([vehicle.uid])
		and not lama_match.submit_choice([enemy.uid]), "Lama Su restricts attachment to a friendly non-Vehicle unit")
	check(lama_match.submit_choice([ground.uid]) and protector.attached_to == ground and ground.damage == 1,
		"Lama Su damages the actual recipient after attaching the upgrade")


func test_resources_and_action_start() -> void:
	var solo := funded_match()
	var han := solo._new_inst("SOR_017", 0)
	han.zone = "leader"
	solo.players[0].leader = han
	var investment := put_in_hand(solo, "SOR_095")
	var existing: CardInst = solo.players[0].resources[0]
	check(solo.do_action({"a": "ability", "uid": han.uid, "idx": 0}) and solo.submit_choice([investment.uid])
		and investment.zone == "resource" and not investment.exhausted and existing.zone == "resource",
		"Han Solo adds a ready resource and waits before charging his delayed cost")
	solo.start_action_phase()
	solo.pump()
	check(solo.pending.get("kind") == "resource" and solo.submit_choice([existing.uid]) and existing.zone == "discard"
		and investment.zone == "resource" and solo.next_action_effects.is_empty(),
		"Han Solo lets the player defeat any friendly resource at the next action phase")

	var deployed := funded_match()
	var pilot := deployed._new_inst("SOR_017", 0)
	deployed.players[0].leader = pilot
	pilot.zone = "leader"
	var top: CardInst = deployed.players[0].deck[0]
	check(deployed.do_action({"a": "deploy"}) and pilot.deployed, "Han uses the unit face after deploying")
	deployed.active = 0
	check(deployed.do_action({"a": "attack", "uid": pilot.uid, "target": deployed.players[1].base.uid})
		and top.zone == "resource" and not top.exhausted, "Deployed Han readies the top card of his deck as a resource")
	deployed.start_action_phase()
	deployed.pump()
	check(deployed.pending.get("kind") == "resource" and deployed.submit_choice([top.uid])
		and top.zone == "discard" and deployed.next_action_effects.is_empty(),
		"Deployed Han's delayed cost can defeat the new resource")

	var plots := funded_match()
	var plotted := put_in_hand(plots, "SEC_036")
	plots.move_to_resources(0, plotted)
	var replacement := stage_search_deck(plots, ["SOR_128", "SOR_095"])[0] as CardInst
	var event := put_in_hand(plots, "SEC_245")
	var size_before: int = plots.players[0].resources.size()
	check(plots.do_action({"a": "play", "uid": event.uid}) and plots.pending.get("options", []) == [plotted.uid]
		and plots.submit_choice([plotted.uid]) and plotted.in_play(), "When Has Become Now selects only a resource with Plot")
	check(plots.players[0].resources.size() == size_before and replacement.zone == "resource" and replacement.exhausted
		and plots.players[0].deck.size() == 1, "A successful play replaces the resource exactly once")

	var no_plot := funded_match()
	var failed := put_in_hand(no_plot, "SEC_245")
	var without_plot: int = no_plot.players[0].resources.size()
	check(no_plot.do_action({"a": "play", "uid": failed.uid}) and no_plot.pending.is_empty()
		and no_plot.players[0].resources.size() == without_plot, "When Has Become Now adds no resource if no Plot card is played")

	var loss := funded_match()
	var lackeys := add_unit(loss, 0, "SHD_107")
	var spent: CardInst = loss.players[0].resources[0]
	loss.defeat(lackeys)
	loss.pump()
	check(loss.submit_choice([spent.uid]) and spent.zone == "discard" and lackeys.zone == "resource" and lackeys.exhausted,
		"Enterprising Lackeys can replace a chosen resource on defeat")
	var declined := funded_match()
	var other_lackeys := add_unit(declined, 0, "SHD_107")
	var initial_resources: int = declined.players[0].resources.size()
	declined.defeat(other_lackeys)
	declined.pump()
	check(declined.pending.get("min") == 0 and declined.submit_choice([]) and other_lackeys.zone == "discard"
		and declined.players[0].resources.size() == initial_resources, "Enterprising Lackeys can decline to discard a resource")
	preload("res://tests/catalog_rules.gd")._verify_smuggle(self, "SHD_107", 6, PackedStringArray(["command", "command"]))


func test_combat_order_and_modifiers() -> void:
	for early in [false, true]:
		var m := funded_match()
		var stranger := add_unit(m, 0, "LAW_086")
		var marine := add_unit(m, 1, "SOR_095")
		check(m.do_action({"a": "attack", "uid": stranger.uid, "target": marine.uid}) and m.pending.get("kind") == "yesno"
			and m.submit_choice([int(early)]), "The Stranger offers the order of combat damage")
		check(stranger.damage == 3 and (marine.zone == "discard" if early else marine.damage == 1),
			"A surviving Stranger uses the updated Grit power only when he takes damage first")

	for first in [false, true]:
		var racer_match := funded_match()
		var racer := add_unit(racer_match, 0, "LAW_219")
		var rival := add_unit(racer_match, 1, "SOR_095")
		if not first:
			var earlier := add_unit(racer_match, 1, "SOR_128")
			racer_match.attacked_with[1].append(earlier.uid)
		check(racer_match.do_action({"a": "attack", "uid": racer.uid, "target": rival.uid}) and rival.zone == "discard"
			and racer.in_play() == first, "Anakin's Podracer strikes first only before any other unit has attacked")

	var swoop := funded_match()
	var ship := add_unit(swoop, 0, "SOR_237")
	var ground := add_unit(swoop, 1, "SOR_095")
	add_unit(swoop, 1, "SOR_066")
	var swoop_card := put_in_hand(swoop, "SHD_230")
	check(ground.uid not in swoop.attack_targets(ship) and swoop.do_action({"a": "play", "uid": swoop_card.uid})
		and swoop.submit_choice([ship.uid]) and ground.uid in swoop.pending.get("options", []),
		"Swoop Down grants Saboteur and cross-arena targeting before a defender is selected")
	check(swoop.submit_choice([ground.uid]) and ground.zone == "discard" and ship.damage == 1 and ship.power() == 2
		and not ship.has_kw("saboteur"), "Swoop Down applies both ground modifiers and removes them after combat")

	var speed := funded_match()
	var attacker := add_unit(speed, 0, "SOR_095")
	var defender := add_unit(speed, 1, "SOR_088")
	var protector := speed._new_inst("SOR_057", 1)
	speed.attach_upgrade(protector, defender)
	var elsewhere := add_unit(speed, 1, "SOR_128")
	var not_chosen := speed._new_inst("SOR_057", 1)
	speed.attach_upgrade(not_chosen, elsewhere)
	var event := put_in_hand(speed, "LOF_205")
	check(speed.do_action({"a": "play", "uid": event.uid}) and speed.submit_choice([attacker.uid]) and speed.submit_choice([defender.uid])
		and speed.pending.get("options", []) == [protector.uid], "Force Speed offers only non-unique upgrades attached to its defender")
	check(speed.submit_choice([protector.uid]) and protector.zone == "hand" and not_chosen.attached_to == elsewhere,
		"Force Speed returns the selected upgrade before combat and leaves other units' upgrades attached")

	var rukh_match := funded_match()
	var rukh := add_unit(rukh_match, 0, "SOR_085")
	var large := add_unit(rukh_match, 1, "SOR_049")
	check(rukh_match.do_action({"a": "attack", "uid": rukh.uid, "target": large.uid}) and large.zone == "discard"
		and rukh.in_play(), "Rukh defeats the damaged non-leader even when his combat damage was insufficient")


func test_phase_damage_history() -> void:
	var m := funded_match()
	var wounded := add_unit(m, 0, "SOR_095", false)
	var untouched := add_unit(m, 0, "SOR_225", false)
	m.deal_damage(wounded, 1, null)
	m.heal(wounded, 1)
	var leap := put_in_hand(m, "ASH_188")
	check(m.do_action({"a": "play", "uid": leap.uid}) and m.pending.get("options", []) == [wounded.uid]
		and m.submit_choice([wounded.uid]) and not wounded.exhausted and untouched.exhausted,
		"Galvanized Leap can ready a unit that was healed after taking damage this phase")

	var retaliation := funded_match()
	var invader := add_unit(retaliation, 1, "SOR_128")
	var bystander := add_unit(retaliation, 1, "SOR_088")
	retaliation.deal_damage(bystander, 1, null)
	retaliation.active = 1
	check(retaliation.do_action({"a": "attack", "uid": invader.uid, "target": retaliation.players[0].base.uid}),
		"The opponent records combat damage to the base through a normal attack")
	var answer := put_in_hand(retaliation, "SEC_077")
	check(retaliation.do_action({"a": "play", "uid": answer.uid}) and retaliation.pending.get("options", []) == [invader.uid]
		and retaliation.submit_choice([invader.uid]) and invader.zone == "discard",
		"Retaliation targets units that dealt base damage rather than units with damage on them")

	for damages_enemy in [false, true]:
		var tempest := funded_match()
		var ship := add_unit(tempest, 1, "SOR_066")
		var source := add_unit(tempest, 0, "SOR_095")
		tempest.deal_damage(tempest.players[int(damages_enemy)].base, 1, source)
		var assault := put_in_hand(tempest, "SEC_144")
		check(tempest.do_action({"a": "play", "uid": assault.uid}) and ship.damage == (2 if damages_enemy else 0),
			"Tempest Assault requires damage dealt to an enemy base this phase")

	var qui_match := funded_match()
	var leader := qui_match._new_inst("SOR_010", 1)
	leader.deployed = true
	qui_match.players[1].leader = leader
	qui_match._put_in_play(leader, "ground", false)
	qui_match.active = 1
	check(qui_match.do_action({"a": "attack", "uid": leader.uid, "target": qui_match.players[0].base.uid})
		and qui_match.submit_choice([]), "The deployed enemy leader attacks the base and skips his optional damage")
	var qui_gon := put_in_hand(qui_match, "HMW_078")
	check(qui_match.do_action({"a": "play", "uid": qui_gon.uid}) and qui_match.pending.get("options", []) == [leader.uid]
		and qui_match.submit_choice([leader.uid]) and leader.zone == "leader" and qui_gon.zone == "discard",
		"Qui-Gon can defeat the leader that attacked the base and is defeated in return")

	var control := funded_match()
	var raider := add_unit(control, 1, "SOR_128")
	control.begin_attack(raider, control.players[0].base)
	control.pump()
	control.take_control(raider, 0)
	control.exhaust(raider, false)
	control.begin_attack(raider, control.players[1].base)
	control.pump()
	check(Effects.matches(control, raider, {"attacked_your_base": true}, {"ctl": 0}) and
		Effects.matches(control, raider, {"attacked_your_base": true}, {"ctl": 1}),
		"Both bases remember an attacker that changed sides mid-phase")


func test_search_and_bounty_payoffs() -> void:
	for unique in [false, true]:
		var m := funded_match()
		var deck := stage_search_deck(m, ["SOR_095", "SOR_095", "SOR_095", "SOR_095", "SOR_095", "SOR_225"])
		var quarry := add_unit(m, 1, "SOR_087" if unique else "SOR_128")
		m.attach_upgrade(m._new_inst("SHD_123", 0), quarry)
		m.defeat(quarry)
		m.pump()
		check(m.pending.get("player") == 0 and m.submit_choice([0])
			and m.pending.get("options", []).size() == (6 if unique else 5),
			"Bounty Hunter's Quarry increases the search window for a unique defeated unit")
		check(m.submit_choice([deck[0].uid]) and deck[0].in_play(), "Bounty Hunter's Quarry plays the chosen unit for free")

	var posting := funded_match()
	var bounty := stage_search_deck(posting, ["SHD_123", "SOR_057"])[0] as CardInst
	var other := put_in_hand(posting, "SHD_222")
	var target := add_unit(posting, 1, "SOR_095")
	var poster := put_in_hand(posting, "SHD_228")
	check(posting.do_action({"a": "play", "uid": poster.uid}) and posting.pending.get("options", []) == [bounty.uid]
		and posting.submit_choice([bounty.uid]) and posting.pending.get("options", []) == [bounty.uid]
		and not posting.submit_choice([other.uid]), "Bounty Posting offers only the Bounty upgrade it just drew")
	check(posting.submit_choice([bounty.uid]) and posting.submit_choice([target.uid]) and bounty.attached_to == target,
		"Bounty Posting plays the selected upgrade through the normal attachment picker")

	var invisible := funded_match()
	var draw := stage_search_deck(invisible, ["SOR_059", "SOR_095"])[0] as CardInst
	var cruiser := put_in_hand(invisible, "JTL_089")
	check(invisible.do_action({"a": "play", "uid": cruiser.uid}) and invisible.submit_choice([1])
		and invisible.pending.get("options", []) == [draw.uid] and invisible.submit_choice([draw.uid]),
		"The Invisible Hand optionally searches for and draws a Droid")
	check(invisible.pending.get("options", []) == [draw.uid] and invisible.submit_choice([draw.uid]) and draw.in_play(),
		"The Invisible Hand plays the inexpensive Droid it drew")

	for defeated in [false, true]:
		var spark_match := funded_match()
		var source := add_unit(spark_match, 0, "SOR_095") if defeated else stage_discard(spark_match, "SOR_095")
		if defeated:
			spark_match.defeat(source)
		var spark := put_in_hand(spark_match, "SHD_105")
		check(spark_match.do_action({"a": "play", "uid": spark.uid}) and spark_match.submit_choice([source.uid])
			and source.zone == ("resource" if defeated else "discard"), "Spark of Hope resources only a unit defeated this phase")


func stage_discard(m: Match, id: String) -> CardInst:
	var card := m._new_inst(id, 0)
	card.zone = "discard"
	m.players[0].discard.append(card)
	return card


func stage_search_deck(m: Match, ids: Array) -> Array:
	var ps: PlayerState = m.players[0]
	for card in ps.deck:
		card.zone = "discard"
		ps.discard.append(card)
	ps.deck.clear()
	for id in ids:
		var card := m._new_inst(id, 0)
		card.zone = "deck"
		ps.deck.append(card)
	return ps.deck.duplicate()


func test_disclosure() -> void:
	var m := funded_match()
	for held in m.players[0].hand.duplicate():
		m._remove_from_zones(held)
		held.zone = "discard"
		m.players[0].discard.append(held)
	var protector := put_in_hand(m, "SOR_095")
	var ally := put_in_hand(m, "SOR_095")
	var foe := add_unit(m, 1, "SOR_225")
	var corruption := put_in_hand(m, "SEC_127")
	var guard := add_unit(m, 0, "SOR_095")
	check(m.do_action({"a": "play", "uid": corruption.uid}) and m.pending.get("kind") == "disclose", "Charged with Corruption prompts for disclosure")
	check(not m.submit_choice([protector.uid]), "One printed Command icon cannot pay for two")
	check(not m.submit_choice([protector.uid, protector.uid]), "A single card cannot be selected twice for one disclosure")
	check(m.submit_choice([protector.uid, ally.uid]) and m.pending.get("kind") == "disclosure_reveal", "Both disclosed cards are shown together to the opponent")
	check(protector.zone == "hand" and ally.zone == "hand", "Disclosure keeps revealed cards in hand")
	check(m.submit_choice([]) and guard.uid in m.pending.get("options", []), "Acknowledging the reveal resumes the capture choice")
	if guard.uid in m.pending.get("options", []):
		m.submit_choice([guard.uid])
		if foe.uid in m.pending.get("options", []):
			m.submit_choice([foe.uid])
	check(foe.zone == "captured", "Successful disclosure resolves capture")

	var decline := funded_match()
	var spy := put_in_hand(decline, "SEC_181")
	put_in_hand(decline, "SOR_095")
	put_in_hand(decline, "SOR_128")
	put_in_hand(decline, "SOR_172")
	check(decline.do_action({"a": "play", "uid": spy.uid}), "Unauthorized Investigation plays normally")
	check(decline.pending.get("kind") == "disclose" and decline.submit_choice([]), "Declining a valid disclosure is permitted")
	check(decline.players[0].units.size() == 1, "Declining disclosure keeps only the initial Spy")

	for id in ["SOR_176", "SEC_184"]:
		for accept in [false, true]:
			var reveal := funded_match()
			var padme := reveal._new_inst("SEC_016", 0)
			reveal.players[0].leader = padme
			padme.zone = "leader"
			var event := put_in_hand(reveal, "SOR_172")
			var agent := put_in_hand(reveal, id)
			var target := add_unit(reveal, 1, "SOR_095")
			check(reveal.do_action({"a": "play", "uid": agent.uid}) and reveal.pending.get("options") == [event.uid],
				"%s can reveal only an event from hand" % id)
			if accept:
				check(reveal.submit_choice([event.uid]) and reveal.submit_choice([]) and reveal.pending.get("kind") == "yesno",
					"Revealing the event triggers Padmé")
				check(reveal.submit_choice([1]) and reveal.submit_choice([target.uid]) and reveal.submit_choice([target.uid]),
					"Padmé and ISB Agent resolve their separate choices")
			else:
				check(reveal.submit_choice([]), "ISB Agent can decline to reveal the event")
			check(padme.exhausted == accept and target.damage == 2 * int(accept) and event.zone == "hand",
				"Reveal is optional and accepting leaves the event in hand")


func test_next_unit_and_copy_limit() -> void:
	var m := funded_match()
	var neel := put_in_hand(m, "ASH_248")
	check(m.do_action({"a": "play", "uid": neel.uid}), "Neel's When Played queues a printed-power entry modifier")
	m.active = 0
	var marine := put_in_hand(m, "SOR_095")
	check(m.do_action({"a": "play", "uid": marine.uid}) and marine.exhausted, "Unqualified units do not consume Neel's modifier")
	m.active = 0
	var cheap := put_in_hand(m, "SOR_059")
	check(m.do_action({"a": "play", "uid": cheap.uid}) and not cheap.exhausted, "The next qualifying unit enters ready")
	m.active = 0
	cheap = put_in_hand(m, "SOR_059")
	check(m.do_action({"a": "play", "uid": cheap.uid}) and cheap.exhausted, "Only one qualifying unit enters ready")
	m.active = 0
	neel.exhausted = false
	check(m.do_action({"a": "attack", "uid": neel.uid, "target": m.players[1].base.uid}), "Neel triggers the same modifier on attack")
	m.active = 0
	cheap = put_in_hand(m, "SOR_059")
	check(m.do_action({"a": "play", "uid": cheap.uid}) and not cheap.exhausted,
		"The next unit also enters ready after Neel's attack")

	var deck: Array = []
	deck.resize(15)
	deck.fill("JTL_256")
	var rules := RuleSet.campaign()
	rules.deck_min = 0
	check(DeckBuilder.validate(lib, rules, "SOR_010", "HMW_028", deck).is_empty(), "Swarming Vulture Droid allows fifteen copies")
	deck.append("JTL_256")
	check(not DeckBuilder.validate(lib, rules, "SOR_010", "HMW_028", deck).is_empty(), "A sixteenth Swarming Vulture Droid exceeds the copy limit")
	var first := add_unit(m, 0, "JTL_256")
	var second := add_unit(m, 0, "JTL_256")
	add_unit(m, 1, "JTL_256")
	check(first.power() == 3 and second.power() == 3, "Vultures count friendly names and exclude themselves")
	m.defeat(second)
	check(first.power() == 2, "Vulture power updates when its ally leaves play")


func test_commanded_attacks() -> void:
	var m := funded_match()
	var ally := add_unit(m, 0, "LOF_073", false)
	ally.data = ally.data.duplicate()
	ally.data["traits"] = ["force"]
	var enemy := add_unit(m, 1, "SOR_128")
	enemy.data = {"hp": 12, "power": 0, "type": "unit"}
	var strike := put_in_hand(m, "LOF_124")
	var power := ally.power()
	check(m.do_action({"a": "play", "uid": strike.uid}) and ally.uid in m.pending.get("options", []),
		"Niman Strike offers an exhausted Force unit")
	check(m.submit_choice([ally.uid]) and m.pending.get("options") == [enemy.uid], "Niman Strike restricts the attack to units")
	check(m.submit_choice([enemy.uid]) and enemy.damage == power + 1, "Niman Strike applies the extra power to combat")
	check(ally.power() == power, "Niman Strike's buff expires after the attack")

	var trap := funded_match()
	var gunner := add_unit(trap, 0, "SOR_095")
	var blocker := add_unit(trap, 1, "SOR_028")
	blocker.data = {"hp": 7, "power": 0, "type": "unit"}
	trap.attach_token(blocker, "shield")
	var breaker := put_in_hand(trap, "TWI_224")
	check(trap.do_action({"a": "play", "uid": breaker.uid}) and trap.submit_choice([gunner.uid]) and trap.submit_choice([blocker.uid]),
		"Breaking In declares an attack using the normal choice flow")
	check(blocker.shield_count() == 0 and blocker.damage == 5 and not gunner.has_kw("saboteur"),
		"Breaking In grants both Saboteur and power for combat only")


func test_unit_departure() -> void:
	var m := funded_match()
	var boba := m._new_inst("SOR_015", 0)
	m.players[0].leader = boba
	boba.zone = "leader"
	var resource: CardInst = m.players[0].resources[0]
	resource.exhausted = true
	var bounced := add_unit(m, 1, "SOR_095")
	m.return_to_hand(bounced)
	m.pump()
	check(m.units_left_this_phase[1] == 1 and m.defeated_this_phase[1] == 0, "Bouncing leaves play without counting as defeat")
	check(m.pending.get("kind") == "yesno" and m.submit_choice([1]) and boba.exhausted and not resource.exhausted,
		"Boba Fett may exhaust to ready a resource when an enemy leaves play")

	var blue := put_in_hand(m, "JTL_096")
	m.active = 0
	check(m.do_action({"a": "play", "uid": blue.uid}) and m.pending.get("op") == "_ordered_triggers" and m.submit_choice([0])
		and m.pending.get("kind") == "yesno", "Blue Leader can resolve its optional arena move before Ambush")
	var entry := blue.entry_serial
	check(m.submit_choice([1]) and blue.zone == "ground" and blue.entry_serial == entry and blue.exhausted and blue.upgrades.size() == 2,
		"Blue Leader moves without reentering, and receives both Experience tokens")


func test_spotlight_rules() -> void:
	var m := funded_match()
	var attacker := add_unit(m, 0, "SOR_095", false)
	var target := add_unit(m, 1, "SOR_095")
	var event := m._new_inst("JTL_123", 0)
	m.push_ability(event, event.abilities_with("event")[0])
	m.pump()
	check(m.pending.get("options") == [attacker.uid], "Dogfight offers an exhausted friendly unit")
	m.submit_choice([attacker.uid])
	check(m.pending.get("options") == [target.uid], "Dogfight excludes enemy bases")
	m.submit_choice([target.uid])
	check(target.zone == "discard" and attacker.zone == "discard", "Dogfight resolves combat")

	m = funded_match()
	attacker = add_unit(m, 0, "SOR_095")
	target = add_unit(m, 1, "SOR_095")
	event = m._new_inst("SOR_217", 0)
	m.push_ability(event, event.abilities_with("event")[0])
	m.pump()
	m.submit_choice([attacker.uid])
	m.submit_choice([target.uid])
	check(target.zone == "discard" and attacker.in_play() and attacker.damage == 0, "Shoot First defeats a defender before retaliation")

	m = funded_match()
	var falcon := add_unit(m, 0, "JTL_249")
	var pilot := m._new_inst("JTL_245", 0)
	m.attach_upgrade(pilot, falcon)
	var second := m._new_inst("JTL_093", 0)
	check(falcon in Effects.upgrade_targets(m, 0, second, true), "The Spotlight Falcon accepts a second pilot")
	m.attach_upgrade(second, falcon)
	var third := m._new_inst("JTL_150", 0)
	check(falcon in Effects.upgrade_targets(m, 0, third, true), "R2-D2 gives the Falcon a third pilot slot")
	m.attach_upgrade(third, falcon)
	check(falcon not in Effects.upgrade_targets(m, 0, m._new_inst("JTL_148", 0), true), "The Falcon with R2-D2 caps at three pilots")


func test_attached_printed_rules() -> void:
	var m := funded_match()
	for data in [["LOF_101", "restore"], ["LOF_231", "raid"], ["LOF_170", "sentinel"]]:
		var host := add_unit(m, 0, data[0])
		var before := host.kw(data[1])
		var saber := put_in_hand(m, "LOF_261")
		m.active = 0
		check(m.do_action({"a": "play", "uid": saber.uid}) and m.submit_choice([host.uid]),
			"Constructed Lightsaber attaches to a Force unit")
		check(host.kw(data[1]) == before + (1 if data[1] == "sentinel" else 2),
			"Constructed Lightsaber grants the keyword for %s" % host.name())
		m.defeat(saber)
		check(host.kw(data[1]) == before, "Constructed Lightsaber's bonus ends when it leaves play")

	m = funded_match()
	var non_mandalorian := add_unit(m, 0, "SOR_095")
	var foundling := put_in_hand(m, "SHD_069")
	check(m.do_action({"a": "play", "uid": foundling.uid}) and m.submit_choice([non_mandalorian.uid])
		and non_mandalorian.has_trait("mandalorian"), "Foundling adds Mandalorian for live rules")
	m.active = 0
	var armor := put_in_hand(m, "SHD_073")
	check(m.do_action({"a": "play", "uid": armor.uid}) and m.submit_choice([non_mandalorian.uid])
		and non_mandalorian.shield_count() == 1, "Mandalorian Armor recognizes Foundling's granted trait")
	m.defeat(foundling)
	check(not non_mandalorian.has_trait("mandalorian") and non_mandalorian.shield_count() == 1,
		"The granted trait ends without removing the Shield already given")

	m = funded_match()
	var exhausted := add_unit(m, 1, "SOR_095", false)
	var shadow := put_in_hand(m, "LAW_077")
	check(m.do_action({"a": "play", "uid": shadow.uid}) and m.submit_choice([exhausted.uid]) and not exhausted.can_ready(),
		"Shadow of Stygeon Prime prevents readying the attached unit")
	m.exhaust(exhausted, false)
	Effects.exec(m, {"op": "_ready_all"}, {})
	check(exhausted.exhausted, "Shadow prevents both card-effect and regroup readying")
	Effects.exec(m, {"op": "_regroup_triggers"}, {})
	m.pump()
	check(m.players[1].base.damage == 2 and m.players[0].base.damage == 0, "Shadow damages the attached unit controller's base")
	m.defeat(shadow)
	m.exhaust(exhausted, false)
	check(not exhausted.exhausted, "Removing the upgrade restores normal readying")

	m = funded_match()
	var guarded := add_unit(m, 0, "LOF_101")
	var enemy := add_unit(m, 1, "LOF_170")
	m.attach_upgrade(m._new_inst("TWI_220", 0), guarded)
	for op in ["defeat", "bounce"]:
		m.push_frame([{"op": op, "t": {"s": "choose", "kind": "unit", "side": "enemy"}}], {"ctl": 1, "src": enemy.uid})
		m.pump()
		check(m.pending.is_empty() and guarded.in_play(), "Shadowed Intentions prevents enemy %s" % op)
	check(not m.capture(enemy, guarded), "Shadowed Intentions prevents enemy capture")
	m.deal_damage(guarded, 30, enemy, false, true)
	m.pump()
	check(guarded.zone == "discard", "Shadowed Intentions does not prevent combat damage or state-based defeat")

	m = funded_match()
	var cohort_host := add_unit(m, 0, "SOR_095")
	var cohort := put_in_hand(m, "TWI_169")
	check(m.do_action({"a": "play", "uid": cohort.uid}) and m.submit_choice([cohort_host.uid]) and cohort_host.kw("raid") == 2,
		"Clone Cohort grants Raid 2 when played")
	m.defeat(cohort_host)
	m.pump()
	check(m.players[0].units.any(func(unit): return unit.is_token and unit.name() == "Clone Trooper"),
		"Clone Cohort grants the host a defeat trigger that creates a Clone Trooper")

	m = funded_match()
	var mace := add_unit(m, 0, "HMW_128")
	var windu_saber := put_in_hand(m, "TWI_152")
	var hand_size: int = m.players[0].hand.size()
	check(m.do_action({"a": "play", "uid": windu_saber.uid}) and m.submit_choice([mace.uid])
		and m.players[0].hand.size() == hand_size + 1, "Mace Windu's Lightsaber draws two cards for any title-matching printing")


func test_reported_card_abilities() -> void:
	var m := funded_match()
	var razor := add_unit(m, 0, "ASH_172")
	var payment := put_in_hand(m, "SOR_095")
	var base: CardInst = m.players[1].base
	check(m.do_action({"a": "attack", "uid": razor.uid, "target": base.uid})
		and m.submit_choice([1]) and m.submit_choice([payment.uid]), "Razor Crest discards a selected card")
	check(base.damage == 5 and payment.zone == "discard" and razor.power() == 3,
		"Razor Crest hits for five after discard and loses the attack bonus afterwards")
	var other := funded_match()
	var ally := add_unit(other, 0, "SOR_095")
	var bd := put_in_hand(other, "LOF_191")
	check(other.do_action({"a": "play", "uid": bd.uid}) and other.submit_choice([ally.uid])
		and ally.power() == ally.printed_power() + 1 and ally.has_kw("saboteur"), "BD-1 buffs the chosen ally")
	other.return_to_hand(bd)
	check(ally.power() == ally.printed_power() and not ally.has_kw("saboteur"), "BD-1 bonus ends when it leaves")
	var force_match := funded_match()
	var qui_gon := force_match._new_inst("LOF_016", 0)
	qui_gon.zone = "leader"
	force_match.players[0].leader = qui_gon
	force_match.players[0].force_token = true
	var returned := add_unit(force_match, 0, "ASH_172")
	var cheap := put_in_hand(force_match, "SOR_095")
	var resources: int = force_match.players[0].available()
	check(force_match.do_action({"a": "ability", "uid": qui_gon.uid, "idx": 0})
		and force_match.submit_choice([returned.uid]) and returned.zone == "hand"
		and not force_match.players[0].force_token, "Qui-Gon spends the Force and returns the chosen unit")
	check(cheap.uid in force_match.pending.get("options", []) and returned.uid not in force_match.pending.get("options", [])
		and force_match.submit_choice([cheap.uid])
		and cheap.in_play() and force_match.players[0].available() == resources, "Qui-Gon plays a cheaper non-Villainy unit for free")


func test_tie_advanced() -> void:
	for target_id in ["SOR_128", "SOR_225"]:
		var m := funded_match()
		var ground := add_unit(m, 0, "SOR_128", false)
		var space := add_unit(m, 0, "SOR_225")
		var enemy := add_unit(m, 1, "SOR_225")
		var ally := add_unit(m, 0, "SOR_237")
		var token := m.create_unit_token(0, "tie_fighter")
		var tie := put_in_hand(m, "SOR_231")
		check(token != null and not token.has_trait("imperial"), "Generic TIE Fighter token has no Imperial trait")
		check(m.do_action({"a": "play", "uid": tie.uid}) and tie.in_play(), "TIE Advanced enters through normal card play")
		check(m.pending.get("options") == [ground.uid, space.uid] and m.pending.get("min") == 1,
			"TIE Advanced requires choosing another friendly Imperial in either arena")
		check(not m.submit_choice([tie.uid]) and not m.submit_choice([enemy.uid]) and not m.submit_choice([ally.uid])
			and token and not m.submit_choice([token.uid]), "TIE Advanced excludes itself, enemies and non-Imperial allies")
		var selected := ground if target_id == "SOR_128" else space
		var unselected := space if selected == ground else ground
		var power := selected.power()
		var hp := selected.max_hp()
		check(m.submit_choice([selected.uid]) and m.pending.is_empty() and m.active == 1, "TIE Advanced finishes the action after the target is chosen")
		check(selected.upgrades.size() == 2 and selected.upgrades.all(func(upgrade): return upgrade.name() == "Experience")
			and selected.power() == power + 2 and selected.max_hp() == hp + 2 and unselected.upgrades.is_empty(),
			"TIE Advanced gives the selected Imperial exactly two Experience tokens")

	var m := funded_match()
	m.create_unit_token(0, "tie_fighter")
	add_unit(m, 1, "SOR_225")
	var tie := put_in_hand(m, "SOR_231")
	check(m.do_action({"a": "play", "uid": tie.uid}) and tie.in_play() and tie.upgrades.is_empty()
		and m.pending.is_empty() and m.active == 1, "TIE Advanced enters and passes the turn with no eligible Imperial")
	check(m.log_lines.has("TIE Advanced: No other friendly Imperial unit in play."), "TIE Advanced explains the missing target")


func test_fortifications() -> void:
	var m := funded_match()
	var home: CardInst = m.players[0].base
	var shield := put_in_hand(m, "HMW_081")
	check(m.do_action({"a": "play", "uid": shield.uid}) and m.pending.get("options") == [home.uid]
		and m.submit_choice([home.uid]), "Fortify attaches through the normal play action")
	var before: int = m.players[0].hand.size()
	check(m.deal_damage(home, 4, null) == 4 and shield.zone == "upgrade", "Shield Generator ignores hits under five")
	check(m.deal_damage(home, 5, null, true) == 5 and shield.zone == "upgrade", "Unpreventable damage bypasses Shield Generator")
	check(m.deal_damage(home, 7, null) == 0 and home.damage == 9 and shield.zone == "discard"
		and m.players[0].hand.size() == before + 1, "Shield Generator prevents the full hit, defeats itself and draws")

	var ally := add_unit(m, 0, "SOR_095")
	var ship := add_unit(m, 0, "SOR_237")
	var enemy := add_unit(m, 1, "SOR_095")
	for id in ["HMW_112", "HMW_126", "HMW_271", "HMW_113", "HMW_070"]:
		m.attach_upgrade(m._new_inst(id, 0), home)
	check(ally.has_kw("overwhelm") and ally.kw("raid") == 1 and ship.power() == ship.printed_power() + 1
		and enemy.kw("raid") == 0, "Academy, Fortress and Landing Pad apply only to eligible allies")
	m.defeat(ally)
	m.pump()
	check(home.damage == 8, "War Memorial heals after a friendly unit is defeated")
	var hand_size: int = m.players[0].hand.size()
	m.push_frame([{"op": "_regroup_triggers"}], {"ctl": 0})
	m.pump()
	check(home.damage == 10 and m.players[0].hand.size() == hand_size + 1, "Dark Sanctum draws then damages its base")

	var lab := funded_match()
	var lab_base: CardInst = lab.players[0].base
	var target := add_unit(lab, 0, "SOR_095")
	target.damage = 2
	var bacta := lab._new_inst("HMW_037", 0)
	lab.attach_upgrade(bacta, lab_base)
	lab.pump()
	check(lab.submit_choice([target.uid]) and lab.submit_choice([1]) and target.damage == 1, "Bacta Tank can heal less than the maximum")
	var recover := add_unit(lab, 0, "SOR_095")
	lab.defeat(recover)
	check(lab.do_action({"a": "ability", "uid": bacta.uid, "idx": 0}) and lab.submit_choice([recover.uid])
		and lab.players[0].deck[0] == recover and bacta.zone == "discard", "Bacta Tank puts the unit on top after paying its cost")
	lab.active = 0
	var chamber := lab._new_inst("HMW_095", 0)
	lab.attach_upgrade(chamber, lab_base)
	target.exhausted = true
	check(lab.do_action({"a": "ability", "uid": chamber.uid, "idx": 0}) and lab.submit_choice([target.uid]), "Carbonite Chamber targets a non-Vehicle")
	for cycle in 2:
		lab.push_frame([{"op": "_ready_all"}], {"ctl": 0})
		lab.pump()
		check(target.exhausted == (cycle == 0), "Carbonite lasts exactly one regroup")

	var siege := funded_match()
	var siege_base: CardInst = siege.players[0].base
	var camp := siege._new_inst("HMW_216", 0)
	siege.attach_upgrade(camp, siege_base)
	var trooper := put_in_hand(siege, "SOR_095")
	check(siege.do_action({"a": "play", "uid": trooper.uid}) and siege.submit_choice([1])
		and camp.zone == "discard" and not trooper.exhausted, "Insurgent Camp sacrifices itself to ready the played unit")
	var trap := siege._new_inst("HMW_171", 0)
	siege.attach_upgrade(trap, siege_base)
	var intruder := siege.create_unit_token(1, "battle_droid")
	siege.pump()
	check(siege.submit_choice([1]) and trap.zone == "discard" and not intruder.in_play(), "Trap Field hits an entering token")

	var intel := funded_match()
	var discarded := intel._new_inst("SOR_095", 1)
	discarded.zone = "hand"
	intel.players[1].hand.append(discarded)
	intel.attach_upgrade(intel._new_inst("HMW_205", 0), intel.players[0].base)
	intel.pump()
	var deck_before: int = intel.players[1].deck.size()
	check(intel.pending.get("player") == 0 and intel.submit_choice([discarded.uid])
		and discarded.zone == "discard" and intel.players[1].deck.size() == deck_before - 1,
		"Intelligence Agency lets its controller choose the opposing discard and gives the opponent a draw")
	var arsenal := funded_match()
	var arsenal_base: CardInst = arsenal.players[0].base
	var victim := add_unit(arsenal, 1, "SOR_095")
	var cannon := arsenal._new_inst("HMW_172", 0)
	var hand_before: int = arsenal.players[0].hand.size()
	arsenal.attach_upgrade(cannon, arsenal_base)
	arsenal.pump()
	check(arsenal.players[0].hand.size() == hand_before + 1, "Heavy Ion Cannon draws when played")
	var cannon_action := {"a": "ability", "uid": arsenal_base.uid, "idx": 0}
	var ammo := put_in_hand(arsenal, "SOR_095")
	check(arsenal.do_action(cannon_action) and arsenal.submit_choice([ammo.uid])
		and arsenal.submit_choice([victim.uid]) and victim.damage == 2, "Heavy Ion Cannon grants the base a discard action")
	arsenal.active = 0
	check(cannon_action not in arsenal.legal_actions(0), "Heavy Ion Cannon is limited to once per phase")
	var doctrine := arsenal._new_inst("HMW_206", 0)
	arsenal.attach_upgrade(doctrine, arsenal_base)
	arsenal.pump()
	var lair := put_in_hand(arsenal, "HMW_147")
	check(arsenal.do_action({"a": "play", "uid": lair.uid}) and arsenal.submit_choice([arsenal_base.uid]),
		"Beast Lair attaches to its base")
	check(victim.uid in arsenal.pending.get("options", []) and arsenal.submit_choice([victim.uid]) and victim.exhausted,
		"Tarkin Doctrine reacts to a Fortification play")
	arsenal.start_action_phase()
	arsenal.pump()
	var bait := put_in_hand(arsenal, "SOR_095")
	check(arsenal.submit_choice([1]) and arsenal.submit_choice([bait.uid])
		and arsenal.players[0].units.any(func(unit): return unit.is_token and unit.name() == "Beast" and unit.exhausted),
		"Beast Lair creates an exhausted Beast after the discard")
	arsenal.attach_upgrade(arsenal._new_inst("HMW_160", 0), arsenal_base)
	var top := arsenal._new_inst("ASH_172", 0)
	arsenal.players[0].deck.push_front(top)
	arsenal.push_frame([{"op": "_regroup_triggers"}], {"ctl": 0})
	arsenal.pump()
	check(arsenal.submit_choice([victim.uid]) and victim.zone == "discard" and arsenal.players[0].deck[0] == top,
		"Noxious Refinery reveals an Aggression card and leaves it on top")


func test_upgrade_search_filters() -> void:
	for id in ["LOF_068", "SEC_072", "SHD_245", "HMW_085"]:
		var m := funded_match()
		var plans := m._new_inst("JTL_260", 0)
		var devotion := m._new_inst("SOR_070", 0)
		var pilot := m._new_inst("JTL_058", 0)
		m.players[0].deck.push_front(pilot)
		m.players[0].deck.push_front(devotion)
		m.players[0].deck.push_front(plans)
		if id == "LOF_068":
			var attacker := add_unit(m, 0, id)
			m.do_action({"a": "attack", "uid": attacker.uid, "target": m.players[1].base.uid})
		else:
			var search := put_in_hand(m, id)
			m.do_action({"a": "play", "uid": search.uid})
		var expected := [plans.uid] if id == "LOF_068" else [plans.uid, devotion.uid]
		check(m.pending.get("kind") == "search" and m.pending.get("options") == expected,
			"%s search filters out the Pilot unit and applies any Item restriction" % id)
		check(m.submit_choice([plans.uid]) and plans.zone == "hand" and pilot.zone == "deck",
			"%s draws the selected upgrade" % id)


func test_unit_control_changes() -> void:
	var m := funded_match()
	var marine := add_unit(m, 1, "SOR_095", false)
	marine.damage = 1
	m.attach_token(marine, "experience")
	var upgrade: CardInst = marine.upgrades[0]
	var event := put_in_hand(m, "SOR_224")
	var deployed: CardInst = m.players[1].leader
	deployed.deployed = true
	m._put_in_play(deployed, "ground")
	check(m.do_action({"a": "play", "uid": event.uid}) and m.pending.get("options") == [marine.uid]
		and not m.submit_choice([deployed.uid]) and m.submit_choice([marine.uid]),
		"Change of Heart can take a non-leader unit")
	check(marine in m.players[0].units and marine not in m.players[1].units
		and marine.exhausted and marine.damage == 1 and upgrade.controller == 1 and upgrade.attached_to == marine,
		"Changing control preserves the unit's damage, exhaustion and attachments")
	var rey := add_unit(m, 1, "LAW_149")
	check(not m.take_control(rey, 0) and rey.controller == 1, "Rey resists opposing control changes")
	m.do_action({"a": "pass"})
	m.do_action({"a": "pass"})
	check(m.phase == "regroup" and marine.controller == marine.owner and marine in m.players[1].units,
		"Change of Heart returns the unit at the start of regroup")
	var takeover := funded_match()
	var target := add_unit(takeover, 1, "SOR_095")
	target.damage = 1
	var friend := add_unit(takeover, 0, "SOR_095")
	var expensive := add_unit(takeover, 1, "SOR_095")
	expensive.data = expensive.data.merged({"cost": 4}, true)
	var palpatine := put_in_hand(takeover, "HMW_110")
	check(takeover.do_action({"a": "play", "uid": palpatine.uid}) and takeover.pending.get("options") == [target.uid]
		and not takeover.submit_choice([friend.uid]) and not takeover.submit_choice([expensive.uid])
		and takeover.pending.get("min") == 0 and takeover.submit_choice([]) and target.controller == 1,
		"Palpatine's control effect can be declined")
	takeover.active = 0
	palpatine = put_in_hand(takeover, "HMW_110")
	check(takeover.do_action({"a": "play", "uid": palpatine.uid}) and takeover.submit_choice([target.uid])
		and target.zone == "discard" and target in takeover.players[1].discard,
		"Palpatine takes control and Weakness defeats the unit into its owner's discard")
	var survived := funded_match()
	var survivor := add_unit(survived, 1, "SOR_095")
	survivor.data = survivor.data.merged({"cost": 3, "hp": 8}, true)
	palpatine = put_in_hand(survived, "HMW_110")
	check(survived.do_action({"a": "play", "uid": palpatine.uid}) and survived.submit_choice([survivor.uid])
		and survivor.controller == 0 and survivor.owner == 1 and survivor.upgrades.size() == 2
		and survivor.upgrades.all(func(card): return card.name().begins_with("Weakness")),
		"Palpatine takes a surviving eligible unit and gives it two Weakness tokens")


func test_rebel_attack_sequences() -> void:
	var m := funded_match()
	var first := add_unit(m, 0, "SOR_095")
	var second := add_unit(m, 0, "SOR_237")
	first.mods.append({"abilities": [{"trigger": "on_attack",
		"effects": [{"op": "ready", "t": {"s": "self"}}]}]})
	var assault := put_in_hand(m, "SOR_103")
	var base: CardInst = m.players[1].base
	check(m.do_action({"a": "play", "uid": assault.uid}) and m.submit_choice([first.uid]),
		"Rebel Assault starts with the selected Rebel")
	check(m.submit_choice([base.uid]) and base.damage == first.printed_power() + 1,
		"The first attack resolves before the second prompt")
	check(not first.exhausted and m.pending.get("options") == [second.uid]
		and m.submit_choice([second.uid]) and m.submit_choice([base.uid]),
		"Rebel Assault requires a different Rebel even if the first readied during combat")
	check(base.damage == first.printed_power() + second.printed_power() + 2,
		"Both attacks get the printed bonus")
	for unit_id in ["SOR_095", "ASH_121"]:
		var fleet := funded_match()
		var ally := add_unit(fleet, 0, unit_id)
		var lieutenant := put_in_hand(fleet, "SOR_240")
		var opposing_base: CardInst = fleet.players[1].base
		check(fleet.do_action({"a": "play", "uid": lieutenant.uid}) and fleet.submit_choice([ally.uid])
			and fleet.submit_choice([opposing_base.uid]), "Fleet Lieutenant can choose a Rebel or a non-Rebel")
		check(opposing_base.damage == ally.printed_power() + (2 if ally.has_trait("rebel") else 0),
			"Fleet Lieutenant buffs only a Rebel attacker")


func test_upgrade_defeat_and_ready_aura() -> void:
	var m := funded_match()
	var zeb := add_unit(m, 0, "ASH_161")
	var ally := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	var unity := put_in_hand(m, "SEC_104")
	var base: CardInst = m.players[1].base
	check(m.do_action({"a": "play", "uid": unity.uid}) and m.submit_choice([zeb.uid]),
		"Figure of Unity attaches to a unique unit")
	check(ally.has_kw("overwhelm") and ally.kw("raid") == 1 and ally.kw("restore") == 1
		and not zeb.has_kw("overwhelm") and not enemy.has_kw("overwhelm"),
		"Figure of Unity grants all three keywords to the host's other allies")
	m.exhaust(zeb)
	check(not ally.has_kw("overwhelm") and ally.kw("raid") == 0 and ally.kw("restore") == 0,
		"Figure of Unity's aura ends when the host exhausts")
	var upgrade := m._new_inst("SOR_070", 0)
	m.attach_upgrade(upgrade, enemy)
	check(upgrade.controller == 0 and enemy.kw("restore") == 2, "The upgrade stays friendly while granting the enemy its ability")
	m.return_to_hand(enemy)
	m.pump()
	check(upgrade.zone == "discard" and m.submit_choice([base.uid]) and base.damage == 1,
		"Zeb triggers when his upgrade is defeated on a bounced enemy")
	m.attach_token(ally, "shield")
	m.deal_damage(ally, 1, null)
	m.pump()
	check(ally.damage == 0 and ally.shield_count() == 0 and m.submit_choice([base.uid]) and base.damage == 2,
		"Zeb also triggers on a Shield that prevents damage")
	m.defeat(zeb)
	m.pump()
	check(unity.zone == "discard" and m.submit_choice([base.uid]) and base.damage == 3,
		"Zeb sees his own upgrade defeated as he leaves play")


func test_multi_mode_events() -> void:
	var m := funded_match()
	var unit := add_unit(m, 0, "SOR_095")
	var vigilance := put_in_hand(m, "SOR_058")
	var cards_before: int = m.players[1].deck.size()
	check(m.do_action({"a": "play", "uid": vigilance.uid}) and m.submit_choice([0]),
		"Vigilance offers its modes through the normal play action")
	check(m.players[1].deck.size() == cards_before and not m.submit_choice([0]),
		"Both distinct modes must be selected before the first resolves")
	check(m.submit_choice([3]) and m.players[1].deck.size() == cards_before - 6,
		"Vigilance discards from the opponent's deck before prompting for the selected Shield mode")
	check(m.submit_choice([unit.uid]) and unit.shield_count() == 1,
		"Vigilance grants the Shield to the selected unit")


func test_printed_event_rules() -> void:
	for event_id in ["SOR_173", "SOR_221", "SOR_043", "SOR_154"]:
		var m := funded_match()
		var friendly := add_unit(m, 0, "SOR_095")
		var enemy := add_unit(m, 1, "SOR_095")
		var ship := add_unit(m, 1, "SOR_237")
		var tactic := put_in_hand(m, event_id)
		check(m.do_action({"a": "play", "uid": tactic.uid}), "%s can be played from hand" % tactic.name())
		match event_id:
			"SOR_173":
				check(m.pending.get("labels") == ["Ground", "Space"] and m.submit_choice([0]), "Bombing Run chooses an arena")
				check(friendly.zone == "discard" and enemy.zone == "discard" and ship.damage == 0,
					"Bombing Run hits both sides of only the chosen arena")
			"SOR_221":
				check(m.submit_choice([1]) and ship.exhausted and not friendly.exhausted and not enemy.exhausted,
					"Outmaneuver exhausts only the chosen arena")
			"SOR_043":
				check(m.all_units().is_empty(), "Superlaser Blast defeats all units in both arenas")
			"SOR_154":
				check(friendly.kw("raid") == 2 and enemy.kw("raid") == 0, "Rallying Cry grants Raid 2 only to friendly units")
				m._end_action_phase()
				check(friendly.kw("raid") == 0, "Rallying Cry expires when the phase ends")

	var frozen := funded_match()
	var leader: CardInst = frozen.players[1].leader
	leader.deployed = true
	frozen._put_in_play(leader, "ground", true)
	var freeze := put_in_hand(frozen, "SOR_186")
	check(frozen.do_action({"a": "play", "uid": freeze.uid}) and frozen.submit_choice([leader.uid]),
		"No Good to Me Dead may target an already exhausted leader unit")
	frozen.exhaust(leader, false)
	Effects.exec(frozen, {"op": "_ready_all"}, {})
	check(leader.exhausted, "No Good to Me Dead blocks card effects and the regroup ready step")
	frozen.end_round()
	frozen.exhaust(leader, false)
	check(not leader.exhausted, "No Good to Me Dead expires before the next round")

	var bolt := funded_match()
	var blaster := add_unit(bolt, 0, "SOR_095", false)
	var target := add_unit(bolt, 1, "SOR_049")
	var strike := put_in_hand(bolt, "SOR_127")
	check(bolt.do_action({"a": "play", "uid": strike.uid}) and bolt.pending.get("options") == [blaster.uid]
		and bolt.submit_choice([blaster.uid]) and bolt.pending.get("options") == [target.uid]
		and bolt.submit_choice([target.uid]) and target.damage == blaster.power(),
		"Strike True uses the selected friendly unit's power as non-combat damage")
	check(blaster.damage == 0 and blaster.exhausted, "Strike True does not start an attack or ready its source")
	var lucky := funded_match()
	var wounded := add_unit(lucky, 0, "SOR_049")
	wounded.damage = 2
	var rival := add_unit(lucky, 1, "SOR_095")
	var balance := put_in_hand(lucky, "SOR_075")
	check(lucky.do_action({"a": "play", "uid": balance.uid}) and lucky.submit_choice([wounded.uid])
		and lucky.submit_choice([1]) and wounded.damage == 1 and not wounded.uid in lucky.pending.get("options", [])
		and lucky.submit_choice([rival.uid]) and rival.damage == 1, "It Binds All Things uses the amount actually healed and excludes the healed unit")

	var choke_match := funded_match()
	var victim := add_unit(choke_match, 1, "SOR_095")
	var vehicle := add_unit(choke_match, 1, "SOR_237")
	var choke := put_in_hand(choke_match, "SOR_139")
	var normal_cost := choke_match.play_cost(0, choke)
	add_unit(choke_match, 0, "SOR_049")
	var enemy_cards: int = choke_match.players[1].hand.size()
	check(choke_match.play_cost(0, choke) == normal_cost - 1, "Force Choke discounts by one for a friendly Force unit")
	check(choke_match.do_action({"a": "play", "uid": choke.uid}) and not vehicle.uid in choke_match.pending.get("options", [])
		and choke_match.submit_choice([victim.uid]) and victim.zone == "discard"
		and choke_match.players[1].hand.size() == enemy_cards + 1, "Force Choke excludes Vehicles and the target controller draws even if the unit is defeated")

	var brief := funded_match()
	var briefing := put_in_hand(brief, "SOR_171")
	var friendly_cards: int = brief.players[0].hand.size()
	enemy_cards = brief.players[1].hand.size()
	check(brief.do_action({"a": "play", "uid": briefing.uid}) and brief.submit_choice([1])
		and brief.players[0].hand.size() == friendly_cards - 1 and brief.players[1].hand.size() == enemy_cards + 2,
		"Mission Briefing draws for the chosen player")

	for refusal in [false, true]:
		var father := funded_match()
		var defender := add_unit(father, 1, "SOR_095")
		for i in 3:
			var deck_card := father._new_inst("SOR_095", 0)
			deck_card.zone = "deck"
			father.players[0].deck.append(deck_card)
		var event := put_in_hand(father, "SOR_233")
		friendly_cards = father.players[0].hand.size()
		check(father.do_action({"a": "play", "uid": event.uid}) and father.submit_choice([defender.uid])
			and father.pending.get("player") == 1 and father.submit_choice([1 if refusal else 0]),
			"I Am Your Father asks the targeted unit's controller")
		check(defender.in_play() == refusal and father.players[0].hand.size() == friendly_cards - 1 + (3 if refusal else 0),
			"I Am Your Father deals damage or lets the event player draw, according to the opponent's choice")

	var inspect := funded_match()
	var enemy_nonunit := put_in_hand(inspect, "SOR_200")
	var enemy_unit: CardInst = inspect.players[1].hand[0]
	inspect.players[0].hand.erase(enemy_nonunit)
	enemy_nonunit.owner = 1
	enemy_nonunit.controller = 1
	inspect.players[1].hand.append(enemy_nonunit)
	var scout := put_in_hand(inspect, "SOR_201")
	check(inspect.do_action({"a": "play", "uid": scout.uid}) and inspect.pending.get("player") == 0
		and enemy_unit.uid in inspect.pending.get("reveal", []) and inspect.pending.get("options") == [enemy_nonunit.uid],
		"Bodhi Rook shows the full opponent hand but only offers eligible discards")
	check(not inspect.submit_choice([enemy_unit.uid]) and inspect.submit_choice([enemy_nonunit.uid])
		and enemy_nonunit.zone == "discard", "Bodhi Rook discards the chosen non-unit")
	inspect.active = 0
	var spark := put_in_hand(inspect, "SOR_200")
	check(inspect.do_action({"a": "play", "uid": spark.uid}) and inspect.submit_choice([enemy_unit.uid])
		and enemy_unit.zone == "discard", "Spark of Rebellion allows the player to discard a unit")


func test_play_discounts() -> void:
	var m := funded_match()
	var droid := add_unit(m, 0, "SEC_110")
	var marine := put_in_hand(m, "SOR_095")
	var second_marine := put_in_hand(m, "SOR_095")
	var event := put_in_hand(m, "SOR_126")
	var full_cost := m.play_cost(0, marine)
	var event_cost := m.play_cost(0, event)
	check(m.do_action({"a": "attack", "uid": droid.uid, "target": m.players[1].base.uid})
		and m.play_cost(0, marine) == full_cost - 1 and m.play_cost(0, event) == event_cost,
		"GNK Power Droid discounts only the next unit")
	m.active = 0
	check(m.do_action({"a": "play", "uid": event.uid}) and m.play_cost(0, marine) == full_cost - 1,
		"A nonmatching play preserves the unit discount")
	m.active = 0
	check(m.do_action({"a": "play", "uid": marine.uid}) and m.play_cost(0, second_marine) == full_cost,
		"Playing a matching card consumes the discount exactly once")
	var conditional := funded_match()
	var volunteer := put_in_hand(conditional, "SOR_248")
	check(conditional.play_cost(0, volunteer) == volunteer.cost(), "Volunteer Soldier costs full price without a Trooper")
	var trooper := add_unit(conditional, 0, "SOR_095")
	check(conditional.play_cost(0, volunteer) == volunteer.cost() - 1, "A friendly Trooper discounts Volunteer Soldier")
	add_unit(conditional, 0, "SEC_064")
	var plans := put_in_hand(conditional, "JTL_260")
	var second_plans := put_in_hand(conditional, "JTL_260")
	check(conditional.play_cost(0, plans) == plans.cost() - 1
		and conditional.do_action({"a": "play", "uid": plans.uid})
		and conditional.submit_choice([trooper.uid]),
		"Congress of Malastare discounts the first upgrade before it is attached")
	check(conditional.play_cost(0, second_plans) == second_plans.cost(), "The second upgrade is full price")
	conditional.phase_serial += 1
	check(conditional.play_cost(0, second_plans) == second_plans.cost() - 1, "A new phase restores the first-upgrade discount")


func test_advantage_and_weakness() -> void:
	var m := funded_match()
	var attacker := add_unit(m, 0, "SOR_095")
	var defender := add_unit(m, 1, "SOR_095")
	m.attach_token(attacker, "advantage")
	m.attach_token(defender, "advantage")
	m.attach_token(attacker, "shield")
	m.attach_token(defender, "shield")
	check(attacker.power() == attacker.printed_power() + 1 and attacker.max_hp() == attacker.printed_hp(),
		"Advantage grants power without changing HP")
	check(m.do_action({"a": "attack", "uid": attacker.uid, "target": defender.uid})
		and attacker.power() == attacker.printed_power() and defender.power() == defender.printed_power(),
		"Advantage expires on both sides after combat")
	var weakened := add_unit(m, 1, "SOR_095")
	weakened.damage = weakened.printed_hp() - 1
	m.attach_token(weakened, "weakness")
	m.pump()
	check(weakened.zone == "discard", "Weakness can defeat a damaged unit by reducing HP")
	var token_match := funded_match()
	var axe := add_unit(token_match, 0, "ASH_169")
	token_match.draw(0, 2)
	token_match.pump()
	check(axe.power() == axe.printed_power() + 1, "Drawing two cards together grants Axe Woves one Advantage")
	var path := put_in_hand(token_match, "ASH_257")
	check(token_match.do_action({"a": "play", "uid": path.uid}) and token_match.submit_choice([1]),
		"Choose Your Path resolves its Mandalorian option")
	var created: CardInst = token_match.players[0].units.back()
	check(created.id == "ASH_T01" and created.shield_count() == 1 and created.power() == created.printed_power() + 1,
		"The newly created Mandalorian receives its Shield and the event's Advantage")


func test_ability_usage_limits() -> void:
	var m := funded_match()
	var base := m._new_inst("LOF_022", 0)
	base.zone = "base"
	m.players[0].base = base
	var action := {"a": "ability", "uid": base.uid, "idx": 0}
	for _i in 3:
		m.active = 0
		m.players[0].force_token = false
		check(m.do_action(action) and m.players[0].force_token,
			"Mystic Monastery grants the Force on an allowed use")
	m.active = 0
	m.players[0].force_token = false
	check(action not in m.legal_actions(0) and not m.do_action(action), "Mystic Monastery cannot be used a fourth time")
	var firespray := add_unit(m, 0, "JTL_157")
	var attack := {"a": "attack", "uid": firespray.uid, "target": m.players[1].base.uid}
	check(m.do_action(attack) and not firespray.exhausted, "Relentless Firespray readies on its first attack")
	m.active = 0
	check(m.do_action(attack) and firespray.exhausted, "Relentless Firespray stays exhausted after its second attack")


func test_damage_and_heal_triggers() -> void:
	var m := funded_match()
	var baze := add_unit(m, 0, "LAW_047")
	var crosshair := add_unit(m, 1, "HMW_169")
	var advisor := add_unit(m, 1, "SEC_041")
	var base: CardInst = m.players[1].base
	var hand_sizes := [m.players[0].hand.size(), m.players[1].hand.size()]
	m.attach_token(crosshair, "shield")
	m.deal_damage(crosshair, 1, baze)
	m.pump()
	check(m.players[1].hand.size() == hand_sizes[1], "Prevented damage does not trigger Crosshair")
	m.deal_damage(crosshair, 1, baze)
	m.pump()
	check(m.players[0].hand.size() == hand_sizes[0] + 1 and m.players[1].hand.size() == hand_sizes[1] + 1,
		"Both players draw after Crosshair survives damage")
	m.deal_damage(base, 1, baze)
	m.pump()
	check(not advisor.has_kw("sentinel"), "Ability damage to the base does not trigger Populist Advisor")
	check(m.do_action({"a": "attack", "uid": baze.uid, "target": base.uid}) and advisor.has_kw("sentinel"),
		"Combat damage to the base grants Sentinel")
	baze.damage = 1
	check(m.heal(baze, 2) == 1, "Healing is capped at actual damage")
	m.pump()
	check(m.submit_choice([advisor.uid]) and advisor.damage == 1, "Baze deals the amount actually healed")


func test_jabba_action_play_requirements() -> void:
	var m := funded_match()
	var jabba := add_unit(m, 0, "LAW_015")
	jabba.deployed = true
	var action := {"a": "ability", "uid": jabba.uid, "idx": 0}
	var marine := put_in_hand(m, "SOR_095")
	check(action not in m.legal_actions(0), "Jabba cannot spend a turn with no Underworld unit in hand")
	var khetanna := put_in_hand(m, "LAW_158")
	for resource in m.players[0].resources:
		resource.exhausted = true
	check(action not in m.legal_actions(0), "Jabba cannot use the action with an unaffordable Underworld unit")
	for resource in m.players[0].resources:
		resource.exhausted = false
	check(m.do_action(action) and m.pending.get("options") == [khetanna.uid],
		"Jabba offers only the affordable Underworld unit")
	check(m.submit_choice([khetanna.uid]) and khetanna.in_play() and marine.zone == "hand",
		"Jabba plays the selected unit and completes the turn")


func test_campaign_krayt_call() -> void:
	var m := funded_match()
	m.tokens = Tokens.resolve(["initiative", "krayt_call"])
	var claim := {"a": "claim", "token": "krayt_call"}
	var non_tusken := add_unit(m, 1, "SOR_095")
	check(claim not in m.legal_actions(0), "Krayt Call is unavailable without an enemy Tusken")
	var tusken := add_unit(m, 1, "HMW_224")
	check(claim in m.legal_actions(0) and m.do_action(claim), "Krayt Call can be claimed once a Tusken is in play")
	check(m.pending.get("options") == [tusken.uid] and str(m.pending.get("prompt")).begins_with("Krayt Call"),
		"Krayt Call names its effect and lists only an eligible enemy")
	check(not m.submit_choice([non_tusken.uid]) and not m.pending.is_empty(), "Invalid target keeps the choice open")
	check(m.submit_choice([tusken.uid]) and tusken.zone == "hand", "Krayt Call returns the selected Tusken to hand")
	check(m.pending.is_empty() and m.active == 1 and not m.players[0].out_of_round, "Krayt Call spends one action")
	var round_before := m.round_num
	m.do_action({"a": "pass"})
	check(claim not in m.legal_actions(0), "Krayt Call can be used only once per round")
	m.do_action({"a": "pass"})
	while not m.pending.is_empty():
		m.submit_choice(m.pending["options"].slice(0, m.pending["min"]))
	check(m.round_num == round_before + 1 and not m.players[0].out_of_round, "Krayt Call permits the following round")


func test_campaign_attack_pressure() -> void:
	var m := funded_match()
	m.rules.name = "campaign"
	m.tokens = Tokens.resolve(["initiative", "plan"])
	var sentinel := add_unit(m, 0, "SOR_095")
	sentinel.mods.append({"kw": "sentinel"})
	m.attach_token(sentinel, "shield")
	add_unit(m, 1, "SOR_095")
	add_unit(m, 1, "SOR_095")
	m.players[1].hand.clear()
	m.active = 1
	var chosen := AiBot.act(m)
	check(chosen.get("a") == "attack" and sentinel.shield_count() == 0,
		"Campaign opponent uses its swarm to break a Sentinel's shield before claiming a token")


func test_piloting() -> void:
	var m := funded_match()
	var fighter := add_unit(m, 0, "SOR_237")
	var enemy := add_unit(m, 1, "SOR_237")
	add_unit(m, 0, "SOR_095")
	var pilot := put_in_hand(m, "JTL_058")
	var action := {"a": "pilot", "uid": pilot.uid}
	check(pilot.card_type() == "unit" and action in m.legal_actions(0), "Academy Graduate has a separate Pilot action")
	check(m.do_action(action) and m.pending.get("options") == [fighter.uid], "Piloting requires a friendly Vehicle without a Pilot")
	check(not m.submit_choice([enemy.uid]) and m.submit_choice([fighter.uid]), "Only the eligible friendly Vehicle can be selected")
	check(pilot.card_type() == "upgrade" and fighter.power() == fighter.printed_power() + 1
		and fighter.max_hp() == fighter.printed_hp() + 2 and fighter.has_kw("sentinel"), "Pilot uses its printed upgrade side")
	m.active = 0
	var second := put_in_hand(m, "JTL_084")
	check({"a": "pilot", "uid": second.uid} not in m.legal_actions(0), "Ordinary Pilots cannot double up")
	var r2 := put_in_hand(m, "JTL_245")
	var ready: int = m.players[0].ready_resources()
	var r2_bonus := [fighter.power(), fighter.max_hp()]
	check(m.do_action({"a": "pilot", "uid": r2.uid}) and m.submit_choice([fighter.uid]), "R2-D2 can join a piloted Vehicle")
	m.defeat(pilot)
	m.pump()
	check(r2.attached_to == fighter and fighter.power() == r2_bonus[0]
		and fighter.max_hp() == r2_bonus[1] - 1 and m.players[0].ready_resources() == ready,
		"R2-D2 costs zero resources, adds one power and HP, and still pilots after the other upgrade leaves")
	check(pilot.card_type() == "unit" and not fighter.has_kw("sentinel"), "Defeating a Pilot restores its off-board type and removes granted rules")
	m.active = 0
	check(m.do_action({"a": "pilot", "uid": second.uid}) and m.submit_choice([fighter.uid]), "A Pilot can fill R2-D2's additional slot")
	check(m.players[0].units.any(func(c): return c.name() == "TIE Fighter"), "Wingman Victor Two resolves its upgrade-only trigger")
	var ability_match := funded_match()
	var vehicle := add_unit(ability_match, 0, "SOR_237")
	var hand_pilot := put_in_hand(ability_match, "JTL_058")
	ability_match.push_frame([{"op": "play_from_hand", "kind": "card"}], {"ctl": 0})
	ability_match.pump()
	check(ability_match.submit_choice([hand_pilot.uid]) and ability_match.pending.get("kind") == "option",
		"An effect that plays a card offers both legal Pilot modes")
	check(ability_match.submit_choice([1]) and ability_match.submit_choice([vehicle.uid])
		and hand_pilot.attached_to == vehicle, "Choosing the Pilot mode through an effect attaches the Pilot")


func test_indirect_damage() -> void:
	var m := funded_match()
	var ship := add_unit(m, 0, "JTL_149")
	var victim := add_unit(m, 1, "SOR_095")
	victim.damage = 1
	m.attach_token(victim, "shield")
	var base: CardInst = m.players[1].base
	check(m.do_action({"a": "attack", "uid": ship.uid, "target": base.uid}), "Y-Wing starts its indirect-damage attack")
	check(m.pending.get("kind") == "damage_assignment" and m.pending.get("player") == 1, "Defending player assigns indirect damage")
	check(m.submit_choice([victim.uid]) and victim.damage == 1, "Indirect assignments are held until complete")
	check(m.submit_choice([victim.uid]) and victim.zone == "discard", "A unit can take only up to its remaining HP")
	check(base.damage == 1 + ship.power(true), "The rest goes to the base, followed by regular combat")
	check(not m.events.any(func(e): return e.get("t") == "shield_break" and e.get("uid") == victim.uid),
		"Indirect damage bypasses Shields without spending them")


func test_optional_card_choices() -> void:
	var m := funded_match()
	var unit := put_in_hand(m, "LAW_236")
	var discard := put_in_hand(m, "SOR_095")
	check(m.do_action({"a": "play", "uid": unit.uid}) and m.pending.get("kind") == "yesno",
		"Optional discard asks before paying the cost")
	var credits: int = m.players[0].credits
	check(m.submit_choice([1]) and discard.uid in m.pending.get("options", []),
		"Accepting the discard opens the hand picker")
	check(m.submit_choice([discard.uid]) and discard.zone == "discard" and m.players[0].credits == credits + 1,
		"Selecting a discard pays the cost and creates a Credit")
	var m2 := funded_match()
	unit = put_in_hand(m2, "LAW_236")
	m2.do_action({"a": "play", "uid": unit.uid})
	check(m2.submit_choice([0]) and m2.pending.is_empty() and m2.players[0].credits == 0,
		"Declining the discard skips the follow-up")

	var m3 := funded_match()
	var upgrade := m3._new_inst("SOR_215", 0)
	upgrade.zone = "discard"
	m3.players[0].discard.append(upgrade)
	var salvager := put_in_hand(m3, "SHD_044")
	check(m3.do_action({"a": "play", "uid": salvager.uid}) and m3.pending.get("min") == 0,
		"Optional recovery offers an eligible card or Skip")
	check(m3.submit_choice([upgrade.uid]) and upgrade.zone == "hand", "Optional recovery returns the selected upgrade")

	var m4 := funded_match()
	var recruit := put_in_hand(m4, "SOR_095")
	m4.push_frame([{"op": "play_from_hand", "kind": "unit"}], {"ctl": 0})
	m4.pump()
	check(not m4.submit_choice([]), "A mandatory play choice cannot be skipped")
	check(m4.submit_choice([recruit.uid]) and recruit.in_play(), "Mandatory card selection resolves normally")


func test_coordinate_triggers() -> void:
	var m := blank_match()
	var anakin := add_unit(m, 0, "TWI_147")
	var target: CardInst = m.players[1].base
	var starting_hand: int = m.players[0].hand.size()
	add_unit(m, 0, "SOR_095")
	check(m.do_action({"a": "attack", "uid": anakin.uid, "target": target.uid}), "Anakin attacks below Coordinate threshold")
	check(m.players[0].hand.size() == starting_hand, "Anakin does not draw with two units")
	add_unit(m, 0, "SOR_237")
	m.active = 0
	anakin.exhausted = false
	check(m.do_action({"a": "attack", "uid": anakin.uid, "target": target.uid}), "Anakin attacks with Coordinate")
	check(m.players[0].hand.size() == starting_hand + 1, "Anakin draws with three units across both arenas")
	var m2 := funded_match()
	var ahsoka := m2._new_inst("TWI_011", 0)
	ahsoka.zone = "leader"
	m2.players[0].leader = ahsoka
	add_unit(m2, 0, "SOR_095")
	add_unit(m2, 0, "SOR_237")
	var action := {"a": "ability", "uid": ahsoka.uid, "idx": 0}
	check(action not in m2.legal_actions(0), "Undeployed Ahsoka does not count as a unit")
	add_unit(m2, 0, "SOR_095")
	check(action in m2.legal_actions(0), "Ahsoka's Coordinate action unlocks with a third unit")


func test_card_play_triggers() -> void:
	var m := funded_match()
	var poggle := add_unit(m, 0, "TWI_080")
	var unit := put_in_hand(m, "SOR_095")
	check(m.do_action({"a": "play", "uid": unit.uid}), "Play a unit with Poggle on the board")
	check(m.pending.get("kind") == "yesno", "Poggle offers optional exhaust")
	m.submit_choice([0])
	check(not poggle.exhausted and m.players[0].units.size() == 2, "Declining Poggle skips both effects")
	m.active = 0
	unit = put_in_hand(m, "SOR_095")
	m.do_action({"a": "play", "uid": unit.uid})
	m.submit_choice([1])
	check(poggle.exhausted and m.players[0].units.size() == 4, "Accepting Poggle exhausts him and creates a Battle Droid")
	m.active = 0
	unit = put_in_hand(m, "SOR_095")
	m.do_action({"a": "play", "uid": unit.uid})
	check(m.pending.is_empty() and m.players[0].units.size() == 5, "Exhausted Poggle can't create a second Droid")

	var m2 := funded_match()
	var cobb := add_unit(m2, 0, "ASH_060")
	unit = put_in_hand(m2, "SOR_095")
	m2.do_action({"a": "play", "uid": unit.uid})
	m2.submit_choice([1])
	check(cobb.damage == 2 and unit.shield_count() == 1 and cobb.shield_count() == 0,
		"Cobb pays damage to himself and shields the played unit")

	var m3 := funded_match()
	var cassian := put_in_hand(m3, "SHD_148")
	m3.do_action({"a": "play", "uid": cassian.uid})
	check(cassian.in_play() and cassian.exhausted, "Cassian enters exhausted when played from hand")
	m3.active = 0
	var crew := m3._new_inst("SHD_113", 0)
	m3.move_to_resources(0, crew)
	check(m3.do_action({"a": "smuggle", "uid": crew.uid}), "Privateer Crew can be smuggled through the normal action")
	check(crew.in_play() and crew.upgrades.size() == 3, "Smuggled Privateer Crew gets three Experience tokens")
	m3.active = 0
	m3.defeat(cassian)
	m3.pump()
	m3.move_to_resources(0, cassian)
	check(m3.do_action({"a": "smuggle", "uid": cassian.uid}), "Cassian can be smuggled")
	check(cassian.in_play() and not cassian.exhausted, "Smuggle readies Cassian")


func test_defeat_and_deploy_triggers() -> void:
	var m := funded_match()
	add_unit(m, 0, "LOF_130")
	var ally := add_unit(m, 0, "SOR_095")
	var foe := add_unit(m, 1, "SOR_095")
	m.defeat(ally)
	m.pump()
	check(m.players[1].base.damage == 0, "HK-47 ignores friendly defeats")
	m.defeat(foe)
	m.pump()
	check(m.players[1].base.damage == 1, "HK-47 damages the defeated enemy's base")
	var base := m._new_inst("TWI_025", 0)
	base.zone = "base"
	m.players[0].base = base
	var starting_hand: int = m.players[0].hand.size()
	check(m.do_action({"a": "deploy"}), "Deploy leader through legal action")
	check(m.players[0].hand.size() == starting_hand + 1, "Shadow Collective Camp draws on friendly leader deployment")


func test_base_epic_actions() -> void:
	var m := funded_match()
	var base := m._new_inst("SOR_019", 0)
	base.zone = "base"
	m.players[0].base = base
	var unit := add_unit(m, 0, "SOR_095")
	var epic := {"a": "ability", "uid": base.uid, "idx": 0}
	check(m.do_action(epic), "Security Complex Epic Action is playable")
	m.submit_choice([unit.uid])
	check(unit.shield_count() == 1, "Security Complex grants its printed Shield token")
	m.active = 0
	check(epic not in m.legal_actions(0) and base.epic_used, "Base Epic Action is spent after one use")
	var standard := blank_match()
	var mismatched := standard._new_inst("SOR_237", 0)
	mismatched.data = mismatched.data.duplicate()
	mismatched.data["aspects"] = ["aggression", "command", "villainy"]
	check(standard.play_cost(0, mismatched, false, {"ignore_one_basic_aspect": true}) == mismatched.cost() + 4,
		"Aspect-ignoring bases waive one missing color and leave the remaining penalties")


func test_attack_timing() -> void:
	var m := funded_match()
	var attacker := add_unit(m, 0, "SOR_095")
	var defender := add_unit(m, 1, "TWI_049")
	var before: int = m.players[1].units.size()
	check(m.do_action({"a": "attack", "uid": attacker.uid, "target": defender.uid}), "Attack a unit with a defensive trigger")
	check(m.players[1].units.size() == before + 1, "Defender creates its Clone Trooper as the attack starts")
	var m2 := funded_match()
	var kit := add_unit(m2, 0, "TWI_165")
	add_unit(m2, 0, "SOR_095")
	add_unit(m2, 0, "SOR_237")
	kit.mods.append({"kw": "overwhelm", "v": 1})
	var marine := add_unit(m2, 1, "SOR_095")
	check(m2.do_action({"a": "attack", "uid": kit.uid, "target": marine.uid}), "Kit Fisto attacks with Coordinate active")
	check(m2.pending.get("op") == "_ordered_triggers" and m2.submit_choice([0]), "Kit Fisto resolves his printed trigger before Restore")
	check(m2.submit_choice([marine.uid]), "Kit Fisto uses On Attack damage on his defender")
	check(not marine.in_play() and kit.damage == 0, "Defender defeated before combat deals no retaliation damage")
	check(m2.players[1].base.damage == kit.power(true), "Overwhelm sends full combat damage to the base")


func test_play_sequence_choices() -> void:
	var m := funded_match()
	var poggle := add_unit(m, 0, "TWI_080")
	var first := put_in_hand(m, "SOR_095")
	var second := put_in_hand(m, "SOR_237")
	m.push_frame([{"op": "play_from_hand", "kind": "unit", "count": 2}], {"ctl": 0})
	m.pump()
	check(m.submit_choice([first.uid]), "First card is selected")
	check(m.pending.get("kind") == "yesno", "First card's play trigger resolves before the second selection")
	m.submit_choice([1])
	check(poggle.exhausted and m.pending.get("kind") == "hand", "Second selection follows the resolved trigger")
	check(m.submit_choice([second.uid]) and second.in_play(), "Second card resolves through the same sequence")


func test_stat_and_payment_effects() -> void:
	var m := funded_match()
	var force_unit := add_unit(m, 0, "SOR_061")
	var enemy := add_unit(m, 1, "SOR_095")
	var hidden := add_unit(m, 0, "SOR_095")
	hidden.mods.append({"kw": "hidden", "dur": "round"})
	hidden.entered_phase = -1
	enemy.mods.append({"p": 5, "h": 20})
	var enemy_hp := enemy.max_hp()
	apply_printed_rule(m, "LOF_078", "event")
	m.submit_choice([enemy.uid])
	check(enemy.max_hp() == enemy_hp - 3, "LOF_078 applies the stronger debuff with a Force unit")
	hidden.damage = 1
	apply_printed_rule(m, "LOF_128", "event")
	m.submit_choice([hidden.uid])
	m.submit_choice([enemy.uid])
	check(enemy.damage == hidden.remaining_hp(), "LOF_128 uses the friendly unit's remaining HP")
	apply_printed_rule(m, "LOF_211", "when_played")
	check(hidden.mods.any(func(modifier): return modifier.get("cannot_be_attacked", false)),
		"LOF_211 protects a friendly unit with Hidden")
	var before := enemy.damage
	apply_printed_rule(m, "LOF_246", "action")
	m.submit_choice([hidden.uid])
	m.submit_choice([1])
	m.submit_choice([enemy.uid])
	check(hidden.damage == 0 and enemy.damage == before + 1, "Grogu deals the amount actually healed")
	var trainer := add_unit(m, 0, "LOF_255")
	var available: int = m.players[0].available()
	m.push_ability(trainer, trainer.abilities_with("when_played")[0])
	m.pump()
	m.submit_choice([3])
	check(trainer.upgrades.size() == 3 and m.players[0].available() == available - 3, "LOF_255 grants Experience for the three resources paid")
	before = enemy.damage
	var ground_count: int = m.players[0].units_in("ground").size()
	apply_printed_rule(m, "SEC_130", "event")
	m.submit_choice([enemy.uid])
	check(enemy.damage == before + 2 * ground_count and force_unit.in_play(), "SEC_130 scales with allies in the target's arena")


func test_disclosure_and_icon_conditions() -> void:
	var m := funded_match()
	var enemy := add_unit(m, 1, "SOR_128", false)
	var friendly := add_unit(m, 0, "LOF_129", false)
	var ally := add_unit(m, 0, "SOR_095", false)
	add_unit(m, 1, "SOR_095", false)
	apply_printed_rule(m, "SEC_014", "action")
	check(m.players[0].units.back().is_token, "Sly Moore counts exhausted units on both sides")
	var leader := m._new_inst("SEC_001", 0)
	leader.zone = "leader"
	m.players[0].leader = leader
	apply_printed_rule(m, "SEC_027", "when_defeated")
	m.submit_choice([ally.uid])
	check(ally.upgrades.size() == 1, "SEC_027 grants Experience with Chancellor Palpatine in play")
	var proof := put_in_hand(m, "SOR_095")
	proof.data = proof.data.duplicate()
	proof.data["aspects"] = ["vigilance", "vigilance", "cunning"]
	ally.damage = 1
	apply_printed_rule(m, "SEC_065", "on_attack")
	m.submit_choice([proof.uid])
	m.submit_choice([])
	m.submit_choice([ally.uid])
	check(ally.damage == 0, "SEC_065 heals another unit after disclosure")
	var enemy_hand: int = m.players[1].hand.size()
	apply_printed_rule(m, "SEC_223", "when_played")
	m.submit_choice([proof.uid])
	m.submit_choice([])
	check(m.players[1].hand.size() == enemy_hand - 1, "SEC_223 forces a random discard after disclosing Cunning")
	apply_printed_rule(m, "SEC_247", "event")
	check(enemy.uid in m.pending.get("options", []) and friendly.uid not in m.pending.get("options", []),
		"SEC_247 filters unit cost by the number of friendly Villainy icons")
	m.submit_choice([enemy.uid])
	check(enemy.zone == "discard", "SEC_247 defeats a unit within its aspect limit")


func test_repeatable_modes_and_rewards() -> void:
	var m := funded_match()
	var defender := add_unit(m, 0, "SOR_095")
	var ally := add_unit(m, 0, "SOR_128")
	apply_printed_rule(m, "HMW_035", "when_played")
	m.submit_choice([0])
	m.submit_choice([defender.uid])
	check(defender.shield_count() == 1 and m.pending.get("kind") == "option", "Hunter resolves the first mode before asking again")
	m.submit_choice([0])
	m.submit_choice([ally.uid])
	check(ally.shield_count() == 1 and m.pending.is_empty(), "Hunter may repeat its Shield mode")
	apply_printed_rule(m, "LAW_069", "when_played")
	check(m.pending.get("max") == 2, "The Ghost allows two targets with a friendly Aggression unit")
	m.submit_choice([defender.uid, ally.uid])
	check(defender.shield_count() == 2 and ally.shield_count() == 2 and ally.upgrades.size() == 3,
		"The Ghost gives a Shield and an Experience to each selected unit")
	apply_printed_rule(m, "SOR_145", "when_defeated")
	m.submit_choice([0])
	check(m.players[1].base.damage == 3, "K-2SO can choose three damage to the opposing base")
	apply_printed_rule(m, "TS26_049", "when_played")
	m.submit_choice([0])
	var droid: CardInst = m.players[0].units.back()
	check(droid.is_token and droid.name() == "Battle Droid", "Separatist Council creates a Battle Droid in its first mode")
	apply_printed_rule(m, "TS26_049", "on_attack")
	m.submit_choice([1])
	check(m.pending.get("options", []) == [droid.uid], "Separatist Council's second mode targets a Battle Droid token")
	m.submit_choice([droid.uid])
	check(droid.upgrades.size() == 2, "Separatist Council gives the selected token two Experience")


func test_capture_constraints_and_regroup() -> void:
	for id in ["SEC_056", "SEC_253", "SEC_256", "SEC_195"]:
		var m := funded_match()
		var friendly := add_unit(m, 0, "SOR_095")
		var vehicle := add_unit(m, 0, "SOR_231")
		var enemy := add_unit(m, 1, "SOR_128")
		var large := add_unit(m, 1, "ASH_102")
		var guard := m.players[0].base as CardInst
		if id in ["SEC_056", "SEC_253"]:
			guard = add_unit(m, 0, id)
			m.push_ability(guard, guard.abilities_with("when_played")[0])
			m.pump()
		elif id == "SEC_256":
			guard = friendly
			m._play_card(0, put_in_hand(m, id), false, {"target": guard})
			m.pump()
		else:
			apply_printed_rule(m, id, "event")
		var victim := friendly if id == "SEC_056" else enemy
		check(victim.uid in m.pending.get("options", []), "%s offers a legal capture target" % id)
		if id != "SEC_195":
			check((vehicle.uid if id == "SEC_056" else large.uid) not in m.pending.get("options", []),
				"%s excludes an ineligible capture target" % id)
		m.submit_choice([victim.uid])
		check(victim.zone == "captured" and victim.flags.get("guard") == guard.uid, "%s assigns the correct guard" % id)
		if id == "SEC_195":
			m.queue_delayed_effects(m.next_regroup_effects)
			m.pump()
			check(enemy.in_play() and enemy.exhausted, "SEC_195 rescues the captive at regroup")


func test_attack_power_scaling() -> void:
	for id in ["ASH_234", "SEC_179", "TS26_084"]:
		var m := funded_match()
		var attacker := add_unit(m, 0, "SOR_095")
		add_unit(m, 1, "SOR_095")
		add_unit(m, 1, "SOR_231")
		var bonus: int = m.players[0].hand.size() if id == "SEC_179" else (1 if id == "ASH_234" else 2)
		var power := attacker.power()
		apply_printed_rule(m, id, "event")
		m.submit_choice([attacker.uid])
		m.submit_choice([m.players[1].base.uid])
		check(m.players[1].base.damage == power + bonus and attacker.power() == power,
			"%s applies its scaling only during the attack" % id)


func test_attack_protection_and_triggers() -> void:
	for id in ["JTL_193", "LAW_001", "JTL_177", "SOR_150"]:
		var m := funded_match()
		var attacker := add_unit(m, 0, "SOR_231")
		var guard := add_unit(m, 1, "ASH_102")
		var hand: int = m.players[0].hand.size()
		apply_printed_rule(m, id, "action" if id == "LAW_001" else "event")
		m.submit_choice([attacker.uid])
		m.submit_choice([guard.uid if id == "JTL_193" else m.players[1].base.uid])
		match id:
			"JTL_193":
				check(attacker.in_play() and attacker.damage == 0 and guard.damage > 0, "JTL_193 prevents return damage")
			"JTL_177":
				check(m.players[0].hand.size() == hand + 1, "JTL_177 draws after its attack damages the base")
			_:
				check(attacker.zone == "discard" and m.players[1].base.damage > 0, "%s defeats the attacker after damage" % id)
	var m := funded_match()
	var protected := add_unit(m, 0, "TWI_096")
	add_unit(m, 0, "SOR_095")
	add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	enemy.mods.append({"h": 5})
	m.push_ability(protected, protected.abilities_with("on_attack")[0])
	m.pump()
	check(m.deal_damage(protected, 1, enemy, false, true) == 0 and m.deal_damage(protected, 1, enemy) == 1,
		"TWI_096 prevents combat damage only while its protection applies")
	m.attack = {"a": enemy.uid, "t": protected.uid}
	var power := enemy.power()
	m.players[0].force_token = true
	apply_printed_rule(m, "LOF_067", "when_attacked")
	m.submit_choice([1])
	check(enemy.power() == power - 2 and not m.players[0].force_token, "LOF_067 spends the Force to weaken the attacker")


func test_discard_costs_and_card_conditions() -> void:
	var m := funded_match()
	var discounted := put_in_hand(m, "LAW_179")
	var regular := m.play_cost(0, discounted)
	var aggression := put_in_hand(m, "SOR_128")
	m.discard_from_hand_or_deck(0, aggression)
	check(m.play_cost(0, discounted) == regular - 1, "LAW_179 reduces its cost after a hand discard")
	var milled := m._new_inst("SOR_128", 0)
	milled.zone = "deck"
	m.players[0].deck.push_front(milled)
	apply_printed_rule(m, "LAW_203", "event")
	check(m.pending.get("options", []) == [milled.uid], "LAW_203 can recover only Aggression milled by the effect")
	m.submit_choice([milled.uid])
	check(milled.zone == "hand" and m.play_cost(0, discounted) == regular - 1, "LAW_203 recovers the chosen card without counting a deck discard for LAW_179")
	var free_unit := put_in_hand(m, "LAW_231")
	m._play_card(0, free_unit, false, {"free": true})
	m.pump()
	var paid_unit := put_in_hand(m, "LAW_231")
	m._play_card(0, paid_unit, false)
	m.pump()
	check(free_unit.upgrades.size() == 1 and paid_unit.upgrades.is_empty(), "LAW_231 rewards only the play without resource payment")
	var defender := add_unit(m, 0, "LOF_252")
	var base: CardInst = m.players[0].base
	m.players[0].force_token = true
	m.deal_damage(base, 3, null)
	m.pump()
	m.submit_choice([1])
	check(defender.in_play() and base.damage == 1 and not m.players[0].force_token, "LOF_252 spends the Force to heal base damage")
	var enemy := add_unit(m, 1, "HMW_007")
	enemy.deployed = true
	var before_power := enemy.power(true)
	apply_printed_rule(m, "SEC_033", "when_played")
	m.attack = {"a": enemy.uid, "t": base.uid, "base_attack": true}
	check(enemy.power(true) == before_power - 2, "SEC_033 reduces the enemy's power when attacking a base")
	apply_printed_rule(m, "SEC_185", "on_attack")
	m.submit_choice([enemy.uid])
	check(not enemy.has_kw("raid"), "SEC_185 removes the ground unit's printed keyword")
	m.attach_token(enemy, "experience")
	apply_printed_rule(m, "SEC_095", "when_played")
	m.submit_choice([paid_unit.uid])
	check(paid_unit.upgrades.size() == 1, "SEC_095 grants Experience when the opponent controls an upgrade")


func test_arena_upgrades_and_attack_history() -> void:
	var m := funded_match()
	var factor := add_unit(m, 0, "HMW_066")
	var power := factor.power()
	var base: CardInst = m.players[0].base
	m.attach_upgrade(m._new_inst("SOR_069", 0), base)
	check(factor.power() == power + 1 and factor.kw("restore") == 1, "HMW_066 scales Power and Restore with base upgrades")
	var vehicle := add_unit(m, 0, "SOR_231")
	var enemy := add_unit(m, 1, "SOR_231")
	vehicle.damage = 2
	m.attacked_with[0].append(vehicle.uid)
	apply_printed_rule(m, "JTL_004", "action")
	check(m.pending.get("options", []) == [vehicle.uid], "JTL_004 offers only a Vehicle that already attacked")
	m.submit_choice([vehicle.uid])
	check(vehicle.damage == 0, "JTL_004 heals the Vehicle")
	m.attach_token(enemy, "experience")
	var upgrade: CardInst = enemy.upgrades[0]
	apply_printed_rule(m, "JTL_175", "event")
	m.submit_choice([upgrade.uid])
	check(enemy.damage == 1 and upgrade not in enemy.upgrades, "JTL_175 defeats the upgrade and damages its former host")
	m.attach_token(enemy, "experience")
	upgrade = enemy.upgrades[0]
	m.attach_token(add_unit(m, 0, "SOR_095"), "experience")
	apply_printed_rule(m, "LAW_195", "when_played")
	check(m.pending.get("options", []) == [upgrade.uid], "LAW_195 filters for upgrades on space units")
	m.submit_choice([upgrade.uid])
	check(upgrade not in enemy.upgrades, "LAW_195 defeats the selected upgrade")
	apply_printed_rule(m, "LAW_130", "event")
	m.submit_choice([enemy.uid])
	check(m.deal_damage(vehicle, 2, enemy, false, true) == 0 and m.deal_damage(vehicle, 1, enemy) == 1,
		"LAW_130 blocks combat damage from the selected unit only")
	var exhausted := add_unit(m, 0, "SOR_095", false)
	apply_printed_rule(m, "LAW_185", "when_played")
	m.submit_choice([exhausted.uid])
	check(not exhausted.exhausted and exhausted.mods.any(func(modifier): return modifier.get("cannot_be_attacked", false)),
		"LAW_185 readies and protects the same unit")
	m.attack = {"a": vehicle.uid}
	base.damage = 3
	apply_printed_rule(m, "LAW_112", "friendly_attack")
	check(base.damage == 1, "LAW_112 heals before a different unit has attacked")
	apply_printed_rule(m, "LAW_228", "on_attack")
	m.submit_choice([enemy.uid])
	check(enemy.power() == enemy.printed_power() - 2, "LAW_228 debuffs a unit before a different attacker acts")


func test_damage_and_defeat_filters() -> void:
	var m := funded_match()
	var ship := add_unit(m, 1, "SOR_231")
	apply_printed_rule(m, "JTL_176", "event")
	m.submit_choice([ship.uid])
	m.submit_choice([m.players[1].base.uid])
	check(ship.zone == "discard" and m.players[1].base.damage == 2, "JTL_176 damages a base after defeating its space target")
	var enemy := add_unit(m, 1, "ASH_102")
	var ally := add_unit(m, 0, "ASH_102")
	apply_printed_rule(m, "LAW_178", "when_played")
	m.submit_choice([1])
	m.submit_choice([1])
	check(enemy.damage == 3 and ally.damage == 3, "LAW_178 damages both sides of the chosen arena")
	var ground := add_unit(m, 1, "SOR_095")
	ground.mods.append({"h": 10})
	apply_printed_rule(m, "LAW_216", "on_attack")
	check(m.pending.get("player") == 1 and m.pending.get("options", []) == [ground.uid], "LAW_216 gives the defender the ground-unit choice")
	m.submit_choice([ground.uid])
	m.submit_choice([1])
	check(ground.damage == 7, "LAW_216 deals seven damage to the unit selected by the opponent")
	var sith := add_unit(m, 1, "LOF_129")
	var victim := add_unit(m, 1, "SOR_128")
	m.players[0].force_token = true
	apply_printed_rule(m, "LOF_039", "when_played")
	m.submit_choice([1])
	check(sith.in_play() and victim.zone == "discard" and not m.players[0].force_token, "LOF_039 uses the Force to defeat eligible non-Sith units")


func test_traits_and_names() -> void:
	var m := funded_match()
	var leader := m._new_inst("SEC_009", 0)
	leader.zone = "leader"
	m.players[0].leader = leader
	var senator := add_unit(m, 0, "TWI_157")
	m.players[0].base.damage = 5
	apply_printed_rule(m, "HMW_098", "event")
	m.submit_choice([m.players[0].base.uid])
	check(m.players[0].base.damage == 1, "HMW_098 heals when an ally shares the leader's Official trait")
	var trooper := add_unit(m, 0, "SOR_095")
	var clone := add_unit(m, 0, "SOR_095")
	var size_before: int = m.players[0].hand.size()
	apply_printed_rule(m, "HMW_148", "when_played")
	check(m.players[0].hand.size() == size_before + 1, "HMW_148 draws the reveal with a shared trait")
	var power := trooper.power()
	apply_printed_rule(m, "JTL_106", "event")
	check(trooper.power() == power + 2 and clone.power() == power + 2 and senator.power() == senator.printed_power() + 2,
		"Unity of Purpose counts distinct names only")
	apply_printed_rule(m, "HMW_266", "event")
	m.submit_choice([trooper.uid])
	m.submit_choice([m.players[1].base.uid])
	check(m.players[1].base.damage == power + 4, "HMW_266 adds attack Power when another unit shares a trait")
	m = funded_match()
	var only := add_unit(m, 0, "SOR_095")
	var recruit := put_in_hand(m, "SOR_128")
	var vehicle := put_in_hand(m, "SOR_231")
	apply_printed_rule(m, "TWI_225", "event")
	check(recruit.uid in m.pending.get("options", []) and vehicle.uid not in m.pending.get("options", []),
		"TWI_225 offers a non-Vehicle sharing the sole ally's trait")
	m.submit_choice([recruit.uid])
	check(recruit.in_play(), "TWI_225 plays the chosen reinforcement")
	var opposing: Array = m.players[1].deck
	var revealed := opposing.slice(0, 2)
	apply_printed_rule(m, "SEC_220", "on_attack")
	m.submit_choice([1])
	check(only.uid in m.pending.get("options", []) and not only.exhausted, "SEC_220 reveals two and identifies matching traits")
	m.submit_choice([only.uid])
	check(only.exhausted and opposing.slice(-2).all(func(card): return card in revealed), "SEC_220 exhausts the target and bottoms both cards")


func test_credit_token_rules() -> void:
	var m := funded_match()
	var enemy := add_unit(m, 1, "ASH_102")
	var ally := add_unit(m, 0, "SOR_095")
	apply_printed_rule(m, "LAW_016", "action")
	check(m.pending.is_empty(), "The Client needs a prior token creation")
	apply_printed_rule(m, "LAW_018", "action")
	m.submit_choice([4])
	m.submit_choice([0])
	check(m.players[0].credits == 1, "Lando gains a Credit when the discard matches the named aspect")
	apply_printed_rule(m, "LAW_016", "action")
	m.submit_choice([enemy.uid])
	check(enemy.exhausted, "The Client exhausts an enemy after Credit creation")
	apply_printed_rule(m, "LAW_018", "when_deployed", true)
	m.submit_choice([1])
	check(m.players[0].credits == 3, "Deployed Lando converts one Credit to three")
	var cad := add_unit(m, 0, "LAW_032")
	m.push_ability(cad, cad.abilities_with("on_attack")[0])
	m.pump()
	m.submit_choice([2])
	check(cad.upgrades.size() == 2 and m.players[0].credits == 1, "Cad Bane gains one Experience per defeated Credit")
	var taramyn := add_unit(m, 0, "LAW_040")
	m.push_ability(taramyn, taramyn.abilities_with("when_played")[0])
	m.pump()
	m.submit_choice([1])
	m.submit_choice([ally.uid])
	check(taramyn.upgrades.size() == 1 and ally.upgrades.size() == 1, "Taramyn rewards himself and another friendly unit")
	var resources: Array = m.players[0].resources.slice(0, 3)
	apply_printed_rule(m, "LAW_140", "when_played")
	m.submit_choice(resources.map(func(card): return card.uid))
	check(m.players[0].credits == 3 and resources.all(func(card): return card.zone == "hand"),
		"Intimidator creates one Credit for each returned resource")
	apply_printed_rule(m, "LAW_169", "event")
	m.push_ability(ally, ally.abilities_with("on_attack")[0])
	m.pump()
	check(m.players[0].credits == 4, "Payroll Heist gives allies a temporary Credit-on-attack ability")
	apply_printed_rule(m, "LAW_191", "when_played")
	m.submit_choice([1])
	m.submit_choice([enemy.uid])
	check(enemy.damage == 1 and m.players[0].credits == 3, "Arvel trades a Credit for one damage")
	apply_printed_rule(m, "LAW_247", "event")
	m.submit_choice([enemy.uid])
	check(enemy.damage == 5 and m.players[0].credits == 4, "Backed by the Hutts counts the newly created Credit")


func test_discard_play_permissions() -> void:
	var m := funded_match()
	var magnaguard := add_unit(m, 0, "HMW_109")
	m.defeat(magnaguard)
	m.pump()
	var resources: int = m.players[0].available()
	check(m.do_action({"a": "play", "uid": magnaguard.uid}), "Magnaguard can be played from discard after defeat")
	check(magnaguard.in_play() and magnaguard.upgrades.size() == 2 and m.players[0].available() == resources,
		"Magnaguard returns for free with two Weakness tokens")
	m = funded_match()
	var cargo := add_unit(m, 0, "JTL_221")
	m.defeat(cargo)
	m.pump()
	check(m.discard_play_options(0, cargo).is_empty() and m.discard_play_options(1, cargo).get("free", false),
		"The Stolen AT-Hauler gives the opponent temporary access")
	m.active = 1
	check(m.do_action({"a": "play", "uid": cargo.uid}) and cargo.controller == 1 and cargo.owner == 0,
		"The opponent plays the Hauler from its owner's discard")
	m = funded_match()
	var target := add_unit(m, 0, "SOR_095")
	m.attach_upgrade(put_in_hand(m, "SHD_053"), target)
	m.defeat(target)
	m.pump()
	check(m.discard_play_options(0, target).get("free", false), "Second Chance grants its defeated unit's owner a free play")
	apply_printed_rule(m, "HMW_122", "when_played")
	m.submit_choice([target.uid])
	check(m.discard_play_options(0, target).get("free", false), "Boga's smaller discount preserves an existing free permission")
	var another := add_unit(m, 0, "SOR_095")
	m.defeat(another)
	apply_printed_rule(m, "HMW_122", "when_played")
	m.submit_choice([another.uid])
	check(m.discard_play_options(0, another).get("discount") == 1, "Boga gives a one-resource discount on the selected unit")
	m.phase_serial += 1
	check(m.discard_play_options(0, another).is_empty(), "Discard permissions expire at the end of the phase")


func test_discard_play_selections() -> void:
	for id in ["LOF_117", "SHD_115"]:
		var m := funded_match()
		var clone := m._new_inst("TWI_240", 0)
		clone.zone = "deck"
		m.players[0].deck.push_front(clone)
		apply_printed_rule(m, id, "when_defeated")
		m.submit_choice([clone.uid])
		check(clone.zone == "discard" and m.discard_play_options(0, clone).get("free", false),
			"%s discards the chosen search card and grants a free play" % id)
	for id in ["SEC_205", "TS26_026"]:
		var m := funded_match()
		var card: CardInst = m.players[1].deck[0] if id == "SEC_205" else m.players[1].hand[0]
		apply_printed_rule(m, id, "base_damage" if id == "SEC_205" else "when_defeated")
		if id == "TS26_026":
			m.submit_choice([card.uid])
		check(card.zone == "discard" and m.discard_play_options(0, card).get("ignore_aspects", false),
			"%s grants the printed aspect waiver on the opponent's discarded card" % id)


func test_combined_board_choices() -> void:
	for id in ["ASH_053", "JTL_233", "SEC_106", "TWI_187"]:
		var m := funded_match()
		var ship := add_unit(m, 1, "SOR_225")
		var first := add_unit(m, 1, "SOR_128")
		var second := add_unit(m, 1, "SOR_128")
		var guard := add_unit(m, 0, id if id == "TWI_187" else "ASH_102")
		var src := guard
		if id != "TWI_187":
			src = m._new_inst(id, 0)
		m.push_ability(src, src.abilities_with("event" if id in ["JTL_233", "SEC_106"] else "when_played")[0])
		m.pump()
		if id == "SEC_106":
			m.submit_choice([guard.uid])
		if id == "JTL_233":
			check(not m.submit_choice([first.uid, ship.uid]), "JTL_233 rejects targets from different arenas")
		else:
			first.mods.append({"h": 5})
			second.mods.append({"h": 5})
			check(not m.submit_choice([first.uid, second.uid]), "%s rejects a selection over its remaining-HP cap" % id)
			first.mods.clear()
			second.mods.clear()
		m.submit_choice([first.uid, second.uid])
		match id:
			"ASH_053":
				check(first.zone == "discard" and second.zone == "discard"
					and m.players[0].units.filter(func(unit): return unit.is_token).size() == 2, "ASH_053 rewards the two defeated units")
			"JTL_233":
				check(first.zone == "hand" and second.zone == "hand", "JTL_233 returns the chosen same-arena units")
			_:
				check(first.zone == "captured" and second.zone == "captured"
					and first.flags.get("guard") == guard.uid and second.flags.get("guard") == guard.uid,
					"%s captures all selected units under one guard" % id)
				if id == "TWI_187":
					m.attack = {"t": m.players[1].base.uid}
					var before: int = m.players[0].hand.size()
					m.push_ability(guard, guard.abilities_with("on_attack")[0])
					m.pump()
					check(m.pending.get("player") == 1, "TWI_187 offers the defender their own captive")
					m.submit_choice([first.uid])
					check(first.in_play() and m.players[0].hand.size() == before + 2, "TWI_187 draws two after rescue")


func test_attached_card_lifecycles() -> void:
	var m := funded_match()
	var night := add_unit(m, 0, "LOF_129")
	night.data = night.data.duplicate()
	night.data["traits"] = ["night"]
	var blade := put_in_hand(m, "ASH_055")
	m._play_card(0, blade, false, {"target": night})
	m.pump()
	m.defeat(night)
	m.pump()
	check(blade.zone == "hand", "Blade of Talzin remembers its friendly Night host")
	var host := add_unit(m, 0, "SOR_095")
	var upgrade := put_in_hand(m, "SOR_069")
	var conflict := put_in_hand(m, "ASH_199")
	m._play_card(0, upgrade, false, {"target": host})
	m.pump()
	m._play_card(0, conflict, false, {"target": host})
	m.pump()
	check(m.pending.get("options", []) == [upgrade.uid], "There Is No Conflict offers only the host's other upgrades")
	m.submit_choice([upgrade.uid])
	check(upgrade.zone == "hand" and conflict in host.upgrades, "There Is No Conflict returns the selected upgrade")
	var sabine := add_unit(m, 0, "ASH_208")
	var enemy := add_unit(m, 1, "SOR_095")
	m.push_frame([{"op": "advantage", "n": 2, "t": {"s": "entry", "uid": sabine.uid, "serial": sabine.entry_serial}}], {"ctl": 0})
	m.pump()
	m.submit_choice([enemy.uid])
	check(sabine.upgrades.size() == 2 and enemy.exhausted and m.pending.is_empty(),
		"Sabine responds once when two upgrades attach together")
	apply_printed_rule(m, "HMW_218", "event")
	m.submit_choice([enemy.uid])
	check(m.pending.get("player") == 1, "New Tactics lets the unit's owner choose its deck position")
	m.submit_choice([1])
	check(enemy.zone == "deck" and m.players[1].deck.back() == enemy and enemy not in m.defeated_cards_this_phase[1],
		"New Tactics moves the unit to the chosen deck position without defeating it")


func test_search_and_leader_upgrades() -> void:
	var m := funded_match()
	for i in 6:
		var extra := m._new_inst("SOR_095", 0)
		extra.zone = "deck"
		m.players[0].deck.append(extra)
	var host := add_unit(m, 0, "LAW_064")
	var map := put_in_hand(m, "ASH_084")
	m._play_card(0, map, false, {"target": host})
	m.pump()
	m.push_frame([{"op": "search", "n": 3, "filter": {"kind": "unit"}}], {"ctl": 0, "src": host.uid})
	m.pump()
	check(m.pending.get("reveal", []).size() == 6, "The Arcana Star Map doubles the search depth")
	m.submit_choice([])
	m.rules.aspect_penalties = true
	var other_upgrade := put_in_hand(m, "SOR_136")
	var cost := m.play_cost(0, other_upgrade)
	var darksaber := put_in_hand(m, "ASH_135")
	m._play_card(0, darksaber, false, {"target": host})
	m.pump()
	check(host.is_leader_unit() and host.has_trait("mandalorian"), "The Darksaber makes its host a Mandalorian Leader Unit")
	check(m.play_cost(0, other_upgrade) == cost - 2, "The Darksaber's host provides its Villainy aspect for payment")
	m.return_to_hand(host)
	check(host.zone == "discard", "The Darksaber's Leader Unit is defeated instead of bouncing")


func test_bot_combined_cost_targets() -> void:
	var m := funded_match()
	var expensive := add_unit(m, 1, "ASH_102")
	var first := add_unit(m, 1, "SOR_231")
	var second := add_unit(m, 1, "SOR_231")
	m.push_frame([{"op": "exhaust", "combined_cost": 6, "t": {"s": "choose", "kind": "unit",
		"side": "enemy", "count": 12, "upto": true}}], {"ctl": 0})
	m.pump()
	var selected := AiBot.choose(m)
	check(m.pending.is_empty() and selected.size() == 1 and not expensive.exhausted and first.exhausted != second.exhausted,
		"The bot chooses affordable targets and resolves a combined-cost prompt")


func test_defeat_ability_grants() -> void:
	var m := funded_match()
	var source := add_unit(m, 0, "ASH_063")
	var ally := add_unit(m, 0, "SOR_095")
	source.damage = source.max_hp()
	ally.damage = ally.max_hp()
	m._state_based()
	m.pump()
	check(m.players[0].units.size() == 1 and m.players[0].units[0].has_trait("mandalorian"),
		"A simultaneously defeated ally keeps the Gauntlet's granted ability")
	var krell := add_unit(m, 0, "SOR_105")
	ally = add_unit(m, 0, "SOR_095")
	var hands: int = m.players[0].hand.size()
	m.defeat(ally)
	m.pump()
	m.submit_choice([1])
	check(krell.in_play() and m.players[0].hand.size() == hands + 1, "Krell grants the optional draw to another unit")
	var nala := m._new_inst("TWI_001", 0)
	nala.zone = "leader"
	m.players[0].leader = nala
	m._deploy_leader(0)
	m.pump()
	var clone := add_unit(m, 0, "SEC_086")
	m.players[0].base.damage = 4
	m.defeat(clone)
	m.pump()
	if m.pending.get("kind") == "yesno":
		m.submit_choice([0])
	check(m.players[0].base.damage == 2, "Nala Se grants defeated Clones base healing")
	m = funded_match()
	ally = add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "ASH_102")
	apply_printed_rule(m, "TWI_103", "event")
	m.defeat(ally)
	m.pump()
	m.submit_choice([enemy.uid])
	check(enemy.damage == 2, "Pyrrhic Assault grants its current allies a defeat ability")
	var sidious := add_unit(m, 0, "TS26_013")
	ally = add_unit(m, 0, "SOR_095")
	sidious.damage = sidious.max_hp()
	ally.damage = ally.max_hp()
	m._state_based()
	m.pump()
	check(m.players[0].units.filter(func(unit): return unit.is_token).size() == 2, "Sidious sees both simultaneous non-token defeats")
	var host := add_unit(m, 0, "SOR_095")
	m.attach_upgrade(put_in_hand(m, "LAW_141"), host)
	var before: int = m.players[1].credits
	m.defeat(host)
	m.pump()
	check(m.players[1].credits == before + host.cost(), "Targeted For Removal grants credits equal to the host's cost")


func test_repeat_printed_abilities() -> void:
	for name in ["JTL_002", "LAW_014"]:
		var m := funded_match()
		var leader := m._new_inst(name, 0)
		leader.zone = "leader"
		m.players[0].leader = leader
		var source := add_unit(m, 0, "TWI_079" if name == "JTL_002" else "JTL_243")
		var resources: int = m.players[0].available()
		if name == "JTL_002":
			m.defeat(source)
		else:
			m.push_ability(source, source.abilities_with("on_attack")[0])
		m.pump()
		check(m.players[0].units.filter(func(unit): return unit.is_token).size() == 1 and m.pending.get("kind") == "yesno",
			"%s offers a repeat only after the original effect" % name)
		m.submit_choice([1])
		check(leader.exhausted and m.players[0].units.filter(func(unit): return unit.is_token).size() == 2,
			"%s exhausts its leader and resolves the same printed ability" % name)
		check(m.players[0].available() == resources - (2 if name == "LAW_014" else 0), "%s pays its printed resources" % name)
	var m := funded_match()
	var courier := add_unit(m, 0, "TWI_079")
	add_unit(m, 0, "JTL_169")
	apply_printed_rule(m, "JTL_039", "when_played")
	m.submit_choice([courier.uid])
	check(courier.in_play() and m.players[0].units.filter(func(unit): return unit.is_token).size() == 1,
		"Chimaera can use an ally's defeat ability while that ally remains in play")
	m.defeat(courier)
	m.pump()
	m.submit_choice([1])
	check(m.players[0].units.filter(func(unit): return unit.is_token).size() == 3,
		"Shadow Caster resolves the defeated ally's ability again")


func test_repeat_bounty() -> void:
	var m := funded_match()
	var draw_card := m._new_inst("SOR_095", 0)
	draw_card.zone = "deck"
	m.players[0].deck.append(draw_card)
	var bossk := m._new_inst("SHD_010", 0)
	m.players[0].leader = bossk
	bossk.deployed = true
	m._put_in_play(bossk, "ground", false)
	var initial: int = m.players[0].hand.size()
	var bounty := add_unit(m, 1, "SHD_195")
	m.defeat(bounty)
	m.pump()
	m.submit_choice([])
	check(m.pending.is_empty() and m.players[0].hand.size() == initial, "Declining a bounty does not trigger Bossk")
	bounty = add_unit(m, 1, "SHD_195")
	m.defeat(bounty)
	m.pump()
	m.submit_choice([0])
	check(m.pending.get("kind") == "yesno" and m.players[0].hand.size() == initial + 1, "Bossk triggers after collecting the original bounty")
	m.submit_choice([1])
	check(m.pending.is_empty() and m.players[0].hand.size() == initial + 2, "Bossk resolves a second collection once per round")
	bounty = add_unit(m, 1, "SHD_195")
	m.defeat(bounty)
	m.pump()
	m.submit_choice([0])
	check(m.pending.is_empty() and m.players[0].hand.size() == initial + 3, "A later bounty does not refresh Bossk's repeat")


func test_hand_and_deck_effects() -> void:
	for id in ["IC27_168", "SEC_017", "SHD_184"]:
		var m := funded_match()
		var target: CardInst = m.players[1].hand[0]
		var current_size: int = m.players[1].hand.size()
		if id == "IC27_168":
			var source := put_in_hand(m, id)
			var discard_line: Array = source.abilities_with("event").filter(func(ability): return "opponent's hand" in ability.get("text", ""))
			check(discard_line.size() == 1, "IC27_168 has its hand inspection line")
			if not discard_line.is_empty():
				m.push_ability(source, discard_line[0])
				m.pump()
		else:
			apply_printed_rule(m, id, "base_damage" if id == "SEC_017" else "when_played", id == "SEC_017")
		check(target.uid in m.pending.get("reveal", []) and m.pending.get("min") == 0, "%s shows the hand and allows declining" % id)
		m.submit_choice([target.uid])
		check(target.zone == "discard" and m.players[1].hand.size() == current_size, "%s replaces only the discarded card" % id)
	var m := funded_match()
	var source := add_unit(m, 0, "HMW_223")
	var large := m._new_inst("SOR_231", 0)
	large.zone = "deck"
	m.players[0].deck.push_front(large)
	m.push_ability(source, source.abilities_with("action_start")[0])
	m.pump()
	check(source.power() == source.printed_power() - 2 and m.players[0].deck[0] == large,
		"HMW_223 applies the cost penalty and leaves both revealed cards in place")
	var guarded := add_unit(m, 0, "LAW_076")
	var printed: Dictionary = guarded.abilities_with("when_played")[0]
	m.push_ability(guarded, printed)
	m.pump()
	check(guarded.shield_count() == 0, "LAW_076 needs a prior discard")
	m.discard_from_hand_or_deck(0, large)
	m.push_ability(guarded, printed)
	m.pump()
	check(guarded.shield_count() == 1, "LAW_076 shields itself after a discard from deck")


func test_costed_effect_options() -> void:
	var m := funded_match()
	var ground := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	var space := add_unit(m, 1, "SOR_231")
	apply_printed_rule(m, "ASH_219", "when_played")
	m.submit_choice([1])
	m.submit_choice([0])
	check(ground.exhausted and enemy.exhausted and not space.exhausted, "ASH_219 exhausts both sides in the paid-for arena")
	var law_unit := add_unit(m, 0, "LAW_080", false)
	var enemy_credits: int = m.players[1].credits
	m.push_ability(law_unit, law_unit.abilities_with("when_played")[0])
	m.pump()
	check(m.pending.get("player") == 1, "LAW_080 lets the opponent decide")
	m.submit_choice([0])
	check(not law_unit.exhausted and m.players[1].credits == enemy_credits + 1, "LAW_080 readies the source and gives the opponent a Credit")
	var available: int = m.players[0].available()
	var ready_by_defeat := add_unit(m, 0, "IC27_146")
	m.push_ability(ready_by_defeat, ready_by_defeat.abilities_with("attack_end")[0], {"combat": {"defender_defeated": true}})
	m.pump()
	m.submit_choice([1])
	check(m.players[0].available() == available + 2, "IC27_146 may ready two resources after defeating its defender")
	m.pay(0, 2)
	var disclose := put_in_hand(m, "SEC_190")
	var proof := put_in_hand(m, "SOR_095")
	proof.data = proof.data.duplicate()
	proof.data["aspects"] = ["cunning", "cunning", "villainy"]
	m.push_ability(disclose, disclose.abilities_with("on_attack")[0])
	m.pump()
	m.submit_choice([proof.uid])
	m.submit_choice([])
	check(m.players[0].available() == available + 2, "SEC_190 readies two resources after successfully disclosing three icons")


func test_attack_followups() -> void:
	for id in ["ASH_109", "ASH_184", "JTL_228"]:
		var m := funded_match()
		var attacker := add_unit(m, 0, "SOR_231")
		var target := add_unit(m, 1, "SOR_231")
		apply_printed_rule(m, id, "action" if id == "ASH_109" else "event")
		m.submit_choice([attacker.uid])
		if id == "ASH_109":
			check(attacker.power() == attacker.printed_power() + 2 and m.pending.get("kind") == "yesno",
				"T-6 Shuttle buffs the unit and offers the attack")
			m.submit_choice([1])
		m.submit_choice([m.players[1].base.uid])
		check(attacker.exhausted and m.players[1].base.damage > 0, "%s resolves the attack before following up" % id)
		if id != "ASH_109":
			m.submit_choice([target.uid])
			check((target.upgrades.size() == 3 if id == "ASH_184" else target.exhausted), "%s resolves its post-attack choice" % id)


func test_enemy_choices_and_costs() -> void:
	var m := funded_match()
	var target := add_unit(m, 1, "SOR_095")
	target.mods.append({"h": 10})
	apply_printed_rule(m, "HMW_197", "when_played")
	check(m.pending.get("player") == 1, "HMW_197 lets the opponent select a unit")
	m.submit_choice([target.uid])
	check(target.upgrades.size() == 1, "HMW_197 weakens the opponent's choice")
	apply_printed_rule(m, "HMW_244", "on_attack")
	check(m.pending.get("player") == 1, "HMW_244 lets the opponent choose a unit or base")
	m.submit_choice([target.uid])
	check(m.pending.get("player") == 0, "HMW_244's controller decides whether to deal damage")
	m.submit_choice([1])
	check(target.damage == 2, "HMW_244 damages the selected target")
	add_unit(m, 0, "HMW_214")
	m._deploy_leader(1)
	m.pump()
	check(m.pending.get("player") == 1, "HMW_214 asks the enemy leader's controller to pay")
	m.submit_choice([0])
	check(m.players[1].leader.exhausted, "HMW_214 exhausts the newly deployed leader when payment is declined")
	m.attack = {"t": target.uid}
	var available: int = m.players[0].available()
	apply_printed_rule(m, "HMW_248", "on_attack")
	m.submit_choice([1])
	check(target.upgrades.size() == 3 and m.players[0].available() == available - 2,
		"HMW_248 pays two resources to weaken its eligible defender twice")


func test_discount_timings() -> void:
	var m := funded_match()
	m.rules.aspect_penalties = true
	var upgrade := put_in_hand(m, "SOR_136")
	var full := m.play_cost(0, upgrade)
	add_unit(m, 0, "ASH_212")
	var host := add_unit(m, 0, "SOR_095")
	var reduced := m.play_cost(0, upgrade)
	check(reduced < full, "Peli waives the first non-unit aspect penalty")
	m._play_card(0, upgrade, false, {"target": host})
	m.pump()
	var next := put_in_hand(m, "SOR_136")
	check(m.play_cost(0, next) == full, "Peli's waiver is spent after the first non-unit play")
	m.phase_serial += 1
	check(m.play_cost(0, next) == reduced, "Peli's waiver refreshes next phase")
	var technician := put_in_hand(m, "SOR_083")
	var regular := m.play_cost(0, technician)
	add_unit(m, 0, "JTL_032")
	check(m.play_cost(0, technician) == regular - 1, "Krennic discounts the first unit with a When Defeated ability")
	m._play_card(0, technician, false)
	m.pump()
	m.phase_serial += 1
	check(m.play_cost(0, put_in_hand(m, "SOR_083")) == regular, "Krennic's discount lasts across phases until the round resets")
	var senator := put_in_hand(m, "TWI_157")
	var leader := m._new_inst("SEC_009", 0)
	var before := m.play_cost(0, senator)
	leader.zone = "leader"
	m.players[0].leader = leader
	check(m.play_cost(0, senator) < before, "Mothma waives penalties for non-Villainy Officials")
	var ally := add_unit(m, 0, "TWI_157")
	check(ally.max_hp() == ally.printed_hp() + 1, "Mothma also grants friendly Officials extra HP")


func test_resource_upgrade_hosts() -> void:
	var m := funded_match()
	var old_host := add_unit(m, 0, "SOR_095")
	m.phase_serial += 1
	var new_host := add_unit(m, 0, "SOR_095")
	var upgrade := put_in_hand(m, "SOR_069")
	m.move_to_resources(0, upgrade, false)
	var top: CardInst = m.players[0].deck[0]
	apply_printed_rule(m, "ASH_001", "action")
	m.submit_choice([upgrade.uid])
	check(m.pending.get("options", []) == [new_host.uid], "The Armorer's Action selects only a unit that entered this phase")
	m.submit_choice([new_host.uid])
	check(upgrade in new_host.upgrades and top.zone == "resource", "The Armorer plays the upgrade and replaces the resource")
	var next := put_in_hand(m, "SOR_069")
	m.move_to_resources(0, next, false)
	add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "ASH_001", "attack_end", true)
	m.submit_choice([next.uid])
	check(old_host.uid in m.pending.get("options", []), "The deployed Armorer may use an earlier friendly unit")


func test_conditional_combat_actions() -> void:
	var m := funded_match()
	var friendly := add_unit(m, 0, "SOR_095")
	var weaker := add_unit(m, 0, "SOR_128", false)
	weaker.mods.append({"p": -1})
	var ground_enemy := add_unit(m, 1, "SOR_095")
	ground_enemy.mods.append({"h": 10})
	var ship := add_unit(m, 1, "SOR_231")
	var flagship := add_unit(m, 0, "ASH_102")
	apply_printed_rule(m, "ASH_115", "event")
	m.submit_choice([friendly.uid])
	check(friendly.power() == friendly.printed_power() + 1, "ASH_115 counts only weaker allies")
	m.push_ability(flagship, flagship.abilities_with("friendly_card_played")[0], {"it": friendly.uid})
	m.pump()
	check(ship.uid not in m.pending.get("options", []), "ASH_102 uses the newly played unit's arena")
	m.submit_choice([ground_enemy.uid])
	check(ground_enemy.damage == friendly.power(), "ASH_102 deals the played unit's power")
	var cheap := put_in_hand(m, "SOR_128")
	apply_printed_rule(m, "ASH_163", "event")
	m.submit_choice([cheap.uid])
	check(weaker.uid not in m.pending.get("options", []), "ASH_163 excludes units at the discarded card's cost")
	var damage_before := ground_enemy.damage
	m.submit_choice([ground_enemy.uid])
	check(ground_enemy.damage == damage_before + 5, "ASH_163 deals five damage")
	var warrior := add_unit(m, 0, "ASH_203")
	var power := warrior.power()
	m.push_ability(warrior, warrior.abilities_with("on_attack")[0])
	m.pump()
	m.submit_choice([m.players[0].leader.uid])
	check(m.players[0].leader.exhausted and warrior.power() == power + 2, "ASH_203 exhausts the leader for its attack bonus")
	m.players[0].base.damage = 3
	apply_printed_rule(m, "HMW_042", "when_played")
	m.submit_choice([weaker.uid])
	m.submit_choice([m.players[0].base.uid])
	check(not weaker.exhausted and m.players[0].base.damage == 2, "HMW_042 heals the readied unit's cost")
	var hunter := add_unit(m, 0, "LAW_064")
	add_unit(m, 0, "LAW_064")
	m.push_ability(hunter, hunter.abilities_with("on_attack")[0])
	m.pump()
	check(ground_enemy.uid in m.pending.get("options", []) and ship.uid not in m.pending.get("options", []),
		"LAW_064 lets paired Bounty Hunters damage a ground unit")


func test_card_zone_sequences() -> void:
	var m := funded_match()
	var vehicle := put_in_hand(m, "SOR_231")
	var resources: int = m.players[0].available()
	apply_printed_rule(m, "JTL_155", "event")
	m.submit_choice([vehicle.uid])
	check(m.players[1].units.size() == 2 and m.players[1].units.all(func(unit): return unit.is_token and not unit.exhausted),
		"JTL_155 gives two ready TIE fighters to the opponent")
	check(vehicle.in_play() and m.players[0].available() == resources - 1, "JTL_155 reduces the Vehicle cost by three")
	add_unit(m, 0, "LOF_106")
	apply_printed_rule(m, "JTL_181", "event")
	m.submit_choice([0])
	check(m.pending.get("kind") == "damage_assignment" and "12" in m.pending.get("prompt", ""),
		"JTL_181 increases indirect damage to twelve with a Capital Ship")
	for i in 12:
		m.submit_choice([m.players[1].base.uid])
	check(m.players[1].base.damage == 12, "JTL_181 applies the full assigned damage")
	var transport := add_unit(m, 0, "JTL_182", false)
	m.push_frame([{"op": "_ready_all"}], {"ctl": 0})
	m.pump()
	check(transport.exhausted, "JTL_182 stays exhausted below four Power during regroup")
	m.attach_token(transport, "experience")
	m.push_frame([{"op": "_ready_all"}], {"ctl": 0})
	m.pump()
	check(not transport.exhausted, "JTL_182 readies during regroup at four Power")
	var odd := m._new_inst("SOR_128", 0)
	odd.zone = "deck"
	m.players[0].deck.push_front(odd)
	apply_printed_rule(m, "JTL_200", "on_attack")
	m.submit_choice([transport.uid])
	check(odd.zone == "discard" and transport.upgrades.size() == 2, "JTL_200 mills an odd card and grants Experience")
	var enemy: CardInst = m.players[1].hand[0]
	apply_printed_rule(m, "JTL_201", "when_played")
	m.submit_choice([enemy.uid])
	m.submit_choice([transport.uid])
	check(enemy.zone == "discard" and transport.exhausted, "JTL_201 exhausts a unit after the opponent discards a unit")
	var bounce := add_unit(m, 0, "LAW_084")
	var discard_cost: Array = m.players[0].hand.slice(0, 2).map(func(card): return card.uid)
	check(m.do_action({"a": "ability", "uid": bounce.uid, "idx": 0}), "LAW_084 exposes the two-card action cost")
	m.submit_choice(discard_cost)
	check(bounce.zone == "hand" and discard_cost.all(func(uid): return m.card(uid).zone == "discard"),
		"LAW_084 pays both discards and returns to hand")
	var top: CardInst = m.players[0].deck[0]
	apply_printed_rule(m, "LAW_094", "action")
	m.submit_choice([top.uid])
	check(top.in_play(), "LAW_094 plays the top card")
	var resource_unit := add_unit(m, 1, "SOR_095")
	apply_printed_rule(m, "LAW_103", "event")
	m.submit_choice([resource_unit.uid])
	check(resource_unit.zone == "resource" and resource_unit in m.players[1].resources and resource_unit.exhausted,
		"LAW_103 moves the defeated unit into resources under its previous controller")


func test_selecting_unit_pairs() -> void:
	for id in ["ASH_052", "HMW_263", "LAW_099", "JTL_173"]:
		var m := funded_match()
		var ally := add_unit(m, 0, "SOR_095")
		var enemy := add_unit(m, 1, "SOR_095")
		var ship := add_unit(m, 0, "SOR_231")
		ally.mods.append({"h": 5})
		enemy.mods.append({"h": 5})
		apply_printed_rule(m, id, "event" if id == "JTL_173" else "when_played")
		if id == "JTL_173":
			check(ship.uid not in m.pending.get("options", []), "JTL_173 first selects from arenas with a pair")
		if id == "ASH_052":
			check(m.pending.get("min") == 0, "ASH_052 can decline to defeat the pair")
		m.submit_choice([ally.uid])
		var chooser := 1 if id in ["HMW_263", "LAW_099"] else 0
		check(m.pending.get("player") == chooser and ally.damage == 0 and ally.in_play(),
			"%s chooses the full pair before applying its effect" % id)
		m.submit_choice([enemy.uid])
		if id in ["ASH_052", "LAW_099"]:
			check(ally.zone == "discard" and enemy.zone == "discard", "%s defeats both selections" % id)
		else:
			check(ally.damage == 3 and enemy.damage == 3, "%s damages both selections" % id)


func test_opponent_draw_and_play() -> void:
	var m := funded_match()
	var disposable := add_unit(m, 0, "HMW_103")
	var ability: Dictionary = disposable.abilities_with("when_played")[0]
	var hand_size: int = m.players[0].hand.size()
	m.push_ability(disposable, ability)
	m.pump()
	check(m.players[0].hand.size() == hand_size, "Disposable B1 does not count its own entry")
	var crosshair := add_unit(m, 0, "HMW_169")
	var admiral := add_unit(m, 0, "JTL_111")
	m.defeat(crosshair)
	m.push_ability(disposable, ability)
	m.pump()
	check(m.players[0].hand.size() == hand_size + 1, "Disposable B1 remembers earlier friendly entries")
	crosshair = add_unit(m, 0, "HMW_169")
	m.draw(1, 2)
	m.pump()
	m.submit_choice([admiral.uid])
	check(m.players[1].base.damage == 2 and admiral.upgrades.size() == 1,
		"Crosshair and the Fleet Admiral each trigger once for an opponent's two-card draw")
	m._play_card(1, m.players[1].hand[0], false, {"free": true})
	m._play_card(1, m.players[1].hand[0], false, {"free": true})
	m.pump()
	apply_printed_rule(m, "HMW_040", "when_played")
	m.submit_choice([disposable.uid])
	check(disposable.zone == "discard", "Talzin's Shuttle applies both Weakness tokens after two opposing plays")


func test_planet_and_unit_conditions() -> void:
	var m := funded_match()
	for player in m.players:
		player.base = m._new_inst("HMW_027", player.index)
		player.base.zone = "base"
	var hand_size: int = m.players[0].hand.size()
	apply_printed_rule(m, "HMW_247", "when_played")
	check(m.players[0].hand.size() == hand_size + 1, "HMW_247 draws against a Naboo base")
	var enemy := add_unit(m, 1, "SOR_095")
	enemy.mods.append({"h": 10})
	apply_printed_rule(m, "HMW_100", "event")
	m.submit_choice([enemy.uid])
	check(enemy.upgrades.size() == 2, "HMW_100 applies the Naboo bonus")
	add_unit(m, 0, "SOR_231")
	apply_printed_rule(m, "JTL_125", "event")
	m.submit_choice([enemy.uid])
	check(enemy.damage == 4, "JTL_125 damages a ground unit while ahead in space")
	var fighter := add_unit(m, 1, "JTL_135", false)
	add_unit(m, 1, "SOR_231")
	var auto_ready := add_unit(m, 0, "JTL_135", false)
	add_unit(m, 1, "SOR_231")
	m.push_ability(auto_ready, auto_ready.abilities_with("when_played")[0])
	m.pump()
	check(not auto_ready.exhausted and fighter.exhausted, "JTL_135 readies only the unit that entered while behind in space")
	var other_match := funded_match()
	var vwing := add_unit(other_match, 0, "JTL_158")
	other_match.push_ability(vwing, vwing.abilities_with("when_played")[0])
	other_match.pump()
	check(vwing.damage == 1, "Crackshot V-Wing takes damage without another Fighter")
	var separatist := put_in_hand(other_match, "JTL_191")
	var regular := other_match.play_cost(0, separatist)
	add_unit(other_match, 0, "TWI_086")
	check(other_match.play_cost(0, separatist) == regular - 1, "JTL_191 discounts a unit when a unique Separatist is in play")


func test_targeted_damage_additions() -> void:
	for id in ["ASH_012", "ASH_123", "ASH_147", "ASH_168", "ASH_187"]:
		var m := funded_match()
		var friendly := add_unit(m, 0, "SOR_095")
		var enemy := add_unit(m, 1, "SOR_095")
		var original_hp := enemy.max_hp()
		enemy.mods.append({"h": 10})
		var source := add_unit(m, 0, id) if id in ["ASH_123", "ASH_147", "ASH_168"] else put_in_hand(m, id)
		var expected := 2
		m.attack = {"t": enemy.uid}
		match id:
			"ASH_012":
				m.attach_token(friendly, "experience")
				apply_printed_rule(m, id, "on_attack", true)
				m.submit_choice([friendly.upgrades[0].uid])
			"ASH_123":
				expected = source.power()
				m.push_ability(source, source.abilities_with("action")[0])
				m.pump()
			"ASH_147":
				enemy.damage = 1
				expected = 6
				m.push_ability(source, source.abilities_with("when_played")[0])
				m.pump()
				m.submit_choice([1])
				check(friendly.uid not in m.pending.get("options", []), "Cyborg Mech filters out undamaged units in its second option")
			"ASH_168":
				m.attach_token(source, "experience")
				m.push_ability(source, source.abilities_with("on_attack")[0])
				m.pump()
			"ASH_187":
				friendly.damage = 2
				m.push_ability(source, source.abilities_with("event")[0])
				m.pump()
		if not m.pending.is_empty():
			m.submit_choice([enemy.uid])
		check(enemy.damage == expected and enemy.max_hp() == original_hp + 10, "%s applies its printed damage" % id)


func test_state_based_additions() -> void:
	var m := funded_match()
	var ally := add_unit(m, 0, "SOR_095")
	var source := add_unit(m, 0, "ASH_009")
	source.deployed = true
	var enemy := add_unit(m, 1, "SOR_128")
	m.push_ability(source, source.abilities_with("on_attack")[0])
	m.pump()
	m.submit_choice([ally.uid])
	check(ally.power() == ally.printed_power() + 2, "Ahsoka buffs a unit with less Power")
	var upgrade := put_in_hand(m, "SOR_069")
	m._play_card(0, upgrade, false, {"target": ally})
	m.pump()
	var available: int = m.players[0].available()
	apply_printed_rule(m, "ASH_042", "when_played")
	m.submit_choice([upgrade.uid])
	m.submit_choice([upgrade.uid])
	m.submit_choice([ally.uid])
	check(upgrade in ally.upgrades and m.players[0].available() == available, "Jabba replays your bounced upgrade for free")
	var luke := add_unit(m, 0, "ASH_112")
	m.push_ability(luke, luke.abilities_with("when_played")[0])
	m.pump()
	check(enemy.in_play(), "Luke requires four friendly units")
	var greef := add_unit(m, 0, "ASH_119")
	m.base_attacked_this_phase[0] = true
	m.push_ability(greef, greef.abilities_with("action")[0])
	m.pump()
	check(m.players[0].units.any(func(unit): return unit.is_token), "Greef creates a token after the base is attacked")
	m.push_ability(luke, luke.abilities_with("when_played")[0])
	m.pump()
	check(enemy.zone == "discard", "Luke damages all enemies at the friendly unit threshold")
	var fighter := add_unit(m, 0, "ASH_144")
	m.push_ability(fighter, fighter.abilities_with("friendly_attack_end")[0], {"trigger_amount": 1})
	m.pump()
	check(fighter.upgrades.size() == 1 and fighter.upgrades[0].name() == "Advantage", "Vane's fighter gains Advantage after base combat damage")
	ally.damage = 2
	m.players[0].base.damage = 2
	apply_printed_rule(m, "HMW_091", "when_played")
	m.submit_choice([ally.uid])
	check(ally.damage == 0 and m.players[0].base.damage == 0, "HMW_091 heals both a friendly base and unit")


func test_variable_damage_and_tokens() -> void:
	var m := funded_match()
	var next := put_in_hand(m, "SOR_231")
	var regular := m.play_cost(0, next)
	apply_printed_rule(m, "ASH_027", "when_defeated")
	m.submit_choice([5])
	check(m.players[0].base.damage == 5 and m.play_cost(0, next) == regular - 2, "ASH_027 discounts the next unit by half the damage rounded down")
	m._play_card(0, next, false)
	m.pump()
	check(m.play_cost(0, put_in_hand(m, "SOR_231")) == regular, "ASH_027 only discounts one unit")
	var ally := add_unit(m, 0, "SOR_095")
	var foe := add_unit(m, 1, "SOR_095")
	var distributed := add_unit(m, 0, "ASH_195")
	var power := distributed.power()
	m.defeat(distributed)
	m.pump()
	check(foe.uid not in m.pending.get("options", []), "ASH_195 distributes Advantage to friendly units")
	for i in power:
		m.submit_choice([ally.uid])
	check(ally.upgrades.size() == power, "ASH_195 uses the defeated unit's last Power")
	var alternative := add_unit(m, 0, "ASH_191")
	m.defeat(alternative)
	m.pump()
	m.submit_choice([foe.uid])
	m.submit_choice([1])
	check(foe.upgrades.size() == 3, "ASH_191 can give three tokens after a noncombat defeat")
	apply_printed_rule(m, "HMW_071", "event")
	m.submit_choice([ally.uid])
	m.submit_choice([])
	check(ally.upgrades.size() == power + 1 and ally.upgrades.back().name() == "Weakness",
		"HMW_071 lets the player stop below the three-token limit")


func test_unrestricted_capture() -> void:
	var m := funded_match()
	var guard := add_unit(m, 0, "SOR_095")
	var captive := put_in_hand(m, "SOR_231")
	var dj := m._new_inst("SEC_018", 0)
	dj.zone = "leader"
	m.players[0].leader = dj
	m.push_ability(dj, dj.abilities_with("action")[0])
	m.pump()
	m.submit_choice([guard.uid])
	m.submit_choice([captive.uid])
	check(captive.zone == "captured" and captive.flags.get("guard") == guard.uid, "DJ captures a freshly played friendly unit across arenas")
	dj.deployed = true
	m._put_in_play(dj, "ground", false)
	m.defeat(guard)
	check(captive.in_play() and not captive.exhausted, "Deployed DJ's rescued friendly unit enters ready")
	m.pump()
	var yacht := add_unit(m, 0, "TS26_027")
	var friendly := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	m.push_ability(yacht, yacht.abilities_with("when_played")[0])
	m.pump()
	check(friendly.uid in m.pending.get("options", []) and yacht.uid not in m.pending.get("options", []),
		"Fortune and Glory may capture another friendly unit")
	m.submit_choice([friendly.uid])
	check(friendly.zone == "captured", "Fortune and Glory guards the chosen unit")
	m.defeat(yacht)
	m.pump()
	m.submit_choice([0])
	m.submit_choice([enemy.uid])
	m.submit_choice([friendly.uid])
	check(friendly.flags.get("guard") == enemy.uid, "The yacht's Bounty lets the opponent capture a unit")


func test_continuous_combat_rules() -> void:
	var m := funded_match()
	var friendly := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	var eviscerator := add_unit(m, 0, "ASH_149")
	m.attach_token(friendly, "advantage")
	m.attach_token(enemy, "advantage")
	var friendly_token: CardInst = friendly.upgrades[0]
	var enemy_token: CardInst = enemy.upgrades[0]
	check(friendly_token.abilities_blanked() and not enemy_token.abilities_blanked(),
		"Eviscerator blanks Advantage tokens on friendly units")
	check(friendly.power() == friendly.printed_power() + 1, "Blanked Advantage keeps its printed Power bonus")
	m.defeat(eviscerator)
	check(not friendly_token.abilities_blanked(), "Advantage abilities return when Eviscerator leaves")
	var corsair := add_unit(m, 0, "ASH_196")
	m.attach_token(enemy, "shield")
	check(m.deal_damage(enemy, 1, corsair) == 1 and enemy.shield_count() == 1,
		"The Corsair's Underworld damage bypasses Shield prevention")
	check(m.deal_damage(enemy, 1, friendly) == 0 and enemy.shield_count() == 0,
		"The Corsair leaves prevention active against non-Underworld cards")
	var mythosaur := add_unit(m, 0, "LOF_073")
	var leader: CardInst = m.players[0].leader
	m.attach_token(friendly, "experience")
	check(leader.has_trait("mandalorian"), "Mythosaur grants its leader the Mandalorian trait")
	check(Effects._enemy_effect_immune(friendly, 1, "exhaust") and Effects._enemy_effect_immune(friendly, 1, "bounce")
		and not Effects._enemy_effect_immune(friendly, 1, "defeat"), "Mythosaur protects upgraded units against the printed effects")
	m.defeat(mythosaur)
	check(not leader.has_trait("mandalorian") and not Effects._enemy_effect_immune(friendly, 1, "bounce"),
		"Mythosaur's continuous rules end when it leaves play")


func test_named_card_restrictions() -> void:
	for id in ["ASH_077", "LAW_243", "SEC_046", "SHD_202", "SOR_062"]:
		var m := funded_match()
		var source := put_in_hand(m, id) if id == "LAW_243" else add_unit(m, 0, id)
		var enemy_card := m._new_inst("SOR_231", 1)
		var ally_card := m._new_inst("SOR_231", 0)
		var before := m.play_cost(1, enemy_card)
		m.push_ability(source, source.abilities_with("event" if id == "LAW_243" else "when_played")[0])
		m.pump()
		choose_card_name(m, enemy_card.name())
		match id:
			"SEC_046":
				check(enemy_card.abilities_blanked() and not ally_card.abilities_blanked(), "SEC_046 blanks an opponent's card outside play")
			"SHD_202":
				check(m.play_cost(1, enemy_card) == before + 3, "SHD_202 increases the opponent's price by three")
			_:
				check(m.card_play_prohibited(1, enemy_card) and m.card_play_prohibited(0, ally_card) == (id == "LAW_243"),
					"%s applies the name restriction to the printed players" % id)
		if id == "LAW_243":
			m.phase_serial += 1
		else:
			m.defeat(source)
		check(not m.card_play_prohibited(1, enemy_card) and not enemy_card.abilities_blanked() and m.play_cost(1, enemy_card) == before,
			"%s ends its restriction at the correct time" % id)


func choose_card_name(m: Match, name: String) -> void:
	check(m.pending.get("kind") == "name_card", "The card name picker opens")
	var index: int = m.pending.get("labels", []).find(name)
	check(index >= 0 and m.submit_choice([index]), "%s is selectable by name" % name)


func test_named_card_resolutions() -> void:
	for rule in [["SEC_186", "when_played"], ["SEC_260", "when_played"], ["SOR_185", "on_attack"], ["SEC_210", "on_attack"]]:
		var m := funded_match()
		var opponent: PlayerState = m.players[1]
		var target: CardInst = opponent.hand[0]
		var source := add_unit(m, 0, rule[0]) if rule[0] != "SEC_210" else add_unit(m, 0, "SOR_095")
		if rule[0] == "SEC_210":
			m.attach_upgrade(put_in_hand(m, rule[0]), source)
		var count := opponent.hand.size()
		m.push_ability(source, source.abilities_with(rule[1])[0])
		m.pump()
		choose_card_name(m, target.name())
		check(target.uid in m.pending.get("reveal", []), "%s shows the inspected or revealed hand" % rule[0])
		if rule[0] in ["SEC_186", "SOR_185"]:
			check(m.pending.get("player") == (0 if rule[0] == "SEC_186" else 1), "%s gives the discard choice to the correct player" % rule[0])
			m.submit_choice([target.uid])
			check(target.zone == "discard", "%s discards the named card" % rule[0])
		else:
			m.submit_choice([])
			var rewarded: int = source.upgrades.size() if rule[0] == "SEC_260" else m.players[0].units.size() - 1
			check(rewarded == count, "%s rewards each matching card in the hand" % rule[0])
	var m := funded_match()
	var lupa := add_unit(m, 0, "LOF_204")
	var top: CardInst = m.players[1].deck[0]
	var before := lupa.power()
	m.push_ability(lupa, lupa.abilities_with("on_attack")[0])
	m.pump()
	choose_card_name(m, top.name())
	check(top.zone == "discard" and lupa.power() == before + 4, "LOF_204 gets the attack bonus for a correct name")
	var host := add_unit(m, 0, "SOR_095")
	m.attach_upgrade(put_in_hand(m, "TWI_068"), host)
	var ours: CardInst = m.players[0].deck[0]
	m.push_ability(host, host.abilities_with("regroup_start")[0])
	m.pump()
	choose_card_name(m, ours.name())
	m.submit_choice([ours.uid])
	check(ours.zone == "hand", "TWI_068 reveals and draws a correctly named card")


func test_keyword_and_cost_auras() -> void:
	var m := funded_match()
	var raid_leader := m._new_inst("HMW_007", 0)
	m.players[0].leader = raid_leader
	raid_leader.zone = "leader"
	var cheap := add_unit(m, 0, "SOR_095")
	var costly := add_unit(m, 0, "SOR_231")
	var enemy := add_unit(m, 1, "SOR_231")
	check(cheap.kw("raid") == 0 and costly.kw("raid") == 1 and enemy.kw("raid") == 0,
		"HMW_007 grants Raid only to friendly units that cost at least three")
	raid_leader.deployed = true
	m._put_in_play(raid_leader, "ground", false)
	check(costly.kw("raid") == 1 and raid_leader.kw("raid") == 1, "Deployed HMW_007 keeps only its printed Raid")
	var keyword_leader := m._new_inst("SHD_008", 0)
	keyword_leader.deployed = true
	m._put_in_play(keyword_leader, "ground", false)
	check(costly.power() == costly.printed_power() + 1 and cheap.power() == cheap.printed_power(),
		"SHD_008 grants power only to other friendly units with keywords")


func test_shield_and_opponent_damage() -> void:
	var m := funded_match()
	var friendly := add_unit(m, 0, "SOR_095")
	var enemy := add_unit(m, 1, "SOR_095")
	var other_enemy := add_unit(m, 1, "SOR_128")
	other_enemy.mods.append({"h": 1})
	var card := apply_printed_rule(m, "LOF_037", "when_played")
	m.submit_choice([friendly.uid])
	m.submit_choice([enemy.uid])
	check(friendly.shield_count() == 1 and enemy.shield_count() == 1, "LOF_037 shields one unit on each side")
	m.push_ability(card, card.abilities_with("on_attack")[0])
	m.pump()
	check(m.pending.get("options", []) == [enemy.uid], "LOF_037 can defeat a shielded enemy only")
	m.submit_choice([enemy.uid])
	check(enemy.zone == "discard", "LOF_037 defeats the unit through its Shield")
	apply_printed_rule(m, "TS26_066", "on_attack")
	check(m.pending.get("player") == 1, "TS26_066 lets the opponent choose")
	m.submit_choice([other_enemy.uid])
	check(other_enemy.damage == 1, "TS26_066 deals one damage to the opponent's selection")


func test_beast_pair() -> void:
	var m := funded_match()
	apply_printed_rule(m, "HMW_195", "event")
	check(m.players[0].units.size() == 2 and m.players[0].units.filter(func(unit): return unit.exhausted).size() == 1,
		"HMW_195 creates two Beasts and readies one")


func test_playing_deck_top() -> void:
	for rule in [["LAW_242", "event", 1], ["SOR_192", "attack_complete", 0],
			["SOR_246", "event", 4], ["TS26_008", "attack_end", 1]]:
		var m := funded_match()
		var top := m._new_inst("SOR_231", 0)
		top.zone = "deck"
		m.players[0].deck.push_front(top)
		var available: int = m.players[0].available()
		apply_printed_rule(m, rule[0], rule[1], rule[0] == "TS26_008")
		check(m.pending.get("reveal", []) == [top.uid] and 0 in m.pending.get("options", []), "%s offers an affordable top card" % rule[0])
		m.submit_choice([0])
		check(top.in_play() and m.players[0].available() == available - (4 - rule[2]),
			"%s plays the deck's top card at the printed price" % rule[0])
	var m := blank_match()
	m.players[0].base.damage = m.players[0].base.max_hp() - 5
	var top := m._new_inst("SOR_231", 0)
	top.zone = "deck"
	m.players[0].deck.push_front(top)
	var before: int = m.players[0].available()
	apply_printed_rule(m, "SOR_246", "event")
	m.submit_choice([0])
	check(top.in_play() and m.players[0].available() == before, "SOR_246 becomes free at five base health")


func test_inspecting_decks() -> void:
	for id in ["ASH_045", "LAW_125", "SOR_016", "SOR_119"]:
		var m := funded_match()
		var enemy_deck: Array = m.players[1].deck
		var player_deck: Array = m.players[0].deck
		var enemy_top: CardInst = enemy_deck[0]
		var player_top: CardInst = player_deck[0]
		match id:
			"SOR_016":
				apply_printed_rule(m, id, "action_start")
				check(m.pending.get("reveal", []) == [player_top.uid, enemy_top.uid] and m.pending.get("player") == 0,
					"SOR_016 privately shows both top cards")
				m.submit_choice([])
				var cheap := add_unit(m, 1, "SOR_128")
				var expensive := add_unit(m, 1, "SOR_231")
				apply_printed_rule(m, id, "on_attack", true)
				m.submit_choice([1])
				check(cheap.uid in m.pending.get("options", []) and expensive.uid not in m.pending.get("options", []),
					"SOR_016 filters by the revealed card's cost")
				m.submit_choice([cheap.uid])
				check(cheap.exhausted and enemy_deck[0] == enemy_top, "Revealing a card leaves it on top")
			"SOR_119":
				m.players[0].base.damage = 4
				apply_printed_rule(m, id, "when_played")
				check(m.pending.get("reveal", []) == [player_top.uid], "SOR_119 shows the card before the decision")
				m.submit_choice([1])
				check(m.players[0].base.damage == 1 and player_top.zone == "discard", "SOR_119 discards and heals")
			_:
				if id == "LAW_125":
					var host := add_unit(m, 0, "SOR_095")
					m.attach_upgrade(put_in_hand(m, id), host)
					m.push_ability(host, host.abilities_with("on_attack")[0])
					m.pump()
				else:
					apply_printed_rule(m, id, "when_defeated")
				m.submit_choice([1])
				check(m.pending.get("reveal", []) == [enemy_top.uid] and m.pending.get("player") == 0,
					"%s privately shows the selected deck's top card" % id)
				m.submit_choice([enemy_top.uid])
				check(enemy_deck[0] != enemy_top and (enemy_deck.back() == enemy_top if id == "LAW_125" else enemy_top.zone == "discard"),
					"%s moves the inspected card to the printed destination" % id)


func test_exhaustion_payments() -> void:
	for id in ["ASH_088", "JTL_192", "SHD_227"]:
		var m := funded_match()
		var host := add_unit(m, 1, "SOR_095")
		var card := put_in_hand(m, id)
		var cost := 3 if id == "ASH_088" else 2
		var opponent: PlayerState = m.players[1]
		m.move_to_resources(1, opponent.deck[0], false)
		if id == "SHD_227":
			m.push_ability(card, card.abilities_with("event")[0])
			m.pump()
			m.submit_choice([host.uid])
		else:
			m.attach_upgrade(card, host)
			m.exhaust(host)
			m.exhaust(host, false)
			m.pump()
		check(m.pending.get("player") == 1 and m.pending.get("kind") == "yesno",
			"%s gives the payment decision to the unit's controller" % id)
		m.submit_choice([1])
		check(not host.exhausted and opponent.available() == 3 - cost, "%s spends the printed cost" % id)
		if id != "SHD_227":
			m.exhaust(host)
			m.exhaust(host, false)
			m.pump()
			check(host.exhausted and m.pending.is_empty(), "%s exhausts the unit when its controller cannot pay" % id)


func test_unit_divides_own_damage() -> void:
	for id in ["ASH_139", "SOR_092", "SHD_177"]:
		var m := funded_match()
		var dealer := add_unit(m, 0, "SOR_095")
		var target := add_unit(m, 1, "SOR_095")
		target.mods.append({"h": 10})
		var space := add_unit(m, 1, "SOR_231")
		var source := put_in_hand(m, id)
		var expected := dealer.power()
		if id == "SHD_177":
			m._play_card(0, source, false, {"target": dealer})
			m.pump()
			expected = 3
			m.push_ability(dealer, dealer.abilities_with("on_attack")[0])
		else:
			m.push_ability(source, source.abilities_with("event")[0])
			if id == "SOR_092":
				expected += 2
		m.pump()
		if id != "SHD_177":
			m.submit_choice([dealer.uid])
		var forbidden := dealer if id == "SOR_092" else space
		check(target.uid in m.pending.get("options", []) and forbidden.uid not in m.pending.get("options", []),
			"%s divides damage only among eligible units" % id)
		for i in expected:
			m.submit_choice([target.uid])
		check(target.damage == expected and m.pending.is_empty(), "%s applies the full assigned damage" % id)


func test_arena_and_unit_count_rules() -> void:
	var m := funded_match()
	var solitary := add_unit(m, 0, "ASH_049")
	check(solitary.has_kw("sentinel"), "ASH_049 gains Sentinel when alone")
	var ally := add_unit(m, 0, "SOR_095", false)
	var foe := add_unit(m, 1, "SOR_095")
	check(not solitary.has_kw("sentinel"), "ASH_049 loses Sentinel when joined by another unit")
	apply_printed_rule(m, "ASH_015", "action")
	m.submit_choice([ally.uid])
	check(ally.upgrades.size() == 1 and ally.upgrades[0].name() == "Advantage", "ASH_015 counts other friendly units")
	apply_printed_rule(m, "ASH_007", "action")
	m.submit_choice([m.pending["options"][0]])
	check(solitary.has_kw("overwhelm") and foe.has_kw("sentinel") and foe.has_kw("overwhelm"),
		"ASH_007 grants both keywords to the chosen arena regardless of control")


func test_divided_healing() -> void:
	for id in ["SHD_054", "SOR_052"]:
		var m := funded_match()
		var unit := add_unit(m, 0, "SOR_095")
		var source := add_unit(m, 0, id) if id == "SOR_052" else put_in_hand(m, id)
		var base: CardInst = m.players[0].base
		unit.damage = 2
		base.damage = 2
		var ability: Dictionary = source.abilities_with("when_played" if id == "SOR_052" else "event")[0]
		m.push_ability(source, ability)
		m.pump()
		check((base.uid in m.pending.get("options", [])) == (id == "SOR_052"), "%s offers only printed target types" % id)
		m.submit_choice([unit.uid])
		if id == "SOR_052":
			m.submit_choice([base.uid])
		m.submit_choice([])
		check(unit.damage == 1 and m.pending.is_empty(), "%s can allocate fewer than eight points of healing" % id)
		if id == "SOR_052":
			check(base.damage == 1 and source.damage == 2, "SOR_052 takes only the damage actually healed")


func test_next_unit_shielded() -> void:
	for deployed in [false, true]:
		var m := funded_match()
		var foe := add_unit(m, 1, "SOR_095")
		apply_printed_rule(m, "ASH_006", "on_attack" if deployed else "action", deployed)
		if not deployed:
			check(m.pending.get("player") == 1 and m.pending.get("options") == [foe.uid], "Opponent selects their own unit")
			m.submit_choice([foe.uid])
			check(foe.upgrades.size() == 2, "Opponent gives two Advantage tokens")
		var first := put_in_hand(m, "SOR_095")
		var second := put_in_hand(m, "SOR_095")
		m._play_card(0, first, false)
		m.pump()
		m._play_card(0, second, false)
		m.pump()
		check(first.shield_count() == 1 and second.shield_count() == 0, "Only the next unit gains Shielded")


func test_heal_outcomes() -> void:
	for id in ["ASH_044", "SEC_005"]:
		var m := funded_match()
		var target := add_unit(m, 0, "SOR_095")
		target.damage = 2
		apply_printed_rule(m, id, "when_played" if id == "ASH_044" else "action")
		m.submit_choice([target.uid])
		m.submit_choice([1])
		check(target.damage == 1, "%s heals the chosen amount" % id)
		if id == "ASH_044":
			check(target.upgrades.size() == 1 and target.upgrades[0].name() == "Advantage",
				"ASH_044 grants a token for each damage actually healed")
		else:
			check(m.players[0].base.damage == 1, "SEC_005 deals the healed amount to its base")


func test_mandalorian_defeat_cause() -> void:
	for combat in [true, false]:
		var m := funded_match()
		var mandalorian := add_unit(m, 0, "ASH_028")
		var enemy := add_unit(m, 1, "SOR_095")
		m.deal_damage(mandalorian, mandalorian.max_hp(), enemy, false, combat)
		m._state_based()
		m.pump()
		check(m.players[0].units.size() == (0 if combat else 2), "ASH_028 creates tokens only after noncombat defeat")


func test_base_attack_leaders() -> void:
	for id in ["ASH_013", "ASH_016"]:
		var m := funded_match()
		var attacker := add_unit(m, 0, "SOR_095")
		var target := add_unit(m, 1, "SOR_128")
		var equal_cost := add_unit(m, 1, "SOR_095")
		var leader := m._new_inst(id, 0)
		leader.deployed = true
		m._put_in_play(leader, "ground", false)
		var ability: Dictionary = leader.abilities_with("friendly_attack_end")[0]
		var damage := 3 if id == "ASH_013" else 2
		m.push_ability(leader, ability, {"subject": attacker.uid, "trigger_amount": 0})
		m.pump()
		check(m.pending.is_empty(), "%s requires combat damage to a base" % id)
		m.push_ability(leader, ability, {"subject": attacker.uid, "trigger_amount": damage})
		m.pump()
		var excluded := attacker if id == "ASH_013" else equal_cost
		check(target.uid in m.pending.get("options", []) and excluded.uid not in m.pending.get("options", []),
			"%s filters targets after the attack" % id)
		m.submit_choice([target.uid])
		if id == "ASH_013":
			check(target.upgrades.any(func(upgrade): return upgrade.name() == "Advantage"), "ASH_013 grants an Advantage token")
		else:
			check(target.exhausted, "ASH_016 exhausts the selected unit")
			m.push_ability(leader, ability, {"subject": attacker.uid, "trigger_amount": 3})
			m.pump()
			check(m.pending.is_empty(), "ASH_016 exhausts a unit only once per round")


func test_conditional_defenses() -> void:
	var m := funded_match()
	var unit := add_unit(m, 0, "ASH_035", false)
	var ally := add_unit(m, 0, "SOR_095", false)
	var enemy := add_unit(m, 1, "SOR_095")
	check(not m._attack_targets(enemy, false, false).has(unit.uid), "Two exhausted units protect ASH_035")
	ally.exhausted = false
	check(m._attack_targets(enemy, false, false).has(unit.uid), "ASH_035 can be attacked below the threshold")
	var protector := add_unit(m, 0, "ASH_070")
	var base: CardInst = m.players[0].base
	check(m.deal_damage(base, 7, enemy) == 4, "ASH_070 caps damage to its controller's base")
	check(m.deal_damage(base, 3, enemy) == 3, "ASH_070 preserves smaller damage amounts")
	check(m.deal_damage(base, 6, enemy, true) == 6, "ASH_070 cannot prevent unpreventable damage")
	m.defeat(protector)
	check(m.deal_damage(base, 5, enemy) == 5, "The cap ends when ASH_070 leaves play")


func test_divided_enemy_damage() -> void:
	for rule in [["LOF_213", "when_defeated"], ["SOR_135", "when_played"]]:
		var m := funded_match()
		var ally := add_unit(m, 0, "SOR_095")
		var enemy := add_unit(m, 1, "SOR_095")
		var other := add_unit(m, 1, "SOR_128")
		enemy.mods.append({"h": 5})
		other.mods.append({"h": 5})
		apply_printed_rule(m, rule[0], rule[1])
		check(m.pending.get("min") == 1 and ally.uid not in m.pending.get("options", []), "%s requires division among enemies" % rule[0])
		for i in 6:
			m.submit_choice([enemy.uid if i < 3 else other.uid])
		check(enemy.damage == 3 and other.damage == 3 and ally.damage == 0, "%s assigns all six damage" % rule[0])


func test_first_clone_aspect() -> void:
	var m := funded_match()
	m.rules.aspect_penalties = true
	var clone := put_in_hand(m, "SEC_086")
	var full := m.play_cost(0, clone)
	var source := add_unit(m, 0, "SHD_198")
	check(m.play_cost(0, clone) < full, "Clone discount ignores the first Clone's aspect penalty")
	m._play_card(0, clone, false)
	m.pump()
	var next := put_in_hand(m, "SEC_086")
	check(m.play_cost(0, next) == full, "Second Clone pays the aspect penalty")
	m.players[0].played_for_cost.clear()
	check(source.in_play() and m.play_cost(0, next) < full, "Clone aspect waiver returns next round")


func test_host_upgrade_prices() -> void:
	for pair in [["ASH_262", "SOR_128"], ["ASH_263", "LOF_062"], ["LAW_129", "SOR_061"]]:
		var m := funded_match()
		var ordinary := add_unit(m, 0, "SOR_095")
		var upgrade := put_in_hand(m, pair[0])
		var eligible := add_unit(m, 0, pair[1])
		var regular := m.play_cost(0, upgrade, false, {"target": ordinary})
		check(m.play_cost(0, upgrade, false, {"target": eligible}) == regular - 1, "%s discounts only its eligible host" % pair[0])
		for i in range(regular - 1, m.players[0].resources.size()):
			m.players[0].resources[i].exhausted = true
		m._play_card(0, upgrade, false)
		m.pump()
		check(m.pending.get("kind") == "target" and upgrade.zone == "hand", "%s selects a host before paying" % pair[0])
		m.submit_choice([eligible.uid])
		check(upgrade in eligible.upgrades and m.players[0].available() == 0, "%s charges the host-specific price" % pair[0])
	for id in ["ASH_075", "LOF_058", "SOR_061"]:
		var m := funded_match()
		var source := add_unit(m, 0, id)
		var ally := add_unit(m, 0, "SOR_095")
		var host := ally if id == "ASH_075" else source
		var other := source if id == "ASH_075" else ally
		var first := put_in_hand(m, "SOR_069")
		check(m.play_cost(0, first, false, {"target": host}) == 0 and m.play_cost(0, first, false, {"target": other}) == 1,
			"%s applies its first discount only to the printed host" % id)
		m._play_card(0, first, false, {"target": host})
		m.pump()
		var second := put_in_hand(m, "SOR_069")
		check(first in host.upgrades and m.play_cost(0, second, false, {"target": host}) == 1, "%s spends its first discount" % id)
		m.phase_serial += 1
		check(m.play_cost(0, second, false, {"target": host}) == (0 if id == "ASH_075" else 1), "%s uses its printed reset period" % id)
		m.players[0].played_for_cost.clear()
		check(m.play_cost(0, second, false, {"target": host}) == 0, "%s resets for a new round" % id)


func funded_match() -> Match:
	var rules := RuleSet.premier()
	rules.aspect_penalties = false
	var m := blank_match(rules)
	for i in 12:
		m.move_to_resources(0, m.players[0].deck[0])
	return m


func test_resource_and_return_costs() -> void:
	var m := funded_match()
	var event := put_in_hand(m, "SOR_126")
	check(m.do_action({"a": "play", "uid": event.uid}) and event.zone == "resource" and event.exhausted,
		"Resupply enters resources exhausted")
	var technician := add_unit(m, 0, "SOR_083")
	m.defeat(technician)
	m.pump()
	check(m.pending.get("kind") == "yesno", "Defeated Superlaser Technician offers to become a resource")
	m.submit_choice([1])
	check(technician.zone == "resource" and not technician.exhausted, "Superlaser Technician readies itself as a resource")
	m.active = 0
	var protocol_droid := add_unit(m, 0, "SEC_093")
	var target := add_unit(m, 0, "SOR_095")
	check(m.do_action({"a": "ability", "uid": protocol_droid.uid, "idx": 0}), "C-3PO can pay the return-to-hand cost")
	m.submit_choice([target.uid])
	check(protocol_droid.zone == "hand" and target.power() == target.printed_power() + 2,
		"C-3PO returns to hand before granting his buff")


func put_in_hand(m: Match, id: String) -> CardInst:
	var c := m._new_inst(id, 0)
	c.zone = "hand"
	m.players[0].hand.append(c)
	return c


func test_granted_ambush_on_play() -> void:
	var m := funded_match()
	var dryden := m._new_inst("SEC_007", 0)
	dryden.zone = "leader"
	m.players[0].leader = dryden
	var cost := put_in_hand(m, "TWI_165")
	var recruit := put_in_hand(m, "SOR_095")
	var target := add_unit(m, 1, "SOR_095")
	check(m.do_action({"a": "ability", "uid": dryden.uid, "idx": 0}), "Dryden can use his printed action")
	check(m.submit_choice([cost.uid]) and cost.zone == "discard", "Dryden discards a card that costs at least six")
	check(m.submit_choice([recruit.uid]) and recruit.in_play(), "Dryden plays the eligible unit")
	check(m.pending.get("kind") == "target" and target.uid in m.pending.get("options", []),
		"The unit receives Ambush in time for its on-play attack")
	m.submit_choice([target.uid])
	check(not target.in_play(), "The Ambush attack resolves")


func test_staged_audit_cases() -> void:
	for id in ["SOR_125", "JTL_128"]:
		var m := funded_match()
		var ship := m._new_inst("SOR_237", 0)
		m.players[0].deck.push_front(ship)
		var event := put_in_hand(m, id)
		check(m.do_action({"a": "play", "uid": event.uid}), "%s Prepare for Takeoff is playable" % id)
		check(m.pending.get("options") == [ship.uid], "%s offers the eligible Vehicle" % id)
		check(m.submit_choice([ship.uid]) and ship.zone == "hand", "%s draws the revealed Vehicle" % id)

	var m := funded_match()
	var host := add_unit(m, 0, "SOR_095")
	var upgrade := put_in_hand(m, "SOR_215")
	check(m.do_action({"a": "play", "uid": upgrade.uid}), "Snapshot Reflexes is playable")
	check(m.submit_choice([host.uid]) and upgrade.attached_to == host, "Snapshot Reflexes attaches to the selected unit")
	check(host.power() == host.printed_power() + 1 and host.max_hp() == host.printed_hp() + 1,
		"Snapshot Reflexes grants its printed stats")
	check(m.pending.get("kind") == "yesno" and m.submit_choice([1]), "Snapshot Reflexes offers the attack")
	check(m.submit_choice([m.players[1].base.uid]) and m.players[1].base.damage == host.power(true),
		"Snapshot Reflexes lets its attached unit attack")
	m.active = 0
	var enemy := add_unit(m, 1, "SOR_095")
	upgrade = put_in_hand(m, "SOR_215")
	m.do_action({"a": "play", "uid": upgrade.uid})
	check(m.submit_choice([enemy.uid]) and m.pending.is_empty(), "Snapshot Reflexes cannot make an enemy unit attack")


func test_variable_printed_stats() -> void:
	var m := funded_match()
	var legion := put_in_hand(m, "SOR_118")
	var resources: int = m.players[0].resources.size()
	check(m.do_action({"a": "play", "uid": legion.uid}) and legion.in_play(),
		"97th Legion stays in play with its resource-based HP")
	check(legion.power() == resources and legion.max_hp() == resources, "97th Legion counts all friendly resources")
	m.move_to_resources(0, m.players[0].deck[0], true)
	check(legion.power() == resources + 1 and legion.max_hp() == resources + 1, "Exhausted resources also increase its stats")
	var grievous := add_unit(m, 0, "TS26_050")
	check(grievous.power() == resources + 1 and grievous.max_hp() == resources + 1 and grievous.has_kw("sentinel"),
		"General Grievous scales and has Sentinel while undamaged")
	m.deal_damage(grievous, 1, null)
	check(not grievous.has_kw("sentinel"), "General Grievous loses Sentinel after taking damage")


func test_upgrade_targets() -> void:
	var m := blank_match()
	var unit := add_unit(m, 0, "SOR_095")
	var upgrade := m._new_inst("SOR_070", 0)
	m.attach_upgrade(upgrade, unit)
	check(unit.kw("restore") == 2, "attached keyword includes printed value")
	var candidates := Effects.candidates(m, {"kind": "upgrade", "side": "any"}, {"ctl": 0})
	check(upgrade in candidates, "upgrade appears as a target")
	m.defeat(upgrade)
	check(upgrade.zone == "discard" and upgrade.attached_to == null and unit.kw("restore") == 0, "defeating upgrade removes its granted keyword")
	check(upgrade in m.players[0].discard, "upgrade goes to owner's discard")
	var targets := Effects.candidates(m, {"kind": "unit_or_base", "side": "any"}, {"ctl": 0})
	check(unit in targets and m.players[1].base in targets, "unit-or-base target includes both")


func test_continuous_rules() -> void:
	var m := blank_match()
	var ardent := add_unit(m, 0, "SOR_161")
	var printed := ardent.printed_power()
	m.initiative = 0
	check(ardent.power() == printed + 2, "initiative buff active")
	m.initiative = 1
	check(ardent.power() == printed, "initiative buff disappears immediately")
	var restore := add_unit(m, 0, "SOR_112")
	check(restore.kw("restore") == 0, "conditional keyword absent without initiative")
	m.initiative = 0
	check(restore.kw("restore") == 2, "conditional Restore activates with initiative")
	var coordinate := add_unit(m, 0, "TWI_240")
	check(coordinate.power() == coordinate.printed_power() + 1 and coordinate.max_hp() == coordinate.printed_hp() + 1, "Coordinate counts three friendly units")
	m.defeat(ardent)
	check(coordinate.power() == coordinate.printed_power() and coordinate.max_hp() == coordinate.printed_hp(), "Coordinate stops below three units")
	var krennic := m._new_inst("SOR_001", 0)
	krennic.zone = "leader"
	m.players[0].leader = krennic
	restore.damage = 1
	check(restore.power() == restore.printed_power() + 1, "undeployed leader aura affects damaged friendly unit")
	check(coordinate.power() == coordinate.printed_power(), "damaged filter excludes undamaged unit")
	var m2 := blank_match()
	var friendly := add_unit(m2, 0, "SOR_095")
	var enemy := add_unit(m2, 1, "SOR_095")
	var source := add_unit(m2, 0, "TWI_092")
	check(friendly.max_hp() == friendly.printed_hp() + 1, "Heroism aura affects another friendly unit")
	check(enemy.max_hp() == enemy.printed_hp() and source.max_hp() == source.printed_hp(), "other-friendly aura excludes itself and enemy")
	m2.defeat(source)
	check(friendly.max_hp() == friendly.printed_hp(), "source removal removes aura")


func test_capture_and_bounty() -> void:
	var m := blank_match()
	var guard := add_unit(m, 0, "SOR_095")
	var captive := add_unit(m, 1, "SHD_095")
	var upgrade := m._new_inst("SOR_070", 1)
	m.attach_upgrade(upgrade, captive)
	var drawn: int = m.players[0].hand.size()
	check(m.capture(guard, captive), "captures enemy non-leader in same arena")
	check(captive.zone == "captured" and not captive in m.all_units(), "captive leaves battlefield without being defeated")
	check(upgrade.zone == "discard" and captive.upgrades.is_empty(), "capture discards upgrades")
	m.pump()
	check(not m.pending.is_empty() and m.pending["player"] == 0, "opponent of captive's controller chooses bounty")
	m.submit_choice([0])
	check(m.players[0].hand.size() == drawn + 1, "capturing collects printed draw bounty")
	m.defeat(guard)
	check(captive.in_play() and captive.exhausted and captive.controller == captive.owner, "guard defeat rescues captive exhausted under owner")
	check(m.players[0].hand.size() == drawn + 1, "rescue does not retrigger bounty")
	var guard2 := add_unit(m, 0, "SOR_095")
	check(m.capture(guard2, captive), "rescued unit can be captured again")
	m.frames.clear()
	m.pending.clear()
	m.return_to_hand(guard2)
	check(captive.in_play() and captive.exhausted, "returning guard to hand rescues its captive")
	var leader: CardInst = m.players[1].leader
	leader.deployed = true
	m._put_in_play(leader, "ground", false)
	var legal_guard := add_unit(m, 0, "SOR_095")
	check(not m.capture(legal_guard, leader), "leaders cannot be captured")


func test_plot_and_fortify() -> void:
	var m := blank_match()
	var fortify := m._new_inst("HMW_081", 0)
	var targets := Effects.upgrade_targets(m, 0, fortify)
	check(targets == [m.players[0].base], "Fortify can only attach to own base")
	m.attach_upgrade(fortify, m.players[0].base)
	check(fortify.attached_to == m.players[0].base, "Fortify attaches to base")
	var plotted := m._new_inst("SEC_034", 0)
	m.move_to_resources(0, plotted, true)
	for i in 10:
		m.move_to_resources(0, m._new_inst("SOR_095", 0), false)
	var resource_count: int = m.players[0].resources.size()
	var deck_count: int = m.players[0].deck.size()
	m._deploy_leader(0)
	m.pump()
	check(not m.pending.is_empty() and plotted.uid in m.pending["options"], "deploying leader offers affordable Plot card")
	m.submit_choice([plotted.uid])
	for i in 12:
		if m.pending.is_empty():
			break
		m.submit_choice([] if m.pending["min"] == 0 else m.pending["options"].slice(0, m.pending["min"]))
	check(plotted.in_play() and plotted.exhausted, "Plot plays unit exhausted from resources")
	check(m.players[0].resources.size() == resource_count and m.players[0].deck.size() == deck_count - 1, "Plot replaces resource from deck")
	var m2 := blank_match()
	for resource in m2.players[0].resources.duplicate():
		m2._remove_from_zones(resource)
	var own_payment := m2._new_inst("SEC_034", 0)
	m2.move_to_resources(0, own_payment, false)
	var price := m2.play_cost(0, own_payment)
	for i in price - 1:
		m2.move_to_resources(0, m2._new_inst("SOR_095", 0), false)
	m2._deploy_leader(0)
	m2.pump()
	check(own_payment.uid in m2.pending.get("options", []), "Plot can use its own ready resource toward its cost")
	m2.submit_choice([own_payment.uid])
	check(own_payment.in_play() and m2.players[0].ready_resources() == 0, "Plot pays exact resource count and replacement is exhausted")


func test_early_combat_and_tokens() -> void:
	var m := blank_match()
	var han := add_unit(m, 0, "SOR_198")
	var defender := add_unit(m, 1, "SOR_095")
	m.attack = {"a": han.uid, "t": defender.uid}
	m.resolve_combat()
	check(not defender.in_play() and han.damage == 0, "Han defeats defender before it can deal combat damage")
	var shielded := add_unit(m, 1, "SOR_095")
	m.attach_token(shielded, "shield")
	m.attack = {"a": han.uid, "t": shielded.uid}
	m.resolve_combat()
	check(shielded.in_play() and han.damage > 0, "surviving shielded defender still deals combat damage")
	var guard := add_unit(m, 0, "SOR_095")
	var token := m.create_unit_token(1, "battle_droid")
	var uid := token.uid
	check(m.capture(guard, token), "unit token can be captured")
	check(m.card(uid) == null and guard.flags.get("captives", []).is_empty(), "captured token ceases to exist")
	m.defeat(guard)
	check(m.card(uid) == null, "captured token cannot be rescued")

	var battle := funded_match()
	var existing := battle.create_unit_token(0, "battle_droid")
	var doorstep := put_in_hand(battle, "TWI_190")
	check(battle.do_action({"a": "play", "uid": doorstep.uid}), "On the Doorstep plays as a normal event")
	var created: Array = battle.players[0].units.filter(func(unit): return unit != existing and unit.id == existing.id)
	check(created.size() == 3 and created.all(func(unit): return not unit.exhausted),
		"On the Doorstep creates and readies exactly three Battle Droids")
	check(existing.exhausted, "On the Doorstep leaves previously exhausted Battle Droids alone")


func test_multiword_traits() -> void:
	var m := funded_match()
	var enemy_first_order := add_unit(m, 1, "LOF_080")
	var first_order := add_unit(m, 0, "LOF_084")
	var trooper := add_unit(m, 0, "SOR_128")
	var phasma := put_in_hand(m, "JTL_088")
	check(m.do_action({"a": "play", "uid": phasma.uid}), "Captain Phasma plays from hand")
	var options: Array = m.pending.get("options", [])
	check(first_order.uid in options and enemy_first_order.uid in options and trooper.uid not in options and phasma.uid not in options,
		"Captain Phasma can select any other First Order unit")
	var original_power := first_order.power()
	var original_hp := first_order.max_hp()
	check(m.submit_choice([first_order.uid]) and first_order.power() == original_power + 2 and first_order.max_hp() == original_hp + 2,
		"Captain Phasma applies +2/+2 to the selected First Order unit")

	var hunt := funded_match()
	var hunter := add_unit(hunt, 0, "SOR_182", false)
	var exhausted := add_unit(hunt, 0, "SOR_128", false)
	var ventress := put_in_hand(hunt, "LAW_061")
	check(hunt.do_action({"a": "play", "uid": ventress.uid}), "Asajj Ventress plays from hand")
	check(hunt.pending.get("options", []) == [hunter.uid] and hunt.submit_choice([hunter.uid]),
		"Asajj Ventress offers the other Bounty Hunter and excludes the non-Bounty Hunter")
	check(not hunter.exhausted and exhausted.exhausted, "Asajj Ventress readies only the selected Bounty Hunter")


func test_shared_unit_triggers() -> void:
	var m := funded_match()
	var the_executor := put_in_hand(m, "JTL_090")
	var base_uid: int = m.players[1].base.uid
	check(m.do_action({"a": "play", "uid": the_executor.uid}) and m.players[0].units.size() == 4,
		"Executor creates three TIE Fighters when played")
	m.active = 0
	m.exhaust(the_executor, false)
	check(m.do_action({"a": "attack", "uid": the_executor.uid, "target": base_uid}) and m.players[0].units.size() == 7,
		"Executor creates three additional TIE Fighters when attacking")
	m.defeat(the_executor)
	m.pump()
	check(m.players[0].units.size() == 9 and m.players[0].units.all(func(unit): return unit.is_token and unit.name() == "TIE Fighter"),
		"Executor creates three additional TIE Fighters when defeated")

	var avenger_match := funded_match()
	var leader: CardInst = avenger_match.players[1].leader
	leader.deployed = true
	avenger_match._put_in_play(leader, "ground")
	var soldier := add_unit(avenger_match, 1, "SOR_128")
	var avenger := put_in_hand(avenger_match, "SOR_040")
	check(avenger_match.do_action({"a": "play", "uid": avenger.uid}) and avenger_match.pending.get("player") == 1
		and avenger_match.pending.get("options", []) == [soldier.uid], "Avenger has the opponent choose a non-leader unit")
	check(avenger_match.submit_choice([soldier.uid]) and soldier.zone == "discard" and leader.in_play(), "Avenger defeats only the chosen unit")

	var oppress_match := funded_match()
	var savage := put_in_hand(oppress_match, "LOF_137")
	oppress_match.players[0].force_token = true
	check(oppress_match.do_action({"a": "play", "uid": savage.uid}) and oppress_match.submit_choice([1])
		and not oppress_match.players[0].force_token and oppress_match.players[0].base.damage == 0,
		"Savage Opress can spend the Force to prevent the damage when played")
	oppress_match.defeat(savage)
	oppress_match.pump()
	check(oppress_match.pending.is_empty() and oppress_match.players[0].base.damage == 9,
		"Savage Opress deals 9 damage to its own base when defeated without the Force")


func test_attack_end_results() -> void:
	var m := blank_match()
	var windu := add_unit(m, 0, "SOR_149")
	var marine := add_unit(m, 1, "SOR_095")
	m.attach_token(marine, "shield")
	check(m.do_action({"a": "attack", "uid": windu.uid, "target": marine.uid}) and windu.exhausted and marine.in_play(),
		"Mace Windu stays exhausted when a Shield saves the defender")
	m.active = 0
	m.exhaust(windu, false)
	check(m.do_action({"a": "attack", "uid": windu.uid, "target": marine.uid}) and not windu.exhausted and marine.zone == "discard",
		"Mace Windu readies after defeating the defender")

	var hera_match := blank_match()
	var hera := add_unit(hera_match, 0, "ASH_031")
	var hera_base: CardInst = hera_match.players[0].base
	var enemy_base: CardInst = hera_match.players[1].base
	hera_base.damage = 8
	check(hera_match.do_action({"a": "attack", "uid": hera.uid, "target": enemy_base.uid})
		and hera_base.damage == 5 and enemy_base.damage == 3, "Hera heals the amount of combat damage dealt to the base")
	var fatal_defender := add_unit(hera_match, 1, "SOR_095")
	hera_match.active = 0
	hera.damage = 1
	hera.mods.append({"kw": "overwhelm", "dur": "phase"})
	hera_match.exhaust(hera, false)
	fatal_defender.damage = 2
	check(hera_match.do_action({"a": "attack", "uid": hera.uid, "target": fatal_defender.uid})
		and hera.zone == "discard" and hera_base.damage == 3 and enemy_base.damage == 5,
		"Hera still heals from Overwhelm when both combatants are defeated")

	var cruiser_match := blank_match()
	var cruiser := add_unit(cruiser_match, 0, "SHD_122")
	var ship := add_unit(cruiser_match, 1, "SOR_225")
	check(cruiser_match.do_action({"a": "attack", "uid": cruiser.uid, "target": ship.uid}) and ship.zone == "resource"
		and ship in cruiser_match.players[0].resources and ship.exhausted and ship.owner == 1,
		"Arquitens resources the defeated non-leader under the attacker's control")

	var hunter_match := blank_match()
	var boba: CardInst = hunter_match.players[0].leader
	boba.data = lib.get_card("LAW_007")
	var troop := add_unit(hunter_match, 0, "SOR_095")
	var trooper := add_unit(hunter_match, 1, "SOR_128")
	check(hunter_match.do_action({"a": "attack", "uid": troop.uid, "target": trooper.uid})
		and hunter_match.pending.is_empty() and hunter_match.players[0].credits == 0, "Boba Fett ignores attackers without the Bounty Hunter trait")
	hunter_match.active = 0
	var hunter := add_unit(hunter_match, 0, "SOR_182")
	var victim := add_unit(hunter_match, 1, "SOR_128")
	check(hunter_match.do_action({"a": "attack", "uid": hunter.uid, "target": victim.uid}) and hunter_match.pending.get("kind") == "yesno"
		and hunter_match.submit_choice([1]) and hunter_match.players[0].credits == 1 and boba.exhausted,
		"Boba Fett can exhaust to create a Credit after a friendly Bounty Hunter defeats a defender")


func test_support_and_recovery() -> void:
	var m := blank_match()
	var attacker := add_unit(m, 0, "SOR_095")
	var defender := add_unit(m, 1, "SOR_095")
	defender.damage = 2
	var supporter := add_unit(m, 0, "ASH_121", false)
	var base_damage: int = m.players[1].base.damage
	m._on_unit_enters(supporter, "when_played")
	m.pump()
	check(attacker.uid in m.pending.get("options", []) and not supporter.uid in m.pending.get("options", []), "Support offers another ready unit")
	m.submit_choice([attacker.uid])
	check(defender.uid in m.pending.get("options", []), "Support asks for legal attack target")
	m.submit_choice([defender.uid])
	check(m.players[1].base.damage == base_damage + 2, "Support grants Overwhelm for combat")
	check(attacker.exhausted and not attacker.has_kw("overwhelm"), "Support exhausts attacker and expires borrowed keyword")
	var m2 := blank_match()
	add_unit(m2, 1, "ASH_068")
	add_unit(m2, 0, "SOR_095")
	var blocked := add_unit(m2, 0, "ASH_121", false)
	m2._on_unit_enters(blocked, "when_played")
	m2.pump()
	check(m2.pending.is_empty() and not blocked.has_kw("support"), "Loth-Cat suppresses enemy Support")
	var returned := m2._new_inst("SOR_095", 0)
	returned.zone = "discard"
	m2.players[0].discard.append(returned)
	m2.push_frame([{"op": "recover", "kind": "unit"}], {"ctl": 0})
	m2.pump()
	check(returned.uid in m2.pending.get("options", []), "recover chooses unit from discard")
	m2.submit_choice([returned.uid])
	check(returned in m2.players[0].hand and not returned in m2.players[0].discard, "recover moves card into hand")
	var event := m2._new_inst("SOR_125", 0)
	event.zone = "discard"
	m2.players[0].discard.append(event)
	m2.push_frame([{"op": "resource_self"}], {"ctl": 0, "src": event.uid})
	m2.pump()
	check(event.zone == "resource" and event.exhausted, "event becomes an exhausted resource")
	m2.push_frame([{"op": "opponent_defeat"}], {"ctl": 0})
	m2.pump()
	check(m2.pending.get("player") == 1, "opponent chooses own unit for defeat")
	var victim: int = m2.pending["options"][0]
	m2.submit_choice([victim])
	check(m2.card(victim).zone == "discard", "opponent's chosen unit defeated")
	var m3 := blank_match()
	var marine := add_unit(m3, 0, "SOR_095")
	var messenger := add_unit(m3, 0, "ASH_189", false)
	for resource in m3.players[0].resources:
		resource.exhausted = true
	m3._on_unit_enters(messenger, "when_played")
	m3.pump()
	m3.submit_choice([marine.uid])
	m3.submit_choice([m3.players[1].base.uid])
	check(m3.players[0].ready_resources() == 1, "Support grants and resolves On Attack ability")
	check(marine.abilities_with("on_attack").is_empty(), "Support's borrowed ability expires")

func test_pilot_catalog() -> void:
	var tested := 0
	for id in lib.cards:
		var data := lib.get_card(id)
		if not data.has("pilot"):
			continue
		var m := funded_match()
		var host := add_unit(m, 0, "SOR_237")
		var enemy := add_unit(m, 1, "SOR_237")
		var pilot := put_in_hand(m, id)
		var action := "pilot"
		if pilot.is_leader():
			m.players[0].hand.erase(pilot)
			pilot.zone = "leader"
			m.players[0].leader = pilot
			action = "deploy_pilot"
		var before: int = m.players[0].available()
		var rejected := not m.do_action({"a": action, "uid": pilot.uid, "target": enemy.uid})
		check(rejected and before == m.players[0].available() and host.upgrades.is_empty(),
			"%s rejects an enemy Vehicle before paying" % id)
		check(m.do_action({"a": action, "uid": pilot.uid, "target": host.uid}) and pilot.attached_to == host
			and pilot.printed_power() == data["pilot"]["power"] and pilot.printed_hp() == data["pilot"]["hp"],
			"%s attaches directly with its upgrade stats" % id)
		_resolve_catalog_prompts(m)
		if pilot.is_leader():
			check(host.is_leader_unit() == data["pilot"]["makes_leader"], "%s leader-unit status" % id)
			m.defeat(host)
			m.pump()
			check(pilot.zone == "leader" and not pilot.deployed and pilot.exhausted
				and pilot.epic_used != data["pilot"].has("flip_cost"), "%s returns to leader zone on host defeat" % id)
		else:
			var unit_match := funded_match()
			var in_hand := put_in_hand(unit_match, id)
			check(unit_match.do_action({"a": "play", "uid": in_hand.uid}) and in_hand.in_play(),
				"%s can still be played as a unit" % id)
			_resolve_catalog_prompts(unit_match)
		check(data["implemented"] == "full", "%s has no uncompiled Pilot text" % id)
		tested += 1
	check(tested == 49, "All 38 hand Pilots and 11 Pilot leaders are covered")

	var poe_match := funded_match()
	var poe := poe_match._new_inst("JTL_013", 0)
	poe_match.players[0].leader = poe
	poe.zone = "leader"
	var first := add_unit(poe_match, 0, "SOR_237")
	var second := add_unit(poe_match, 0, "SOR_237")
	check(poe_match.do_action({"a": "deploy_pilot", "uid": poe.uid, "target": first.uid})
		and not poe.epic_used and not first.is_leader_unit(), "Poe flips without deploying or spending his Epic Action")
	poe_match.active = 0
	var action := {"a": "ability", "uid": poe.uid, "idx": 0}
	check(poe_match.do_action(action) and poe_match.pending.get("options") == [second.uid]
		and poe_match.submit_choice([second.uid]) and poe.attached_to == second, "Poe transfers without replaying")
	poe_match.active = 0
	check(action not in poe_match.legal_actions(0), "Poe can transfer only once per round")


func _resolve_catalog_prompts(m: Match) -> void:
	for i in 30:
		if m.pending.is_empty():
			return
		var history_size := m.history.size()
		AiBot.choose(m)
		if m.history.size() == history_size:
			check(false, "Catalog prompt rejected: %s" % [m.pending])
			return
	check(false, "Catalog prompt failed to finish")


func _install_base(m: Match, id: String) -> CardInst:
	var base := m._new_inst(id, 0)
	base.zone = "base"
	m.players[0].base = base
	return base


func test_special_bases() -> void:
	var minimum := DeckBuilder.validate(lib, RuleSet.premier(), "JTL_012", "JTL_024", [])
	check("minimum is 60" in minimum[0], "Data Vault raises the required deck size")
	minimum = DeckBuilder.validate(lib, RuleSet.premier(), "JTL_012", "JTL_025", [])
	check("minimum is 45" in minimum[0], "Thermal Oscillator lowers the required deck size")
	var m := funded_match()
	var base := _install_base(m, "JTL_028")
	var hand := [put_in_hand(m, "SOR_095"), put_in_hand(m, "SOR_237"), put_in_hand(m, "SOR_083")]
	m.push_ability(base, base.abilities_with("action_start")[0])
	m.pump()
	var order: Array = [hand[2].uid, hand[0].uid, hand[1].uid]
	check(m.submit_choice(order) and m.players[0].deck.slice(-3) == [hand[2], hand[0], hand[1]], "Nabat keeps the player's chosen bottom order")
	base = _install_base(m, "LOF_025")
	var attacker := add_unit(m, 0, "SOR_095")
	check(m.do_action({"a": "attack", "uid": attacker.uid, "target": m.players[1].base.uid})
		and m.players[0].force_token, "Temple of Destruction grants Force after three combat damage")
	m = funded_match()
	base = _install_base(m, "LAW_029")
	var resource: CardInst = m.players[0].resources[0]
	var top: CardInst = m.players[0].deck[0]
	check(m.do_action({"a": "ability", "uid": base.uid, "idx": 0}) and m.submit_choice([resource.uid])
		and resource.zone == "hand" and resource not in m.players[0].resources and top.zone == "resource" and top.exhausted, "Citadel returns the selected resource and replaces it exhausted")
	m = funded_match()
	base = _install_base(m, "LAW_026")
	var milled: CardInst = m.players[0].deck[1]
	check(m.do_action({"a": "ability", "uid": base.uid, "idx": 0}) and milled.zone == "discard"
		and m.submit_choice([milled.uid]) and m.players[0].deck[0] == milled, "Shipbreaking Yard returns only a card from its own mill")
	m = funded_match()
	base = _install_base(m, "LAW_019")
	m.players[0].credits = 1
	check(m.do_action({"a": "ability", "uid": base.uid, "idx": 0}) and m.submit_choice([0])
		and m.players[0].credits == 0 and m.submit_choice([2]) and m.players[0].credits == 1,
		"Alliance Outpost can defeat a Credit and choose to create a new one")


func test_pilot_replacements() -> void:
	var m := funded_match()
	var host := add_unit(m, 0, "SOR_237")
	var droid := add_unit(m, 0, "JTL_049")
	m.attach_token(droid, "experience")
	m.deal_damage(droid, droid.max_hp(), null)
	m.pump()
	check(host.uid in m.pending.get("options", []) and m.submit_choice([host.uid])
		and droid.attached_to == host and droid.damage == 0 and droid.upgrades.is_empty(),
		"L3-37 can replace defeat by becoming a Pilot")
	m = funded_match()
	host = add_unit(m, 0, "SOR_237")
	var luke := put_in_hand(m, "JTL_094")
	check(m.do_action({"a": "pilot", "uid": luke.uid, "target": host.uid}), "A Wing Commander attaches to a Vehicle")
	m.defeat(host)
	m.pump()
	check(m.submit_choice([1]) and luke.zone == "ground" and luke.exhausted and luke.attached_to == null
		and luke not in m.players[0].discard, "Luke can survive host defeat by moving to ground")
	m = funded_match()
	var ship := add_unit(m, 0, "SOR_237")
	var poe := put_in_hand(m, "JTL_100")
	check(m.do_action({"a": "play", "uid": poe.uid}) and m.pending.get("min") == 0
		and ship.uid in m.pending.get("options", []) and m.pending.get("options", []).size() == 2,
		"Poe's unit play offers both the new X-Wing and a preexisting Vehicle")
	check(m.submit_choice([]) and poe.in_play(), "Poe may decline to become an upgrade")
	var assist := funded_match()
	var wing := put_in_hand(assist, "JTL_100")
	check(assist.do_action({"a": "play", "uid": wing.uid}), "Poe may play as a unit before boarding his own X-Wing")
	var wing_tokens: Array = assist.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "X-Wing")
	check(wing_tokens.size() == 1 and wing_tokens[0].exhausted and assist.submit_choice([wing_tokens[0].uid])
		and wing.attached_to == wing_tokens[0], "Poe creates exactly one exhausted X-Wing and can pilot it")
	var as_pilot := funded_match()
	var ride := add_unit(as_pilot, 0, "SOR_237")
	var pilot := put_in_hand(as_pilot, "JTL_100")
	var ready: int = as_pilot.players[0].ready_resources()
	check(as_pilot.do_action({"a": "pilot", "uid": pilot.uid, "target": ride.uid}) and pilot.attached_to == ride
		and as_pilot.players[0].ready_resources() == ready - 2 and as_pilot.players[0].units == [ride],
		"Playing Poe directly as an upgrade costs two and creates no X-Wing")


func test_base_and_fortify_catalog() -> void:
	var base_count := 0
	var fort_count := 0
	for id in lib.cards:
		var data := lib.get_card(id)
		if data.get("custom", false):
			continue
		if data.get("type") == "base":
			base_count += 1
			check(data.get("implemented") == "full" and data.get("unparsed", []).is_empty(), "%s has no uncompiled base text" % id)
		if not data.get("keywords", []).any(func(kw): return kw["k"] == "fortify"):
			continue
		fort_count += 1
		var m := funded_match()
		var upgrade := put_in_hand(m, id)
		var home: CardInst = m.players[0].base
		var hostile: CardInst = m.players[1].base
		var before: int = m.players[0].available()
		check(not m.do_action({"a": "play", "uid": upgrade.uid, "target": hostile.uid})
			and m.players[0].available() == before and upgrade.zone == "hand", "%s rejects an enemy base without spending" % id)
		check(m.do_action({"a": "play", "uid": upgrade.uid, "target": home.uid}) and upgrade.attached_to == home
			and upgrade in home.upgrades and data.get("implemented") == "full", "%s attaches directly to its own base" % id)
		_resolve_catalog_prompts(m)
	check(base_count == 107 and fort_count == 15, "All 107 printed bases and 15 Fortifications are included")
