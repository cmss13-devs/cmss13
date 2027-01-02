/obj/deployer
	density = FALSE
	opacity = FALSE
	invisibility = 101
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	flags_atom = NO_ZFALL
	unacidable = TRUE
	explo_proof = TRUE
	anchored = TRUE

/obj/deployer/shuttle/dropship
	icon = 'icons/obj/structures/machinery/omaha/misc.dmi'
	icon_state = "deployer"
	var/obj/docking_port/mobile/marine_dropship/linked_dropship
	var/deployable
	var/list/linked_items = list()

/obj/deployer/shuttle/dropship/Destroy(force)
	linked_dropship = null
	QDEL_LIST(linked_items)
	return ..()

/obj/deployer/shuttle/dropship/proc/hide_linked_items()
	for(var/obj/item in linked_items)
		if(!item.loc)
			continue
		item.moveToNullspace()
		item.update_light()

/obj/deployer/shuttle/dropship/ramp_button
	var/obj/structure/machinery/door_control/dropship_ramp_dummy/linked_button
	deployable = /obj/structure/machinery/door_control/dropship_ramp_dummy

/obj/deployer/shuttle/dropship/ramp_button/omaha
	deployable = /obj/structure/machinery/door_control/dropship_ramp_dummy/omaha_aft
/obj/deployer/shuttle/dropship/ramp_button/midway
	deployable = /obj/structure/machinery/door_control/dropship_ramp_dummy/midway_aft

/obj/deployer/shuttle/dropship/ramp_button/Destroy(force)
	linked_button = null
	return ..()

/obj/deployer/shuttle/dropship/ramp_button/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	var/turf/open/turf_below = SSmapping.get_turf_below(loc)
	if(turf_below)
		if(linked_button)
			linked_button.forceMove(turf_below)
			linked_button.pixel_y = 16
		else
			for(var/obj/structure/machinery/door_control/shuttle_ramp/original_button in range(8, loc))
				linked_button = new deployable(turf_below)
				linked_items += linked_button
				linked_button.pixel_y = 16
				linked_button.layer = FLY_LAYER
				linked_button.alpha = 215
				linked_button.linked_dropship = original_button.linked_dropship
				linked_button.linked_ramp_control = original_button
				linked_button.linked_single_controller = original_button.linked_single_controller
				break
	else
		linked_button?.moveToNullspace()

/obj/deployer/shuttle/dropship/belly
	var/obj/structure/shuttle/part/fuel_lines/lines
	deployable = /obj/structure/shuttle/part/fuel_lines

/obj/deployer/shuttle/dropship/belly/omaha
	deployable = /obj/structure/shuttle/part/fuel_lines/omaha

/obj/deployer/shuttle/dropship/belly/midway
	deployable = /obj/structure/shuttle/part/fuel_lines/midway

/obj/deployer/shuttle/dropship/belly/Destroy(force)
	lines = null
	return ..()

/obj/deployer/shuttle/dropship/belly/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	. = ..()
	var/turf/target_turf = locate(x-5, y, z)
	if(target_turf)
		var/turf/final_turf = SSmapping.get_turf_below(target_turf)
		if(final_turf)
			if(lines)
				lines.forceMove(final_turf)
			else
				lines = new deployable(final_turf)
				linked_items += lines
			return

	if(lines)
		lines.moveToNullspace()

/obj/deployer/shuttle/dropship/landing_gear
	var/offset_x = -16
	var/offset_y = -19
	var/map_offset_x
	var/map_offset_y
	var/obj/structure/shuttle/part/dropship_mohawk/landing_gear_big/land_gear
	var/vent_id
	var/obj/structure/shuttle/part/dropship_mohawk/landing_hatch_big/hatch_big
	deployable = /obj/structure/shuttle/part/dropship_mohawk/landing_gear_big
	var/deployable2 = /obj/structure/shuttle/part/dropship_mohawk/landing_hatch_big // get this a better name please

/obj/deployer/shuttle/dropship/landing_gear/omaha
	deployable = /obj/structure/shuttle/part/dropship_mohawk/landing_gear_big/omaha
	deployable2 = /obj/structure/shuttle/part/dropship_mohawk/landing_hatch_big/omaha

/obj/deployer/shuttle/dropship/landing_gear/midway
	deployable = /obj/structure/shuttle/part/dropship_mohawk/landing_gear_big/midway
	deployable2 = /obj/structure/shuttle/part/dropship_mohawk/landing_hatch_big/midway

/obj/deployer/shuttle/dropship/landing_gear/Destroy()
	land_gear = null
	hatch_big = null
	return ..()

/obj/deployer/shuttle/dropship/landing_gear/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	. = ..()
	if(!is_reserved_level(z))
		var/turf/target_turf = locate(x + map_offset_x, y + map_offset_y, z)
		if(target_turf)
			var/turf/open/final_turf = SSmapping.get_turf_below(target_turf)
			if(final_turf)
				if(land_gear)
					land_gear.forceMove(final_turf)
				else
					land_gear = new deployable(final_turf, linked_dropship, vent_id)
					linked_items += land_gear
					land_gear.setDir(dir)
				if(hatch_big)
					hatch_big.forceMove(final_turf)
				else
					hatch_big = new deployable2(final_turf)
					linked_items += hatch_big
					hatch_big.setDir(dir)
					hatch_big.pixel_x = offset_x
					hatch_big.pixel_y = offset_y
				return

	if(land_gear)
		land_gear.moveToNullspace()
		land_gear.update_light()
	if(hatch_big)
		hatch_big.moveToNullspace()

/obj/deployer/shuttle/dropship/fuel_attachment_point
	name = "fuel attachment p. deployer"
	icon_state = "deployer_fuel"
	var/obj/effect/attach_point/linked_point
	var/offset_x
	var/offset_y

/obj/deployer/shuttle/dropship/fuel_attachment_point/omaha
	deployable = /obj/effect/attach_point/fuel/dropship_omaha

/obj/deployer/shuttle/dropship/fuel_attachment_point/midway
	deployable = /obj/effect/attach_point/fuel/dropship_midway

/obj/deployer/shuttle/dropship/fuel_attachment_point/Destroy(force)
	linked_point = null
	return ..()

/obj/deployer/shuttle/dropship/fuel_attachment_point/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	. = ..()
	var/turf/open/t_below = SSmapping.get_turf_below(loc)
	if(t_below)
		if(linked_point)
			linked_point.forceMove(t_below)
			linked_point.installed_equipment?.forceMove(t_below)
		else
			linked_point = new deployable(t_below)
			linked_items += linked_point
			linked_point.layer = FLY_LAYER + 0.01
			linked_point.alpha = 225
			linked_point.pixel_x = offset_x
			linked_point.pixel_y = offset_y
	else if(linked_point)
		linked_point.moveToNullspace()
		linked_point.installed_equipment?.moveToNullspace()

/obj/deployer/shuttle/dropship/hardpoints
	icon_state = "deployer_gun"
	var/obj/effect/attach_point_dummy/linked_bottom
	var/map_offset_x
	var/map_offset_y
	var/offset_x
	var/offset_y

/obj/deployer/shuttle/dropship/hardpoints/omaha
	deployable = /obj/effect/attach_point_dummy/omaha

/obj/deployer/shuttle/dropship/hardpoints/midway
	deployable = /obj/effect/attach_point_dummy/midway

/obj/deployer/shuttle/dropship/hardpoints/Destroy(force)
	linked_bottom = null
	return ..()

/obj/deployer/shuttle/dropship/hardpoints/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	var/turf/open/target_turf = locate(x + map_offset_x, y + map_offset_y, z)
	if(target_turf)
		var/turf/open/final_turf = SSmapping.get_turf_below(target_turf)
		if(final_turf)
			if(linked_bottom)
				linked_bottom.forceMove(final_turf)
			else
				linked_bottom = new deployable(final_turf)
				linked_items += linked_bottom
				linked_bottom.layer = FLY_LAYER + 0.01
				for(var/obj/effect/attach_point/attachie in loc)
					linked_bottom.linked_attach_point = attachie
					linked_bottom.name = linked_bottom.linked_attach_point.name
					attachie.linked_bottom_point = linked_bottom
					linked_bottom.pixel_x = offset_x
					linked_bottom.pixel_y = offset_y
					break
			return

	linked_bottom?.moveToNullspace()

/obj/deployer/shuttle/dropship/gibber
	icon_state = "deployer_gibber"

/obj/deployer/shuttle/dropship/gibber/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(!. || moving_dock != linked_dropship || linked_dropship.is_serica_hijack())
		return
	var/turf/turf_below = SSmapping.get_turf_below(loc)
	if(turf_below)
		for(var/atom/movable/thing as anything in turf_below)
			turf_below.shuttleCrushThing(thing, linked_dropship)

/obj/effect/drosphip_ramp_shadow
	icon = 'icons/obj/structures/machinery/omaha/shadow.dmi'
	icon_state = "shadowblast"
	unacidable = TRUE
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	opacity = FALSE
	density = FALSE
	flags_atom = NO_ZFALL
	alpha = 0

/obj/effect/drosphip_ramp_shadow/proc/set_icon_state(raise = TRUE, forced = FALSE)
	var/timerr = forced ? 50 : 10
	if(raise)
		animate(src, time = timerr, loop = FALSE, alpha = 0)
		alpha = 0
	else
		animate(src, time = timerr, loop = FALSE, alpha = 255)
		alpha = 255

/// ramp ///

/obj/deployer/shuttle/dropship/dummy_part // used to manipulate turfs, since we can't move them
	icon = 'icons/turf/floors/floors.dmi'
	icon_state = "noop"
	var/mode = ""
	var/lowered = FALSE
	opacity = FALSE
	density = FALSE
	invisibility = 101
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	flags_atom = NO_ZFALL

	var/obj/structure/linked_deployable
	var/deployable2
	var/cached_icon
	var/cached_icon_state

/obj/deployer/shuttle/dropship/dummy_part/omaha
	deployable = /turf/open_space

/obj/deployer/shuttle/dropship/dummy_part/omaha/adjustable_first
	mode = SHUTTLE_RAMP_FIRST
	deployable = /turf/open_space

/obj/deployer/shuttle/dropship/dummy_part/omaha/adjustable_second
	mode = SHUTTLE_RAMP_SECOND
	deployable = /turf/open_space
	deployable2 = /obj/structure/shuttle/part/dropship_omaha/structure_ramp

/obj/deployer/shuttle/dropship/dummy_part/omaha/adjustable_third
	mode = SHUTTLE_RAMP_THIRD
	deployable = /turf/open_space
	deployable2 = /obj/structure/shuttle/part/dropship_omaha/structure_ramp

/obj/deployer/shuttle/dropship/dummy_part/omaha/adjustable_fourth
	mode = SHUTTLE_RAMP_FOURTH
	deployable = /turf/open_space
	deployable2 = /obj/structure/stairs/multiz/up/dropship_ramp/omaha

/obj/deployer/shuttle/dropship/dummy_part/omaha/adjustable_fifth
	mode = SHUTTLE_RAMP_FIFTH
	flags_atom = NO_ZFALL|ON_BORDER
	deployable = /turf/closed/shuttle/dropship_omaha/wall_mid_52
	deployable2 = /obj/structure/stairs/multiz/down/dropship_ramp/omaha

/obj/deployer/shuttle/dropship/dummy_part/midway
	deployable = /turf/closed/shuttle/dropship_midway

//// midway ////

/obj/deployer/shuttle/dropship/dummy_part/midway/adjustable_first
	mode = SHUTTLE_RAMP_FIRST
	deployable = /turf/open_space

/obj/deployer/shuttle/dropship/dummy_part/midway/adjustable_second
	mode = SHUTTLE_RAMP_SECOND
	deployable = /turf/open_space
	deployable2 = /obj/structure/shuttle/part/dropship_midway/structure_ramp

/obj/deployer/shuttle/dropship/dummy_part/midway/adjustable_third
	mode = SHUTTLE_RAMP_THIRD
	deployable = /turf/open_space
	deployable2 = /obj/structure/shuttle/part/dropship_midway/structure_ramp

/obj/deployer/shuttle/dropship/dummy_part/midway/adjustable_fourth
	mode = SHUTTLE_RAMP_FOURTH
	deployable = /turf/open_space
	deployable2 = /obj/structure/stairs/multiz/up/dropship_ramp/midway

/obj/deployer/shuttle/dropship/dummy_part/midway/adjustable_fifth
	mode = SHUTTLE_RAMP_FIFTH
	flags_atom = NO_ZFALL|ON_BORDER
	deployable = /turf/closed/shuttle/dropship_midway/wall_mid_52
	deployable2 = /obj/structure/stairs/multiz/down/dropship_ramp/midway

/obj/deployer/shuttle/dropship/m90_minigun
	icon = 'icons/obj/structures/machinery/midway/misc_96x96.dmi'
	icon_state = "m90_minigun_deployer"
	deployable = /obj/structure/dropship_equipment/weapon/heavygun/m90_minigun
	var/deployable2 = /obj/effect/attach_point/weapon/dropship_midway/nose
	invisibility = 0
	layer = UNDER_TURF_LAYER
	var/obj/structure/dropship_equipment/weapon/heavygun/m90_minigun/linked_m90
	var/obj/effect/attach_point/weapon/dropship_midway/nose/linked_nose

/obj/deployer/shuttle/dropship/m90_minigun/Destroy(force)
	linked_m90 = null
	linked_nose = null
	return ..()

/obj/deployer/shuttle/dropship/m90_minigun/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	. = ..()
	if(linked_dropship?.is_serica_hijack())
		return
	var/turf/turf_below = SSmapping.get_turf_below(loc)
	if(turf_below)
		if(linked_nose)
			linked_nose.forceMove(turf_below)
			linked_nose.installed_equipment?.forceMove(turf_below)
		else
			linked_m90 = new deployable(turf_below)
			linked_nose = new deployable2(turf_below)
			linked_m90.linked_shuttle = linked_dropship

			linked_nose.install_equipment(linked_m90)

			linked_items += linked_m90
			linked_items += linked_nose

			linked_m90.pixel_x = pixel_x
			linked_m90.pixel_y = pixel_y
			linked_nose.pixel_x = pixel_x
			linked_nose.pixel_y = pixel_y
	else if(linked_nose)
		linked_nose.moveToNullspace()
		linked_nose.installed_equipment?.moveToNullspace()

/obj/deployer/shuttle/dropship/roof_loader
	var/list/linked_fauxes = list()
	var/datum/map_template/shuttle_roof/roof_template
	var/template_preset = "abstract"
	var/deployed_already = FALSE
	var/our_glob_list

	deployable = /turf/open/shuttle/dropship/midway/basic/invisible
	var/deployable2 = /turf/open/shuttle/dropship/midway/openspace // name this better please

/obj/deployer/shuttle/dropship/roof_loader/Initialize()
	. = ..()
	if(template_preset == "abstract") //So spawning an abstract tent won't fail create and destroy
		return
	set_template(SSmapping.shuttle_roof_templates[template_preset])
	if(!roof_template)
		CRASH("[src] initialized with roof template preset, \"[template_preset]\", that does not exist.")

/obj/deployer/shuttle/dropship/roof_loader/Destroy()
	linked_fauxes = null
	roof_template = null
	return ..()

/obj/deployer/shuttle/dropship/roof_loader/omaha
	template_preset = "omaha"
	deployable = /turf/open/shuttle/dropship/omaha/basic/invisible

/obj/deployer/shuttle/dropship/roof_loader/omaha/Initialize()
	. = ..()
	our_glob_list = GLOB.omaha_roof_fauxes

/obj/deployer/shuttle/dropship/roof_loader/midway
	template_preset = "midway"
	deployable = /turf/open/shuttle/dropship/midway/basic/invisible

/obj/deployer/shuttle/dropship/roof_loader/midway/Initialize()
	. = ..()
	our_glob_list = GLOB.midway_roof_fauxes

/obj/deployer/shuttle/dropship/roof_loader/proc/set_template(datum/map_template/new_template)
	if(!istype(new_template))
		return
	roof_template = new_template

/obj/deployer/shuttle/dropship/roof_loader/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(deployed_already)
		if(is_ground_level(z) || linked_dropship.is_hijacked && !is_reserved_level(z))
			var/turf/our_loc
			for(var/obj/faux_turf/open/dropship/roof/fauxie in linked_fauxes)
				our_loc = fauxie.loc
				if(!our_loc)
					continue
				our_loc.ScrapeAway()
				fauxie.saved_turf = fauxie.loc
				fauxie.moveToNullspace()

/obj/deployer/shuttle/dropship/roof_loader/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(deployed_already)
		for(var/obj/faux_turf/open/dropship/roof/fauxie in linked_fauxes)
			fauxie.saved_turf.update_vis_contents()

/obj/deployer/shuttle/dropship/roof_loader/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	. = ..()
	var/obj/docking_port/stationary/berth = linked_dropship?.get_docked()
	if(ispath(berth?.area_type, /area/shuttle/serica) || linked_dropship?.is_serica_hijack())
		return
	if(is_ground_level(z) || linked_dropship.is_hijacked && !is_reserved_level(z))
		var/turf/target_turf = SSmapping.get_turf_above(loc)
		if(target_turf)
			if(deployed_already)
				move_into_position(target_turf)
				place_walkable()
				crush_shit()
				update_visuals()
			else
				roof_template.load(target_turf, TRUE, FALSE)
				setup_link()
				update_fauxes_icons()
				place_walkable()
				crush_shit()
				update_visuals()
				deployed_already = TRUE

/obj/deployer/shuttle/dropship/roof_loader/proc/setup_link()
	var/turf/turf_above = SSmapping.get_turf_above(loc)
	if(turf_above)
		for(var/obj/faux_turf/open/dropship/roof/our_faux in range(12, turf_above))
			linked_fauxes += our_faux
			our_faux.recorded_offset_X = our_faux.x - x
			our_faux.recorded_offset_Y = our_faux.y - y

/obj/deployer/shuttle/dropship/roof_loader/proc/update_fauxes_icons()
	var/count_X = 0
	var/count_Y = 0
	for(var/obj/faux_turf/open/dropship/roof/fauxie in our_glob_list)
		fauxie.icon_state = "[count_X],[count_Y]"
		count_X ++
		if(count_X == 17)
			count_X = 0
			count_Y ++
	for(var/obj/faux_turf/open/dropship/roof/empty_space/useless in linked_fauxes)
		linked_fauxes -= useless
		QDEL_NULL(useless)

/obj/deployer/shuttle/dropship/roof_loader/proc/place_walkable()
	var/obj/faux_turf/open/dropship/roof/solid/snake
	var/obj/faux_turf/open/dropship/roof/edge/runner
	var/obj/faux_turf/open/dropship/roof/canopy/canopius
	var/obj/faux_turf/open/dropship/roof/canopy_edge/swag
	var/turf/turf_loc

	for(snake in linked_fauxes)
		turf_loc = snake.loc
		turf_loc.place_on_top(deployable)
	for(runner in linked_fauxes)
		turf_loc = runner.loc
		if(istransparentturf(turf_loc))
			turf_loc.place_on_top(deployable2)
		else
			turf_loc.ScrapeAway() // just so that there's a bit of a gradeint being like tiled floor and then goes like plating, its gon look better this way trust me
	for(canopius in linked_fauxes)
		turf_loc = canopius.loc
		turf_loc.place_on_top(deployable2)
	for(swag in linked_fauxes) // cuts the underlying turf icon and replaces the turf with a transparent one but adds what hasnt been cut so it fits snugly
		turf_loc = swag.loc
		var/icon/turf_icon = icon(turf_loc.icon, turf_loc.icon_state, turf_loc.dir)
		var/icon/cutter = icon(swag.icon, swag.icon_state, swag.dir)
		cutter.SetIntensity(0)
		cutter.ChangeOpacity(256)
		turf_icon.Blend(cutter, ICON_OVERLAY)
		turf_icon.SwapColor(rgb(0, 0, 0, 255), rgb(0, 0, 0, 0))
		turf_loc.place_on_top(deployable2)
		turf_loc.overlays += turf_icon

/obj/deployer/shuttle/dropship/roof_loader/proc/crush_shit()
	var/obj/docking_port/moving_dock = linked_dropship
	var/turf/our_loc
	for(var/obj/fauxie in linked_fauxes)
		our_loc = fauxie.loc
		for(var/i in our_loc.contents) // yeah zone
			var/atom/movable/thing = i
			our_loc.shuttleCrushThing(thing, moving_dock)

/obj/deployer/shuttle/dropship/roof_loader/proc/update_visuals()
	var/turf/our_loc
	for(var/obj/fauxie in linked_fauxes)
		our_loc = fauxie.loc
		our_loc.update_vis_contents()
		if(!istransparentturf(our_loc))
			for(var/obj/vis_contents_holder/thing in our_loc.contents)
				our_loc.contents -= thing
				QDEL_NULL(thing)

/obj/deployer/shuttle/dropship/roof_loader/proc/move_into_position(turf/target_turf)
	for(var/obj/faux_turf/open/dropship/roof/fauxie in linked_fauxes)
		fauxie.forceMove(locate(x + fauxie.recorded_offset_X, y + fauxie.recorded_offset_Y, target_turf.z))

/obj/deployer/shuttle/dropship/fake_roof_deployer
	deployable = /obj/structure/dropship_roof

	var/image/roof_image
	var/roof_icon = ""
	var/obj/structure/dropship_roof/our_roof

/obj/deployer/shuttle/dropship/fake_roof_deployer/omaha
	deployable = /obj/structure/dropship_roof/omaha

/obj/deployer/shuttle/dropship/fake_roof_deployer/midway
	deployable = /obj/structure/dropship_roof/midway

/obj/deployer/shuttle/dropship/fake_roof_deployer/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	. = ..()
	var/turf/target_turf = locate(x-5, y, z)
	if(target_turf)
		if(our_roof)
			our_roof.forceMove(target_turf)
		else
			our_roof = new deployable(target_turf)

/obj/structure/dropship_roof
	name = "dropship roof"
	icon = 'icons/turf/omaha/belly.dmi'
	icon_state = "blank"

	opacity = FALSE
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = INTERIOR_WALL_SOUTH_LAYER
	flags_atom = NO_ZFALL
	unacidable = TRUE
	explo_proof = TRUE
	anchored = TRUE

	var/image/roof_image
	var/roof_icon = "roof"

/obj/structure/dropship_roof/omaha
	icon = 'icons/turf/omaha/belly.dmi'

/obj/structure/dropship_roof/midway
	icon = 'icons/turf/midway/belly.dmi'

/obj/structure/dropship_roof/Initialize(mapload, ...)
	. = ..()
	roof_image = image(icon, src, roof_icon)
	roof_image.plane = DROPSHIP_ROOF_PLANE
	roof_image.appearance_flags = KEEP_APART
	overlays += roof_image
