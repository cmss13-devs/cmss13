/// Xenos must be crawling to cling and can haul a human along the wall.
/datum/component/wall_cling/xeno
	shadow_type = /obj/effect/overlay/wall_cling_shadow/xeno

/datum/component/wall_cling/xeno/Initialize()
	if(!isxeno(parent))
		return COMPONENT_INCOMPATIBLE
	return ..()

/datum/component/wall_cling/xeno/can_grip()
	var/mob/living/carbon/xenomorph/xeno = climber
	return xeno.xeno_crawling && ..()

/datum/component/wall_cling/xeno/notify_grip()
	to_chat(climber, SPAN_XENONOTICE("We cling to [surface]. Click it on Help intent to climb up or down. Resist, run, or move away to release."))

/datum/component/wall_cling/xeno/is_forced_immobilization()
	return HAS_TRAIT_FROM(climber, TRAIT_IMMOBILIZED, XENO_THROW_TRAIT)

/datum/component/wall_cling/xeno/can_rotate_sprite()
	var/mob/living/carbon/xenomorph/xeno = climber
	return icon_exists(xeno.icon, "[xeno.get_strain_icon()] [xeno.caste.caste_type] Crawling")

/// Catch a new surface on impact, leaving ordinary landings in Hunt.
/mob/living/carbon/xenomorph/proc/cling_after_launch(atom/previous_surface)
	if(!wall_cling || wall_cling.surface || !can_crawl_on_walk())
		return
	var/atom/support = wall_cling.get_impact_surface(launch_metadata?.impact, previous_surface)
	if(!support)
		return
	var/previous_intent = m_intent
	set_movement_intent(MOVE_INTENT_WALK)
	if(!wall_cling.start(support))
		set_movement_intent(previous_intent)

/// A solid impact can queue a bounce before the landing callback restores the grip.
/mob/living/carbon/xenomorph/rebound(oldloc, launched_speed)
	if(wall_cling?.surface)
		return
	return ..()

/obj/effect/overlay/wall_cling_shadow/xeno
	var/mutable_appearance/haul_shadow

/obj/effect/overlay/wall_cling_shadow/xeno/copy_pose(mob/living/carbon/xenomorph/climber, direction)
	var/turned = wall_direction != direction || dir != climber.dir
	..()
	if(!haul_shadow)
		show_haul(climber.hauled_mob?.resolve())
	else if(turned)
		align_haul()

/obj/effect/overlay/wall_cling_shadow/xeno/proc/show_haul(mob/living/carbon/human/victim)
	if(haul_shadow || QDELETED(victim))
		return
	haul_shadow = mutable_appearance(victim.get_wall_cling_shadow_icon(), victim.get_wall_cling_shadow_state())
	align_haul()
	RegisterSignal(victim, list(COMSIG_MOB_UNHAULED, COMSIG_PARENT_QDELETING), PROC_REF(clear_haul))

/obj/effect/overlay/wall_cling_shadow/xeno/proc/align_haul()
	overlays -= haul_shadow
	var/offset = world.icon_size * 0.5 - 7
	haul_shadow.pixel_x = offset * ((wall_direction == EAST) - (wall_direction == WEST))
	haul_shadow.pixel_y = offset * ((wall_direction == NORTH) - (wall_direction == SOUTH))
	var/angle = 90
	if(wall_direction == EAST)
		angle = 0
	else if(wall_direction == WEST)
		angle = 180
	if(dir == WEST)
		angle += 180
	haul_shadow.transform = matrix(angle, MATRIX_ROTATE)
	overlays += haul_shadow

/obj/effect/overlay/wall_cling_shadow/xeno/proc/clear_haul(mob/living/carbon/human/victim)
	SIGNAL_HANDLER
	UnregisterSignal(victim, list(COMSIG_MOB_UNHAULED, COMSIG_PARENT_QDELETING))
	overlays -= haul_shadow
	haul_shadow = null
