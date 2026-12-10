//Look Sir, free crabs!
/mob/living/simple_animal/small/crab
	name = "crab"
	desc = "A hard-shelled crustacean. Seems quite content to lounge around all the time."
	icon_state = "crab"
	icon_living = "crab"
	icon_dead = "crab_dead"
	mob_size = MOB_SIZE_SMALL
	speak_emote = list("clicks")
	emote_hear = list("clicks.")
	emote_see = list("clacks.")
	speak_chance = 1
	turns_per_move = 5
	meat_type = /obj/item/reagent_container/food/snacks/meat
	response_help  = "pets the"
	response_disarm = "gently pushes aside the"
	response_harm   = "stomps the"
	stop_automated_movement = 1
	friendly = "pinches"
	black_market_value = 50
	dead_black_market_value = 40 // crab meat is a delicacy

/mob/living/simple_animal/small/crab/Move(NewLoc, direct)
	if((flags_atom & DIRLOCK))
		var/list/perpendiculars = get_perpen_dir(dir)
		if(length(perpendiculars) && (direct == perpendiculars[1] || direct == perpendiculars[2]))
			next_move_slowdown -= MOVE_REDUCTION_DIRECTION_LOCKED * 2 // Crabs move faster if they dirlock and move orthogonally
		else
			next_move_slowdown += MOVE_REDUCTION_DIRECTION_LOCKED // * 2, due to normal slowdown
	. = ..()

/mob/living/simple_animal/small/crab/Life(delta_time)
	..()
	//CRAB movement
	if(!ckey && !stat)
		if(isturf(src.loc) && !resting && !buckled) //This is so it only moves if it's not inside a closet, gentics machine, etc.
			turns_since_move++
			if(turns_since_move >= turns_per_move)
				Move(get_step(src,pick(4,8)))
				turns_since_move = 0
	regenerate_icons()

//COFFEE! SQUEEEEEEEEE!
/mob/living/simple_animal/small/crab/Coffee
	name = "Coffee"
	real_name = "Coffee"
	desc = "It's Coffee, the other pet!"
	response_help  = "pets"
	response_disarm = "gently pushes aside"
	response_harm   = "stomps"
