/mob/living/carbon/xenomorph/Login()
	if(disconnect_gib_timer)
		deltimer(disconnect_gib_timer)
		disconnect_gib_timer = null
	..()
	if(client)
		set_lighting_alpha_from_prefs(client)
		if(client.player_data)
			generate_name()
	if(SSticker.mode)
		SSticker.mode.xenomorphs |= mind
	if(selected_ability)
		set_selected_ability(null)

/mob/living/carbon/xenomorph/Logout()
	if(istype(SSticker.mode, /datum/game_mode/bug_hunt) && gib_on_ghost && key && stat != DEAD && !QDELETED(src))
		disconnect_gib_timer = addtimer(CALLBACK(src, PROC_REF(gib_if_disconnected)), 30 SECONDS, TIMER_STOPPABLE)
	return ..()

/mob/living/carbon/xenomorph/proc/gib_if_disconnected()
	disconnect_gib_timer = null
	if(!client && key && !aghosted && stat != DEAD)
		gib()
