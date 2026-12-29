/client/var/inquisitive_ghost = 1
/mob/dead/observer/verb/toggle_inquisition() // warning: unexpected inquisition
	set name = "Toggle Inquisitiveness"
	set desc = "Sets whether your ghost examines everything on click by default."
	set category = "Ghost.Settings"
	if(!client)
		return
	client.inquisitive_ghost = !client.inquisitive_ghost
	if(client.inquisitive_ghost)
		to_chat(src, SPAN_NOTICE("You will now examine everything you click on."))
	else
		to_chat(src, SPAN_NOTICE("You will no longer examine things you click on."))

/mob/dead/observer/do_click(atom/A, location, params)
	. = ..()

	if(SEND_SIGNAL(src, COMSIG_OBSERVER_CLICKON, A, params) & COMSIG_MOB_CLICK_CANCELED)
		return

/mob/dead/observer/click(atom/target, list/mods)
	if(..())
		return TRUE

	if (mods[SHIFT_CLICK] && mods[MIDDLE_CLICK])
		point_to(target)
		return TRUE

	if(mods[CTRL_CLICK])
		if(istype(target, /atom/movable/screen/minimap))
			if(minimap?.minimap_displayed && target == minimap.map)
				var/turf/destination = minimap.map.turf_at_pixel(text2num(mods[ICON_X]), text2num(mods[ICON_Y]))
				if(destination)
					minimap.toggle_minimap(FALSE)
					abstract_move(destination)
			return TRUE

		if(target == src)
			if(!can_reenter_corpse || !mind || !mind.current)
				return FALSE
			if(tgui_alert(src, "Are you sure you want to re-enter your corpse?", "Confirm", list("Yes", "No")) == "Yes")
				reenter_corpse()
			return TRUE

		if(isxeno(target))
			if(isfacehugger(target) || islesserdrone(target))
				do_observe(target) // Can't offer takeover for lessers or facehuggers
				return TRUE

			//if it's a xeno and all checks are alright, we are gonna try to take their body
			if(!SSticker.mode.check_xeno_late_join(src))
				do_observe(target)
				return TRUE

			var/mob/living/carbon/xenomorph/xeno = target
			var/dead_or_ignored = xeno.stat == DEAD || should_block_game_interaction(xeno)
			if(dead_or_ignored || xeno.aghosted)
				if(dead_or_ignored)
					to_chat(src, SPAN_WARNING("You cannot join as [xeno]."))
				do_observe(xeno)
				return TRUE

			if(xeno.health <= 0)
				to_chat(src, SPAN_WARNING("You cannot join if the xenomorph is in critical condition or unconscious."))
				do_observe(xeno)
				return TRUE

			var/required_leave_time = XENO_LEAVE_TIMER
			var/required_dead_time = XENO_JOIN_DEAD_TIME
			if(islarva(xeno))
				required_leave_time = XENO_LEAVE_TIMER_LARVA
				required_dead_time = XENO_JOIN_DEAD_LARVA_TIME

			if(xeno.away_timer < required_leave_time)
				var/to_wait = required_leave_time - xeno.away_timer
				if(to_wait < 30) // don't spam for clearly non-AFK xenos
					to_chat(src, SPAN_WARNING("That player hasn't been away long enough. Please wait [to_wait] second\s longer."))
				do_observe(target)
				return TRUE

			if(!SSticker.mode.xeno_bypass_timer)
				var/deathtime = world.time - timeofdeath
				if(deathtime < required_dead_time && !bypass_time_of_death_checks)
					to_chat(src, SPAN_WARNING("You have been dead for [DisplayTimeText(deathtime)]."))
					to_chat(src, SPAN_WARNING("You must wait at least [required_dead_time / 600] minute\s before rejoining the game!"))
					do_observe(target)
					return TRUE

			if(xeno.hive)
				for(var/mob_name in xeno.hive.banished_ckeys)
					if(xeno.hive.banished_ckeys[mob_name] == ckey)
						to_chat(src, SPAN_WARNING("You are banished from the [xeno.hive], you may not rejoin unless the Queen re-admits you or dies."))
						do_observe(target)
						return TRUE

			if(tgui_alert(src, "Are you sure you want to transfer yourself into [xeno]?", "Confirm Transfer", list("Yes", "No")) != "Yes")
				do_observe(target)
				return TRUE

			if(QDELETED(xeno) || xeno.away_timer < required_leave_time || xeno.stat == DEAD || !(xeno in GLOB.living_xeno_list)) // Do it again, just in case
				to_chat(src, SPAN_WARNING("That xenomorph can no longer be controlled. Please try another."))
				return TRUE

			SSticker.mode.transfer_xeno(src, xeno)
			return TRUE

		if(ismob(target) || isVehicle(target))
			do_observe(target)
			return TRUE

		if(!istype(target, /atom/movable/screen))
			following = null
			abstract_move(get_turf(target))
			return TRUE

	if(world.time <= next_move)
		return TRUE

	next_move = world.time + 8
	// You are responsible for checking config.ghost_interaction when you override this function
	// Not all of them require checking, see below
	if(!mods[SHIFT_CLICK])
		target.attack_ghost(src)
	return FALSE

// Oh by the way this didn't work with old click code which is why clicking shit didn't spam you
/atom/proc/attack_ghost(mob/dead/observer/user)
	if(user.client && user.client.inquisitive_ghost)
		examine(user)

// ---------------------------------------
// And here are some good things for free:
// Now you can click through portals, wormholes, gateways, and teleporters while observing. -Sayu

/obj/structure/machinery/teleport/hub/attack_ghost(mob/user as mob)
	var/atom/l = loc
	var/obj/structure/machinery/computer/teleporter/com = locate(/obj/structure/machinery/computer/teleporter, locate(l.x - 2, l.y, l.z))
	if(com && com.locked)
		user.forceMove(get_turf(com.locked))

/obj/effect/portal/attack_ghost(mob/user as mob)
	if(target)
		user.forceMove(get_turf(target))

/obj/structure/ladder/attack_ghost(mob/user as mob)
	var/turf/above = get_turf(up)
	var/turf/below = get_turf(down)
	var/turf/ladder_dest
	if(above && below)
		var/direction = lowertext(show_radial_menu(user, src, direction_selection, require_near = FALSE))
		if(direction == "up")
			ladder_dest = get_turf(up)
		else if(direction == "down")
			ladder_dest = get_turf(down)
	else
		ladder_dest = above || below
	if(ladder_dest)
		user.forceMove(ladder_dest)
// -------------------------------------------
// This was supposed to be used by adminghosts
// I think it is a *terrible* idea
// but I'm leaving it here anyway
// commented out, of course.
/*
/atom/proc/attack_admin(mob/user as mob)
	if(!user || !user.client || !user.client.admin_holder)
		return
	attack_hand(user)

*/

/* This allows Observers to click on disconnected Larva and become them, but not all Larva are clickable due to hiding
/mob/living/carbon/xenomorph/larva/attack_ghost(mob/user as mob)
	if(!istype(src, /mob/living/carbon/xenomorph/larva))
		return

	// if(src.key || src.mind || !src.client.is_afk())
	if(src.client)
		return

	if(!can_mind_transfer) //away_timer is not high enough. Number below should match number in mob.dm.
		to_chat(user, "That player hasn't been away long enough. Please wait [60 - away_timer] more seconds.")
		return

	if (alert(user, "Are you sure you want to transfer yourself into this Alien Larva?", "Confirmation", "Yes", "No") == "Yes")
		src.client = user.client
		return*/
