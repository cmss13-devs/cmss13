//Lallander was here
/mob/living/carbon/human/whisper(message as text)
	var/alt_name = ""

	log_whisper("[src.name]/[src.key] : [message]")

	if (src.client)
		if (src.client.prefs.muted & MUTE_IC)
			to_chat(src, SPAN_DANGER("You cannot whisper (muted)."))
			return

		if (src.client.handle_spam_prevention(message,MUTE_IC))
			return

	if (src.stat == 2)
		return src.say_dead(message)

	if (src.stat)
		return

	message =  trim(strip_html(message)) //made consistent with say

	if(name != GetVoice())
		alt_name = "(as [get_id_name("Unknown")])"

	//parse the language code and consume it
	var/datum/language/speaking = parse_language(message)
	if(speaking)
		message = copytext(message,3)
	else
		speaking = get_default_language()
		message = strip_language(message)

	whisper_say(message, speaking, alt_name)


//This is used by both the whisper verb and human/say() to handle whispering
/mob/living/carbon/human/proc/whisper_say(message, datum/language/speaking = null, alt_name="", verb="whispers")
	var/message_range = 1
	var/eavesdropping_range = 2
	var/watching_range = 5
	var/italics = 1

	if (speaking)
		verb = speaking.speech_verb + pick(" quietly", " softly")

	message = capitalize(trim(message))

	//TODO: handle_speech_problems for silent
	if (!message || silent)
		return

	// Mute disability
	//TODO: handle_speech_problems
	if (src.sdisabilities & DISABILITY_MUTE)
		return

	//TODO: handle_speech_problems
	if (istype(src.wear_mask, /obj/item/clothing/mask/muzzle))
		return

	if (istype(src.wear_mask, /obj/item/clothing/mask/facehugger))
		return

	//TODO: handle_speech_problems
	if (src.stuttering)
		message = stutter(message, stuttering)

	var/list/listening = hearers(message_range, src)
	listening |= src

	//ghosts
	for(var/mob/possible_listening_mob in GLOB.dead_mob_list) //does this include players who joined as observers as well?
		if(!(possible_listening_mob.client))
			continue
		if((possible_listening_mob.stat == DEAD || isobserver(possible_listening_mob)) && (possible_listening_mob.client?.prefs?.toggles_chat & CHAT_GHOSTEARS))
			listening |= possible_listening_mob

	//Pass whispers on to anything inside the immediate listeners.
	for(var/mob/L in listening)
		for(var/mob/C in L.contents)
			if(istype(C,/mob/living))
				listening += C

	//pass on the message to objects that can hear us.
	FOR_DVIEW(var/obj/O, message_range, src, HIDE_INVISIBLE_OBSERVER)
		spawn (0)
			if (O)
				O.hear_talk(src, message) //O.hear_talk(src, message, verb, speaking)
	FOR_DVIEW_END

	var/list/eavesdropping = hearers(eavesdropping_range, src)
	eavesdropping -= src
	eavesdropping -= listening

	var/list/watching  = hearers(watching_range, src)
	watching  -= src
	watching  -= listening
	watching  -= eavesdropping

	//now mobs
	var/speech_bubble_test = say_test(message)
	show_speech_bubble(listening, "[bubble_icon][speech_bubble_test]")

	for(var/mob/possible_listening_mob in listening)
		possible_listening_mob.hear_say(message, verb, speaking, alt_name, italics, src)
		langchat_speech(message, listening, speaking, langchat_color, FALSE, LANGCHAT_DEFAULT_POP, list("langchat_italic"))
	if(GLOB.replay_recording)
		replay_ghost_say(message, verb, speaking, alt_name, italics, src)

	if (length(eavesdropping))
		var/new_message = stars(message) //hopefully passing the message twice through stars() won't hurt... I guess if you already don't understand the language, when they speak it too quietly to hear normally you would be able to catch even less.
		for(var/mob/possible_listening_mob in eavesdropping)
			possible_listening_mob.hear_say(new_message, verb, speaking, alt_name, italics, src)
			langchat_speech(message, listening, speaking, langchat_color, FALSE, LANGCHAT_DEFAULT_POP, list("langchat_italic"))

	log_say("[name != "Unknown" ? name : "([real_name])"] \[Whisper\]: [message] (CKEY: [ckey]) (JOB: [job]) (AREA: [get_area_name(loc)])")

	if (length(watching))
		var/rendered = "<span class='game say'><span class='name'>[src.name]</span> whispers something.</span>"
		for (var/mob/possible_listening_mob in watching)
			possible_listening_mob.show_message(rendered, SHOW_MESSAGE_AUDIBLE)
