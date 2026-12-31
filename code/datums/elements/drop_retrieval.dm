/datum/element/drop_retrieval
	element_flags = ELEMENT_DETACH|ELEMENT_BESPOKE
	id_arg_index = 2
	var/compatible_types = list(/obj/item)

/datum/element/drop_retrieval/Attach(datum/target)
	. = ..()
	if (!is_type_in_list(target, compatible_types))
		return ELEMENT_INCOMPATIBLE
	RegisterSignal(target, COMSIG_MOVABLE_PRE_THROW, PROC_REF(cancel_throw))
	RegisterSignal(target, COMSIG_ITEM_DROPPED, PROC_REF(dropped))
	RegisterSignal(target, COMSIG_DROP_RETRIEVAL_CHECK, PROC_REF(dr_check))

/datum/element/drop_retrieval/Detach(datum/source, force)
	UnregisterSignal(source, list(
		COMSIG_MOVABLE_PRE_THROW,
		COMSIG_ITEM_DROPPED,
		COMSIG_DROP_RETRIEVAL_CHECK
	))
	return ..()

/datum/element/drop_retrieval/proc/cancel_throw(datum/source, mob/thrower)
	SIGNAL_HANDLER

	if(thrower)
		to_chat(thrower, SPAN_WARNING("\The [source] clanks on the ground."))
	return COMPONENT_CANCEL_THROW

/datum/element/drop_retrieval/proc/dropped(obj/item/dropped, mob/user)
	SIGNAL_HANDLER

/datum/element/drop_retrieval/proc/dr_check(obj/item/dropped)
	SIGNAL_HANDLER

	return COMPONENT_DROP_RETRIEVAL_PRESENT

/datum/element/drop_retrieval/gun
	compatible_types = list(/obj/item/weapon/gun)
	var/retrieval_slot

/datum/element/drop_retrieval/gun/Attach(datum/target, slot)
	. = ..()
	if (.)
		return
	RegisterSignal(target, COMSIG_ITEM_HOLSTER, PROC_REF(holster))
	retrieval_slot = slot

/datum/element/drop_retrieval/gun/Detach(datum/source, force)
	UnregisterSignal(source, COMSIG_ITEM_HOLSTER)
	return ..()

/datum/element/drop_retrieval/gun/proc/holster(obj/item/weapon/gun/holstered_gun, mob/user)
	SIGNAL_HANDLER
	if(holstered_gun.retrieve_to_slot(user, retrieval_slot, FALSE, TRUE))
		return COMPONENT_ITEM_HOLSTER_CANCELLED

/datum/element/drop_retrieval/gun/dropped(obj/item/weapon/gun/G, mob/user)
	G.handle_retrieval(user, retrieval_slot)

/datum/element/drop_retrieval/pouch_sling
	compatible_types = list(/obj/item)
	var/obj/item/storage/pouch/magnetic/container

/datum/element/drop_retrieval/pouch_sling/Attach(datum/target, obj/item/storage/pouch/magnetic/new_container)
	. = ..()
	if(.)
		return
	container = new_container

/datum/element/drop_retrieval/pouch_sling/Detach(datum/source, force)
	if(container && container.slung_item == source)
		container.slung_item = null
	container = null
	return ..()

/datum/element/drop_retrieval/pouch_sling/dropped(obj/item/object, mob/user)
	container.handle_retrieval(user)

//-------------------------------------------------------

// STORAGE - SPECIFIC RETRIEVAL START

/datum/element/drop_retrieval/storage
	compatible_types = list(/obj/item)
	var/obj/item/storage/container
	var/datum/effects/tethering/active_tether
	var/datum/action/item_action/break_tether/unsling_item
	var/datum/action/item_action/break_tether/unsling_storage
	var/atom/tracked_target
	var/atom/tracked_anchor
	var/list/tracked_movables = list()

/datum/element/drop_retrieval/storage/Attach(datum/target, obj/item/storage/new_container)
	. = ..()
	if(.)
		return
	container = new_container
	UnregisterSignal(target, COMSIG_MOVABLE_PRE_THROW) // necessary since we are calling parent
	RegisterSignal(target, list(COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_PICKUP), PROC_REF(item_equipped))
	RegisterSignal(container, COMSIG_PARENT_QDELETING, PROC_REF(on_container_deleted))
	update_tracking()

	unsling_item = new(target)
	unsling_item.storage_item = container
	unsling_storage = new(container)
	unsling_storage.storage_item = container
	if(ismob(container.loc)) // really annoying but whatever
		unsling_storage.give_to(container.loc)

/datum/element/drop_retrieval/storage/Detach(datum/source, force)
	clear_active_tether()
	QDEL_NULL(unsling_item)
	QDEL_NULL(unsling_storage)
	UnregisterSignal(source, list(COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_PICKUP))
	for(var/atom/tracked as anything in tracked_movables)
		if(tracked)
			UnregisterSignal(tracked, COMSIG_MOVABLE_MOVED)
	tracked_movables.Cut()
	tracked_target = null
	tracked_anchor = null
	if(container)
		UnregisterSignal(container, COMSIG_PARENT_QDELETING)
		if(container.slung_item == source)
			container.slung_item = null
		container = null
	return ..()

/datum/element/drop_retrieval/storage/dropped(obj/item/object, mob/user)
	maintain_tether()
	if(unsling_storage && unsling_storage.owner == user)
		unsling_storage.unhide_from(user)

/datum/element/drop_retrieval/storage/proc/item_equipped(datum/source, mob/user, slot)
	SIGNAL_HANDLER // this is here to prevent duplicates of the abilities when both are present in the user

	if(unsling_storage && unsling_storage.owner == user)
		unsling_storage.hide_from(user)

/datum/element/drop_retrieval/storage/proc/on_container_deleted(datum/source)
	SIGNAL_HANDLER

	if(container && !QDELETED(container.slung_item))
		container.unsling()

/datum/element/drop_retrieval/storage/proc/clear_active_tether()
	if(!active_tether)
		return
	UnregisterSignal(active_tether, COMSIG_PARENT_QDELETING)
	QDEL_NULL(active_tether)

/datum/element/drop_retrieval/storage/proc/on_tracked_moved(atom/movable/source)
	SIGNAL_HANDLER

	if(QDELETED(container) || !container.slung_item)
		return

	update_tracking()

	if(active_tether)
		var/atom/current_anchor = active_tether.affected_atom
		var/atom/current_target = active_tether.tethered?.affected_atom
		if(!tracked_anchor || !tracked_target || current_anchor != tracked_anchor || current_target != tracked_target || tracked_anchor.z != tracked_target.z || get_dist(tracked_anchor, tracked_target) > container.sling_range + 1)
			clear_active_tether()

	maintain_tether()

/datum/element/drop_retrieval/storage/proc/tether_deleted(datum/source)
	SIGNAL_HANDLER

	if(active_tether == source)
		active_tether = null

	maintain_tether()

/datum/element/drop_retrieval/storage/proc/maintain_tether()
	if(active_tether || QDELETED(container))
		return

	var/obj/item/object = container.slung_item
	if(!object || object.loc == container)
		return

	update_tracking()
	var/atom/anchor = tracked_anchor
	var/atom/target = tracked_target

	if(!anchor || !target || anchor == target) // lets not tether to self
		return

	if(anchor.z != target.z || get_dist(anchor, target) > container.sling_range) // really annoying edgecase code i needed to do here if the storage item is picked up farther than the sling_range yet phone.dm has this handled safely somehow, probably some element limitation or something w/e - nihi
		if(istype(target, /obj/structure/closet))
			container.unsling(forced = TRUE) // unsling as at this point as theyre deliberately trying something
			return

		if(anchor.z == target.z && get_dist(anchor, target) <= container.sling_range + 1 && step_towards(target, anchor))
			if(QDELETED(container))
				return
			if(!QDELETED(anchor) && iscarbon(anchor))
				var/mob/living/carbon/tetherer = anchor
				tetherer.Slow(1)
			if(!QDELETED(anchor) && !QDELETED(target) && anchor.z && anchor.z == target.z && get_dist(anchor, target) <= container.sling_range)
				return

		if(!QDELETED(anchor) && iscarbon(anchor))
			var/mob/living/carbon/tetherer = anchor
			tetherer.Superslow(2)
		if(!QDELETED(container))
			container.unsling(forced = TRUE)
		return

	var/list/tether_data = apply_tether(anchor, target, range = container.sling_range, icon = container.tether_icon)
	active_tether = tether_data["tetherer_tether"]
	RegisterSignal(active_tether, COMSIG_PARENT_QDELETING, PROC_REF(tether_deleted))

/datum/element/drop_retrieval/storage/proc/update_tracking()
	var/list/desired_movables = list()
	if(!QDELETED(container))
		desired_movables |= container
	var/obj/item/slung = container?.slung_item
	if(!QDELETED(slung))
		desired_movables |= slung

	if(!QDELETED(slung) && slung.loc != container)
		var/list/anchor_chain = get_tether_chain(container)
		var/list/target_chain = get_tether_chain(slung)
		tracked_anchor = length(anchor_chain) ? anchor_chain[length(anchor_chain)] : null
		tracked_target = length(target_chain) ? target_chain[length(target_chain)] : null
		desired_movables |= anchor_chain
		desired_movables |= target_chain
	else
		tracked_anchor = null
		tracked_target = null

	for(var/atom/tracked as anything in tracked_movables - desired_movables)
		if(tracked)
			UnregisterSignal(tracked, COMSIG_MOVABLE_MOVED)
	for(var/atom/to_track as anything in desired_movables - tracked_movables)
		RegisterSignal(to_track, COMSIG_MOVABLE_MOVED, PROC_REF(on_tracked_moved))

	tracked_movables = desired_movables

/datum/element/drop_retrieval/storage/proc/get_tether_chain(atom/start)
	if(!start)
		return list()
	var/list/chain = list()
	var/atom/current = start
	var/i = 0
	while(current && !ismob(current) && i < 10)
		chain += current
		if(isturf(current.loc))
			return chain
		current = current.loc
		i++
	if(ismob(current))
		chain += current
		return chain
	return list(start)

/datum/action/item_action/break_tether
	action_icon_state = "break_tether"
	var/obj/item/storage/storage_item

/datum/action/item_action/break_tether/New(Target, obj/item/holder)
	..()
	name = "Break Tether"
	button.name = name

/datum/action/item_action/break_tether/action_activate()
	. = ..()
	if(!storage_item || !target)
		return

	var/delay = 1.5 SECONDS
	var/mob/living/carbon/tetherer = owner
	var/tether_cut = FALSE
	if(iscarbon(tetherer)) // xeno thumb friendliness
		var/obj/item/held_item = tetherer.get_active_hand()
		if(held_item && (held_item.sharp || held_item.edge))
			delay = 0.5 SECONDS
			tether_cut = TRUE

	if(!do_after(owner, delay, (INTERRUPT_ALL & (~INTERRUPT_MOVED)) | INTERRUPT_RESIST, BUSY_ICON_HOSTILE, status_effect = SLOW))
		return

	if(!storage_item || !target)
		return

	if(target == storage_item ? !storage_item.slung_item : storage_item.slung_item != target) // just in case
		return

	if(storage_item.loc != owner)
		if(tether_cut)
			to_chat(owner, SPAN_WARNING("You cut the [storage_item.retrieval_name] from [storage_item.slung_item]."))
		else
			to_chat(owner, SPAN_WARNING("You forcibly detach the [storage_item.retrieval_name] from [storage_item.slung_item]."))
	storage_item.unsling(forced = TRUE, cut = tether_cut)

/datum/action/item_action/break_tether/update_button_icon()
	button.overlays.Cut()
	button.overlays += image(icon_file, button, action_icon_state)

// STORAGE - SPECIFIC RETRIEVAL END

//-------------------------------------------------------

/datum/element/drop_retrieval/mister
	compatible_types = list(/obj/item/reagent_container/spray/mister)

/datum/element/drop_retrieval/mister/dropped(obj/item/I, mob/user)
	var/obj/item/reagent_container/glass/watertank/WT = user.back
	if(!istype(WT))
		return ..()
	WT.remove_noz()
	to_chat(user, SPAN_WARNING("\The [I]'s magnetic harness snaps it back onto \the [WT]!"))
	WT.update_icon()
