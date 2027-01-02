/client/proc/dsay(msg as text)
	set category = "Admin.Events"
	set name = "Dsay" //Gave this shit a shorter name so you only have to time out "dsay" rather than "dead say" to use it --NeoFite
	set hidden = TRUE
	if(!src.admin_holder || !(admin_holder.rights & R_MOD))
		to_chat(src, "Only administrators may use this command.")
		return
	if(!src.mob)
		return
	if(prefs.muted & MUTE_DEADCHAT)
		to_chat(src, SPAN_DANGER("You cannot send DSAY messages (muted)."))
		return

	if(!(prefs.toggles_chat & CHAT_DEAD))
		to_chat(src, SPAN_DANGER("You have deadchat muted."))
		return

	if (src.handle_spam_prevention(msg,MUTE_DEADCHAT))
		return

	msg = strip_html(msg)
	log_admin("DEAD: [key_name(src)] : [msg]")

	if (!msg)
		return

	var/speaker_name = "[admin_holder.rank]([username()])"
	var/transmission = on_screen_chat_transmission("Deadchat", speaker_name, msg, "deadsay")
	var/rendered = "<span class='game deadsay'><span class='prefix'>DEAD:</span> <span class='name'>[speaker_name]</span> says, <span class='message'>\"[msg]\"</span></span>"

	for(var/mob/listener as anything in GLOB.player_list)
		if(isnewplayer(listener) || !(listener.client?.prefs?.toggles_chat & CHAT_DEAD))
			continue
		if(listener.stat != DEAD && !isobserver(listener) && !(listener.client.admin_holder?.rights & R_MOD))
			continue
		if(listener.show_message(rendered, SHOW_MESSAGE_AUDIBLE))
			listener.client.on_screen_chat?.show_transmission(transmission, deadchat = TRUE)

/client/proc/get_dead_say()
	var/msg = input(src, null, "dsay \"text\"") as text|null

	if (isnull(msg))
		return

	dsay(msg)
