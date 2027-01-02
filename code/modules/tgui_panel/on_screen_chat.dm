/// A separate transparent map browser keeps the regular chat panel and its history intact.
/client/var/datum/tgui_window/on_screen_chat/on_screen_chat

/// Reset the feed when switching mobs or loading a different set of preferences.
/client/proc/update_on_screen_chat()
	set waitfor = FALSE

	if(!(prefs?.toggles_chat & CHAT_ON_SCREEN) || isnewplayer(mob))
		if(on_screen_chat)
			winset(src, on_screen_chat.id, "is-visible=false;is-disabled=true")
			on_screen_chat.close()
			tgui_windows -= on_screen_chat.id
			on_screen_chat = null
		return

	if(on_screen_chat)
		on_screen_chat.send_message("clear")
		on_screen_chat.send_message("position", prefs.on_screen_chat_position)
		return

	on_screen_chat = new(src, "on_screen_chat")
	on_screen_chat.initialize(
		inline_css = file("tgui/public/tgui-on-screen-chat.bundle.css"),
		inline_js = file("tgui/public/tgui-on-screen-chat.bundle.js"),
	)

/// The overlay is transient. Leave messages in regular chat while the browser loads.
/datum/tgui_window/on_screen_chat/send_message(type, payload, force)
	if(!force && !is_ready())
		return
	return ..()

/// Resolve Watch and Follow against the current mob, even if the viewer changed bodies.
/datum/tgui_window/on_screen_chat/on_message(type, payload, href_list)
	. = ..()
	switch(type)
		if("ready")
			send_message("position", client.prefs.on_screen_chat_position)
		if("watch")
			if(client.on_screen_chat != src || !istext(payload))
				return
			if(isxeno(client.mob))
				var/mob/living/carbon/xenomorph/viewer = client.mob
				viewer.watch_hivemind_speaker(payload)
				return

			if(!isobserver(client.mob) || !(client.prefs.toggles_chat & CHAT_DEAD))
				return
			var/mob/dead/observer/observer = client.mob
			var/mob/speaker = locate(payload) in GLOB.dead_mob_list
			if(!istype(speaker) || QDELETED(speaker) || speaker == observer || speaker.stat != DEAD || isnewplayer(speaker))
				return
			observer.do_observe(speaker)

/// Only observers see Deadchat, and they see no other transmissions.
/datum/tgui_window/on_screen_chat/proc/show_transmission(transmission, deadchat = FALSE)
	if(!is_ready() || isobserver(client.mob) != deadchat)
		return
	send_raw_message(transmission)

/datum/tgui_window/on_screen_chat/proc/show_announcement(announcement)
	if(!is_ready() || isobserver(client.mob) || !(client.prefs.toggles_chat & CHAT_ON_SCREEN_ANNOUNCEMENTS))
		return
	send_raw_message(announcement)

/// Encode shared broadcasts once. Radio uses each listener's final name and message.
/proc/on_screen_chat_transmission(channel, speaker, message, channel_style, size_style, is_leader = FALSE, same_fireteam = FALSE, watch_target)
	var/list/payload = list(
		"channel" = channel,
		"channelStyle" = channel_style,
		"isLeader" = is_leader,
		"sameFireteam" = same_fireteam,
		"sizeStyle" = size_style,
		"speaker" = on_screen_chat_text(speaker),
		"message" = on_screen_chat_text(message),
	)
	if(watch_target)
		payload["watchTarget"] = watch_target
	return TGUI_CREATE_MESSAGE("transmission", payload)

/proc/on_screen_chat_announcement(plain_title, message, hive_announcement)
	// Convert layout breaks before decoding player text so a literal &lt;br&gt; stays visible.
	var/static/regex/line_breaks = regex(@"<br\s*/?>", "gi")
	var/list/payload = list(
		"title" = plain_title,
		"message" = on_screen_chat_text(line_breaks.Replace(message, "\n")),
		"hive" = hive_announcement,
	)
	return TGUI_CREATE_MESSAGE("announcement", payload)

/// Convert presentation HTML to plain text before decoding escaped player input.
/proc/on_screen_chat_text(text)
	var/static/regex/html_tags = regex(@"<[^>]*>", "g")
	return html_decode(html_tags.Replace(replacetext(strip_improper(text), "<br>", " "), ""))
