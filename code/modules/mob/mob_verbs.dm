

/mob/verb/mode()
	set name = "Activate Held Object"
	set category = "Object"
	set src = usr

	if (usr.is_mob_incapacitated())
		return

	if(hand)
		var/obj/item/W = l_hand
		if (W)
			W.attack_self(src)
			update_inv_l_hand()
	else
		var/obj/item/W = r_hand
		if (W)
			W.attack_self(src)
			update_inv_r_hand()
	if(next_move < world.time)
		next_move = world.time + 2
	return

/mob/verb/toggle_normal_throw()
	set name = "Toggle Normal Throw"
	set category = "IC"
	set hidden = TRUE
	set src = usr

	to_chat(usr, SPAN_DANGER("This mob type cannot throw items."))
	return

/mob/verb/view_stats()
	set category = "OOC.Records"
	set name = "View Playtimes"
	set desc = "View your playtimes."
	if(!SSentity_manager.ready)
		to_chat(src, "DB is still starting up, please wait.")
		return
	if(client && client.player_entity)
		client.player_data.tgui_interact(src)

/mob/verb/toggle_high_toss()
	set name = "Toggle High Toss"
	set category = "IC"
	set hidden = TRUE
	set src = usr

	to_chat(usr, SPAN_DANGER("This mob type cannot throw items."))
	return

/mob/proc/point_to(atom/target in view())
	//set name = "Point To"
	//set category = "Object"

	if(!isturf(src.loc) || !(target in view(src)))//target is no longer visible to us
		return FALSE

	if(!target.mouse_opacity)//can't click it? can't point at it.
		return FALSE

	if(is_mob_incapacitated() || (status_flags & FAKEDEATH)) //incapacitated, can't point
		return FALSE

	var/tile = get_turf(target)
	if(!tile)
		return FALSE

	if(recently_pointed_to > world.time)
		return FALSE

	if(SEND_SIGNAL(src, COMSIG_MOB_TRY_POINT, target) & COMPONENT_OVERRIDE_POINT)
		return FALSE

	next_move = world.time + 2

	point_to_atom(target, tile)
	return TRUE

/mob/verb/memory()
	set name = "Notes"
	set category = "IC"
	if(mind)
		mind.show_memory(src)
	else
		to_chat(src, "The game appears to have misplaced your mind datum, so we can't show you your notes.")

/mob/verb/add_memory(msg as message)
	set name = "Add Note"
	set category = "IC"

	msg = copytext(msg, 1, MAX_MESSAGE_LEN)
	msg = sanitize(msg)

	if(mind)
		if(length(mind.memory) < 4000)
			mind.store_memory(msg)
		else
			message_admins("[key_name(usr)] warned for attempting to exceed mob memory limit.]", loc.x, loc.y, loc.z)
			to_chat(src, "You have exceeded the maximum memory limit. Sorry!")
	else
		to_chat(src, "The game appears to have misplaced your mind datum, so we can't show you your notes.")

/mob/proc/get_respawn_start()
	if(stat == DEAD && isliving(src) && (!ishuman(src) || (status_flags & PERMANENTLY_DEAD)))
		return timeofdeath
	return respawn_start

/mob/proc/inherit_respawn_timer(mob/previous)
	started_as_observer = previous?.started_as_observer
	respawn_start = previous?.get_respawn_start()
	if(!isnull(respawn_start))
		return

	var/mob/body = previous?.respawn_body || previous
	if(!SSticker.mode?.respawn_delay || !ishuman(body) || QDELETED(body) || istype(body, /mob/living/carbon/human/dummy) || HAS_TRAIT(body, TRAIT_NESTED))
		respawn_start = world.time
		return

	respawn_body = body
	RegisterSignal(body, list(COMSIG_MOB_NESTED, COMSIG_HUMAN_SET_UNDEFIBBABLE, COMSIG_PARENT_PREQDELETED), PROC_REF(start_respawn_timer))

/mob/proc/start_respawn_timer(mob/living/carbon/human/body)
	SIGNAL_HANDLER
	UnregisterSignal(body, list(COMSIG_MOB_NESTED, COMSIG_HUMAN_SET_UNDEFIBBABLE, COMSIG_PARENT_PREQDELETED))
	respawn_body = null
	respawn_start = body.get_respawn_start() || world.time

/mob/proc/has_used_human_respawn()
	var/datum/player_details/player = GLOB.player_details[persistent_ckey]
	return player?.human_spawns > 1

/mob/proc/is_human_respawn_blocked()
	return has_used_human_respawn() && !check_client_rights(client, R_ADMIN, show_msg = FALSE)

/mob/proc/can_return_from_observing()
	if(!isnewplayer(src) && !started_as_observer)
		return FALSE
	var/datum/player_details/player = GLOB.player_details[persistent_ckey]
	if(!player?.observer_respawn_available || player.human_spawns)
		return FALSE
	return SSticker?.mode ? istype(SSticker.mode, /datum/game_mode/bug_hunt) : GLOB.master_mode == GAMEMODE_BUG_HUNT

/mob/proc/get_respawn_time_left()
	if(can_return_from_observing() || check_client_rights(client, R_ADMIN, show_msg = FALSE))
		return 0
	if(!SSticker.mode?.respawn_delay)
		return CONFIG_GET(flag/respawn) ? 0 : null
	var/start = get_respawn_start()
	if(isnull(start))
		return null
	return max(0, start + SSticker.mode.respawn_delay - world.time)

/mob/proc/can_respawn()
	if(stat != DEAD || isnewplayer(src))
		to_chat(src, SPAN_NOTICE("You must be dead to respawn."))
		return FALSE
	if(is_human_respawn_blocked())
		to_chat(src, SPAN_NOTICE("You've already used your one human respawn this round."))
		return FALSE

	var/time_left = get_respawn_time_left()
	if(isnull(time_left))
		if(SSticker.mode?.respawn_delay)
			to_chat(src, SPAN_NOTICE("Your respawn timer starts when you're nested or die permanently."))
		else
			to_chat(src, SPAN_NOTICE("Respawn is disabled."))
		return FALSE
	if(time_left > 0)
		to_chat(src, SPAN_NOTICE("You can respawn in [DisplayTimeText(time_left)]."))
		return FALSE
	return TRUE

/mob/verb/abandon_mob()
	set name = "Respawn"
	set category = "OOC"

	if(!can_respawn())
		return

	var/prompt = "Are you sure you want to respawn?"
	if(has_used_human_respawn())
		prompt = "You've already used your human respawn. This is an unsanctioned admin respawn. Continue?"
	if(tgui_alert(src, prompt, "Respawn", list("Yes", "No")) != "Yes")
		return
	if(!client || !can_respawn())
		return

	log_game("[name]/[key] used abandon mob.")

	if(can_return_from_observing())
		client.player_details.observer_respawn_available = FALSE
		send_to_lobby()
		return

	to_chat(src, SPAN_NOTICE("<B>Make sure to play a different character, and please roleplay correctly!</B>"))

	var/mob/new_player/lobby_player = new()
	lobby_player.key = key
	lobby_player.client?.change_view(GLOB.world_view_size)

/mob/dead/observer/verb/observe()
	set name = "Observe"
	set category = "Ghost"

	reset_perspective(null)

	var/mob/target = tgui_input_list(usr, "Please select a human mob:", "Observe", GLOB.human_mob_list)
	if(!target)
		return

	do_observe(target)

/mob/verb/cancel_camera()
	set name = "Cancel Camera View"
	set category = "Object"
	reset_view(null)
	unset_interaction()
	if(istype(src, /mob/living))
		var/mob/living/M = src
		if(M.cameraFollow)
			M.cameraFollow = null

/mob/verb/eastface()
	set hidden = TRUE
	return face_dir(EAST)

/mob/verb/westface()
	set hidden = TRUE
	return face_dir(WEST)

/mob/verb/northface()
	set hidden = TRUE
	return face_dir(NORTH)

/mob/verb/southface()
	set hidden = TRUE
	return face_dir(SOUTH)


/mob/verb/northfaceperm()
	set hidden = TRUE
	set_face_dir(NORTH)

/mob/verb/southfaceperm()
	set hidden = TRUE
	set_face_dir(SOUTH)

/mob/verb/eastfaceperm()
	set hidden = TRUE
	set_face_dir(EAST)

/mob/verb/westfaceperm()
	set hidden = TRUE
	set_face_dir(WEST)



/mob/verb/stop_pulling()

	set name = "Stop Pulling"
	set category = "IC"

	if(pulling)
		REMOVE_TRAIT(pulling, TRAIT_FLOORED, CHOKEHOLD_TRAIT)
		REMOVE_TRAIT(pulling, TRAIT_CARRIED, TRAIT_SOURCE_CARRY)
		var/mob/M = pulling
		if(pulling.pulledby == src)
			pulling.pulledby = null
		pulling = null

		grab_level = 0
		if(client)
			client.recalculate_move_delay()
			// When you stop pulling a mob after you move a tile with it your next movement will still include
			// the grab delay so we have to fix it here (we love code)
			client.next_movement = world.time + client.move_delay
		if(hud_used && hud_used.pull_icon)
			hud_used.pull_icon.icon_state = "pull0"
		if(istype(r_hand, /obj/item/grab))
			temp_drop_inv_item(r_hand)
		else if(istype(l_hand, /obj/item/grab))
			temp_drop_inv_item(l_hand)
		if(istype(M))
			if(M.client)
				//resist_grab uses long movement cooldown durations to prevent message spam
				//so we must undo it here so the victim can move right away
				M.client.next_movement = world.time
			M.update_transform(TRUE)

/mob/living/verb/look_up()
	set name = "Look Up"
	set category = "IC"

	if(observed_atom)
		QDEL_NULL(observed_atom)
		return

	if(!client)
		return

	if(istype(client.get_eye(), /mob/hologram))
		var/mob/hologram/eye = client.get_eye()
		eye.change_level()
		return

	if(client.view != world.view)
		to_chat(src, SPAN_WARNING("You cannot look up while zoomed!"))
		return

	if(HAS_TRAIT(src, TRAIT_ABILITY_BURROWED))
		to_chat(src, SPAN_WARNING("We cannot look up here, we are burrowed!"))
		return

	if(!isturf(loc))
		to_chat(src, SPAN_WARNING("You cannot look up here."))
		return

	var/turf/above = SSmapping.get_turf_above(loc)
	if(!isturf(above))
		to_chat(src, SPAN_WARNING("You cannot look up here."))
		return

	if(!istransparentturf(above))
		to_chat(src, SPAN_WARNING("You cannot look up here."))
		return

	var/mob/hologram/look_up/observed_hologram = new(above, src)
	observed_hologram.invisibility = null
	observed_hologram.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	observed_hologram.alpha = 127
	observed_hologram.lighting_alpha = 127

	observed_atom = observed_hologram
