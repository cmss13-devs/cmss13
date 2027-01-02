/datum/emote/living/carbon/human
	mob_type_allowed_typecache = list(/mob/living/carbon/human)
	keybind_category = CATEGORY_HUMAN_EMOTE

	/// Species that can use this emote.
	var/list/species_type_allowed_typecache = list(/datum/species/human, /datum/species/synthetic, /datum/species/yautja)
	/// Species that can't use this emote.
	var/list/species_type_blacklist_typecache = list(/datum/species/monkey, /datum/species/synthetic/synth_k9)

/datum/emote/living/carbon/human/New()
	. = ..()

	species_type_allowed_typecache = typecacheof(species_type_allowed_typecache)
	species_type_blacklist_typecache = typecacheof(species_type_blacklist_typecache)

/datum/emote/living/carbon/human/can_run_emote(mob/living/carbon/human/user, status_check, intentional)
	. = ..()
	if(!.)
		return

	if(!is_type_in_typecache(user.species, species_type_allowed_typecache))
		. = FALSE
	if(is_type_in_typecache(user.species, species_type_blacklist_typecache) && !is_type_in_typecache(user.species, species_type_allowed_typecache))
		. = FALSE


/datum/emote/living/carbon/human/blink
	key = "blink"
	key_third_person = "blinks"
	message = "blinks."

/datum/emote/living/carbon/human/blink/run_emote(mob/user, params, type_override, intentional)
	. = ..()
	var/mob/living/carbon/human/human_starer = user
	human_starer.move_eyelids(EYELID_CLOSED, 0.2)

/datum/emote/living/carbon/human/blink_rapid
	key = "rapidblink"
	message = "blinks rapidly."

/datum/emote/living/carbon/human/blink_rapid/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/human_starer = user
	human_starer.move_eyelids(EYELID_SWITCH, 0.1, 8)


/datum/emote/living/carbon/human/bow
	key = "bow"
	key_third_person = "bows"
	message = "bows."
	message_param = "bows to %t."


/datum/emote/living/carbon/human/chuckle
	key = "chuckle"
	key_third_person = "chuckles"
	message = "chuckles."
	emote_type = EMOTE_AUDIBLE


/datum/emote/living/carbon/human/clap
	key = "clap"
	key_third_person = "claps"
	message = "claps."
	hands_use_check = TRUE
	audio_cooldown = 5 SECONDS
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE
	sound = 'sound/misc/clap.ogg'


/datum/emote/living/carbon/human/collapse
	key = "collapse"
	key_third_person = "collapses"
	message = "collapses!"

/datum/emote/living/carbon/human/collapse/run_emote(mob/user, params, type_override, intentional)
	. = ..()
	user.apply_effect(2, PARALYZE)


/datum/emote/living/carbon/human/cough
	key = "cough"
	key_third_person = "coughs"
	message = "coughs!"


/datum/emote/living/carbon/human/cry
	key = "cry"
	key_third_person = "cries"
	message = "cries."


/datum/emote/living/carbon/human/eyebrow
	key = "eyebrow"
	message = "raises an eyebrow."


/datum/emote/living/carbon/human/facepalm
	key = "facepalm"
	key_third_person = "facepalms"
	message = "facepalms."


/datum/emote/living/carbon/human/faint
	key = "faint"
	key_third_person = "faints"
	message = "faints!"

/datum/emote/living/carbon/human/faint/run_emote(mob/living/carbon/human/user, params, type_override, intentional)
	. = ..()
	user.sleeping += 10


/datum/emote/living/carbon/human/frown
	key = "frown"
	key_third_person = "frowns"
	message = "frowns."


/datum/emote/living/carbon/human/gasp
	key = "gasp"
	key_third_person = "gasps"
	message = "gasps!"


/datum/emote/living/carbon/human/giggle
	key = "giggle"
	key_third_person = "giggles"
	message = "giggles."
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE


/datum/emote/living/carbon/human/glare
	key = "glare"
	key_third_person = "glares"
	message = "glares."
	message_param = "glares at %t."

/datum/emote/living/carbon/human/glare/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/human_starer = user
	human_starer.move_eyelids(EYELID_OPEN, 5)


/datum/emote/living/carbon/human/golfclap
	key = "golfclap"
	key_third_person = "golfclaps"
	message = "claps, clearly unimpressed."
	alt_message = "claps"
	sound = 'sound/misc/golfclap.ogg'
	cooldown = 5 SECONDS
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE


/datum/emote/living/carbon/human/grin
	key = "grin"
	key_third_person = "grins"
	message = "grins."


/datum/emote/living/carbon/human/grumble
	key = "grumble"
	key_third_person = "grumbles"
	message = "grumbles."


/datum/emote/living/carbon/human/handshake
	key = "handshake"
	message_param = "shakes hands with %t."


/datum/emote/living/carbon/human/laugh
	key = "laugh"
	key_third_person = "laughs"
	message = "laughs!"
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE
	move_mouth = -3

/datum/emote/living/carbon/human/laugh/get_sound(mob/living/user)
	if(isyautja(user))
		return pick('sound/voice/pred_laugh1.ogg', 'sound/voice/pred_laugh2.ogg', 'sound/voice/pred_laugh3.ogg', 'sound/voice/pred_laugh4.ogg', 'sound/voice/pred_laugh5.ogg', 'sound/voice/pred_laugh6.ogg')


/datum/emote/living/carbon/human/look
	key = "look"
	key_third_person = "looks"
	message = "looks."
	message_param = "looks at %t."


/datum/emote/living/carbon/human/medic
	key = "medic"
	message = "calls for a Corpsman!"
	alt_message = "shouts something"
	cooldown = 10 SECONDS
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE

/datum/emote/living/carbon/human/medic/get_sound(mob/living/user)
	if(user.gender == MALE)
		return pick('sound/voice/corpsman.ogg', 'sound/voice/corpsman_up.ogg', 'sound/voice/corpsman_over_here.ogg', 'sound/voice/i_need_a_corpsman_1.ogg', 'sound/voice/i_need_a_corpsman_2.ogg', 'sound/voice/im_hit_get_doc_up_here.ogg', 'sound/voice/get_doc_up_here_im_hit.ogg', 20;'sound/voice/i_cant_feel_my_legs_corpsman.ogg', 0.5;'sound/voice/human_male_medic_rare_1.ogg', 0.5;'sound/voice/human_male_medic.ogg', 1;'sound/voice/human_male_medic_rare_2.ogg')
	else
		return 'sound/voice/human_female_medic.ogg'

/datum/emote/living/carbon/human/medic/run_emote(mob/living/user, params, type_override, intentional)
	. = ..()
	if(!.)
		return FALSE

/datum/emote/living/carbon/human/medic/run_langchat(mob/living/user, group)
	if(!ishuman_strict(user))
		return

	var/medic_message = pick("Corpsman!", "Doc!", "Help!")
	user.langchat_speech(medic_message, group, GLOB.all_languages, skip_language_check = TRUE, animation_style = LANGCHAT_FAST_POP, additional_styles = list("langchat_bolded"))
	user.show_speech_bubble(group, "medic")


/datum/emote/living/carbon/human/moan
	key = "moan"
	key_third_person = "moans"
	message = "moans."


/datum/emote/living/carbon/human/mumble
	key = "mumble"
	key_third_person = "mumbles"
	message = "mumbles."


/datum/emote/living/carbon/human/nod
	key = "nod"
	key_third_person = "nods"
	message = "nods."


/datum/emote/living/carbon/human/pain
	key = "pain"
	message = "cries out in pain!"
	alt_message = "cries out"
	species_type_allowed_typecache = list(/datum/species/human, /datum/species/synthetic, /datum/species/yautja, /datum/species/synthetic/gen_two/gen_one/wy_droid)
	species_type_blacklist_typecache = list(/datum/species/synthetic)
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE
	move_mouth = 1.1

/datum/emote/living/carbon/human/pain/get_sound(mob/living/user)
	if(ishuman_strict(user))
		if(user.gender == MALE)
			return get_sfx("male_pain")
		else
			return get_sfx("female_pain")

	if(isyautja(user))
		return get_sfx("pred_pain")

	if(iswydroid(user))
		return get_sfx("wy_droid_pain")

/datum/emote/living/carbon/human/pain/run_emote(mob/living/user, params, type_override, intentional)
	. = ..()
	if(!.)
		return FALSE

	var/mob/living/carbon/human/painful_human = user
	painful_human.move_eyelids(EYELID_CLOSED, 0.1, 4)

/datum/emote/living/carbon/human/pain/run_langchat(mob/living/user, group)
	if(!ishuman_strict(user))
		return

	var/pain_message = pick("OW!!", "AGH!!", "ARGH!!", "OUCH!!", "ACK!!", "OUF!")
	user.langchat_speech(pain_message, group, GLOB.all_languages, skip_language_check = TRUE, animation_style = LANGCHAT_FAST_POP, additional_styles = list("langchat_yell"))
	user.show_speech_bubble(group, "pain")


/datum/emote/living/carbon/human/salute
	key = "salute"
	key_third_person = "salutes"
	message = "salutes."
	message_param = "salutes to %t."
	sound = 'sound/misc/salute.ogg'
	audio_cooldown = 10 SECONDS
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE


/datum/emote/living/carbon/human/scream
	key = "scream"
	key_third_person = "screams"
	message = "screams!"
	audio_cooldown = 10 SECONDS
	species_type_blacklist_typecache = list(/datum/species/synthetic)
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE
	move_mouth = 2.3

/datum/emote/living/carbon/human/scream/get_sound(mob/living/user)
	if(ishuman_strict(user))
		if(user.gender == MALE)
			return get_sfx("male_scream")
		else
			return get_sfx("female_scream")
	if(isyautja(user))
		return get_sfx("pred_pain")

/datum/emote/living/carbon/human/scream/run_emote(mob/living/user, params, type_override, intentional)
	. = ..()
	if(!.)
		return FALSE

/datum/emote/living/carbon/human/scream/run_langchat(mob/living/user, group)
	if(!ishuman_strict(user))
		return

	var/scream_message = pick("FUCK!!!", "AGH!!!", "ARGH!!!", "AAAA!!!", "HGH!!!", "NGHHH!!!", "NNHH!!!", "SHIT!!!")
	user.langchat_speech(scream_message, group, GLOB.all_languages, skip_language_check = TRUE, animation_style = LANGCHAT_PANIC_POP, additional_styles = list("langchat_yell"))
	user.show_speech_bubble(group, "scream")


/datum/emote/living/carbon/human/shakehead
	key = "shakehead"
	message = "shakes their head."


/datum/emote/living/carbon/human/shiver
	key = "shiver"
	key_third_person = "shivers"
	message = "shivers."


/datum/emote/living/carbon/human/shrug
	key = "shrug"
	key_third_person = "shrugs"
	message = "shrugs."


/datum/emote/living/carbon/human/sigh
	key = "sigh"
	key_third_person = "sighs"
	message = "sighs."
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE
	move_mouth = -1


/datum/emote/living/carbon/human/smile
	key = "smile"
	key_third_person = "smiles"
	message = "smiles."


/datum/emote/living/carbon/human/sneeze
	key = "sneeze"
	key_third_person = "sneezes"
	message = "sneezes!"
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE
	move_mouth = 0.2

/datum/emote/living/carbon/human/sneeze/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/human_sneezer = user
	human_sneezer.move_eyelids(EYELID_CLOSED, 0.5)


/datum/emote/living/carbon/human/snore
	key = "snore"
	key_third_person = "snores"
	message = "snores."
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE

/datum/emote/living/carbon/human/snore/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/H = user
	if(H.napping_level || H.eyelids_status == EYELID_CLOSED_VOLUNTARILY)
		return
	H.move_eyelids(EYELID_CLOSED, 5)


/datum/emote/living/carbon/human/stare
	key = "stare"
	key_third_person = "stares"
	message = "stares."
	message_param = "stares at %t."

/datum/emote/living/carbon/human/stare/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/human_starer = user
	human_starer.move_eyelids(EYELID_OPEN, 5)


/datum/emote/living/carbon/human/signal
	key = "signal"
	key_third_person = "signals"
	message_param = "raises %t fingers."
	hands_use_check = TRUE

/datum/emote/living/carbon/human/signal/run_emote(mob/user, params, type_override, intentional)
	params = text2num(params)
	if(params == 1 || !isnum(params))
		return "raises one finger."
	params = num2text(clamp(params, 2, 10))
	return ..()


/datum/emote/living/carbon/human/stop
	key = "stop"
	message = "holds out an open palm, gesturing to stop."
	hands_use_check = TRUE


/datum/emote/living/carbon/human/thumbsup
	key = "thumbsup"
	message = "gives a thumbs up."
	hands_use_check = TRUE


/datum/emote/living/carbon/human/thumbsdown
	key = "thumbsdown"
	message = "gives a thumbs down."
	hands_use_check = TRUE


/datum/emote/living/carbon/human/twitch
	key = "twitch"
	key_third_person = "twitches"
	message = "twitches."


/datum/emote/living/carbon/human/wave
	key = "wave"
	key_third_person = "waves"
	message = "waves."


/datum/emote/living/carbon/human/yawn
	key = "yawn"
	key_third_person = "yawns"
	message = "yawns."
	move_mouth = 4.1


/datum/emote/living/carbon/human/warcry
	key = "warcry"
	message = "shouts an inspiring cry!"
	alt_message = "shouts something"
	emote_type = EMOTE_AUDIBLE|EMOTE_VISIBLE
	move_mouth = 2.5

/datum/emote/living/carbon/human/warcry/run_emote(mob/living/user, params, type_override, intentional)
	. = ..()
	if(!.)
		return FALSE

/datum/emote/living/carbon/human/warcry/run_langchat(mob/living/user, list/group)
	. = ..()
	user.show_speech_bubble(group, "warcry")

/datum/emote/living/carbon/human/warcry/get_sound(mob/living/user)
	if(ishumansynth_strict(user))
		switch(user.faction)
			if(FACTION_UPP, FACTION_HUNTED_UPP)
				return get_sfx("[user.gender]_upp_warcry")
			else
				return get_sfx("[user.gender]_warcry")


/datum/emote/living/carbon/human/whimper
	key = "whimper"
	key_third_person = "whimpers"
	message = "whimpers."

/datum/emote/living/carbon/human/whimper/run_emote(mob/living/user, params, type_override, intentional)
	. = ..()
	if(!.)
		return

/datum/emote/living/carbon/human/whimper/run_langchat(mob/living/user, list/group)
	. = ..()
	user.show_speech_bubble(group, "scream")


/datum/emote/living/carbon/human/burstscream
	key = "burstscream"
	message = "screams in agony!"
	emote_type = EMOTE_FORCED_AUDIO|EMOTE_AUDIBLE|EMOTE_VISIBLE
	stat_allowed = UNCONSCIOUS
	move_mouth = 3.1

/datum/emote/living/carbon/human/burstscream/get_sound(mob/living/carbon/human/user)
	if(!user.species)
		return
	if(user.species.burstscreams[user.gender])
		return user.species.burstscreams[user.gender]
	if(user.species.burstscreams[NEUTER])
		return user.species.burstscreams[NEUTER]

/datum/emote/living/carbon/human/burstscream/run_emote(mob/living/user, params, type_override, intentional)
	. = ..()
	if(!.)
		return FALSE

/datum/emote/living/carbon/human/burstscream/run_langchat(mob/living/user, list/group)
	. = ..()
	user.show_speech_bubble(group, "pain")


/datum/emote/living/carbon/human/closeeyes
	key = "closeeyes"
	key_third_person = "closeseyes"
	message = "closes their eyes."

/datum/emote/living/carbon/human/closeeyes/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/H = user
	if(H.eyelid_timer)
		deltimer(H.eyelid_timer)
		H.eyelid_timer = null
	H.apply_eyelid_state(EYELID_CLOSED_VOLUNTARILY)
	H.overlay_fullscreen("blind", /atom/movable/screen/fullscreen/blind)
	// reminder timer can still use eyelid_timer; life ignores blinking while status is voluntary
	H.eyelid_timer = addtimer(CALLBACK(src, PROC_REF(closed_eyes_reminder), H, world.time), 30 SECONDS, TIMER_STOPPABLE)


/datum/emote/living/carbon/human/closeeyes/proc/closed_eyes_reminder(mob/living/carbon/human/human_user, start_time)
	if(human_user.eyelids_status == EYELID_CLOSED_VOLUNTARILY)
		var/elapsed_time = world.time - start_time
		to_chat(human_user, SPAN_INFO("You voluntarily closed your eyes [elapsed_time < 600 ? "[elapsed_time/10] seconds" : "[elapsed_time/600] minutes" ] ago, use *openeyes to see again."))
		human_user.eyelid_timer = addtimer(CALLBACK(src, PROC_REF(closed_eyes_reminder), human_user, start_time), (elapsed_time < 600 ? 30 : (elapsed_time < 3000 ? 60 : 120)) SECONDS, TIMER_STOPPABLE)


/datum/emote/living/carbon/human/openeyes
	key = "openeyes"
	key_third_person = "openseyes"
	message = "opens their eyes."

/datum/emote/living/carbon/human/openeyes/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/H = user
	if(H.napping_level)
		H.wake_from_nap(rapid_blink = FALSE)
		return
	// existing openeyes logic...
	if(H.eyelid_timer)
		deltimer(H.eyelid_timer)
		H.eyelid_timer = null
	H.apply_eyelid_state(EYELID_OPEN)
	H.clear_fullscreen("blind")
	H.next_blink_at = world.time + 1 SECONDS


/datum/emote/living/carbon/human/nap	//like closeeyes but with more flavour
	key = "nap"
	key_third_person = "naps"
	message = "settles in for a nap."

/datum/emote/living/carbon/human/nap/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/H = user
	if(H.stat != CONSCIOUS)
		return
	H.start_napping()


/datum/emote/living/carbon/human/sleep_emote	//same as nap
	key = "sleep"
	key_third_person = "sleeps"
	message = "drifts off to sleep."

/datum/emote/living/carbon/human/sleep_emote/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/H = user
	if(H.stat != CONSCIOUS)
		return
	H.start_napping()


/datum/emote/living/carbon/human/wake	//openeyes does this too, but intuitively this should exist
	key = "wake"
	key_third_person = "wakes"
	message = "wakes up."

/datum/emote/living/carbon/human/wake/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/H = user
	if(H.napping_level)
		H.wake_from_nap(rapid_blink = FALSE)

////////////////////// Bubblegum emotes //////////////////////

/datum/emote/living/carbon/human/blow_bubble
	key = "blowbubble"
	emote_type = EMOTE_VISIBLE
	cooldown = 5 SECONDS

/datum/emote/living/carbon/human/blow_bubble/can_run_emote(mob/user, status_check = TRUE, intentional = FALSE)
	. = ..()
	if(!.)
		return FALSE
	if(!istype(user.wear_mask, /obj/item/reagent_container/food/gum))
		if(intentional)
			to_chat(user, SPAN_WARNING("You need to be chewing gum to blow a bubble!"))
		return FALSE
	return TRUE

/datum/emote/living/carbon/human/blow_bubble/run_emote(mob/user, params, type_override, intentional)
	. = ..()
	var/mob/living/carbon/human/human_user = user
	var/obj/item/reagent_container/food/gum/gum = human_user.wear_mask
	gum.update_icon()
	gum.blow_bubble(human_user)


/datum/emote/living/carbon/human/blow_bubbles
	key = "blowbubbles"
	emote_type = EMOTE_VISIBLE
	cooldown = 1 MINUTES

/datum/emote/living/carbon/human/blow_bubbles/can_run_emote(mob/user, status_check = TRUE, intentional = FALSE)
	. = ..()
	if(!.)
		return FALSE
	if(!istype(user.wear_mask, /obj/item/reagent_container/food/gum))
		if(intentional)
			to_chat(user, SPAN_WARNING("You need to be chewing gum to blow bubbles!"))
		return FALSE
	return TRUE

/datum/emote/living/carbon/human/blow_bubbles/run_emote(mob/user, params, type_override, intentional)
	. = ..()

	var/mob/living/carbon/human/human_user = user
	var/obj/item/reagent_container/food/gum/gum = human_user.wear_mask
	gum.blow_bubbles(human_user)


/datum/emote/living/carbon/human/stop_blowing
	key = "stopblowing"
	emote_type = EMOTE_VISIBLE

/datum/emote/living/carbon/human/stop_blowing/can_run_emote(mob/user, status_check = TRUE, intentional = FALSE)
	. = ..()
	if(!.)
		return FALSE
	if(!istype(user.wear_mask, /obj/item/reagent_container/food/gum))
		if(intentional)
			to_chat(user, SPAN_WARNING("You need to be chewing gum to blow bubbles!"))
		return FALSE
	return TRUE

/datum/emote/living/carbon/human/stop_blowing/run_emote(mob/user, params, type_override, intentional)
	. = ..()
	var/mob/living/carbon/human/human_user = user
	var/obj/item/reagent_container/food/gum/gum = human_user.wear_mask
	gum.stop_blowsing()
