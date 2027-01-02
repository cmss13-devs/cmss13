/mob/living/carbon/xenomorph/say(message)
	var/verb = "says"
	var/message_range = GLOB.world_view_size

	if(client?.prefs?.muted & MUTE_IC)
		to_chat(src, SPAN_WARNING("You cannot speak in IC (Muted)."))
		return

	message = trim(strip_html(message))

	if(stat == DEAD)
		return say_dead(message)

	if(stat == UNCONSCIOUS)
		return //Unconscious? Nope.

	var/prefix = copytext(message, 1, 2)
	if(prefix == "*")
		if(!findtext(message, "*", 2)) //Second asterisk means it is markup for *bold*, not an *emote.
			return emote(lowertext(copytext(message, 2)), intentional = TRUE)

	var/hivemind_speak = FALSE

	if(prefix == ";")
		message = capitalize(trim_left(copytext(message, 2)))
		hivemind_speak = TRUE
	else if(prefix == "." || prefix == "#" || prefix == ":" || prefix == ",")
		message = capitalize(trim_left(copytext(message, 3)))
		hivemind_speak = TRUE

	if(!message)
		return

	if(hivemind_speak && can_hivemind_speak)
		// Automatic punctuation
		if(client?.prefs?.toggle_prefs & TOGGLE_AUTOMATIC_PUNCTUATION)
			if(!(copytext(message, -1) in ENDING_PUNCT))
				message += "."

		hivemind_talk(message)
		return

	var/datum/language/speaking = parse_language(message)
	if(speaking)
		verb = speaking.speech_verb
		message = capitalize(trim_left(copytext(message, 3)))
	else
		speaking = get_default_language()
		verb = speaking.speech_verb
		message = capitalize(trim_left(strip_language(message)))

	if(language_flags[speaking.name] & LANGUAGE_HEAR_ONLY)
		speaking = get_default_language()

	// Xenomorphs can lisp too. :) Only if they're not speaking in hivemind.
	if((!(speaking.flags & HIVEMIND) || !can_hivemind_speak) && HAS_TRAIT(src, TRAIT_LISPING))
		var/old_message = message
		message = lisp_replace(message)
		if(old_message != message)
			verb = "lisps"

	if(!message)
		return

	// Automatic punctuation
	if(client?.prefs?.toggle_prefs & TOGGLE_AUTOMATIC_PUNCTUATION)
		if(!(copytext(message, -1) in ENDING_PUNCT))
			message += "."
	if((speaking.flags & HIVEMIND) && can_hivemind_speak)
		hivemind_talk(message)
		return

	if(speaking_noise)
		playsound(loc, speaking_noise, 25, 1)
	..(message, speaking, verb, null, null, message_range, null)

/mob/living/carbon/xenomorph/say_understands(mob/other, datum/language/speaking = null)
	if(isxeno(other))
		return TRUE
	return ..()


//General proc for hivemind. Lame, but effective.
/mob/living/carbon/xenomorph/proc/hivemind_talk(message)
	if(HAS_TRAIT(src, TRAIT_HIVEMIND_INTERFERENCE))
		to_chat(src, SPAN_WARNING("Your psychic connection has been temporarily disabled!"))
		return

	if(SEND_SIGNAL(src, COMSIG_XENO_TRY_HIVEMIND_TALK, message) & COMPONENT_OVERRIDE_HIVEMIND_TALK)
		return

	hivemind_broadcast(message, hive)

/mob/living/carbon/proc/hivemind_broadcast(message, datum/hive_status/hive)
	if(!message || stat || !hive)
		return

	if(!hive.living_xeno_queen && !SSticker?.mode?.hardcore && !hive.allow_no_queen_actions && SSticker.mode.evolution_ovipositor_threshold)
		to_chat(src, SPAN_WARNING("There is no Queen. You are alone."))
		return

	if(!filter_message(src, message))
		return

	log_hivemind("[key_name(src)] : [message] (AREA: [get_area_name(loc)])")

	var/mob/living/carbon/xenomorph/xeno_speaker = src
	var/queen_message = isqueen(src) || hive.leading_cult_sl == src
	var/leader_message = !queen_message && istype(xeno_speaker) && IS_XENO_LEADER(xeno_speaker)
	var/speaker_name = leader_message ? "Leader [name]" : name
	var/hive_style = "xeno"
	if(queen_message)
		hive_style = "xenoqueen"
	else if(leader_message)
		hive_style = "xenoleader"
	var/overwatch_target = XENO_OVERWATCH_TARGET_HREF
	var/overwatch_src = XENO_OVERWATCH_SRC_HREF
	var/transmission = on_screen_chat_transmission("Hivemind", speaker_name, message, hive_style)
	var/watch_transmission
	if(istype(xeno_speaker) && !should_block_game_interaction(src))
		watch_transmission = on_screen_chat_transmission("Hivemind", speaker_name, message, hive_style, watch_target = REF(src))

	for(var/mob/listener as anything in GLOB.player_list)
		if(QDELETED(listener) || !listener.client)
			continue

		var/links = ""
		var/recipient_transmission = transmission
		if(isobserver(listener))
			if(!(listener.client.prefs?.toggles_chat & CHAT_GHOSTHIVEMIND))
				continue
			links = "(<a href='byond://?src=\ref[listener];track=\ref[src]'>F</a>)"
			if(isqueen(src))
				var/mob/hologram/queen/queen_eye = client?.get_eye()
				if(istype(queen_eye))
					links += " (<a href='byond://?src=\ref[listener];track=\ref[queen_eye]'>E</a>)"
		else
			if(!isxeno_human(listener))
				continue
			var/mob/living/carbon/hive_member = listener
			if(!hive_member.hivenumber || hive_member.hivenumber != hive.hivenumber)
				continue
			if(watch_transmission && listener != src && isxeno(listener) && listener.stat != DEAD)
				recipient_transmission = watch_transmission
				links = " (<a href='byond://?src=\ref[listener];[overwatch_target]=\ref[src];[overwatch_src]=\ref[listener]'>watch</a>)"

		var/rendered = "<span class='[hive_style]'>Hivemind, [speaker_name][links] hisses, <span class='normal'>'[message]'</span></span>"
		if(listener.show_message(rendered, SHOW_MESSAGE_AUDIBLE))
			listener.client.on_screen_chat?.show_transmission(recipient_transmission)

