/datum/component/tracking_bullets
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS

	var/mob/living/shooter
	var/timerid
	var/ping_range = 9
	var/ping_accum = 0
	var/list/active_blips = list()
	var/blip_duration = 2 SECONDS

/datum/component/tracking_bullets/Initialize(mob/living/fired_by, blip_duration = 2 SECONDS)
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

	shooter = fired_by
	src.blip_duration = blip_duration
	RegisterSignal(parent, COMSIG_MOB_DEATH, PROC_REF(on_target_death))
	START_PROCESSING(SSdcs, src)
	timerid = addtimer(CALLBACK(src, PROC_REF(expire)), 10 SECONDS, TIMER_STOPPABLE)

/datum/component/tracking_bullets/InheritComponent(datum/component/tracking_bullets/old_component, is_dupe, mob/living/fired_by, blip_duration = 2 SECONDS)
	if(timerid)
		deltimer(timerid)
	src.blip_duration = blip_duration
	timerid = addtimer(CALLBACK(src, PROC_REF(expire)), 10 SECONDS, TIMER_STOPPABLE)

/datum/component/tracking_bullets/Destroy()
	if(timerid)
		deltimer(timerid)
		timerid = null
	STOP_PROCESSING(SSdcs, src)
	UnregisterSignal(parent, COMSIG_MOB_DEATH)
	for(var/list/blip_data as anything in active_blips)
		var/mob/living/carbon/human/viewer = blip_data[1]
		var/obj/effect/detector_blip/blip_effect = blip_data[2]
		if(viewer && viewer.client)
			viewer.client.remove_from_screen(blip_effect)
		qdel(blip_effect)
	active_blips = null
	shooter = null
	return ..()

/datum/component/tracking_bullets/proc/expire()
	timerid = null
	qdel(src)

/datum/component/tracking_bullets/proc/on_target_death(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/component/tracking_bullets/process(delta_time)
	if(QDELETED(parent))
		qdel(src)
		return

	ping_accum += delta_time
	if(ping_accum < 1)
		return
	ping_accum -= 1

	var/mob/living/tagged_mob = parent
	var/turf/target_turf = get_turf(tagged_mob)
	if(!target_turf)
		return

	var/list/atom/movable/candidates = SSmapgrids.get_movables_in_region(target_turf.z, target_turf.x - ping_range, target_turf.x + ping_range, target_turf.y - ping_range, target_turf.y + ping_range)

	for(var/mob/living/carbon/human/viewer in candidates)
		if(!viewer.client)
			continue
		if(viewer.stat)
			continue
		if(!shooter || viewer.faction != shooter.faction)
			continue
		show_tracker_blip(viewer, tagged_mob)

	playsound(target_turf, pick('sound/items/detector_ping_1.ogg', 'sound/items/detector_ping_2.ogg', 'sound/items/detector_ping_3.ogg', 'sound/items/detector_ping_4.ogg'), 60, 0, 7, 2) // play even if nobody is present to simulate "its a bullet bro"

/datum/component/tracking_bullets/proc/show_tracker_blip(mob/living/carbon/human/viewer, mob/living/tagged_mob)
	if(!viewer.client)
		return
	if(QDELETED(tagged_mob))
		return

	var/obj/effect/detector_blip/blip_effect = new /obj/effect/detector_blip()

	var/c_view = viewer.client.view
	var/view_x_offset = 0
	var/view_y_offset = 0
	if(c_view > 7) //screenwide
		if(viewer.client.get_pixel_x() >= 0)
			view_x_offset = floor(viewer.client.get_pixel_x() / 32)
		else
			view_x_offset = ceil(viewer.client.get_pixel_x() / 32)
		if(viewer.client.get_pixel_y() >= 0)
			view_y_offset = floor(viewer.client.get_pixel_y() / 32)
		else
			view_y_offset = ceil(viewer.client.get_pixel_y() / 32)

	var/diff_dir_x = 0
	var/diff_dir_y = 0
	if(tagged_mob.x > viewer.x + c_view + view_x_offset)
		diff_dir_x = 4
	else if(tagged_mob.x < viewer.x - c_view + view_x_offset)
		diff_dir_x = 8
	if(tagged_mob.y > viewer.y + c_view + view_y_offset)
		diff_dir_y = 1
	else if(tagged_mob.y < viewer.y - c_view + view_y_offset)
		diff_dir_y = 2

	if(diff_dir_x || diff_dir_y)
		blip_effect.icon_state = "detector_blip_dir"
		blip_effect.setDir(diff_dir_x + diff_dir_y)
	else
		blip_effect.icon_state = "detector_blip"
		blip_effect.setDir(initial(blip_effect.dir))

	var/inset_x = 0
	var/inset_y = 0
	if(diff_dir_x)
		inset_x = diff_dir_x == EAST ? -SCREEN_BORDER_WIDTH : SCREEN_BORDER_WIDTH
	if(diff_dir_y)
		inset_y = diff_dir_y == NORTH ? -SCREEN_BORDER_WIDTH : SCREEN_BORDER_WIDTH

	blip_effect.screen_loc = "[clamp(c_view + 1 - view_x_offset + (tagged_mob.x - viewer.x), 1, 2*c_view+1)]:[inset_x],[clamp(c_view + 1 - view_y_offset + (tagged_mob.y - viewer.y), 1, 2*c_view+1)]:[inset_y]"

	viewer.client.add_to_screen(blip_effect)

	var/list/blip_data = list(viewer, blip_effect)
	active_blips += list(blip_data)
	addtimer(CALLBACK(src, PROC_REF(clear_tracker_blip), viewer, blip_effect, blip_data), blip_duration)

/datum/component/tracking_bullets/proc/clear_tracker_blip(mob/living/carbon/human/viewer, obj/effect/detector_blip/blip_effect, list/blip_data)
	active_blips -= list(blip_data)
	if(viewer && viewer.client)
		viewer.client.remove_from_screen(blip_effect)
	qdel(blip_effect)
