/datum/effects/xeno_structure_reinforcement
	effect_name = "structure_reinforcement"
	duration = null
	flags = DEL_ON_DEATH | INF_DURATION
	var/previous_health = 0
	var/bonus_health = 0
	var/original_color = null

/datum/effects/xeno_structure_reinforcement/New(atom/A, mob/from = null, last_dmg_source = null, zone = "chest", ttl = 3 SECONDS, bonus_health = 6000)
	. = ..(A, from, last_dmg_source, zone)

	src.bonus_health = bonus_health

	original_color = A.color
	if(istype(A, /obj/structure/mineral_door/resin))
		var/obj/structure/mineral_door/resin/door = A
		previous_health = door.health
	else if(istype(A, /turf/closed/wall/resin))
		var/turf/closed/wall/resin/wall = A
		previous_health = wall.damage

	set_reinforced(TRUE)
	QDEL_IN(src, ttl)


/datum/effects/xeno_structure_reinforcement/validate_atom(atom/A)
	if(istype(A, /obj/structure/mineral_door/resin) || istype(A, /turf/closed/wall/resin))
		return TRUE

	return FALSE

/datum/effects/xeno_structure_reinforcement/proc/set_reinforced(active)
	if(QDELETED(affected_atom))
		return
	affected_atom.color = active ? "#FFFF00" : original_color
	if(istype(affected_atom, /obj/structure/mineral_door/resin))
		var/obj/structure/mineral_door/resin/door = affected_atom
		door.health = active ? previous_health + bonus_health : previous_health
		door.sync_door_health()
		if(door.upper_door)
			door.upper_door.color = door.color
	else if(istype(affected_atom, /turf/closed/wall/resin))
		var/turf/closed/wall/resin/wall = affected_atom
		wall.damage = previous_health
		wall.damage_cap += active ? bonus_health : -bonus_health
		wall.update_icon()
		if(wall.upper_wall)
			wall.upper_wall.color = wall.color
			wall.upper_wall.sync_from_base()

/datum/effects/xeno_structure_reinforcement/Destroy()
	set_reinforced(FALSE)
	return ..()
