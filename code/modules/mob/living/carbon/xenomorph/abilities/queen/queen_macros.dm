/datum/action/xeno_action/verb/verb_gut()
	set category = "Alien"
	set name = "Gut"
	set hidden = TRUE
	var/action_name = "Gut"
	handle_xeno_macro(src, action_name)

/datum/action/xeno_action/verb/verb_weed_ripple()
	set category = "Alien"
	set name = "Weed Ripple"
	set hidden = TRUE
	handle_xeno_macro(src, /datum/action/xeno_action/activable/queen_weed_ability/weed_ripple::name)

/datum/action/xeno_action/verb/verb_closing_bloom()
	set category = "Alien"
	set name = "Closing Bloom"
	set hidden = TRUE
	handle_xeno_macro(src, /datum/action/xeno_action/activable/queen_weed_ability/closing_bloom::name)

/datum/action/xeno_action/verb/verb_brood_aegis()
	set category = "Alien"
	set name = "Brood Aegis"
	set hidden = TRUE
	handle_xeno_macro(src, /datum/action/xeno_action/activable/queen_weed_ability/brood_aegis::name)

/datum/action/xeno_action/verb/verb_reclamation_pulse()
	set category = "Alien"
	set name = "Reclamation Pulse"
	set hidden = TRUE
	handle_xeno_macro(src, /datum/action/xeno_action/activable/queen_weed_ability/reclamation_pulse::name)

/datum/action/xeno_action/verb/verb_projected_resin()
	set category = "Alien"
	set name = "Projected Resin"
	set hidden = TRUE
	handle_xeno_macro(src, /datum/action/xeno_action/activable/secrete_resin/remote/queen::name)

/datum/action/xeno_action/verb/verb_expand_weeds()
	set category = "Alien"
	set name = "Expand Weeds"
	set hidden = TRUE
	handle_xeno_macro(src, /datum/action/xeno_action/activable/expand_weeds::name)

/datum/action/xeno_action/verb/verb_give_plasma()
	set category = "Alien"
	set name = "Give Plasma"
	set hidden = TRUE
	handle_xeno_macro(src, /datum/action/xeno_action/activable/queen_give_plasma::name)

/datum/action/xeno_action/verb/verb_select_resin()
	set category = "Alien"
	set name = "Select Resin"
	set hidden = TRUE
	handle_xeno_macro(src, /datum/action/xeno_action/onclick/choose_resin/queen_macro::name)
