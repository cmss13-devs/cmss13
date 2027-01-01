/*
 * Special Structures
 */
/obj/effect/alien/resin/special
	name = "Special Resin Structure"
	icon = 'icons/mob/xenos/structures64x64.dmi'
	icon_state = ""
	pixel_x = -16
	pixel_y = -16
	health = 200
	var/maxhealth = 200

	density = TRUE
	unacidable = TRUE
	anchored = TRUE
	block_range = 1
	var/boosted_structure = FALSE
	var/protection_level = TURF_PROTECTION_NONE

	plane = FLOOR_PLANE

	/// Tells the structure if they are being deleted because of hijack
	var/hijack_delete = FALSE
	/// Whether or not this has a forced hive
	var/forced_hive = FALSE
	var/failed_build = FALSE
	var/broadcast_destroy = TRUE

/obj/effect/alien/resin/special/get_examine_text(mob/user)
	. = ..()
	if(isxeno(user) || isobserver(user))
		var/health_portion = health/maxhealth
		switch(health_portion)
			if(0 to 0.25)
				. += SPAN_WARNING("[src] is about to fall apart!")
				return
			if(0.25 to 0.5)
				. += SPAN_WARNING("[src] looks severely damaged!")
				return
			if(0.5 to 0.75)
				. += ("[src] is slightly damaged.")
				return
			else
				. += ("[src] is healthy.")

/obj/effect/alien/resin/special/Initialize(mapload, hive_ref)
	. = ..()
	maxhealth = health

	if(!forced_hive && hive_ref)
		linked_hive = hive_ref
	else
		linked_hive = GLOB.hive_datum[hivenumber]

	set_hive_data(src, hivenumber)

	if(!linked_hive.add_special_structure(src))
		failed_build = TRUE
		return INITIALIZE_HINT_QDEL

	START_PROCESSING(SSfastobj, src)
	update_icon()

/obj/effect/alien/resin/special/Destroy()
	if(linked_hive)
		linked_hive.remove_special_structure(src)
		announce_destruction()
	linked_hive = null
	STOP_PROCESSING(SSfastobj, src)

	. = ..()

/obj/effect/alien/resin/special/proc/announce_destruction()
	if(linked_hive.living_xeno_queen && !failed_build && broadcast_destroy)
		xeno_message("Hive: \A [name] has been destroyed at [sanitize_area(get_area_name(src))]!", 3, linked_hive.hivenumber)

/obj/effect/alien/resin/special/attack_alien(mob/living/carbon/xenomorph/M)
	if(M.can_destroy_special() || M.hivenumber != linked_hive.hivenumber)
		return ..()

/obj/effect/alien/resin/special/get_projectile_hit_boolean(obj/projectile/firing_projectile)
	if(firing_projectile.original == src || firing_projectile.original == get_turf(src))
		return TRUE

	return FALSE

/obj/effect/alien/resin/special/proc/enable_boost(source, hive_purchaser)
	SIGNAL_HANDLER
	if(hive_purchaser != src.linked_hive.hivenumber)
		return
	else
		boosted_structure = TRUE
/obj/effect/alien/resin/special/proc/disable_boost(source, hive_purchaser)
	SIGNAL_HANDLER
	if(hive_purchaser != src.linked_hive.hivenumber)
		return
	else
		boosted_structure = FALSE


