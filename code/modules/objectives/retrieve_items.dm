// --------------------------------------------
// *** Basic retrieve item and get it to an area ***
// --------------------------------------------
/datum/cm_objective/retrieve_item
	name = "Retrieve an Item"
	var/obj/target_item
	var/list/area/target_areas
	var/area/initial_area
	controller = TREE_MARINE
	objective_flags = OBJECTIVE_START_PROCESSING_ON_DISCOVERY
	target_areas = list(
		/area/almayer/command/securestorage,
		/area/almayer/command/computerlab,
		/area/almayer/medical/medical_science,
		/area/shuttle/serica/command/securestorage,
		/area/shuttle/serica/medical/medical_science,
		/area/forward_base/command/securestorage,
		/area/forward_base/medical/medical_science,
		/area/forward_base/chances/command/securestorage,
		/area/forward_base/chances/medical/medical_science,
		/area/forward_base/lv624/intel,
		/area/forward_base/lv624/research,
	)

/datum/cm_objective/retrieve_item/New(atom/target)
	. = ..()
	if(target)
		target_item = target
		initial_area = get_area(target_item)
	RegisterSignal(target_item, COMSIG_PARENT_PREQDELETED, PROC_REF(clean_up_ref))

/datum/cm_objective/retrieve_item/Destroy()
	target_item = null
	target_areas = null
	initial_area = null
	return ..()

/datum/cm_objective/retrieve_item/proc/clean_up_ref()
	SIGNAL_HANDLER

	qdel(src)

/datum/cm_objective/retrieve_item/get_clue()
	return SPAN_DANGER("[target_item] in <u>[initial_area]</u>")

/datum/cm_objective/retrieve_item/check_completion()
	for(var/T in target_areas)
		var/area/target_area = T //not sure why the cast is necessary (rather than casting in the loop), but it doesn't work without it... ~ThePiachu
		if(istype(get_area(target_item.loc), target_area))
			complete()
			return

/datum/cm_objective/retrieve_item/complete()
	state = OBJECTIVE_COMPLETE
	award_points()
	SSobjectives.statistics["item_retrieval_total_points_earned"] += value

/datum/cm_objective/retrieve_item/get_tgui_data()
	var/list/clue = list()

	clue["text"] = target_item.name
	clue["location"] = initial_area.name

	return clue

// --------------------------------------------
// *** Fulton retrieval ***
// --------------------------------------------

/datum/cm_objective/retrieve_item/fulton
	name = "Recover a lost fulton"
	state = OBJECTIVE_ACTIVE
	objective_flags = OBJECTIVE_DO_NOT_TREE
	target_areas = list(
		/area/almayer,
		/area/shuttle/serica,
	)

/datum/cm_objective/retrieve_item/fulton/proc/clean_up_fulton()
	SIGNAL_HANDLER
	state = OBJECTIVE_COMPLETE
	GLOB.failed_fultons -= target_item
	qdel(src)
	return

/datum/cm_objective/retrieve_item/fulton/New(atom/target)
	. = ..()
	GLOB.failed_fultons += target_item
	activate()

/datum/cm_objective/retrieve_item/fulton/get_clue()
	return SPAN_DANGER("Retrieve lost fulton of [target_item] in [initial_area]")

/datum/cm_objective/retrieve_item/fulton/get_tgui_data()
	RegisterSignal(target_item, COMSIG_PARENT_PREQDELETED, PROC_REF(clean_up_fulton), override = TRUE)

	var/list/clue = list()

	clue["text"] = "Retrieve lost fulton"
	clue["itemID"] = "([target_item.name])"
	clue["location"] = initial_area.name

	return clue

// -----------------------------------------------------------
// *** Documents and data disks after they have been read ***
// -----------------------------------------------------------

/datum/cm_objective/retrieve_item/document
	name = "Store document in ship lab"
	value = OBJECTIVE_LOW_VALUE
	objective_flags = OBJECTIVE_DO_NOT_TREE | OBJECTIVE_START_PROCESSING_ON_DISCOVERY

/datum/cm_objective/retrieve_item/document/pre_round_start()
	SSobjectives.statistics["item_retrieval_total_instances"]++

/datum/cm_objective/retrieve_item/document/complete()
	..()
	SSobjectives.statistics["item_retrieval_completed"]++

/datum/cm_objective/retrieve_item/document/get_clue()
	return
