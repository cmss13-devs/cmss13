#define MAX_COMMAND_MESSAGE_LEN 120
#define COOLDOWN_HUD_LENGTH 1200

/atom/movable/screen/text/screen_text/command_order
	maptext_height = 64
	maptext_width = 400
	maptext_x = 0
	maptext_y = 0
	screen_loc = "LEFT,TOP-3"

	letters_per_update = 2
	fade_out_delay = 10 SECONDS
	style_open = "<span class='langchat' style=font-size:24pt;text-align:center valign='top'>"
	style_close = "</span>"


/atom/movable/screen/text/screen_text/command_order/automated
	fade_out_delay = 3 SECONDS
	style_open = "<span class='langchat' style=font-size:20pt;text-align:center valign='top'>"

/datum/action/item_action/message_squad
	name = "Send HUD Announcement"
	action_icon_state = "screen_order_marine"
	cooldown = 10 SECONDS

/datum/action/item_action/message_squad/can_use_action()
	. = ..()

	if(!.)
		return

	if(owner.is_mob_incapacitated())
		return FALSE

	if(owner.resting)
		return FALSE

	if(!(HAS_TRAIT(owner, TRAIT_LEADERSHIP)))
		return FALSE
	var/mob/living/carbon/human/human_owner = owner
	var/obj/structure/machinery/computer/overwatch/comp = locate() in view(7,owner)
	var/obj/item/device/cotablet/tablet = locate(/obj/item/device/cotablet) in owner.contents
	var/obj/item/storage/backpack/marine/satchel/rto/rto_bag = locate(/obj/item/storage/backpack/marine/satchel/rto) in owner.contents

	if(!human_owner.assigned_squad && !comp && !tablet && !rto_bag)
		to_chat(owner, SPAN_WARNING("You need to have access to an overwatch console, telephone bag or tablet device!"))
		return FALSE

/datum/action/item_action/message_squad/New(Target, override_icon_state)
	. = ..()
	INVOKE_NEXT_TICK(src, TYPE_PROC_REF(/datum/action/item_action/message_squad, update_button_icon))


GLOBAL_LIST_INIT(ROLES_GLOBAL_FACTION_MESSAGE_EXCEPTION, list(JOB_WO_CO, JOB_WO_XO, JOB_CO, JOB_XO, JOB_UPP_KPT_OFFICER, JOB_UPP_CO_OFFICER, JOB_UPP_MAY_OFFICER, JOB_UPP_LTKOL_OFFICER))
/datum/action/item_action/message_squad/update_button_icon()
	. = ..()
	button.overlays.Cut()
	button.overlays += image(icon_file, button, action_icon_state)
	var/image/colour_blend = image(button.icon, src, "template_overlay")
	var/color_mix = mix_color_from_overwatched_squads(owner)
	colour_blend.color = color_mix
	if(color_mix == null)
		if(owner.job in GLOB.ROLES_GLOBAL_FACTION_MESSAGE_EXCEPTION)
			button.overlays += colour_blend //special roles get it regardless of overwatching a squad
			button.icon_state = "template_on"
		else
			button.icon_state = "template"
	else
		button.overlays += colour_blend
		button.icon_state = "template_on"


/proc/mix_color_from_overwatched_squads(mob/living/carbon/human/owner)
	var/list/squad_colors = list()

	for(var/datum/squad/marine/overwatched_squad in GLOB.RoleAuthority.squads)
		if(overwatched_squad.overwatch_officer == owner)
			if(overwatched_squad.chat_color)
				squad_colors += overwatched_squad.chat_color

	// just gives white
	if(!length(squad_colors))
		return null

	var/contents = length(squad_colors)
	var/list/redcolor = new /list(contents)
	var/list/greencolor = new /list(contents)
	var/list/bluecolor = new /list(contents)
	var/list/weight = new /list(contents)

	// fill colours/weights
	for(var/i = 1; i <= contents; i++)
		var/color = squad_colors[i]
		if(length(color) != 7)
			continue

		redcolor[i] = hex2num(copytext(color,2,4))
		greencolor[i] = hex2num(copytext(color,4,6))
		bluecolor[i] = hex2num(copytext(color,6,8))
		weight[i] = 1

	// mix
	var/red = mixOneColor(weight, redcolor)
	var/green = mixOneColor(weight, greencolor)
	var/blue = mixOneColor(weight, bluecolor)

	return rgb(red, green, blue)


/datum/action/item_action/message_squad/action_activate()
	. = ..()
	if(!can_use_action())
		return
	var/mob/living/carbon/human/human_owner = owner
	update_button_icon()
	var/override_color = COLOR_HUD_BLUE
	var/list/alert_receivers = list()
	var/sound_alert	= 'sound/effects/radiostatic.ogg'
	var/announcement_title

	var/list/squads_being_overwatched_by_me = list()
	var/choice
	var/check_again_for_cmd_headset
	if(human_owner.assigned_squad)
		if(human_owner.assigned_fireteam)
			var/list/current_squad = human_owner.assigned_squad.marines_list
			for(var/mob/living/carbon/human/alerted in current_squad)
				if(alerted.assigned_fireteam == human_owner.assigned_fireteam)
					alert_receivers += alerted
			announcement_title = "[human_owner.assigned_fireteam] Announcement"
			override_color = human_owner.assigned_squad.chat_color
		else
			alert_receivers = human_owner.assigned_squad.marines_list
			announcement_title = "Squad [human_owner.assigned_squad.name] Announcement"
			override_color = human_owner.assigned_squad.chat_color
		sound_alert = 'sound/misc/notice2.ogg'
	else
		check_again_for_cmd_headset = TRUE
		//var/command_channel_found = FALSE
		/*for(var/obj/item/device/radio/headset/headset_check in owner.contents)
			for(var/channel in headset_check.channels)
				if(findtext(channel, "command")) //it works
					command_channel_found = TRUE
		if(!command_channel_found)
			to_chat(owner, SPAN_WARNING("You need to have a radio headset with the command frequency."))
			return*/
		for(var/datum/squad/marine/overwatched_squad in GLOB.RoleAuthority.squads)
			if(overwatched_squad.overwatch_officer == human_owner)
				squads_being_overwatched_by_me.Add(overwatched_squad.name)
		if(squads_being_overwatched_by_me.len >= 2)
			squads_being_overwatched_by_me.Add("All Squads") //special case
		if(human_owner.job in GLOB.ROLES_GLOBAL_FACTION_MESSAGE_EXCEPTION)
			squads_being_overwatched_by_me.Add(human_owner.faction) //mob internal faction is checked
		if(!squads_being_overwatched_by_me.len)
			to_chat(owner, SPAN_WARNING("You need to overwatch a squad to send a HUD announcement."))
			return
		else
			if(squads_being_overwatched_by_me.len == 1)
				choice = squads_being_overwatched_by_me[1]
			else
				choice = tgui_input_list(human_owner, "Send a HUD message to a squad or globally to your faction?.", "Alert Type", squads_being_overwatched_by_me)
			if(choice)
				if(choice == human_owner.faction)
					for(var/mob/living/carbon/human/alerted as anything in GLOB.human_mob_list)
						if(alerted.faction == human_owner.faction)
							alert_receivers += alerted
				else
					if(choice == "All Squads")
						alert_receivers += human_owner
						for(var/datum/squad/marine/alerted_squad as anything in GLOB.RoleAuthority.squads)
							if(alerted_squad.name in squads_being_overwatched_by_me)
								alert_receivers += alerted_squad.marines_list
								override_color = mix_color_from_overwatched_squads(human_owner)
					for(var/datum/squad/marine/alerted_squad as anything in GLOB.RoleAuthority.squads)
						if(choice == alerted_squad.name)
							alert_receivers += alerted_squad.marines_list
							alert_receivers += human_owner
							override_color = alerted_squad.chat_color
			else
				return
		sound_alert = 'sound/effects/sos-morse-code.ogg'
		announcement_title = "[human_owner.job]'s Announcement"
	var/text
	if(length(squads_being_overwatched_by_me))
		text = tgui_input_text(human_owner, "HUD Message", "Send message to [choice ? choice : squads_being_overwatched_by_me[0]]",  max_length = MAX_COMMAND_MESSAGE_LEN, multiline = TRUE)
	else
		text = tgui_input_text(human_owner, "HUD Message", "Send message to [human_owner.assigned_fireteam]",  max_length = MAX_COMMAND_MESSAGE_LEN, multiline = TRUE)
	if(!text)
		return
	if(!can_use_action())
		return //dead or timer or whatever
	if(check_again_for_cmd_headset)
		/*var/command_channel_found = FALSE
		for(var/obj/item/device/radio/headset/headset_check in list(human_owner.wear_l_ear, human_owner.wear_r_ear))
			for(var/channel in headset_check.channels)
				if(findtext(channel, "command")) //it works
					command_channel_found = TRUE
		if(!command_channel_found)
			to_chat(owner, SPAN_WARNING("You need to have a radio headset with the command frequency"))
			return*/
	log_game("[key_name(human_owner)] has broadcasted the hud message [text] at [AREACOORD(human_owner)]")
	enter_cooldown(COOLDOWN_HUD_LENGTH)
	alert_receivers += GLOB.observer_list

	for(var/mob/mob_receiver as anything in alert_receivers)
		if((isobserver(mob_receiver) && mob_receiver.client?.prefs?.toggles_sound & SOUND_OBSERVER_ANNOUNCEMENTS) || isliving(mob_receiver))
			playsound_client(mob_receiver.client, sound_alert, 35, channel = CHANNEL_ANNOUNCEMENTS)
		if(!isobserver(mob_receiver))
			var/mob_text = text
			if(!is_mainship_level(mob_receiver.z))
				if(SSradio.faction_coms_clarity[human_owner] < 100)
					mob_text = stars(text, SSradio.faction_coms_clarity[human_owner.faction])
			mob_text = "<span style='color: [override_color]; font-size:12pt;text-shadow: 0 0 1px [override_color]; font-family: \"Grand9K Pixel\", monospace;'>[mob_text]</span>"
			mob_receiver.play_screen_text("<span class='langchat' style='color: [override_color]; font-size:12pt; text-align:left; text-shadow: 0 0 2px [override_color]; font-family: \"VCR OSD Mono\";'><u>[uppertext(announcement_title)]:</u></span><br>" + mob_text, new /atom/movable/screen/text/screen_text/picture/potrait_custom_mugshot(null, null, owner), override_color)
	notify_ghosts(header = "HUD Message", message = "[human_owner] has given a HUD announcement", source = human_owner, action = NOTIFY_HUMAN_HUD_ORDER, announcement_title = text, portrait_owner = human_owner, override_color_portrait = override_color)
