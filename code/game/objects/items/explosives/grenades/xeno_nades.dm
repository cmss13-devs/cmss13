// Praetorian Neurotoxin grenade.
/obj/item/explosive/grenade/xeno_acid_grenade
	name = "acid ball"
	desc = "A small, pulsating ball of gas."
	icon_state = "neuro_nade"
	det_time = 30
	item_state = "neuro_nade"

	rebounds = FALSE

	var/shrapnel_count = 14
	var/shrapnel_type = /datum/ammo/xeno/acid/prae_nade

/obj/item/explosive/grenade/xeno_acid_grenade/prime()
	create_shrapnel(loc, shrapnel_count, , ,shrapnel_type, cause_data)
	qdel(src)
	..()

/obj/item/explosive/grenade/xeno_acid_grenade/instant
	//det_time = 0

/obj/item/explosive/grenade/xeno_acid_grenade/instant/Initialize(mapload, acid_stacks, mob/living/carbon/xenomorph/ball_shooter)
	. = ..()
	cause_data = create_cause_data(initial(ball_shooter.caste_type), ball_shooter)
	prime(acid_stacks)

/obj/item/explosive/grenade/xeno_acid_grenade/instant/prime(acid_stacks)
	create_shrapnel(loc, shrapnel_count, , ,shrapnel_type, cause_data, bonus_damage = acid_stacks)
	qdel(src)
	..()
