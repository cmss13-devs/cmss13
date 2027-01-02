//This file was auto-corrected by findeclaration.exe on 25.5.2012 20:42:31

/*
	The broadcaster sends processed messages to all radio devices in the game. They
	do not have to be headsets; intercoms and shortwave radios suffice.

	They receive their message from a server after the message has been logged.
*/

/obj/structure/machinery/telecomms/broadcaster
	name = "Subspace Broadcaster"
	icon = 'icons/obj/structures/props/server_equipment.dmi'
	icon_state = "broadcaster"
	desc = "A dish-shaped machine used to broadcast processed subspace signals."
	density = TRUE
	anchored = TRUE
	use_power = USE_POWER_IDLE
	idle_power_usage = 25
	machinetype = 5
	delay = 7
	circuitboard = /obj/item/circuitboard/machine/telecomms/broadcaster
	tcomms_machine = TRUE

/// Command roles retain their tint in a squad. Squad leadership follows promotions and demotions.
/mob/living/carbon/human/proc/is_radio_leader()
	if(HAS_TRAIT(src, TRAIT_ACTING_LEAD))
		return TRUE

	// Some survivors share a job but have distinct equipment assignments.
	var/role = job == JOB_SURVIVOR ? assigned_equipment_preset?.assignment : job
	switch(role)
		if(JOB_CO, JOB_XO, JOB_SO, JOB_AUXILIARY_OFFICER, JOB_MARINE_RAIDER_CMD, JOB_FORECON_CO, JOB_ARMY_CO, JOB_WO_CO, JOB_WO_XO)
			return TRUE
		if(JOB_CLF_LEADER, JOB_CLF_COMMANDER, JOB_UPP_CO_OFFICER, JOB_UPP_COMMANDO_LEADER)
			return TRUE
		if(JOB_WY_COMMANDO_LEADER, JOB_PMC_FIELD_OP_LEADER, JOB_TWE_IASF_PARA_COMMANDER)
			return TRUE

	if(assigned_squad)
		return assigned_squad.squad_leader == src

	// Response teams and survivors can have a leader without a squad datum.
	switch(role)
		if(JOB_SQUAD_LEADER, JOB_WO_SQUAD_LEADER, JOB_WO_CHIEF_POLICE, JOB_FORECON_SL, JOB_ARMY_SNCO)
			return TRUE
		if(JOB_UPP_LEADER, JOB_PMC_LEADER, JOB_PMC_LEAD_INVEST, JOB_TWE_IASF_PARA_SQUAD_LEADER)
			return TRUE
	return FALSE


/*

	Here is the big, bad function that broadcasts a message given the appropriate
	parameters.

	@param connection:
		The datum generated in radio.dm, stored in signal.data["connection"].

	@param speaker:
		Reference to the mob/speaker, stored in signal.data["mob"]

	@param vmask:
		Boolean value if the mob is "hiding" its identity via voice mask, stored in
		signal.data["vmask"]

	@param vmessage:
		If specified, will display this as the message; such as "chimpering"
		for monkies if the mob is not understood. Stored in signal.data["vmessage"].

	@param radio:
		Reference to the radio broadcasting the message, stored in signal.data["radio"]

	@param message:
		The actual string message to display to mobs who understood the speaker. Stored in
		signal.data["message"]

	@param name:
		The name to display when a mob receives the message. signal.data["name"]

	@param job:
		The name job to display for the AI when it receives the message. signal.data["job"]

	@param realname:
		The "real" name associated with the mob. signal.data["realname"]

	@param vname:
		If specified, will use this name when the speaker is not understood. signal.data["vname"]

	@param data:
		If specified:
				1 -- Will only broadcast to intercoms
				2 -- Will only broadcast to intercoms and shortwave radios
				3 -- Broadcast to syndicate frequency
				4 -- AI can't track down this person. Useful for imitation broadcasts where you can't find the actual mob

	@param compression:
		If 0, the signal is audible
		If nonzero, the signal may be partially inaudible or just complete gibberish.

	@param level:
		The list of Z levels that the sending radio is broadcasting to. Having 0 in the list broadcasts on all levels

	@param freq
		The frequency of the signal

*/

/proc/Broadcast_Message(
	datum/radio_frequency/connection, mob/speaker,
	vmask, vmessage, obj/item/device/radio/radio,
	message, name, job, realname, vname,
	data, compression, list/level, freq, verbage = "says",
	datum/language/speaking = null, volume = RADIO_VOLUME_QUIET, listening_device = NOT_LISTENING_BUG)

	/* ###### Prepare the radio connection ###### */
	var/display_freq = freq
	var/comm_title = ""
	var/list/obj/item/device/radio/radios = list()

	var/atom/radio_loc = radio.loc

	// --- Broadcast only to intercom devices ---
	if(data == RADIO_FILTER_TYPE_INTERCOM)
		for (var/datum/weakref/device_ref as anything in connection.devices["[RADIO_CHAT]"])
			var/obj/item/device/radio/intercom/radio_device = device_ref.resolve()
			if(!radio_device)
				continue
			var/atom/loc = radio_device.loc
			if(!loc)
				continue
			if(radio_device.receive_range(display_freq, level) > -1 && OBJECTS_CAN_REACH(loc, radio_loc))
				radios += radio_device

	// --- Broadcast only to intercoms and shortwave radios ---
	else if(data == RADIO_FILTER_TYPE_INTERCOM_AND_BOUNCER)
		for (var/datum/weakref/device_ref as anything in connection.devices["[RADIO_CHAT]"])
			var/obj/item/device/radio/radio_device = device_ref.resolve()
			if(!radio_device)
				continue
			if(istype(radio_device, /obj/item/device/radio/headset))
				continue
			var/atom/loc = radio_device.loc
			if(!loc)
				continue
			if(radio_device.receive_range(display_freq, level) > -1 && OBJECTS_CAN_REACH(loc, radio_loc))
				radios += radio_device

	/* Currently unused, but leaving incase someone revives agents or another use for it.
	// --- Broadcast to antag radios! ---
	else if(data == RADIO_FILTER_TYPE_ANTAG_RADIOS)
		for(var/antag_freq in ANTAG_FREQS)
			var/datum/radio_frequency/antag_connection = SSradio.return_frequency(antag_freq)
			for (var/obj/item/device/radio/R in antag_connection.devices["[RADIO_CHAT]"])
				var/atom/loc = R.loc
				if(R.receive_range(display_freq, level) > -1 && OBJECTS_CAN_REACH(loc, radio_loc))
					radios += R
	*/

	// --- Broadcast to ALL radio devices ---
	else
		for (var/datum/weakref/device_ref as anything in connection.devices["[RADIO_CHAT]"])
			var/obj/item/device/radio/radio_device = device_ref.resolve()
			if(!radio_device)
				continue
			var/atom/loc = radio_device.loc
			if(!loc)
				continue
			if(radio_device.receive_range(display_freq, level) > -1 && OBJECTS_CAN_REACH(loc, radio_loc))
				radios += radio_device

	var/is_leader = FALSE
	if(ishuman(speaker))
		var/mob/living/carbon/human/human_speaker = speaker
		is_leader = human_speaker.is_radio_leader()
		if(skillcheck(human_speaker, SKILL_LEADERSHIP, SKILL_LEAD_SKILLED))
			volume = max(volume, RADIO_VOLUME_CRITICAL)
		else if(HAS_TRAIT(human_speaker, TRAIT_LEADERSHIP) || HAS_TRAIT(human_speaker, TRAIT_ACTING_LEAD))
			volume = max(volume, RADIO_VOLUME_IMPORTANT)

		comm_title = human_speaker.comm_title
		if(human_speaker.assigned_squad)
			if(freq != human_speaker.assigned_squad.radio_freq)
				comm_title = human_speaker.assigned_squad.name + " " + comm_title
			else if(human_speaker.assigned_fireteam)
				comm_title += " [human_speaker.assigned_fireteam]"
				if(human_speaker.assigned_squad.fireteam_leaders[human_speaker.assigned_fireteam] == human_speaker)
					comm_title += " TL"
	else if(istype(speaker, /mob/living/silicon/decoy/ship_ai))
		volume = RADIO_VOLUME_CRITICAL

	// Only send the radio icon to listeners who will receive the broadcast.
	var/list/listeners = list()
	var/intercepted = data == RADIO_FILTER_TYPE_ANTAG_RADIOS
	for(var/mob/listener as anything in get_mobs_in_radio_ranges(radios))
		if(isnewplayer(listener))
			continue
		if(listener.client && !(listener.client.prefs.toggles_chat & CHAT_RADIO))
			continue
		if(isobserver(listener))
			var/chat_settings = listener.client?.prefs?.toggles_chat
			if(intercepted && (chat_settings & CHAT_GHOSTRADIO))
				continue
			if(listening_device == LISTENING_BUG_NEVER || (listening_device && !(chat_settings & CHAT_LISTENINGBUG)))
				continue
		listeners += listener

	if(!length(listeners))
		return

	var/radio_style = SSradio.get_frequency_span(display_freq)
	var/radio_channel = get_frequency_name(display_freq)
	if(comm_title)
		radio_channel += " ([comm_title])"

	var/part_a = "<span class='[radio_style]'><span class='name'>"
	var/intercept_label = intercepted ? " <i>(Intercepted)</i>" : ""
	var/part_b = "</span><b> [icon2html(radio, listeners)]\[[radio_channel]\][intercept_label]</b> <span class='message'>"

	if(display_freq in speaker.important_radio_channels)
		volume = RADIO_VOLUME_IMPORTANT

	var/display_name = (vmask || !ishuman(speaker)) ? name : realname
	for(var/mob/listener as anything in listeners)
		var/heard_name = display_name
		var/heard_volume = volume
		var/understands_message = !!listener.say_understands(speaker, speaking)
		var/hard_to_hear = compression > 0
		if(hard_to_hear)
			heard_name = null
			heard_volume = RADIO_VOLUME_QUIET
		else if(!understands_message)
			if(vmessage && listener.faction == speaker.faction)
				heard_name = realname
			else
				heard_name = vname
				heard_volume = RADIO_VOLUME_QUIET
				hard_to_hear = !vmessage

		listener.hear_radio(message, verbage, speaking, part_a, part_b, speaker,
			hard_to_hear = hard_to_hear,
			vname = heard_name,
			command = heard_volume,
			radio_channel = radio_channel,
			radio_style = radio_style,
			understands_message = understands_message,
			is_leader = is_leader,
		)
