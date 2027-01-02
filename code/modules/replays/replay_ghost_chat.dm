/// /mob/dead/observer/hear_say for a ghost far from the speaker, without its follow link.
/proc/replay_ghost_say(message, verb = "says", datum/language/language, alt_name = "", italics = FALSE, mob/speaker, message_mode)
	if(!speaker?.client)
		return
	if(italics && message_mode)
		return
	var/style = language ? language.color : "body"
	var/speaker_name = speaker.name
	var/comm_paygrade = ""
	if(ishuman(speaker))
		var/mob/living/carbon/human/human_speaker = speaker
		speaker_name = human_speaker.GetVoice()
		comm_paygrade = human_speaker.get_paygrade()
	if(italics)
		message = "<i>[message]</i>"
	if(speaker_name != speaker.real_name && speaker.real_name)
		speaker_name = "[speaker.real_name] ([speaker_name])"
	replay_recorder_chat(null, null, null, "<span class='game say'><span class='name'>[comm_paygrade][speaker_name]</span>[alt_name] [verb], <span class='message'><span class='[style]'>\"[message]\"</span></span></span>", TRUE)

/// /mob/proc/hear_radio for a ghost, without its follow link.
/proc/replay_ghost_radio(message, verb = "says", datum/language/language, part_a, part_b, mob/speaker, hard_to_hear = FALSE, vname = "", command = 0)
	if(!speaker)
		return
	var/style = language ? language.color : "body"
	if(hard_to_hear)
		message = stars(message)
	var/speaker_name = vname || speaker.name
	var/comm_paygrade = ""
	if(ishuman(speaker))
		var/mob/living/carbon/human/human_speaker = speaker
		comm_paygrade = human_speaker.get_paygrade()
		if(human_speaker.voice)
			speaker_name = human_speaker.voice
	if(hard_to_hear)
		speaker_name = "unknown"
		comm_paygrade = ""
	if(speaker_name != speaker.real_name)
		speaker_name = "[speaker.real_name] ([speaker_name])"
	var/line = "[part_a][comm_paygrade][speaker_name][part_b][verb], <span class=\"[style]\">\"[message]\"</span></span></span>"
	switch(command)
		if(1)
			line = "<span class=\"medium\">[line]</span>"
		if(2)
			line = "<span class=\"big\">[line]</span>"
		if(3)
			line = "<span class=\"large\">[line]</span>"
	replay_recorder_chat(null, MESSAGE_TYPE_RADIO, null, line, TRUE)
