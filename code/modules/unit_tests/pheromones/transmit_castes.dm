<<<<<<< HEAD
/// Tests for complete coverage of `transmit_castes` type unit_tests.
///
/// If this is failing, then that means that there exists a xenomorph that can emit pheromones but is not marked as an emitting caste/strain in this test.
/// Please ensure you add the appropriate unit tests to this module before including said caste/strain in this test's coverage list.
/datum/unit_test/pheromones/transmit_castes/coverage/Run()
	// Put any new castes/strains that can emit pheromones in here after creating a transmit_castes test for said variation
	var/list/emitting_castes = list(XENO_CASTE_DRONE, XENO_CASTE_LESSER_DRONE, XENO_CASTE_HIVELORD, XENO_CASTE_CARRIER, XENO_CASTE_QUEEN, XENO_CASTE_KING, XENO_CASTE_BURROWER) // Only count castes that can emit with their base strain
	var/list/emitting_strains = list(DRONE_HEALER, DRONE_GARDENER, CARRIER_EGGSAC, HIVELORD_DESIGNER, HIVELORD_RESIN_WHISPERER, PRAETORIAN_VALKYRIE)
=======
/// Spawns xenos in prime hive that are phero emitters including strains and tests it against a prime hive receiver of every possible xenomorph cast for each phero type.
/// Expected behavior is that every receiver properly receives the xeno's pheromones at the appropriate pheromone strength.
/datum/unit_test/pheromones/transmit_castes/Run()
	var/datum/abstract_xenomorph/dummy_xeno_abstract = new
>>>>>>> 9fb3473bc301f4af755c5a779177c0592b723208

	for(var/caste_name in ALL_XENO_CASTES)
		dummy_xeno_abstract.caste = caste_name
		dummy_xeno_abstract.initialization_callback = null
		var/mob/living/carbon/xenomorph/dummy_xeno = dummy_xeno_abstract.initialize(src)
		var/datum/caste_datum/caste = dummy_xeno.caste // We could also just do GLOB.xeno_datum_list[caste_name]

		if(is_path_in_list(/datum/action/xeno_action/onclick/emit_pheromones, caste.base_actions))
			QDEL_NULL(dummy_xeno) // We only needed their base_actions

			// Test all pheros on the caste
			for(var/phero_type in ALL_XENO_PHEROMONES)
				var/list/expected_pheromones = list()
				expected_pheromones[phero_type] = caste.aura_strength
				all_caste_reception_test(
					abstract_emitter = dummy_xeno_abstract,
					pheromone_type = phero_type,
					test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
				)

			for(var/datum/xeno_strain/strain_type as anything in caste.available_strains)
				var/datum/xeno_strain/strain_instance = new strain_type()
				if(is_path_in_list(/datum/action/xeno_action/onclick/emit_pheromones, strain_instance.actions_to_remove) \
					&& !is_path_in_list(/datum/action/xeno_action/onclick/emit_pheromones, strain_instance.actions_to_add))
					QDEL_NULL(strain_instance) // We only needed its actions_to_remove and actions_to_add
					continue // Strain removes base pheros and doesn't just simply rearrange it
				QDEL_NULL(strain_instance) // We only needed its actions_to_remove and actions_to_add

				// Test all pheros on this strain
				for(var/phero_type in ALL_XENO_PHEROMONES)
					var/list/expected_pheromones = list()
					expected_pheromones[phero_type] = caste.aura_strength + strain_type::phero_mod
					dummy_xeno_abstract.initialization_callback = CALLBACK(src, PROC_REF(set_strain_on_init), strain_type::name)
					all_caste_reception_test(
						abstract_emitter = dummy_xeno_abstract,
						pheromone_type = phero_type,
						test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
					)

		else // No pheros in base_actions
			QDEL_NULL(dummy_xeno) // We only needed their base_actions

			for(var/datum/xeno_strain/strain_type as anything in caste.available_strains)
				var/datum/xeno_strain/strain_instance = new strain_type()
				if(!is_path_in_list(/datum/action/xeno_action/onclick/emit_pheromones, strain_instance.actions_to_add))
					QDEL_NULL(strain_instance) // We only needed its actions_to_add
					continue // No base pheros and strain doesn't add pheros either
				QDEL_NULL(strain_instance) // We only needed its actions_to_add

<<<<<<< HEAD
/// Spawns a single prime hive emitter drone, along with a prime hive receiver of every possible xenomorph cast, then forces the drone to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the drone's warding pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/drone/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter drone of the healer strain, along with a prime hive receiver of every possible xenomorph cast, then forces the drone to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the drone's recovery pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/drone/healer/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_NORMAL

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(
			initialization_callback = CALLBACK(src, PROC_REF(set_strain_on_init), DRONE_HEALER)
		),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter drone of the healer strain, along with a prime hive receiver of every possible xenomorph cast, then forces the drone to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the drone's frenzy pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/drone/healer/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter drone of the healer strain, along with a prime hive receiver of every possible xenomorph cast, then forces the drone to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the drone's warding pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/drone/healer/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter drone of the gardener strain, along with a prime hive receiver of every possible xenomorph cast, then forces the drone to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the drone's recovery pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/drone/gardener/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_NORMAL

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(
			initialization_callback = CALLBACK(src, PROC_REF(set_strain_on_init), DRONE_HEALER)
		),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter drone of the gardener strain, along with a prime hive receiver of every possible xenomorph cast, then forces the drone to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the drone's frenzy pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/drone/gardener/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter drone of the gardener strain, along with a prime hive receiver of every possible xenomorph cast, then forces the drone to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the drone's warding pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/drone/gardener/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter lesser drone, along with a prime hive receiver of every possible xenomorph cast, then forces the lesser drone to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the drone's recovery pheromones at weak pheromone strength.
/datum/unit_test/pheromones/transmit_castes/lesser/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_WEAK

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(caste = XENO_CASTE_LESSER_DRONE),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter lesser drone, along with a prime hive receiver of every possible xenomorph cast, then forces the lesser drone to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the drone's frenzy pheromones at weak pheromone strength.
/datum/unit_test/pheromones/transmit_castes/lesser/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter lesser drone, along with a prime hive receiver of every possible xenomorph cast, then forces the lesser drone to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the drone's warding pheromones at weak pheromone strength.
/datum/unit_test/pheromones/transmit_castes/lesser/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter hivelord, along with a prime hive receiver of every possible xenomorph cast, then forces the hivelord to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the hivelord's recovery pheromones at hivelord pheromone strength.
/datum/unit_test/pheromones/transmit_castes/hivelord/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_HIVELORD

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(caste = XENO_CASTE_HIVELORD),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter hivelord, along with a prime hive receiver of every possible xenomorph cast, then forces the hivelord to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the hivelord's frenzy pheromones at hivelord pheromone strength.
/datum/unit_test/pheromones/transmit_castes/hivelord/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter hivelord, along with a prime hive receiver of every possible xenomorph cast, then forces the hivelord to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the hivelord's warding pheromones at hivelord pheromone strength.
/datum/unit_test/pheromones/transmit_castes/hivelord/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter hivelord of the resin whisperer strain, along with a prime hive receiver of every possible xenomorph cast, then forces the hivelord to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the hivelord's recovery pheromones at hivelord pheromone strength.
/datum/unit_test/pheromones/transmit_castes/hivelord/resin_whisperer/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_HIVELORD

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(
			caste = XENO_CASTE_HIVELORD,
			initialization_callback = CALLBACK(src, PROC_REF(set_strain_on_init), HIVELORD_RESIN_WHISPERER)
		),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter hivelord of the resin whisperer strain, along with a prime hive receiver of every possible xenomorph cast, then forces the hivelord to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the hivelord's frenzy pheromones at hivelord pheromone strength.
/datum/unit_test/pheromones/transmit_castes/hivelord/resin_whisperer/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter hivelord of the resin whisperer strain, along with a prime hive receiver of every possible xenomorph cast, then forces the hivelord to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the hivelord's warding pheromones at hivelord pheromone strength.
/datum/unit_test/pheromones/transmit_castes/hivelord/resin_whisperer/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter hivelord of the designer strain, along with a prime hive receiver of every possible xenomorph cast, then forces the hivelord to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the hivelord's recovery pheromones at the unique designer pheromone strength.
/datum/unit_test/pheromones/transmit_castes/hivelord/designer/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_HIVELORD + XENO_PHERO_MOD_LARGE

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(
			caste = XENO_CASTE_HIVELORD,
			initialization_callback = CALLBACK(src, PROC_REF(set_strain_on_init), HIVELORD_DESIGNER)
		),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter hivelord of the designer strain, along with a prime hive receiver of every possible xenomorph cast, then forces the hivelord to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the hivelord's frenzy pheromones at the unique designer pheromone strength.
/datum/unit_test/pheromones/transmit_castes/hivelord/designer/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter hivelord of the designer strain, along with a prime hive receiver of every possible xenomorph cast, then forces the hivelord to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the hivelord's warding pheromones at the unique designer pheromone strength.
/datum/unit_test/pheromones/transmit_castes/hivelord/designer/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter carrier, along with a prime hive receiver of every possible xenomorph cast, then forces the carrier to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the carrier's recovery pheromones at strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/carrier/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_STRONG

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(caste = XENO_CASTE_CARRIER),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter carrier, along with a prime hive receiver of every possible xenomorph cast, then forces the carrier to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the carrier's frenzy pheromones at strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/carrier/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter carrier, along with a prime hive receiver of every possible xenomorph cast, then forces the carrier to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the carrier's warding pheromones at strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/carrier/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter carrier of the eggsac strain, along with a prime hive receiver of every possible xenomorph cast, then forces the carrier to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the carrier's recovery pheromones at strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/carrier/eggsac/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_STRONG

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(
			caste = XENO_CASTE_CARRIER,
			initialization_callback = CALLBACK(src, PROC_REF(set_strain_on_init), CARRIER_EGGSAC)
		),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter carrier of the eggsac strain, along with a prime hive receiver of every possible xenomorph cast, then forces the carrier to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the carrier's frenzy pheromones at strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/carrier/eggsac/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter carrier of the eggsac strain, along with a prime hive receiver of every possible xenomorph cast, then forces the carrier to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the carrier's warding pheromones at strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/carrier/eggsac/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter praetoreon of the valkyrie strain, along with a prime hive receiver of every possible xenomorph cast, then forces the praetoreon to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the praetoreon's recovery pheromones at strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/praetorian/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_STRONG

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(
			caste = XENO_CASTE_PRAETORIAN,
			initialization_callback = CALLBACK(src, PROC_REF(set_strain_on_init), PRAETORIAN_VALKYRIE)
		),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter praetoreon of the valkyrie strain, along with a prime hive receiver of every possible xenomorph cast, then forces the praetoreon to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the praetoreon's frenzy pheromones at strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/praetorian/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter praetoreon of the valkyrie strain, along with a prime hive receiver of every possible xenomorph cast, then forces the praetoreon to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the praetoreon's warding pheromones at strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/praetorian/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter queen, along with a prime hive receiver of every possible xenomorph cast, then forces the queen to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the queen's recovery pheromones at very strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/queen/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_VERY_STRONG

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(caste = XENO_CASTE_QUEEN),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter queen, along with a prime hive receiver of every possible xenomorph cast, then forces the queen to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the queen's frenzy pheromones at very strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/queen/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter queen, along with a prime hive receiver of every possible xenomorph cast, then forces the queen to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the queen's warding pheromones at very strong pheromone strength.
/datum/unit_test/pheromones/transmit_castes/queen/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter king, along with a prime hive receiver of every possible xenomorph cast, then forces the king to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the king's recovery pheromones at overwhelming pheromone strength.
/datum/unit_test/pheromones/transmit_castes/king/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_OVERWHELMING

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(caste = XENO_CASTE_KING),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter king, along with a prime hive receiver of every possible xenomorph cast, then forces the king to emit frenzy pheromones.
/// Expected behavior is that every receiver properly receives the king's frenzy pheromones at overwhelming pheromone strength.
/datum/unit_test/pheromones/transmit_castes/king/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter king, along with a prime hive receiver of every possible xenomorph cast, then forces the king to emit warding pheromones.
/// Expected behavior is that every receiver properly receives the king's warding pheromones at overwhelming pheromone strength.
/datum/unit_test/pheromones/transmit_castes/king/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// Spawns a single prime hive emitter burrower, along with a prime hive receiver of every possible xenomorph cast, then forces the burrower to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the burrower's recovery pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/burrower/Run(pheromone_type = XENO_PHERO_RECOVERY)
	var/list/expected_pheromones = list()
	expected_pheromones[pheromone_type] = XENO_PHERO_STRENGTH_NORMAL

	all_caste_reception_test(
		abstract_emitter = new /datum/abstract_xenomorph(caste = XENO_CASTE_BURROWER),
		pheromone_type = pheromone_type,
		test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
	)

/// Spawns a single prime hive emitter burrower, along with a prime hive receiver of every possible xenomorph cast, then forces the burrower to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the burrower's frenzy pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/burrower/frenzy/Run()
	. = ..(pheromone_type = XENO_PHERO_FRENZY)

/// Spawns a single prime hive emitter burrower, along with a prime hive receiver of every possible xenomorph cast, then forces the burrower to emit recovery pheromones.
/// Expected behavior is that every receiver properly receives the burrower's warding pheromones at normal pheromone strength.
/datum/unit_test/pheromones/transmit_castes/burrower/warding/Run()
	. = ..(pheromone_type = XENO_PHERO_WARDING)

/// An initialization callback for abstract xenomorphs that sets the strain of the target xenomorph.
/datum/unit_test/pheromones/proc/set_strain_on_init(strain_name, mob/living/carbon/xenomorph/xeno)
	var/list/datum/xeno_strain/strain_list = list()
	for(var/datum/xeno_strain/strain_type as anything in xeno.caste.available_strains)
		strain_list[initial(strain_type.name)] = strain_type

	var/datum/xeno_strain/chosen_strain = strain_list[strain_name]
	TEST_ASSERT_NOTNULL(chosen_strain, "Failed to find specified strain [strain_name] on [xeno] during test initializtion")

	var/datum/xeno_strain/strain_instance = new chosen_strain()
	strain_instance._add_to_xeno(xeno)
=======
				// Test all pheros on this strain
				for(var/phero_type in ALL_XENO_PHEROMONES)
					var/list/expected_pheromones = list()
					expected_pheromones[phero_type] = caste.aura_strength + strain_type::phero_mod
					dummy_xeno_abstract.initialization_callback = CALLBACK(src, PROC_REF(set_strain_on_init), strain_type::name)
					all_caste_reception_test(
						abstract_emitter = dummy_xeno_abstract,
						pheromone_type = phero_type,
						test_callback = CALLBACK(src, PROC_REF(pheromone_validation), expected_pheromones)
					)
>>>>>>> 9fb3473bc301f4af755c5a779177c0592b723208
