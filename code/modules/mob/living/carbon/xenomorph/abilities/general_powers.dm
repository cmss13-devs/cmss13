//// Powers used by multiple Xenomorphs.
// In general, powers files hold actual implementations of abilities,
// and abilities files hold the object declarations for the abilities

// Plant weeds
/datum/action/xeno_action/onclick/plant_weeds/use_ability(atom/target_atom, autoplanted)
	var/mob/living/carbon/xenomorph/xeno = owner

	XENO_ACTION_CHECK(xeno)

	if(HAS_TRAIT(xeno, TRAIT_ABILITY_BURROWED))
		return

	var/turf/turf = xeno.loc

	if(!istype(turf))
		to_chat(xeno, SPAN_WARNING("We can't do that here."))
		return

	if(turf.density)
		to_chat(xeno, SPAN_WARNING("We can't do that here."))
		return

	var/is_weedable = turf.is_weedable
	if(!is_weedable)
		to_chat(xeno, SPAN_WARNING("Bad place for a garden!"))
		return
	if(!plant_on_semiweedable && is_weedable < FULLY_WEEDABLE)
		to_chat(xeno, SPAN_WARNING("Bad place for a garden!"))
		return

	var/list/to_convert
	var/obj/effect/alien/weeds/node/node = locate() in turf
	if(node)
		if(node.weed_strength > xeno.weed_level)
			to_chat(xeno, SPAN_WARNING("The node here is too strong to uproot."))
			return

		if(node.hivenumber != xeno.hivenumber)
			to_chat(xeno, SPAN_WARNING("The other hive's node resists our attempt to uproot it."))
			return

		if(!do_after(xeno, 1 SECONDS, INTERRUPT_ALL, BUSY_ICON_GENERIC, node, INTERRUPT_ALL))
			to_chat(xeno, SPAN_WARNING("There's a pod here already! We decide to not replace it."))
			return

	var/obj/effect/alien/resin/trap/resin_trap = locate() in turf
	if(resin_trap)
		to_chat(xeno, SPAN_WARNING("We can't weed on top of a trap!"))
		return

	var/obj/effect/alien/weeds/weed = node || locate() in turf
	if(weed && weed.weed_strength >= WEED_LEVEL_HIVE)
		to_chat(xeno, SPAN_WARNING("These weeds are too strong to plant a node on!"))
		return

	for(var/obj/structure/struct in turf)
		if(struct.density && !(struct.flags_atom & ON_BORDER)) // Not sure exactly if we need to test against ON_BORDER though
			to_chat(xeno, SPAN_WARNING("We can't do that here."))
			return

	var/area/area = get_area(turf)
	if(isnull(area) || !(area.is_resin_allowed))
		if(!area || area.flags_area & AREA_UNWEEDABLE)
			to_chat(xeno, SPAN_XENOWARNING("This area is unsuited to host the hive!"))
			return
		to_chat(xeno, SPAN_XENOWARNING("It's too early to spread the hive this far."))
		return

	XENO_ACTION_CHECK_USE_PLASMA(xeno)

	if(node)
		to_chat(xeno, SPAN_NOTICE("We uproot and replace the weed node."))
		playsound(xeno.loc, "alien_resin_break", 25)
		to_convert = node.children.Copy()
		qdel(node)

	xeno.visible_message(SPAN_XENONOTICE("\The [xeno] regurgitates a pulsating node and plants it on the ground!"),
	SPAN_XENONOTICE("We regurgitate a pulsating node and plant it on the ground!"), null, 5)
	var/obj/effect/alien/weeds/node/new_node = new node_type(xeno.loc, src, xeno)

	if(to_convert)
		for(var/cur_weed in to_convert)
			var/turf/target_turf = get_turf(cur_weed)
			qdel(cur_weed)
			if(target_turf && !target_turf.density)
				new /obj/effect/alien/weeds(target_turf, new_node)

	playsound(xeno.loc, "alien_resin_build", 25)
	if(autoplanted)
		apply_cooldown(0)
	else
		apply_cooldown()
	SEND_SIGNAL(xeno, COMSIG_XENO_PLANT_RESIN_NODE)
	return ..()

/datum/action/xeno_action/onclick/autoweeding_toggle/Destroy()
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_DEATH))
	linked_planting = null
	return ..()

///Toggles automatic weeding
/datum/action/xeno_action/onclick/autoweeding_toggle/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!istype(xeno))
		return

	if(!linked_planting)
		linked_planting = locate(/datum/action/xeno_action/onclick/plant_weeds) in xeno.actions
		if(!linked_planting)
			return

	if(auto_weeding)
		stop_autoweed(xeno)
		return

	RegisterSignal(xeno, COMSIG_MOVABLE_MOVED, PROC_REF(weed_on_move))
	RegisterSignal(xeno, COMSIG_MOB_DEATH, PROC_REF(use_ability))
	auto_weeding = TRUE
	step_count = 0
	button.icon_state = "template_active"
	to_chat(xeno, SPAN_XENONOTICE("We will now automatically plant weeds."))

	try_autoweed(xeno)

	return ..()

///signal handler for moving while autoweeding is active
/datum/action/xeno_action/onclick/autoweeding_toggle/proc/weed_on_move(mob/living/carbon/xenomorph/xeno, atom/old_loc, move_dir, forced)
	SIGNAL_HANDLER

	// apparently forced isnt really used anywhere, but just in case atp
	if(forced || !istype(xeno) || xeno.stat || HAS_TRAIT(xeno, TRAIT_ABILITY_BURROWED))
		return

	if(xeno.pulledby || xeno.buckled)
		return

	// check_state already handles these, but better return early so we dont have too much overhead
	if(xeno.resting || xeno.body_position != STANDING_UP || xeno.is_mob_incapacitated())
		return

	step_count++
	if(step_count < step_delay)
		return
	step_count = 0

	INVOKE_ASYNC(src, PROC_REF(try_autoweed), xeno)

/datum/action/xeno_action/onclick/autoweeding_toggle/proc/stop_autoweed(mob/living/carbon/xenomorph/xeno, silent = FALSE)
	SIGNAL_HANDLER

	if(!auto_weeding)
		return
	auto_weeding = FALSE

	if(xeno)
		UnregisterSignal(xeno, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_DEATH))
		if(!silent)
			to_chat(xeno, SPAN_XENONOTICE("We will no longer automatically plant weeds."))
	button.icon_state = "template_xeno"

/datum/action/xeno_action/onclick/autoweeding_toggle/proc/try_autoweed(mob/living/carbon/xenomorph/xeno)
	if(!linked_planting || !linked_planting.action_cooldown_check())
		return

	var/plasma_cost = linked_planting.plasma_cost
	if(xeno.plasma_max > 0 && (((xeno.plasma_stored - plasma_cost) / xeno.plasma_max) * 100 < 20))
		to_chat(xeno, SPAN_XENONOTICE("We will no longer continue autoweeding for our plasma is too low."))
		stop_autoweed(xeno, silent = TRUE)
		return

	var/turf/turf = xeno.loc
	if(!istype(turf) || turf.density || turf.is_weedable < FULLY_WEEDABLE)
		return

	if(locate(/obj/effect/alien/weeds/node) in turf)
		return

	// if we are already standing on weeds, don't bother
	var/obj/effect/alien/weeds/local_weeds = locate(/obj/effect/alien/weeds) in turf
	if(local_weeds && local_weeds.parent)
		return

	// locate check rather than view + why would xenos care much about LOS for nodes anyway
	if(locate(/obj/effect/alien/weeds/node) in orange(node_search_range, turf))
		return

	linked_planting.use_ability(turf, autoplanted = TRUE)

/mob/living/carbon/xenomorph/lay_down()
	if(!can_heal && !resting)
		to_chat(src, SPAN_WARNING("No time to rest, must KILL!"))
		return

	if(HAS_TRAIT(src, TRAIT_ABILITY_FORTIFY))
		to_chat(src, SPAN_WARNING("We cannot rest while fortified!"))
		return

	if(HAS_TRAIT(src, TRAIT_ABILITY_BURROWED))
		to_chat(src, SPAN_WARNING("We cannot rest while burrowed!"))
		return

	if(HAS_TRAIT(src, TRAIT_ABILITY_CREST))
		to_chat(src, SPAN_WARNING("We cannot rest while our crest is down!"))
		return

	if(HAS_TRAIT(src, TRAIT_ABILITY_ENCLOSED_PLATES))
		to_chat(src, SPAN_WARNING("We cannot rest when we are encased in plates!"))
		return

	return ..()

/mob/living/carbon/xenomorph/set_lying_down()
	if(selected_ability?.ability_uses_acid_overlay)
		overlays -= acid_overlay

	return ..()

/mob/living/carbon/xenomorph/get_up()
	if(selected_ability?.ability_uses_acid_overlay)
		overlays |= acid_overlay

	return ..()

/datum/action/xeno_action/onclick/xeno_resting/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	xeno.lay_down()
	button.icon_state = xeno.resting ? "template_active" : "template_xeno"
	return ..()

// Shift spits
/datum/action/xeno_action/onclick/shift_spits/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	XENO_ACTION_CHECK(xeno)
	for(var/i in 1 to length(xeno.caste.spit_types))
		if(xeno.ammo == GLOB.ammo_list[xeno.caste.spit_types[i]])
			if(i == length(xeno.caste.spit_types))
				xeno.ammo = GLOB.ammo_list[xeno.caste.spit_types[1]]
			else
				xeno.ammo = GLOB.ammo_list[xeno.caste.spit_types[i+1]]
			break
	to_chat(xeno, SPAN_NOTICE("We will now spit [xeno.ammo.name] ([xeno.ammo.spit_cost] plasma)."))
	button.overlays.Cut()
	button.overlays += image('icons/mob/hud/actions_xeno.dmi', button, "shift_spit_[xeno.ammo.icon_state]")
	return ..()

/datum/action/xeno_action/onclick/release_haul/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner

	XENO_ACTION_CHECK(xeno)

	if(!isturf(xeno.loc))
		to_chat(xeno, SPAN_WARNING("We cannot put them down here."))
		return

	xeno.release_haul(TRUE)

	return ..()

/datum/action/xeno_action/onclick/release_haul/can_use_action()
	return TRUE //we should always be able to do this

/datum/action/xeno_action/onclick/choose_resin/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner

	XENO_ACTION_CHECK(xeno)
	tgui_interact(xeno)
	return ..()

/datum/action/xeno_action/onclick/choose_resin/ui_assets(mob/user)
	return list(
		get_asset_datum(/datum/asset/spritesheet/choose_resin),
	)

/datum/action/xeno_action/onclick/choose_resin/ui_static_data(mob/user)
	var/mob/living/carbon/xenomorph/xeno = user
	if(!istype(xeno))
		return

	. = list()

	var/list/constructions = list()
	for(var/type in xeno.resin_build_order)
		var/list/entry = list()
		var/datum/resin_construction/resin_const = GLOB.resin_constructions_list[type]

		entry["name"] = resin_const.name
		entry["desc"] = resin_const.desc
		entry["image"] = replacetext(resin_const.construction_name, " ", "-")
		entry["plasma_cost"] = resin_const.cost
		entry["max_per_xeno"] = resin_const.max_per_xeno
		entry["id"] = "[type]"
		constructions += list(entry)

	.["constructions"] = constructions

/datum/action/xeno_action/onclick/choose_resin/ui_data(mob/user)
	var/mob/living/carbon/xenomorph/xeno = user
	if(!istype(xeno))
		return

	. = list()
	.["selected_resin"] = xeno.selected_resin
	.["nodes"] = length(xeno.current_building_nodes) ? length(xeno.current_building_nodes) : 0
	.["structures"] = length(xeno.built_structures)

/datum/action/xeno_action/onclick/choose_resin/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ChooseResin", "Choose Resin")
		ui.set_autoupdate(FALSE)
		ui.open()
		RegisterSignal(owner, list(COMSIG_XENO_BUILDING_NODE_CLEARED, COMSIG_XENO_BUILDING_NODE_DESTROYED, COMSIG_XENO_CREATE_BUILDING_NODE, COMSIG_XENO_FINISH_BUILDING), PROC_REF(refresh_ui_if_open), ui)

/datum/action/xeno_action/onclick/choose_resin/proc/refresh_ui_if_open(mob/user)
	SIGNAL_HANDLER

	var/datum/tgui/ui = SStgui.get_open_ui(user, src, "ChooseResin")

	if(!ui)
		return

	ui = SStgui.try_update_ui(user, src, ui)

/datum/action/xeno_action/onclick/choose_resin/Destroy()
	SStgui.close_uis(src)
	UnregisterSignal(owner, list(COMSIG_XENO_BUILDING_NODE_CLEARED, COMSIG_XENO_BUILDING_NODE_DESTROYED, COMSIG_XENO_CREATE_BUILDING_NODE, COMSIG_XENO_FINISH_BUILDING))
	return ..()

/datum/action/xeno_action/onclick/choose_resin/ui_state(mob/user)
	return GLOB.always_state

/datum/action/xeno_action/onclick/choose_resin/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/mob/living/carbon/xenomorph/xeno = usr
	if(!istype(xeno))
		return

	switch(action)
		if("choose_resin")
			var/selected_type = text2path(params["type"])
			if(!(selected_type in xeno.resin_build_order))
				return
			//update the button's overlay with new choice
			update_button_icon(selected_type, to_chat=TRUE)
			xeno.selected_resin = selected_type
			. = TRUE
		if("clear_nodes")
			if(length(xeno.current_building_nodes))
				to_chat(xeno, SPAN_XENONOTICE("We clear [length(xeno.current_building_nodes)] psychic marks from our mind."))
				QDEL_NULL_LIST(xeno.current_building_nodes)
			. = TRUE
		if("clear_structures")
			xeno.clear_built_structures()
			. = TRUE
		if("refresh_ui")
			. = TRUE

/datum/action/xeno_action/onclick/choose_resin/update_button_icon(selected_type, to_chat = FALSE)
	. = ..()
	if(!selected_type)
		return
	var/datum/resin_construction/resin_construction = GLOB.resin_constructions_list[selected_type]
	if(to_chat)
		to_chat(usr, SPAN_NOTICE("We will now build <b>[resin_construction.construction_name]\s</b> when secreting resin."))
	button.overlays.Cut()
	button.overlays += image('icons/mob/hud/xeno_building.dmi', button, resin_construction.construction_name)

// Resin
/datum/action/xeno_action/activable/secrete_resin/use_ability(atom/target_atom)
	if(!..())
		return FALSE
	var/mob/living/carbon/xenomorph/xeno_owner = owner
	if(isstorage(target_atom.loc))
		return FALSE
	if(xeno_owner.contains(target_atom))
		return FALSE
	if(istype(target_atom, /atom/movable/screen))
		return FALSE
	if(!SSmapping.same_z_map(target_atom.z, xeno_owner.z))
		to_chat(owner, SPAN_XENOWARNING("This area is too far away to affect!"))
		return
	apply_cooldown()
	switch(xeno_owner.build_resin(target_atom, null, thick, make_message, plasma_cost != 0, build_speed_mod))
		if(SECRETE_RESIN_INTERRUPT)
			apply_interrupt_penalty()
			return FALSE
		if(SECRETE_RESIN_FAIL)
			if(xeno_cooldown)
				apply_cooldown_override(xeno_cooldown_fail)
			return FALSE
		if(SECRETE_RESIN_SUCCESS) // Try to fill nearby nodes after building.
			var/obj/effect/fill_spot/spot_nearby = locate() in get_turf(owner)
			if(spot_nearby)
				spot_nearby.try_fill_node(xeno_owner)
	return TRUE

/datum/action/xeno_action/activable/secrete_resin/proc/apply_interrupt_penalty()
	if(!xeno_cooldown && !xeno_cooldown_interrupt_penalty)
		return
	to_chat(owner, SPAN_XENOWARNING("Our ability to secrete resin is disrupted by the sudden interruption!"))
	apply_cooldown_override(xeno_cooldown + xeno_cooldown_interrupt_penalty)

/datum/action/xeno_action/activable/secrete_resin/life_tick()
	. = ..()
	if(owner.action_busy)
		return
	if(!action_cooldown_check())
		return
	var/obj/effect/fill_spot/fill_spot = locate() in get_turf(owner)
	if(!fill_spot)
		return
	fill_spot.try_fill_node(owner)

// leader Marker

/datum/action/xeno_action/activable/info_marker/use_ability(atom/target_atom, mods)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!..())
		return FALSE

	if(mods[CLICK_CATCHER])
		return

	XENO_ACTION_CHECK_TRUE(xeno)

	if(ismob(target_atom)) //anticheese : if they click a mob, it will cancel.
		to_chat(xeno, SPAN_XENOWARNING("We can't place resin markers on living things!"))
		return FALSE //this is because xenos have thermal vision and can see mobs through walls - which would negate not being able to place them through walls

	if(isstorage(target_atom.loc) || xeno.contains(target_atom) || istype(target_atom, /atom/movable/screen))
		return FALSE
	var/turf/target_turf = get_turf(target_atom)

	if(!SSmapping.same_z_map(xeno.loc.z, target_turf.loc.z))
		to_chat(xeno, SPAN_XENOWARNING("Our mind cannot reach that far."))
		return

	if(!xeno.hive.living_xeno_queen || !SSmapping.same_z_map(xeno.hive.living_xeno_queen.z, xeno.z))
		to_chat(xeno, SPAN_XENOWARNING("Our psychic link is gone, the Queen is either dead or too far away!"))
		return

	var/turf/view_origin = get_turf(xeno.client ? xeno.client.get_eye() : xeno)
	var/fog_z = min(view_origin.z, target_turf.z)
	for(var/turf/path_turf as anything in get_line(view_origin, target_turf, include_start_atom = FALSE))
		if(IS_OPAQUE_TURF(path_turf) || (locate(/obj/structure/blocker/fog) in locate(path_turf.x, path_turf.y, fog_z)))
			to_chat(xeno, SPAN_XENOWARNING("We cannot see that location clearly enough to mark it."))
			return FALSE

	var/tally = 0

	for(var/obj/effect/alien/resin/marker/target_marker in xeno.hive.resin_marks)
		if(target_marker.createdby == xeno.nicknumber)
			tally++
	if(tally >= max_markers)
		to_chat(xeno, SPAN_XENOWARNING("We have reached the maximum number of resin marks."))
		var/list/promptlist = list("Yes", "No")
		var/obj/effect/alien/resin/marker/old_marker = null
		var/promptuser = null
		for(var/i=1, i<=length(xeno.hive.resin_marks))
			old_marker = xeno.hive.resin_marks[i]
			if(old_marker.createdby == xeno.nicknumber)
				promptuser = tgui_input_list(xeno, "Remove oldest placed mark: '[old_marker.mark_meaning.name]!'?", "Mark limit reached.", promptlist, theme="hive_status")
				break
			i++
		if(promptuser == "No")
			return
		else if(promptuser == "Yes")
			qdel(old_marker)
			if(xeno.make_marker(target_turf))
				apply_cooldown()
				return TRUE
	else if(xeno.make_marker(target_turf))
		apply_cooldown()
		return TRUE



// Destructive Acid
/datum/action/xeno_action/activable/corrosive_acid/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	xeno.corrosive_acid(target_atom, acid_type, acid_plasma_cost)
	for(var/obj/item/explosive/plastic/explosive in target_atom.contents)
		xeno.corrosive_acid(explosive,acid_type,acid_plasma_cost)
	return ..()

#define ACID_COST_LEVEL_1 70
#define ACID_COST_LEVEL_2 100
#define ACID_COST_LEVEL_3 200

/// Attempt to fill the target trap (called when xeno attacks with an empty hand)
/// Returns TRUE if the trap was filled
/mob/living/carbon/xenomorph/proc/try_fill_trap(obj/effect/alien/resin/trap/target_trap)
	if(!istype(target_trap))
		return FALSE

	if(!acid_level)
		to_chat(src, SPAN_XENONOTICE("We can't secrete any acid into [target_trap]."))
		return FALSE

	var/trap_acid_level = 0
	if(target_trap.trap_type >= RESIN_TRAP_ACID1)
		trap_acid_level = 1 + target_trap.trap_type - RESIN_TRAP_ACID1

	if(trap_acid_level >= acid_level)
		to_chat(src, SPAN_XENONOTICE("It already has good acid in."))
		return FALSE

	var/acid_cost = ACID_COST_LEVEL_1
	if(acid_level == 2)
		acid_cost = ACID_COST_LEVEL_2
	else if(acid_level == 3)
		acid_cost = ACID_COST_LEVEL_3

	if(!check_plasma(acid_cost))
		to_chat(src, SPAN_XENOWARNING("We must produce more plasma before doing this."))
		return FALSE

	to_chat(src, SPAN_XENONOTICE("We begin charging the resin trap with acid."))
	xeno_attack_delay(src)
	if(!do_after(src, 3 SECONDS, INTERRUPT_NO_NEEDHAND, BUSY_ICON_HOSTILE, src))
		return FALSE

	if(target_trap.trap_type >= RESIN_TRAP_ACID1)
		trap_acid_level = 1 + target_trap.trap_type - RESIN_TRAP_ACID1

	if(trap_acid_level >= acid_level)
		return FALSE

	if(!check_plasma(acid_cost))
		return FALSE

	use_plasma(acid_cost)

	target_trap.cause_data = create_cause_data("resin acid trap", src)
	target_trap.setup_tripwires()
	target_trap.set_state(RESIN_TRAP_ACID1 + acid_level - 1)

	playsound(target_trap, 'sound/effects/refill.ogg', 25, 1)
	visible_message(SPAN_XENOWARNING("[src] pressurises the resin trap with acid!"),
	SPAN_XENOWARNING("We pressurise the resin trap with acid!"), null, 5)
	return TRUE

#undef ACID_COST_LEVEL_1
#undef ACID_COST_LEVEL_2
#undef ACID_COST_LEVEL_3

/datum/action/xeno_action/onclick/emit_pheromones/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!istype(xeno))
		return
	xeno.emit_pheromones(emit_cost = plasma_cost)
	return ..()

/mob/living/carbon/xenomorph/proc/emit_pheromones(pheromone, emit_cost = 30)
	if(!check_state(TRUE))
		return
	if(!(locate(/datum/action/xeno_action/onclick/emit_pheromones) in actions))
		to_chat(src, SPAN_XENOWARNING("We are incapable of emitting pheromones!"))
		return
	if(!pheromone)
		if(current_aura)
			current_aura = null
			visible_message(SPAN_XENOWARNING("\The [src] stops emitting pheromones."),
			SPAN_XENOWARNING("We stop emitting pheromones."), null, 5)
		else
			if(!check_plasma(emit_cost))
				to_chat(src, SPAN_XENOWARNING("We do not have enough plasma!"))
				return
			if(client.prefs && client.prefs.no_radials_preference)
				pheromone = tgui_input_list(src, "Choose a pheromone", "Pheromone Menu", caste.aura_allowed + "help" + "cancel", theme="hive_status")
				if(pheromone == "help")
					to_chat(src, SPAN_NOTICE("<br>Pheromones provide a buff to all Xenos in range at the cost of some stored plasma every second, as follows:<br><B>Frenzy</B> - Increased run speed, damage and chance to knock off headhunter masks.<br><B>Warding</B> - While in critical state, increased maximum negative health and slower off weed bleedout.<br><B>Recovery</B> - Increased plasma and health regeneration.<br>"))
					return
				if(!pheromone || pheromone == "cancel" || current_aura || !check_state(TRUE)) //If they are stacking windows, disable all input
					return
			else
				var/static/list/phero_selections = list(
					"Help" = image(icon = 'icons/mob/radial.dmi', icon_state = "radial_help"),
					"Frenzy" = image(icon = 'icons/mob/radial.dmi', icon_state = "phero_frenzy"),
					"Warding" = image(icon = 'icons/mob/radial.dmi', icon_state = "phero_warding"),
					"Recovery" = image(icon = 'icons/mob/radial.dmi', icon_state = "phero_recov"),
					)
				pheromone = lowertext(show_radial_menu(src, src.client?.get_eye(), phero_selections))
				if(pheromone == "help")
					to_chat(src, SPAN_XENONOTICE("<br>Pheromones provide a buff to all Xenos in range at the cost of some stored plasma every second, as follows:<br><B>Frenzy (Red)</B> - Increased run speed, damage and chance to knock off headhunter masks.<br><B>Warding (Green)</B> - While in critical state, increased maximum negative health and slower off weed bleedout.<br><B>Recovery (Blue)</B> - Increased plasma and health regeneration.<br>"))
					return
				if(!pheromone || current_aura || !check_state(TRUE)) //If they are stacking windows, disable all input
					return
	if(pheromone)
		if(pheromone == current_aura)
			to_chat(src, SPAN_XENOWARNING("We are already emitting [pheromone] pheromones!"))
			return
		if(!check_plasma(emit_cost))
			to_chat(src, SPAN_XENOWARNING("We do not have enough plasma!"))
			return
		use_plasma(emit_cost)
		current_aura = pheromone
		visible_message(SPAN_XENOWARNING("\The [src] begins to emit strange-smelling pheromones."),
		SPAN_XENOWARNING("We begin to emit '[pheromone]' pheromones."), null, 5)
		SEND_SIGNAL(src, COMSIG_XENO_START_EMIT_PHEROMONES, pheromone)
		playsound(loc, "alien_drool", 25)

	if(isqueen(src) && hive && length(hive.xeno_leader_list) && anchored)
		for(var/mob/living/carbon/xenomorph/leader_xeno in hive.xeno_leader_list)
			leader_xeno.handle_xeno_leader_pheromones()

/// Show takeoff smoke on the first tile left during this ability's launch.
/datum/action/xeno_action/proc/launch_with_dash_smoke(atom/target, range, speed, atom/thrower, launch_type = NORMAL_LAUNCH, pass_flags = NO_FLAGS, list/end_throw_callbacks, list/collision_callbacks, tracking = FALSE)
	var/mob/living/carbon/xenomorph/xeno = owner
	register_launch_effects(xeno)
	xeno.throw_atom(target, range, speed, thrower, launch_type = launch_type, pass_flags = pass_flags, end_throw_callbacks = end_throw_callbacks, collision_callbacks = collision_callbacks, tracking = tracking)
	UnregisterSignal(xeno, COMSIG_MOVABLE_MOVED)

/datum/action/xeno_action/proc/register_launch_effects(mob/living/carbon/xenomorph/xeno)
	RegisterSignal(xeno, COMSIG_MOVABLE_MOVED, PROC_REF(show_dash_smoke))

/datum/action/xeno_action/proc/show_dash_smoke(mob/living/carbon/xenomorph/xeno, atom/old_loc)
	SIGNAL_HANDLER
	if(!isturf(old_loc) || old_loc == xeno.loc)
		return
	UnregisterSignal(xeno, COMSIG_MOVABLE_MOVED)
	switch(xeno.tier)
		if(1, 2)
			new /obj/effect/overlay/temp/xeno_dash_smoke(old_loc)
		if(3)
			new /obj/effect/overlay/temp/xeno_dash_smoke/large(old_loc)

/datum/action/xeno_action/activable/pounce/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner

	if(!istype(xeno))
		return

	XENO_ACTION_CHECK(xeno)

	if(!target_atom)
		return

	while(istype(target_atom, /turf/open_space))
		target_atom = SSmapping.get_turf_below(target_atom)

	if(target_atom.layer >= FLY_LAYER)//anything above that shouldn't be pounceable (hud stuff)
		return

	if(!isturf(xeno.loc))
		to_chat(xeno, SPAN_XENOWARNING("We can't [action_text] from here!"))
		return

	if(xeno.legcuffed)
		to_chat(xeno, SPAN_XENODANGER("We can't [action_text] with that thing on our leg!"))
		return

	if(!check_and_use_plasma_owner())
		return

	if(xeno.layer == XENO_HIDING_LAYER) //Xeno is currently hiding, unhide him
		var/datum/action/xeno_action/onclick/xenohide/hide = get_action(xeno, /datum/action/xeno_action/onclick/xenohide)
		if(hide)
			hide.post_attack()

	if(isravager(xeno))
		xeno.emote("roar")

	if(!tracks_target)
		target_atom = get_turf(target_atom)

	//everyone gets (extra) timer to pounce up
	if(target_atom.z != xeno.z)
		var/maximum_z = max(target_atom.z, xeno.z)
		var/list/turf/path = get_line(locate(xeno.x, xeno.y, maximum_z), locate(target_atom.x, target_atom.y, maximum_z))
		for(var/turf/turf_in_path in path)
			while(istype(turf_in_path, /turf/open_space))
				turf_in_path = SSmapping.get_turf_below(turf_in_path)

			if(turf_in_path.density && turf_in_path.turf_flags & TURF_HULL)
				to_chat(xeno, SPAN_WARNING("We can't jump over an object in our path."))
				return

			for(var/obj/structure/cur_obj in turf_in_path.contents)
				if(cur_obj.density && cur_obj.unslashable && cur_obj.unacidable)
					to_chat(xeno, SPAN_WARNING("We can't jump over an object in our path."))
					return

		if(!do_after(xeno, 0.5 SECONDS, INTERRUPT_NO_NEEDHAND, BUSY_ICON_HOSTILE))
			return

	if(target_atom.z != xeno.z && xeno.mob_size >= MOB_SIZE_BIG)
		if(!do_after(xeno, 2 SECONDS, INTERRUPT_ALL, BUSY_ICON_HOSTILE))
			return

	apply_cooldown()

	if(windup)
		xeno.set_face_dir(get_cardinal_dir(xeno, target_atom))
		if(!windup_interruptable)
			ADD_TRAIT(xeno, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Pounce"))
			xeno.anchored = TRUE
		pre_windup_effects()

		if(!do_after(xeno, windup_duration, INTERRUPT_NO_NEEDHAND, BUSY_ICON_HOSTILE))
			to_chat(xeno, SPAN_XENODANGER("We cancel our [action_text]!"))
			if(!windup_interruptable)
				REMOVE_TRAIT(xeno, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Pounce"))
				xeno.anchored = FALSE
			post_windup_effects(interrupted = TRUE)
			return

		if(!windup_interruptable)
			REMOVE_TRAIT(xeno, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Pounce"))
			xeno.anchored = FALSE
		post_windup_effects()

	xeno.visible_message(SPAN_XENOWARNING("[xeno] [action_text][findtext(action_text, "e", -1) || findtext(action_text, "p", -1) ? "s" : "es"] at [target_atom]!"), SPAN_XENOWARNING("We [action_text] at [target_atom]!"))

	pre_pounce_effects()
	SEND_SIGNAL(owner, COMSIG_XENO_POUNCE_STARTED, target)

	xeno.pounce_distance = get_dist(xeno, target_atom)
	if(xeno.z != target_atom.z)
		xeno.pounce_distance += 2
	launch_with_dash_smoke(target_atom, distance, throw_speed, xeno, launch_type = LOW_LAUNCH, pass_flags = pounce_pass_flags, collision_callbacks = pounce_callbacks, tracking = TRUE)
	xeno.update_icons()

	additional_effects_always()
	..()

	return TRUE

// Massive, customizable spray_acid
/datum/action/xeno_action/activable/spray_acid/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner


	if(!target_atom)
		return

	if(target_atom.layer >= FLY_LAYER)
		return

	if(!isturf(xeno.loc))
		to_chat(xeno, SPAN_XENOWARNING("We can't [action_text] from here!"))
		return

	if(xeno.action_busy)
		return

	if(activation_delay)
		XENO_ACTION_CHECK(xeno)
		if(!do_after(xeno, activation_delay_length, INTERRUPT_NO_NEEDHAND, BUSY_ICON_HOSTILE))
			to_chat(xeno, SPAN_XENOWARNING("We decide to cancel our acid spray."))
			end_cooldown()
			return

	XENO_ACTION_CHECK_USE_PLASMA(xeno)

	apply_cooldown()

	playsound(get_turf(xeno), 'sound/effects/refill.ogg', 25, 1)
	xeno.visible_message(SPAN_XENOWARNING("[xeno] vomits a flood of acid!"), SPAN_XENOWARNING("We vomit a flood of acid!"), null, 5)

	// Build our list of target turfs based on
	if(spray_type == ACID_SPRAY_LINE)
		xeno.do_acid_spray_line(get_line(xeno, target_atom, include_start_atom = FALSE), spray_effect_type, spray_distance)

	else if(spray_type == ACID_SPRAY_CONE)
		xeno.do_acid_spray_cone(get_turf(target_atom), spray_effect_type, spray_distance)

	return ..()

/datum/action/xeno_action/onclick/xenohide/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!xeno.check_state(TRUE))
		return
	XENO_ACTION_CHECK(xeno)
	if(xeno.action_busy)
		return
	if(xeno.layer != XENO_HIDING_LAYER)
		xeno.layer = XENO_HIDING_LAYER
		to_chat(xeno, SPAN_NOTICE("We are now hiding."))
		button.icon_state = "template_active"
		RegisterSignal(xeno, COMSIG_MOB_STATCHANGE, PROC_REF(unhide_on_stat))
		RegisterSignal(xeno, COMSIG_LIVING_PRE_DOAFTER, PROC_REF(unhide_on_action))
	else
		xeno.layer = initial(xeno.layer)
		to_chat(xeno, SPAN_NOTICE("We have stopped hiding."))
		button.icon_state = "template_xeno"
		UnregisterSignal(xeno, list(COMSIG_MOB_STATCHANGE, COMSIG_LIVING_PRE_DOAFTER))
	xeno.update_wounds()
	apply_cooldown()
	return ..()

/// SIGNAL_HANDLER for COMSIG_LIVING_PRE_DOAFTER
/datum/action/xeno_action/onclick/xenohide/proc/unhide_on_action(source, delay)
	SIGNAL_HANDLER
	if(delay > 0)
		post_attack()

/datum/action/xeno_action/onclick/xenohide/proc/unhide_on_stat(mob/living/carbon/xenomorph/source, new_stat, old_stat)
	SIGNAL_HANDLER
	if(!QDELETED(source) && (new_stat >= UNCONSCIOUS && old_stat <= UNCONSCIOUS))
		post_attack()

/datum/action/xeno_action/onclick/place_trap/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	XENO_ACTION_CHECK(xeno)

	if(HAS_TRAIT(xeno, TRAIT_ABILITY_BURROWED))
		return

	var/turf/turf = get_turf(xeno)
	if(!istype(turf))
		to_chat(xeno, SPAN_XENOWARNING("We can't do that here."))
		return

	var/area/area = turf.loc
	if(!area?.is_resin_allowed)
		if(!area || area.flags_area & AREA_UNWEEDABLE)
			to_chat(xeno, SPAN_XENOWARNING("We sense this is not a suitable area for creating a resin hole."))
			return
		to_chat(xeno, SPAN_XENOWARNING("It's too early to spread the hive this far."))
		return
	if(istype(area,/area/shuttle/drop1/lz1) || istype(area,/area/shuttle/drop2/lz2) || SSinterior.in_interior(owner))
		to_chat(xeno, SPAN_WARNING("We sense this is not a suitable area for creating a resin hole."))
		return

	var/obj/effect/alien/weeds/alien_weeds = turf.check_xeno_trap_placement(xeno)
	if(!alien_weeds)
		return

	if(istype(alien_weeds, /obj/effect/alien/weeds/node))
		to_chat(xeno, SPAN_NOTICE("We start uprooting the node so we can put the resin hole in its place..."))
		if(!do_after(xeno, 1 SECONDS, INTERRUPT_ALL, BUSY_ICON_GENERIC, target_atom, INTERRUPT_ALL))
			return
		if(!turf.check_xeno_trap_placement(xeno))
			return
		var/obj/effect/alien/weeds/the_replacer = new /obj/effect/alien/weeds(turf)
		the_replacer.hivenumber = xeno.hivenumber
		the_replacer.linked_hive = xeno.hive
		set_hive_data(the_replacer, xeno.hivenumber)
		qdel(alien_weeds)

	if(!xeno.check_plasma(plasma_cost))
		return

	xeno.use_plasma(plasma_cost)
	playsound(xeno.loc, "alien_resin_build", 25)
	new /obj/effect/alien/resin/trap(turf, xeno)
	to_chat(xeno, SPAN_XENONOTICE("We place a resin hole on the weeds, it still needs a sister to fill it with acid or a facehugger."))
	return ..()

/turf/proc/check_xeno_trap_placement(mob/living/carbon/xenomorph/xeno)
	if(is_weedable < FULLY_WEEDABLE || !can_xeno_build(src))
		to_chat(xeno, SPAN_XENOWARNING("We can't do that here."))
		return FALSE

	var/obj/effect/alien/weeds/alien_weeds = locate() in src
	if(!alien_weeds)
		to_chat(xeno, SPAN_XENOWARNING("We can only shape on weeds. We must find some resin before we start building!"))
		return FALSE

	if(alien_weeds.linked_hive.hivenumber != xeno.hivenumber)
		to_chat(xeno, SPAN_XENOWARNING("These weeds don't belong to our hive!"))
		return FALSE

	// This snowflake check exists because stairs specifically are indestructable, tile-covering, and cannot be moved, which allows resin holes to be
	// planted under them without any possible counterplay. In the future if resin holes stop being able to be hidden under objects, remove this check.
	if(locate(/obj/structure) in src)
		if(locate(/obj/structure/stairs) in src)
			to_chat(xeno, SPAN_XENOWARNING("We cannot make a hole on a staircase!"))
			return FALSE

		if(locate(/obj/structure/monorail) in src)
			to_chat(xeno, SPAN_XENOWARNING("We cannot make a hole on a track!"))
			return FALSE

		if(locate(/obj/structure/machinery/conveyor) in src)
			to_chat(xeno, SPAN_XENOWARNING("We cannot make a hole on a conveyor!"))
			return FALSE

		if(locate(/obj/structure/machinery/colony_floodlight) in src)
			to_chat(xeno, SPAN_XENOWARNING("We cannot make a hole on a light!"))
			return FALSE

		if(locate(/obj/structure/flora/jungle/vines) in src)
			to_chat(xeno, SPAN_XENOWARNING("We cannot make a hole under the vines!"))
			return FALSE

	if(!xeno.check_alien_construction(src, check_doors = TRUE))
		return FALSE

	if(locate(/obj/effect/alien/resin/trap) in orange(1, src)) // obj/effect/alien/resin presence is checked on turf by check_alien_construction, so we just check orange.
		to_chat(xeno, SPAN_XENOWARNING("This is too close to another resin hole!"))
		return FALSE

	if(locate(/obj/effect/alien/resin/fruit) in orange(1, src))
		to_chat(xeno, SPAN_XENOWARNING("This is too close to a fruit!"))
		return FALSE

	for(var/mob/living/body in src)
		if(body.stat == DEAD)
			to_chat(xeno, SPAN_XENOWARNING("The body is in the way!"))
			return FALSE

	return alien_weeds

#define XENO_CONSTRUCTION_USE_COST 100

/datum/action/xeno_action/activable/place_construction/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	XENO_ACTION_CHECK(xeno)

	if(isstorage(target_atom.loc) || xeno.contains(target_atom) || istype(target_atom, /atom/movable/screen))
		return FALSE

	if(!xeno.hive)
		return FALSE

	if(SSticker?.mode?.hardcore)
		to_chat(xeno, SPAN_XENOWARNING("The hive is too inexperienced to design constructions."))
		return FALSE

	//Make sure construction is unrestricted
	if(IS_NORMAL_XENO(xeno))
		if(!HAS_FLAG(xeno.hive.hive_flags, XENO_CONSTRUCTION_NORMAL))
			to_chat(xeno, SPAN_WARNING("Construction by normal sisters is currently restricted!"))
			return FALSE
	else if(IS_XENO_LEADER(xeno))
		if(!HAS_FLAG(xeno.hive.hive_flags, XENO_CONSTRUCTION_LEADERS))
			to_chat(xeno, SPAN_WARNING("Construction by leader sisters is currently restricted!"))
			return FALSE
	else if(isqueen(xeno))
		if(!HAS_FLAG(xeno.hive.hive_flags, XENO_CONSTRUCTION_QUEEN))
			to_chat(xeno, SPAN_WARNING("We are currently not allowed to designate construction!"))
			return FALSE
	else
		to_chat(xeno, SPAN_DANGER("Something went wrong!"))
		CRASH("Something went wrong determining hive_pos during place_construction!")

	var/turf/target_turf = get_turf(target_atom)

	var/area/target_area = get_area(target_turf)
	if(isnull(target_area) || !(target_area.is_resin_allowed))
		if(!target_area || target_area.flags_area & AREA_UNWEEDABLE)
			to_chat(xeno, SPAN_XENOWARNING("This area is unsuited to host the hive!"))
			return
		to_chat(xeno, SPAN_XENOWARNING("It's too early to spread the hive this far."))
		return FALSE

	if(!SSmapping.same_z_map(target_turf.z, xeno.z))
		to_chat(xeno, SPAN_XENOWARNING("This area is too far away to affect!"))
		return FALSE

	if(SSinterior.in_interior(xeno))
		to_chat(xeno, SPAN_XENOWARNING("It's too tight in here to build."))
		return FALSE

	if(!xeno.check_alien_construction(target_turf))
		return FALSE

	var/choice = XENO_STRUCTURE_CORE
	if(xeno.hive.hivecore_cooldown)
		to_chat(xeno, SPAN_WARNING("The weeds are still recovering from the death of the hive core, wait until the weeds have recovered!"))
		return FALSE
	if(xeno.hive.has_structure(XENO_STRUCTURE_CORE) || !xeno.hive.can_build_structure(XENO_STRUCTURE_CORE))
		choice = tgui_input_list(xeno, "Choose a structure to build", "Build structure", xeno.hive.hive_structure_types + "help", theme = "hive_status")
		if(!choice)
			return
		if(choice == "help")
			var/message = "Placing a construction node creates a template for special structures that can benefit the hive, which require the insertion of plasma to construct the following:<br>"
			for(var/structure_name in xeno.hive.hive_structure_types)
				var/datum/construction_template/xenomorph/structure_type = xeno.hive.hive_structure_types[structure_name]
				message += "<b>[capitalize_first_letters(structure_name)]</b> - [initial(structure_type.description)]<br>"
			to_chat(xeno, SPAN_NOTICE(message))
			return TRUE
	XENO_ACTION_CHECK_TRUE(xeno)
	// Remember when we made half the xenos have no plasma for some reason
	if(xeno.plasma_max && !xeno.check_plasma(XENO_CONSTRUCTION_USE_COST))
		return FALSE
	var/structure_type = xeno.hive.hive_structure_types[choice]
	var/datum/construction_template/xenomorph/structure_template = new structure_type()

	if(!spacecheck(xeno, target_turf, structure_template))
		// spacecheck already cleans up the template
		return FALSE

	if((choice == XENO_STRUCTURE_EGGMORPH) && locate(/obj/structure/flora/grass/tallgrass) in target_turf)
		to_chat(xeno, SPAN_WARNING("The tallgrass is preventing us from building the egg morpher!"))
		qdel(structure_template)
		return FALSE

	if(xeno.wait_for_resin_build(target_turf, xeno.can_build_instantly(target_turf) ? 0 : XENO_STRUCTURE_BUILD_TIME) != SECRETE_RESIN_SUCCESS)
		qdel(structure_template)
		return FALSE

	if(!spacecheck(xeno, target_turf, structure_template)) //doublechecking
		// spacecheck already cleans up the template
		return FALSE

	if(choice == XENO_STRUCTURE_CORE && target_area.unoviable_timer)
		to_chat(xeno, SPAN_WARNING("This area does not feel right for us to build this in."))
		qdel(structure_template)
		return FALSE

	if((choice == XENO_STRUCTURE_CORE) && isqueen(xeno) && xeno.hive.has_structure(XENO_STRUCTURE_CORE))
		if(xeno.hive.hive_location.hardcore || world.time > XENOMORPH_PRE_SETUP_CUTOFF)
			to_chat(xeno, SPAN_WARNING("We can't rebuild this structure!"))
			qdel(structure_template)
			return FALSE
		if(alert(xeno, "Are we sure that we want to move the hive and destroy the old hive core?", , "Yes", "No") != "Yes")
			qdel(structure_template)
			return FALSE
		qdel(xeno.hive.hive_location)
	else if(!xeno.hive.can_build_structure(choice))
		to_chat(xeno, SPAN_WARNING("We can't build any more [choice]s for the hive."))
		qdel(structure_template)
		return FALSE

	if(QDELETED(target_turf))
		to_chat(xeno, SPAN_WARNING("We cannot build here!"))
		qdel(structure_template)
		return FALSE

	var/queen_on_zlevel = !xeno.hive.living_xeno_queen || SSmapping.same_z_map(xeno.hive.living_xeno_queen.z, target_turf.z)
	if(!queen_on_zlevel)
		to_chat(xeno, SPAN_WARNING("Our link to the Queen is too weak here. She is on another world."))
		qdel(structure_template)
		return FALSE

	if(SSinterior.in_interior(xeno))
		to_chat(xeno, SPAN_WARNING("It's too tight in here to build."))
		qdel(structure_template)
		return FALSE

	if(target_turf.is_weedable < FULLY_WEEDABLE)
		to_chat(xeno, SPAN_WARNING("\The [target_turf] can't support a [structure_template.name]!"))
		qdel(structure_template)
		return FALSE

	var/obj/effect/alien/weeds/weeds = locate() in target_turf
	if(weeds?.block_structures >= BLOCK_SPECIAL_STRUCTURES)
		to_chat(xeno, SPAN_WARNING("\The [weeds] block the construction of any special structures!"))
		qdel(structure_template)
		return FALSE

	xeno.use_plasma(XENO_CONSTRUCTION_USE_COST)
	xeno.place_construction(target_turf, structure_template)

	return ..()

#undef XENO_CONSTRUCTION_USE_COST

// XSS Spacecheck

/datum/action/xeno_action/activable/place_construction/proc/spacecheck(mob/living/carbon/xenomorph/xeno, turf/target_turf, datum/construction_template/xenomorph/tem)
	if(QDELETED(src) || !xeno.can_build_resin(target_turf))
		qdel(tem)
		return FALSE
	if(tem.block_range)
		for(var/turf/targetted_turf in range(tem.block_range, target_turf))
			if(!xeno.check_alien_construction(targetted_turf, FALSE, TRUE, ignore_nest = TRUE))
				to_chat(xeno, SPAN_WARNING("We need more open space to build here."))
				qdel(tem)
				return FALSE
		if(!xeno.check_alien_construction(target_turf, ignore_nest = TRUE))
			to_chat(xeno, SPAN_WARNING("We need more open space to build here."))
			qdel(tem)
			return FALSE
		var/obj/effect/alien/weeds/alien_weeds = locate() in target_turf
		if(!alien_weeds || alien_weeds.weed_strength < WEED_LEVEL_HIVE || alien_weeds.linked_hive.hivenumber != xeno.hivenumber)
			to_chat(xeno, SPAN_WARNING("We can only shape on [lowertext(GLOB.hive_datum[xeno.hivenumber].prefix)]hive weeds. We must find a hive node or core before we start building!"))
			qdel(tem)
			return FALSE
		if(target_turf.density)
			qdel(tem)
			to_chat(xeno, SPAN_WARNING("We need empty space to build this."))
			return FALSE
	return TRUE

/datum/action/xeno_action/activable/xeno_spit/on_select(mob/user)
	. = ..()
	if(retarget_after_windup)
		RegisterSignal(owner, COMSIG_MOB_MOUSEDRAG, PROC_REF(change_target))
		RegisterSignal(owner, COMSIG_MOB_MOUSEDOWN, PROC_REF(on_mouse_down))

/datum/action/xeno_action/activable/xeno_spit/proc/on_mouse_down(mob/source, atom/target, turf, skin_ctl, params)
	SIGNAL_HANDLER

	var/list/mods = params2list(params)
	if(target) //in case we reclick to reaim before the mouse drag gets to registered
		new_target = target
		owner?.face_atom(new_target)
	source.click(target, mods)

/datum/action/xeno_action/activable/xeno_spit/on_deselect()
	if(retarget_after_windup)

		UnregisterSignal(owner, COMSIG_MOB_MOUSEDRAG)
		UnregisterSignal(owner, COMSIG_MOB_MOUSEDOWN)


/datum/action/xeno_action/activable/xeno_spit/proc/change_target(datum/source, atom/src_object, atom/over_object, turf/src_location, turf/over_location, src_control, over_control, params)
	SIGNAL_HANDLER
	var/possible_new_target = get_turf_on_clickcatcher(over_object, owner, params)
	if(possible_new_target)
		new_target = possible_new_target
		owner?.face_atom(new_target)

/datum/action/xeno_action/activable/xeno_spit/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	var/spit_target = aim_turf ? get_turf(target_atom) : target_atom

	if(HAS_TRAIT(xeno, TRAIT_ABILITY_BOMBARD))
		to_chat(xeno, SPAN_WARNING("We are already preparing a spit!"))
		return

	if(!isturf(xeno.loc))
		to_chat(xeno, SPAN_WARNING("We can't spit from here!"))
		return

	if(!action_cooldown_check())
		to_chat(xeno, SPAN_WARNING("We must wait for our spit glands to refill."))
		return

	var/turf/current_turf = get_turf(xeno)
	if(!current_turf)
		return

	plasma_cost = xeno.ammo.spit_cost
	XENO_ACTION_CHECK(xeno)

	if(xeno.ammo.spit_windup)
		ADD_TRAIT(xeno, TRAIT_ABILITY_BOMBARD, TRAIT_SOURCE_ABILITY("bombard"))
		if(xeno.ammo.pre_spit_warn)
			playsound(xeno.loc,"alien_drool", 55, 1)
		to_chat(xeno, SPAN_WARNING("We begin to prepare a large spit!"))
		xeno.visible_message(SPAN_WARNING("[xeno] prepares to spit a massive glob!"),
		SPAN_WARNING("We begin to spit [xeno.ammo.name]!"))
		if(!do_after(xeno, xeno.ammo.spit_windup, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_HOSTILE))
			to_chat(xeno, SPAN_XENODANGER("We decide to cancel our spit."))
			REMOVE_TRAIT(xeno, TRAIT_ABILITY_BOMBARD, TRAIT_SOURCE_ABILITY("bombard"))
			new_target = null
			return
		if(retarget_after_windup && new_target)
			spit_target = new_target
			new_target = null
	plasma_cost = xeno.ammo.spit_cost

	REMOVE_TRAIT(xeno, TRAIT_ABILITY_BOMBARD, TRAIT_SOURCE_ABILITY("bombard"))
	XENO_ACTION_CHECK_USE_PLASMA(xeno)

	xeno.visible_message(SPAN_XENOWARNING("[xeno] spits at [target_atom]!"),

	SPAN_XENOWARNING("We spit [xeno.ammo.name] at [target_atom]!") )
	playsound(xeno.loc, sound_to_play, 25, 1)

	var/obj/projectile/proj = new (current_turf, create_cause_data(xeno.ammo.name, xeno))
	proj.generate_bullet(xeno.ammo)
	proj.permutated += xeno
	proj.def_zone = xeno.get_limbzone_target()
	proj.fire_at(spit_target, xeno, xeno, xeno.ammo.max_range, xeno.ammo.shell_speed)

	SEND_SIGNAL(xeno, COMSIG_XENO_POST_SPIT)

	apply_cooldown()
	return ..()


/datum/action/xeno_action/activable/tail_stab/use_ability(atom/targetted_atom)
	var/mob/living/carbon/xenomorph/stabbing_xeno = owner
	if(HAS_TRAIT(targetted_atom, TRAIT_HAULED))
		return

	if(HAS_TRAIT(stabbing_xeno, TRAIT_ABILITY_BURROWED) || stabbing_xeno.is_ventcrawling)
		to_chat(stabbing_xeno, SPAN_XENOWARNING("We must be above ground to do this."))
		return

	if(HAS_TRAIT(stabbing_xeno, TRAIT_XENO_CANNOT_SLASH))
		to_chat(stabbing_xeno, SPAN_XENOWARNING("We cannot use our tail stab right now!"))
		return

	var/pre_result = pre_ability_act(stabbing_xeno, targetted_atom)

	if(pre_result)
		return FALSE

	XENO_ACTION_CHECK(stabbing_xeno)

	if(world.time <= stabbing_xeno.next_move)
		return FALSE

	if(stabbing_xeno.z != targetted_atom.z)
		var/turf/xeno_turf = get_turf(stabbing_xeno)
		var/turf/xeno_turf_above = SSmapping.get_turf_above(xeno_turf)
		var/turf/xeno_turf_below = SSmapping.get_turf_below(xeno_turf)
		if(xeno_turf_above?.z != targetted_atom.z && xeno_turf_below?.z != targetted_atom.z)
			return

	var/distance = get_dist(stabbing_xeno, targetted_atom)
	if(stabbing_xeno.z != targetted_atom.z)
		distance++
	if(distance > stab_range)
		return FALSE

	var/list/turf/path = get_line(stabbing_xeno, targetted_atom, include_start_atom = FALSE)
	for(var/turf/path_turf as anything in path)
		if(path_turf.density)
			to_chat(stabbing_xeno, SPAN_WARNING("There's something blocking our strike!"))
			return FALSE
		for(var/obj/path_contents in path_turf.contents)
			if(path_contents != targetted_atom && path_contents.density && !path_contents.throwpass)
				to_chat(stabbing_xeno, SPAN_WARNING("There's something blocking our strike!"))
				return FALSE

		var/atom/barrier = path_turf.handle_barriers(stabbing_xeno, null, (PASS_MOB_THRU_XENO|PASS_OVER_THROW_MOB|PASS_TYPE_CRAWLER))
		if(barrier != path_turf)
			var/tail_stab_cooldown_multiplier = barrier.handle_tail_stab(stabbing_xeno, blunt_stab)
			if(!tail_stab_cooldown_multiplier)
				to_chat(stabbing_xeno, SPAN_WARNING("There's something blocking our strike!"))
			else
				apply_cooldown(cooldown_modifier = tail_stab_cooldown_multiplier)
				xeno_attack_delay(stabbing_xeno)
			return FALSE

	var/tail_stab_cooldown_multiplier = targetted_atom.handle_tail_stab(stabbing_xeno, blunt_stab)
	if(tail_stab_cooldown_multiplier)
		stabbing_xeno.animation_attack_on(targetted_atom)
		apply_cooldown(cooldown_modifier = tail_stab_cooldown_multiplier)
		xeno_attack_delay(stabbing_xeno)
		return ..()

	if(!isxeno_human(targetted_atom))
		stabbing_xeno.visible_message(SPAN_XENOWARNING("\The [stabbing_xeno] swipes their tail through the air!"), SPAN_XENOWARNING("We swipe our tail through the air!"))
		apply_cooldown(cooldown_modifier = 0.1)
		xeno_attack_delay(stabbing_xeno)
		playsound(stabbing_xeno, "alien_tail_swipe", 50, TRUE)
		return FALSE

	if(stabbing_xeno.can_not_harm(targetted_atom))
		return FALSE

	var/mob/living/carbon/target_carbon = targetted_atom

	if(target_carbon.stat == DEAD || HAS_TRAIT(target_carbon, TRAIT_NESTED))
		return FALSE

	var/obj/limb/limb = target_carbon.get_limb(check_zone(stabbing_xeno.zone_selected))
	if(ishuman(target_carbon) && (!limb || (limb.status & LIMB_DESTROYED)))
		to_chat(stabbing_xeno, (SPAN_WARNING("What [limb.display_name]?")))
		return FALSE

	XENO_ACTION_CHECK_USE_PLASMA(stabbing_xeno)

	var/result = ability_act(stabbing_xeno, target_carbon, limb)

	apply_cooldown()
	xeno_attack_delay(stabbing_xeno)
	..()
	return result

/datum/action/xeno_action/activable/tail_stab/proc/pre_ability_act(mob/living/carbon/xenomorph/stabbing_xeno, atom/targetted_atom)
	return

/// This proc plays a tail stab 'animation' by changing the xenomorph's direction, and resets the xenomorph's direction after a short delay.
/mob/living/carbon/xenomorph/proc/tail_stab_animation(target, blunt = FALSE)
	// This is the direction the xenomorph is reset to afterwards.
	var/last_dir = dir
	/// Direction var to make the tail stab look cool and immersive.
	var/stab_direction

	if(blunt)
		// The xeno smashes the target with their tail, moving it to the side and thus their direction as well.
		stab_direction = turn(get_dir(src, target), pick(90, -90))
	else
		// The xeno flips around for a second to impale the target with their tail. These look awsome.
		stab_direction = turn(get_dir(src, target), 180)

	if(last_dir != stab_direction)
		setDir(stab_direction)
		addtimer(CALLBACK(src, PROC_REF(reset_direction), last_dir, dir), 0.5 SECONDS)

/// Reset the xenomorph's direction after the tail stab 'animation', unless they've moved since then
/mob/living/carbon/xenomorph/proc/reset_direction(last_dir, new_dir)
	if(new_dir == dir)
		setDir(last_dir)

/datum/action/xeno_action/activable/tail_stab/proc/ability_act(mob/living/carbon/xenomorph/stabbing_xeno, mob/living/carbon/target_carbon, obj/limb/limb, apply_behavior_delagate = TRUE)

	target_carbon.last_damage_data = create_cause_data(initial(stabbing_xeno.caste_type), stabbing_xeno)

	var/stab_overlay

	if(blunt_stab)
		stabbing_xeno.visible_message(SPAN_XENOWARNING("\The [stabbing_xeno] swipes its tail into [target_carbon]'s [limb ? limb.display_name : "chest"], bashing it!"), SPAN_XENOWARNING("We swipe our tail into [target_carbon]'s [limb? limb.display_name : "chest"], bashing it!"))
		if(prob(1))
			playsound(target_carbon, 'sound/effects/comical_bonk.ogg', 50, TRUE)
		else
			playsound(target_carbon, "punch", 50, TRUE)
		stab_overlay = "slam"
	else
		stabbing_xeno.visible_message(SPAN_XENOWARNING("\The [stabbing_xeno] skewers [target_carbon] through the [limb ? limb.display_name : "chest"] with its razor sharp tail!"), SPAN_XENOWARNING("We skewer [target_carbon] through the [limb? limb.display_name : "chest"] with our razor sharp tail!"))
		playsound(target_carbon, "alien_bite", 50, TRUE)
		stab_overlay = "tail"
	log_attack("[key_name(stabbing_xeno)] tailstabbed [key_name(target_carbon)] at [get_area_name(stabbing_xeno)]")
	target_carbon.attack_log += text("\[[time_stamp()]\] <font color='orange'>was tailstabbed by [key_name(stabbing_xeno)]</font>")
	stabbing_xeno.attack_log += text("\[[time_stamp()]\] <font color='red'>tailstabbed [key_name(target_carbon)]</font>")

	stabbing_xeno.tail_stab_animation(target_carbon, blunt_stab)
	stabbing_xeno.animation_attack_on(target_carbon)
	if(stabbing_xeno.behavior_delegate && apply_behavior_delagate)
		stab_overlay = stabbing_xeno.behavior_delegate.get_tail_strike_icon_state(stab_overlay)
	stabbing_xeno.flick_attack_overlay(target_carbon, stab_overlay)

	var/damage = (stabbing_xeno.melee_damage_upper + stabbing_xeno.frenzy_aura * FRENZY_DAMAGE_MULTIPLIER) * damage_multiplier

	if(stabbing_xeno.behavior_delegate && apply_behavior_delagate)
		stabbing_xeno.behavior_delegate.melee_attack_additional_effects_target(target_carbon)
		stabbing_xeno.behavior_delegate.melee_attack_additional_effects_self()
		damage = stabbing_xeno.behavior_delegate.melee_attack_modify_damage(damage, target_carbon)

	target_carbon.apply_armoured_damage(get_xeno_damage_slash(target_carbon, damage), ARMOR_MELEE, BRUTE, limb ? limb.name : "chest")
	if(stabbing_xeno.mob_size >= MOB_SIZE_BIG)
		target_carbon.apply_effect(3, DAZE)
	else if(stabbing_xeno.mob_size == MOB_SIZE_XENO)
		target_carbon.apply_effect(1, DAZE)
	shake_camera(target_carbon, 2, 1)

	target_carbon.handle_blood_splatter(get_dir(owner.loc, target_carbon.loc))
	return target_carbon

/datum/action/xeno_action/activable/headbite/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner

	if(!iscarbon(target_atom))
		return

	var/mob/living/carbon/target_carbon = target_atom

	XENO_ACTION_CHECK(xeno)

	if(xeno.can_not_harm(target_carbon))
		return

	if(target_carbon.stat == DEAD)
		to_chat(xeno, SPAN_XENODANGER("They are already dead!"))
		return

	if(!xeno.Adjacent(target_carbon) || (!HAS_TRAIT(target_carbon, TRAIT_KNOCKEDOUT) && target_carbon.stat != UNCONSCIOUS))
		to_chat(xeno, SPAN_XENOHIGHDANGER("We can only headbite an unconscious, adjacent target!"))
		return

	if(xeno.action_busy)
		return

	if(is_protected_host(xeno, target_carbon))
		return

	xeno.visible_message(SPAN_DANGER("[xeno] grabs [target_carbon]’s head aggressively and opens their mouth..."),
	SPAN_XENOWARNING("We grab [target_carbon]’s head aggressively and open our mouth..."))

	if(!do_after(xeno, bite_time, INTERRUPT_NO_NEEDHAND, BUSY_ICON_HOSTILE, numticks = 2))
		return

	if(!xeno.Adjacent(target_carbon))
		to_chat(xeno, SPAN_XENOHIGHDANGER("We missed! Our target moved before we could finish headbiting them!"))
		return

	if(target_carbon.stat == DEAD)
		to_chat(xeno, SPAN_XENODANGER("They died before we could finish headbiting them!"))
		return
	// A facehugger can attach or finish implanting during the wind up.
	if(is_protected_host(xeno, target_carbon))
		return

	finish_headbite(xeno, target_carbon)
	xeno.flick_attack_overlay(target_carbon, "headbite")
	xeno.animation_attack_on(target_carbon, pixel_offset = 16)
	apply_cooldown()
	return ..()

/datum/action/xeno_action/activable/headbite/proc/is_protected_host(mob/living/carbon/xenomorph/xeno, mob/living/carbon/target_carbon)
	var/obj/item/clothing/mask/facehugger/hugger = target_carbon.wear_mask
	if(istype(hugger) && hugger.attached && !hugger.sterile && !hugger.impregnated && hugger.stat != DEAD)
		to_chat(xeno, SPAN_WARNING("We cannot headbite this host while a facehugger is attached!"))
		return TRUE

	if(target_carbon.status_flags & XENO_HOST)
		for(var/obj/item/alien_embryo/embryo in target_carbon)
			if(HIVE_ALLIED_TO_HIVE(xeno.hivenumber, embryo.hivenumber))
				to_chat(xeno, SPAN_WARNING("We should not harm this host! It has a sister inside."))
				return TRUE
	return FALSE

/// Resolve full mask protection before either the regular bite or Vampire's execution.
/datum/action/xeno_action/activable/headbite/proc/finish_headbite(mob/living/carbon/xenomorph/xeno, mob/living/carbon/target_carbon)
	var/obj/item/clothing/mask/mask = target_carbon.wear_mask
	if(istype(mask) && mask.blocks_headbite)
		target_carbon.drop_inv_item_on_ground(mask, force = TRUE)
		xeno.visible_message(SPAN_DANGER("[xeno]'s inner jaw slams into [target_carbon]'s [mask.name], knocking it off!"),
			SPAN_XENOWARNING("We knock off [target_carbon]'s [mask.name] with our inner jaw!"))
		to_chat(target_carbon, SPAN_USERDANGER("Your [mask.name] blocks the bite and flies off!"))
		log_attack("[key_name(xeno)] knocked off [key_name(target_carbon)]'s [mask.name] with a blocked Headbite")
	else if(apply_headbite(xeno, target_carbon))
		xeno.visible_message(SPAN_DANGER("[xeno] pierces [target_carbon]'s head with its inner jaw!"),
			SPAN_XENOHIGHDANGER("We pierce [target_carbon]'s head with our inner jaw!"))
		playsound(target_carbon, 'sound/weapons/alien_bite2.ogg', 50, TRUE)
		return TRUE
	else
		xeno.visible_message(SPAN_DANGER("[target_carbon]'s helmet buckles under [xeno]'s inner jaw, blocking the bite!"),
			SPAN_XENOWARNING("[target_carbon]'s helmet blocks our inner jaw!"))
		to_chat(target_carbon, SPAN_USERDANGER("Your helmet blocks the bite!"))
	playsound(target_carbon, 'sound/effects/metalhit.ogg', 50, TRUE)
	return FALSE

/// Returns FALSE if the helmet blocked the secondary effects. The bite still deals brute damage.
/datum/action/xeno_action/activable/headbite/proc/apply_headbite(mob/living/carbon/xenomorph/xeno, mob/living/carbon/target_carbon)
	var/slash_damage = rand(xeno.melee_damage_lower, xeno.melee_damage_upper) + max(xeno.frenzy_aura, 0) * FRENZY_DAMAGE_MULTIPLIER
	var/damage = get_xeno_damage_slash(target_carbon, slash_damage) * slash_multiplier
	target_carbon.last_damage_data = create_cause_data("headbite", xeno)
	if(ishuman(target_carbon))
		var/mob/living/carbon/human/human_target = target_carbon
		var/obj/limb/head/head = human_target.get_limb("head")
		// The hit can knock the helmet off or clear grace by killing the target.
		var/obj/item/clothing/head/headgear = human_target.head
		var/brain_protected = human_target.has_headbite_grace()
		var/applied = human_target.apply_damage(damage, BRUTE, "head", skip_random_injuries = TRUE)
		if(applied && head && !(head.status & LIMB_DESTROYED))
			if(istype(headgear) && headgear.try_block_headbite(helmet_fracture_chance))
				log_attack("[key_name(xeno)] headbit [key_name(target_carbon)], denting [headgear] and blocking the skull fracture and brain damage")
				return FALSE
			if(!(head.status & LIMB_BROKEN))
				head.fracture(100)
			if(!brain_protected)
				var/new_brain_damage = human_target.adjustBrainLoss(brain_damage, silent = TRUE)
				if(new_brain_damage && human_target.stat != DEAD)
					human_target.start_headbite_grace(new_brain_damage)
	else
		target_carbon.apply_damage(damage, BRUTE, "head")
	log_attack("[key_name(xeno)] headbit [key_name(target_carbon)]")
	return TRUE
