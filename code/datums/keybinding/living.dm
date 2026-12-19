/datum/keybinding/living
	category = CATEGORY_HUMAN
	weight = WEIGHT_MOB

/datum/keybinding/living/can_use(client/user)
	return isliving(user.mob)

/datum/keybinding/living/resist
	hotkey_keys = list("B")
	classic_keys = list("Unbound")
	name = "resist"
	full_name = "Resist"
	description = "Break free of your current state. Handcuffed? on fire? Resist!"
	keybind_signal = COMSIG_KB_LIVING_RESIST_DOWN

/datum/keybinding/living/resist/down(client/user)
	. = ..()
	if(.)
		return
	var/mob/living/L = user.mob
	L.resist()
	return TRUE

/datum/keybinding/living/rest
	hotkey_keys = list("Shift+R")
	classic_keys = list("Unbound")
	name = "rest"
	full_name = "Rest"
	description = "Lay down, or get up."
	keybind_signal = COMSIG_KB_LIVING_REST_DOWN

/datum/keybinding/living/rest/down(client/user)
	. = ..()
	if(.)
		return
	var/mob/living/living_mob = user.mob
	living_mob.lay_down()
	return TRUE

/datum/keybinding/living/toggle_surgery
	name = "toggle_surgery"
	full_name = "Toggle Surgery Mode"
	hotkey_keys = list("Unbound")
	classic_keys = list("Unbound")
	description = "Ready yourself to perform surgery, or not. Also activates or disables Help Intent Safety, if you didn't have that set originally."
	keybind_signal = COMSIG_KB_SURGERY_INTENT_DOWN

/datum/keybinding/living/toggle_surgery/down(client/user)
	. = ..()
	if(.)
		return
	var/datum/action/surgery_toggle/surgery_action = locate() in user.mob.actions
	if(surgery_action)
		surgery_action.action_activate()
		return TRUE

/datum/keybinding/living/mov_intent
	hotkey_keys = list("6")
	classic_keys = list("6")
	name = "mov_intent"
	full_name = "Toggle Walk Mode"
	description = "Switch between running and walking, or Hunt and Stalk as a xeno."
	keybind_signal = COMSIG_KB_MOB_MOVINTENT_DOWN

/datum/keybinding/living/mov_intent/down(client/user)
	. = ..()
	if(.)
		return
	var/mob/living/M = user.mob
	M.toggle_mov_intent()
	return TRUE

/datum/keybinding/living/cancel_camera_view
	hotkey_keys = list("Unbound")
	classic_keys = list("Unbound")
	name = "cancel_camera_view"
	full_name = "Cancel Camera View"
	description = "Reset your view to your mob"
	keybind_signal = COMSIG_KB_LIVING_CANCEL_CAMERA_VIEW

/datum/keybinding/living/cancel_camera_view/down(client/user)
	. = ..()
	if(.)
		return

	var/mob/used_mob = user?.mob
	if(!used_mob)
		return

	used_mob.reset_view(null)
	used_mob.unset_interaction()
	if(isliving(used_mob))
		var/mob/living/living_mob = used_mob
		if(living_mob.cameraFollow)
			living_mob.cameraFollow = null

/datum/keybinding/living/look_up
	hotkey_keys = list("Unbound")
	classic_keys = list("Unbound")
	name = "look_up"
	full_name = "Look Up"
	description = ""
	keybind_signal = COMSIG_KB_MOB_LOOK_UP

/datum/keybinding/living/look_up/down(client/user)
	. = ..()
	if (.)
		return

	if(!isliving(user.mob))
		return

	var/mob/living/user_mob = user.mob
	user_mob.look_up()
	return TRUE

/datum/keybinding/living/draw_card
	hotkey_keys = list("Unbound")
	classic_keys = list("Unbound")
	name = "draw_card"
	full_name = "Draw Card"
	description = ""
	keybind_signal = COMSIG_KB_LIVING_DRAW_CARD

/datum/keybinding/living/draw_card/down(client/user)
	. = ..()
	if (.)
		return

	if(!isliving(user.mob))
		return

	var/mob/living/user_mob = user.mob
	winset(user_mob, null, "command=draw")
	return TRUE

/datum/keybinding/living/draw_x_cards
	hotkey_keys = list("Unbound")
	classic_keys = list("Unbound")
	name = "draw_x_cards"
	full_name = "Draw X Cards"
	description = ""
	keybind_signal = COMSIG_KB_LIVING_DRAW_X_CARDS

/datum/keybinding/living/draw_x_cards/down(client/user)
	. = ..()
	if (.)
		return

	if(!isliving(user.mob))
		return

	var/mob/living/user_mob = user.mob
	winset(user_mob, null, "command=draw-x-cards")
	return TRUE

/datum/keybinding/living/draw_pile_concealed
	hotkey_keys = list("Unbound")
	classic_keys = list("Unbound")
	name = "draw_pile_concealed"
	full_name = "Draw Pile (Concealed)"
	description = ""
	keybind_signal = COMSIG_KB_LIVING_DRAW_PILE_CONCEALED

/datum/keybinding/living/draw_pile_concealed/down(client/user)
	. = ..()
	if (.)
		return

	if(!isliving(user.mob))
		return

	var/mob/living/user_mob = user.mob
	winset(user_mob, null, "command=draw-pile-(concealed)")
	return TRUE

/datum/keybinding/living/deal_card
	hotkey_keys = list("Unbound")
	classic_keys = list("Unbound")
	name = "deal_card"
	full_name = "Deal Card"
	description = ""
	keybind_signal = COMSIG_KB_LIVING_DEAL_CARD

/datum/keybinding/living/deal_card/down(client/user)
	. = ..()
	if (.)
		return

	if(!isliving(user.mob))
		return

	var/mob/living/user_mob = user.mob
	winset(user_mob, null, "command=deal")
	return TRUE
