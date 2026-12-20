
/mob/living/Login()
	if(istype(SSticker.mode, /datum/game_mode/bug_hunt) && !should_block_game_interaction(src))
		client.player_details.observer_respawn_available = FALSE

	//Mind updates
	mind_initialize() //updates the mind (or creates and initializes one if one doesn't exist)
	mind.active = 1 //indicates that the mind is currently synced with a client

	throw_alert(ALERT_MULTI_Z, /atom/movable/screen/alert/multi_z)

	..()

	// Eye blur can wear off while the client is outside the body which permanently leaves stale HUD effects
	update_eye_blur()

	GLOB.living_player_list |= src

	if(LAZYLEN(pipes_shown)) //ventcrawling, need to reapply pipe vision
		var/obj/structure/pipes/A = loc
		if(istype(A)) //a sanity check just to be safe
			remove_ventcrawl()
			update_pipe_icons(A)

	if(client?.prefs.main_cursor)
		update_cursor()
