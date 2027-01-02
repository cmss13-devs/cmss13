/*
/turf

	/open - all turfs with density = FALSE are turf/open

		/floor - floors are constructed floor as opposed to natural grounds

		/space

		/shuttle - shuttle floors are separated from real floors because they're magic

		/snow - snow is one type of non-floor open turf

	/closed - all turfs with density = TRUE are turf/closed

		/wall - walls are constructed walls as opposed to natural solid turfs

			/r_wall

		/shuttle - shuttle walls are separated from real walls because they're magic, and don't smoothes with walls.

		/ice_rock - ice_rock is one type of non-wall closed turf

*/


/turf
	icon = 'icons/turf/floors/floors.dmi'
	plane = GAME_PLANE

	///Used by floors to indicate the floor is a tile (otherwise its plating)
	var/intact_tile = TRUE
	///Can blood spawn on this turf?
	var/can_bloody = TRUE
	var/list/linked_pylons
	var/obj/effect/alien/weeds/weeds

	var/list/datum/automata_cell/autocells
	/**
	 * Associative list of cleanable types (strings) mapped to
	 * cleanable objects
	 *
	 * The cleanable object does not necessarily need to be
	 * on the turf, it can simply be for handling how the
	 * overlays or placing new cleanables of the same type work
	 */
	var/list/obj/effect/decal/cleanable/cleanables

	var/list/baseturfs = /turf/baseturf_bottom
	var/changing_turf = FALSE
	var/chemexploded = FALSE // Prevents explosion stacking

	var/turf_flags = NO_FLAGS

	///Lumcount added by sources other than lighting datum objects, such as the overlay lighting component.
	var/dynamic_lumcount = 0

	///List of light sources affecting this turf.
	///Which directions does this turf block the vision of, taking into account both the turf's opacity and the movable opacity_sources.
	var/directional_opacity = NONE
	///Lazylist of movable atoms providing opacity sources.
	var/list/atom/movable/opacity_sources

	///hybrid lights affecting this turf
	var/tmp/list/atom/movable/lighting_mask/hybrid_lights_affecting

	vis_flags = VIS_INHERIT_PLANE

	/// Is fishing allowed on this turf
	var/fishing_allowed = FALSE

	/// Can xenomorph weeds grow on the tile
	var/is_weedable = FULLY_WEEDABLE

/turf/Initialize(mapload)
	SHOULD_CALL_PARENT(FALSE) // this doesn't parent call for optimisation reasons
	if(flags_atom & INITIALIZED)
		stack_trace("Warning: [src]([type]) initialized multiple times!")
	flags_atom |= INITIALIZED

	// by default, vis_contents is inherited from the turf that was here before
	vis_contents.Cut()

	GLOB.turfs += src


	assemble_baseturfs()

	levelupdate()

	var/turf/above = SSmapping.get_turf_above(src)
	var/turf/below = SSmapping.get_turf_below(src)

	if(above)
		above.multiz_new(dir=DOWN)

	if(below)
		below.multiz_new(dir=UP)

	pass_flags = GLOB.pass_flags_cache[type]
	if (isnull(pass_flags))
		pass_flags = new()
		initialize_pass_flags(pass_flags)
		GLOB.pass_flags_cache[type] = pass_flags
	else
		initialize_pass_flags()

	// Be sure to do this if you don't call parent!
	for(var/atom/movable/thing in src)
		Entered(thing)

	if(light_power && light_range)
		update_light()

	if(opacity)
		directional_opacity = ALL_CARDINALS

	//dense turfs stop weeds
	if(density)
		is_weedable = NOT_WEEDABLE

	if(istransparentturf(src))
		return INITIALIZE_HINT_LATELOAD
	else
		return INITIALIZE_HINT_NORMAL

/turf/LateInitialize(mapload)
	update_vis_contents()

/**	near_water_layering_fix(list/already_altered)
*		this is the first proc called in SSwater_overlays' update_turfs_layers_near_water()
*
*		update_turfs_layers_near_water() calls this proc on every turf near water.
*		it checks which direction the water is, then if the water isnt NORTH sets itself and the two turfs to the right and left
*		of that direction to UNDER_WATER_TURF_LAYER so that mobs in water dont have their sprite clip below these turfs
*		visually. The list it recieves as an arg is used so as to not alter any turfs we already altered,
*		and it returns any turfs we actually did alter during the course of this proc
*/
/turf/proc/near_water_layering_fix(list/already_altered)	//so big mobs dont clip into the ground when standing in water
	var/list/return_list = list()							//and they can still look like they're below turfs south of them
	if(SSwater_overlays.is_water(src) || layer == UNDER_WATER_TURF_LAYER)
		return return_list
	for(var/direction_check in (GLOB.cardinals - NORTH))
		var/turf/neighbor = get_step(src, direction_check)
		if(neighbor && SSwater_overlays.is_water(neighbor))
			if(!(src in return_list))
				set_below_watermobs_visually(TRUE)
				return_list += src
			var/turf/rightwards_turf = get_step(src, turn(direction_check, 90))
			if(rightwards_turf && !SSwater_overlays.is_water(rightwards_turf) && !(rightwards_turf in return_list) && !(rightwards_turf in already_altered))
				rightwards_turf.set_below_watermobs_visually(TRUE)
				return_list += rightwards_turf
			var/turf/leftwards_turf = get_step(src, turn(direction_check, -90))
			if(leftwards_turf && !SSwater_overlays.is_water(leftwards_turf) && !(leftwards_turf in return_list) && !(leftwards_turf in already_altered))
				leftwards_turf.set_below_watermobs_visually(TRUE)
				return_list += leftwards_turf
	return return_list

/**	near_water_layering_cleanup()
*	this proc is a final review of all the altered turfs created by near_water_layering_fix()
*
*	it is called for every altered turf by SSwater_overlays' update_turfs_layers_near_water(), checking to see if
*	turfs with their layer set to UNDER_WATER_TURF_LAYER actually has water NORTH of it, and shouldnt
* 	be visually below mobs in water and fixing it. As well as a second check to make sure turfs with water to their SOUTH
*	have had their layer set to UNDER_WATER_TURF_LAYER.
*/
/turf/proc/near_water_layering_cleanup() // if any of the turfs we changed above have water above them, we reset them
	var/list/return_list = list()
	var/turf/checking_turf = get_step(src, SOUTH)	// this should be already handled, but was seeing some weird behaviour
	if(!checking_turf)
		return
	if(SSwater_overlays.is_full_water(checking_turf) && layer != UNDER_WATER_TURF_LAYER)
		set_below_watermobs_visually(TRUE)
		return_list |= list(type, TRUE, x,y,z)

	checking_turf = get_step(src, NORTH)
	if(checking_turf == null)
		return
	if(SSwater_overlays.is_water(checking_turf) && layer != initial(layer))
		set_below_watermobs_visually(FALSE)
		return_list |= list(type, FALSE, "[x],[y],[z]")

	if(istype(src, /turf/open/gm/river))	//we could have updated the layer/plane of a covered river, update its overlays so the grill doesnt clip over mobs either
		var/turf/open/gm/river/checking_river = checking_turf
		checking_river.update_overlays()
	return return_list

/**	set_below_watermobs_visually()
*	this is the bread and butter of how SSwater_overlays' update_turfs_layers_near_water() works
*	in this proc we actually set the layer/plane to be UNDER_WATER_TURF_LAYER or back to their
*	initial layer/plane if we dont want them to be
*/
/turf/proc/set_below_watermobs_visually(setting)
	if(setting)
		layer = UNDER_WATER_TURF_LAYER
		plane = FLOOR_PLANE
		for(var/obj/structure/structure in contents)		//decals, railings, stairs etc
			if(!structure.anchored || structure.wrenchable)	//we dont want crates etc dissappearing below the ground
				continue
			var/icon/icon_check = icon(structure.icon, structure.icon_state)
			if(icon_check.Width() <= 32 && structure.layer < ABOVE_MOB_LAYER)
				structure.layer = UNDER_WATER_STRUCTURE_LAYER
				structure.plane = FLOOR_PLANE
	else
		layer = initial(layer)
		plane = initial(plane)
		for(var/obj/structure/structure in contents)
			structure.layer = initial(structure.layer)
			structure.plane = initial(structure.plane)
	update_icon()	//rebakes the overlays to new layer >:()

/obj/vis_contents_holder
	plane = OPEN_SPACE_PLANE_START
	vis_flags = VIS_HIDE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	flags_atom = NO_ZFALL

/obj/vis_contents_holder/Initialize(mapload, vis, offset, backdrop=TRUE)
	. = ..()
	plane -= offset
	if(backdrop)
		vis_contents += GLOB.openspace_backdrop_one_for_all
	vis_contents += vis
	name = null // Makes it invisible on right click

/// Rebuild only the vertical view. Weather and other independent effects stay attached.
/turf/proc/clear_vertical_view()
	for(var/obj/vis_contents_holder/holder in src)
		qdel(holder)

/turf/proc/update_vis_contents()
	if(!istransparentturf(src))
		return
	if(SSatoms.initialized == INITIALIZATION_INSSATOMS)
		SSatoms.late_loaders |= src
		return

	clear_vertical_view()
	var/turf/below = SSmapping.get_turf_below(src)
	var/depth = 0
	while(below)
		new /obj/vis_contents_holder(src, below, depth)
		if(!istransparentturf(below))
			break
		below = SSmapping.get_turf_below(below)
		depth++

/turf/proc/multiz_new(dir)
	if(dir == DOWN)
		update_vis_contents()

/turf/proc/multiz_del(dir)
	if(dir == DOWN)
		update_vis_contents()

/turf/Destroy(force)
	linked_pylons = null
	weeds = null
	autocells = null
	opacity_sources = null
	baseturfs = null

	if(hybrid_lights_affecting)
		for(var/atom/movable/lighting_mask/mask as anything in hybrid_lights_affecting)
			LAZYREMOVE(mask.affecting_turfs, src)
		hybrid_lights_affecting.Cut()

	. = QDEL_HINT_IWILLGC
	if(!changing_turf)
		stack_trace("Incorrect turf deletion")
	changing_turf = FALSE
	for(var/cleanable_type in cleanables)
		var/obj/effect/decal/cleanable/C = cleanables[cleanable_type]
		C.cleanup_cleanable(override=TRUE)

	var/turf/above = SSmapping.get_turf_above(src)
	var/turf/below = SSmapping.get_turf_below(src)
	if(above)
		above.multiz_del(dir=DOWN)

	if(below)
		below.multiz_del(dir=UP)

	if(force)
		..()
		//this will completely wipe turf state
		var/turf/B = new world.turf(src)
		for(var/A in B.contents)
			qdel(A)
		for(var/I in B.vars)
			B.vars[I] = null
		return
	flags_atom &= ~INITIALIZED
	..()

/turf/vv_get_dropdown()
	. = ..()
	VV_DROPDOWN_OPTION(VV_HK_EXPLODE, "Trigger Explosion")
	VV_DROPDOWN_OPTION(VV_HK_EMPULSE, "Trigger EM Pulse")

/turf/vv_edit_var(var_name, new_value)
	var/static/list/banned_edits = list(NAMEOF_STATIC(src, x), NAMEOF_STATIC(src, y), NAMEOF_STATIC(src, z))
	if(var_name in banned_edits)
		return FALSE
	. = ..()

/turf/ex_act(severity)
	return 0

/turf/proc/update_icon() //Base parent. - Abby
	return

/// Call to move a turf from its current area to a new one
/turf/proc/change_area(area/old_area, area/new_area)
	//dont waste our time
	if(old_area == new_area)
		return

	//move the turf
	new_area.contents += src

	//changes to make after turf has moved
	on_change_area(old_area, new_area)

/// Allows for reactions to an area change without inherently requiring change_area() be called (I hate maploading)
/turf/proc/on_change_area(area/old_area, area/new_area)
	transfer_area_lighting(old_area, new_area)

/turf/proc/add_cleanable_overlays()
	for(var/cleanable_type in cleanables)
		var/obj/effect/decal/cleanable/C = cleanables[cleanable_type]
		if(C.overlayed_image)
			overlays += C.overlayed_image

/turf/proc/loc_to_string()
	var/text
	text = " ( [x], [y], [z])"// Desc is the <area name> (x, y)
	return text

/turf/process()
	return

// Handles whether an atom is able to enter the src turf
/turf/Enter(atom/movable/mover, atom/oldloc)
	if(QDELETED(mover))
		return FALSE // Prevent anything deleted from moving to limit side effects
	if(!isturf(oldloc))
		return FALSE

	var/override = SEND_SIGNAL(mover, COMSIG_MOVABLE_TURF_ENTER, src)
	override |= SEND_SIGNAL(src, COMSIG_TURF_ENTER, mover)
	if(override)
		return override & COMPONENT_TURF_ALLOW_MOVEMENT

	if(isobserver(mover) || istype(mover, /obj/projectile))
		return TRUE

	var/atom/movement_origin = oldloc == mover.loc ? mover : oldloc
	var/fdir = get_dir(movement_origin, src)
	if (!fdir)
		return TRUE

	var/fd1 = fdir&(fdir-1) // X-component if fdir diagonal, 0 otherwise
	var/fd2 = fdir - fd1 // Y-component if fdir diagonal, fdir otherwise

	var/blocking_dir = 0 // The directions that the mover's path is being blocked by

	blocking_dir |= oldloc.BlockedExitDirs(mover, fdir)
	if ((!fd1 || blocking_dir & fd1) && (!fd2 || blocking_dir & fd2))
		mover.Collide(oldloc)
		return FALSE
	for (var/atom/movable/obstacle as anything in oldloc) //First, check objects to block exit
		if (mover == obstacle)
			continue
		if (!obstacle.can_block_movement)
			continue
		blocking_dir |= obstacle.BlockedExitDirs(mover, fdir)
		if ((!fd1 || blocking_dir & fd1) && (!fd2 || blocking_dir & fd2))
			mover.Collide(obstacle)
			return FALSE

	// if we are thrown, moved, dragged, or in any other way abused by code - check our diagonals
	if(!mover.move_intentionally)
		// Check objects in adjacent turf EAST/WEST
		if(fd1 && fd1 != fdir)
			var/turf/T = get_step(movement_origin, fd1)
			if (T.BlockedExitDirs(mover, fd2) || T.BlockedPassDirs(mover, fd1))
				blocking_dir |= fd1
				if ((!fd1 || blocking_dir & fd1) && (!fd2 || blocking_dir & fd2))
					mover.Collide(T)
					return FALSE
			for(var/atom/movable/obstacle as anything in T)
				if (!obstacle.can_block_movement)
					continue
				if (obstacle.BlockedExitDirs(mover, fd2) || obstacle.BlockedPassDirs(mover, fd1))
					blocking_dir |= fd1
					if ((!fd1 || blocking_dir & fd1) && (!fd2 || blocking_dir & fd2))
						mover.Collide(obstacle)
						return FALSE

		// Check for borders in adjacent turf NORTH/SOUTH
		if(fd2 && fd2 != fdir)
			var/turf/T = get_step(movement_origin, fd2)
			if (T.BlockedExitDirs(mover, fd1) || T.BlockedPassDirs(mover, fd2))
				blocking_dir |= fd2
				if ((!fd1 || blocking_dir & fd1) && (!fd2 || blocking_dir & fd2))
					mover.Collide(T)
					return FALSE
			for(var/atom/movable/obstacle as anything in T)
				if (!obstacle.can_block_movement)
					continue
				if (obstacle.BlockedExitDirs(mover, fd1) || obstacle.BlockedPassDirs(mover, fd2))
					blocking_dir |= fd2
					if ((!fd1 || blocking_dir & fd1) && (!fd2 || blocking_dir & fd2))
						mover.Collide(obstacle)
						return FALSE
					break

	//Next, check the turf itself
	blocking_dir |= BlockedPassDirs(mover, fdir)
	if ((!fd1 || blocking_dir & fd1) && (!fd2 || blocking_dir & fd2))
		mover.Collide(src)
		return FALSE
	for(var/atom/movable/obstacle as anything in src) //Then, check atoms in the target turf
		if (!obstacle.can_block_movement)
			continue
		blocking_dir |= obstacle.BlockedPassDirs(mover, fdir)
		if ((!fd1 || blocking_dir & fd1) && (!fd2 || blocking_dir & fd2))
			if(!mover.Collide(obstacle))
				return FALSE

	return TRUE //Nothing found to block so return success!

/turf/Entered(atom/movable/entered_movable, atom/OldLoc)
	SHOULD_CALL_PARENT(TRUE)

	..() // Shouldn't do anything but to satisfy lint

	if(QDELETED(entered_movable))
		return // Shouldn't be needed, we already fence it in Enter, but just in case

	SEND_SIGNAL(src, COMSIG_TURF_ENTERED, entered_movable)
	SEND_SIGNAL(entered_movable, COMSIG_MOVABLE_TURF_ENTERED, src)

	// Let explosions know that the atom entered
	if(OldLoc != src)
		for(var/datum/automata_cell/explosion/cell in autocells)
			cell.on_turf_entered(entered_movable)

/turf/proc/is_plating()
	return 0
/turf/proc/is_asteroid_floor()
	return 0
/turf/proc/is_plasteel_floor()
	return 0
/turf/proc/is_light_floor()
	return 0
/turf/proc/is_grass_floor()
	return 0
/turf/proc/is_wood_floor()
	return 0
/turf/proc/is_carpet_floor()
	return 0
/turf/proc/return_siding_icon_state() //used for grass floors, which have siding.
	return 0

/turf/proc/inertial_drift(atom/movable/A as mob|obj)
	if(A.anchored)
		return
	if(!(A.last_move_dir))
		return
	if((istype(A, /mob/) && src.x > 2 && src.x < (world.maxx - 1) && src.y > 2 && src.y < (world.maxy-1)))
		var/mob/M = A
		if(M.Process_Spacemove(1))
			M.inertia_dir  = 0
			return
		spawn(5)
			if((M && !(M.anchored) && !(M.pulledby) && (M.loc == src)))
				if(M.inertia_dir)
					step(M, M.inertia_dir)
					return
				M.inertia_dir = M.last_move_dir
				step(M, M.inertia_dir)
	return

/turf/proc/levelupdate()
	for(var/obj/O in src)
		if(O.level == 1)
			O.hide(intact_tile)

// A proc in case it needs to be recreated or badmins want to change the baseturfs
/turf/proc/assemble_baseturfs(turf/fake_baseturf_type)
	var/static/list/created_baseturf_lists = list()
	var/turf/current_target
	if(fake_baseturf_type)
		if(length(fake_baseturf_type)) // We were given a list, just apply it and move on
			baseturfs = fake_baseturf_type
			return
		current_target = fake_baseturf_type
	else
		if(length(baseturfs))
			return // No replacement baseturf has been given and the current baseturfs value is already a list/assembled
		if(!baseturfs)
			current_target = initial(baseturfs) || type // This should never happen but just in case...
			stack_trace("baseturfs var was null for [type]. Failsafe activated and it has been given a new baseturfs value of [current_target].")
		else
			current_target = baseturfs

	// If we've made the output before we don't need to regenerate it
	if(created_baseturf_lists[current_target])
		var/list/premade_baseturfs = created_baseturf_lists[current_target]
		if(length(premade_baseturfs))
			baseturfs = premade_baseturfs.Copy()
		else
			baseturfs = premade_baseturfs
		return baseturfs

	var/turf/next_target = initial(current_target.baseturfs)
	//Most things only have 1 baseturf so this loop won't run in most cases
	if(current_target == next_target)
		baseturfs = current_target
		created_baseturf_lists[current_target] = current_target
		return current_target
	var/list/new_baseturfs = list(current_target)
	for(var/i=0;current_target != next_target;i++)
		if(i > 100)
			// A baseturfs list over 100 members long is silly
			// Because of how this is all structured it will only runtime/message once per type
			stack_trace("A turf <[type]> created a baseturfs list over 100 members long. This is most likely an infinite loop.")
			message_admins("A turf <[type]> created a baseturfs list over 100 members long. This is most likely an infinite loop.")
			break
		new_baseturfs.Insert(1, next_target)
		current_target = next_target
		next_target = initial(current_target.baseturfs)

	baseturfs = new_baseturfs
	created_baseturf_lists[new_baseturfs[length(new_baseturfs)]] = new_baseturfs.Copy()
	return new_baseturfs

// Creates a new turf
// new_baseturfs can be either a single type or list of types, formatted the same as baseturfs. see turf.dm
/turf/proc/ChangeTurf(path, list/new_baseturfs, flags)
	switch(path)
		if(null)
			return
		if(/turf/baseturf_bottom)
			path = /turf/open/floor/plating
		if(/turf/open/space/basic) // these don't initialize, if you want to create one post-init just use the normal space turf
			path = /turf/open/space

	//if(src.type == new_turf_path) // Put this back if shit starts breaking
	// return src

	var/list/pylons = linked_pylons
	var/list/cells = autocells

	var/list/old_baseturfs = baseturfs
	var/old_ref = weak_reference
	//static lighting
	var/old_lighting_object = static_lighting_object
	var/old_lighting_corner_NE = lighting_corner_NE
	var/old_lighting_corner_SE = lighting_corner_SE
	var/old_lighting_corner_SW = lighting_corner_SW
	var/old_lighting_corner_NW = lighting_corner_NW
	//hybrid lighting
	var/list/old_hybrid_lights_affecting = hybrid_lights_affecting?.Copy()
	var/old_directional_opacity = directional_opacity

	var/list/post_change_callbacks = list()
	SEND_SIGNAL(src, COMSIG_PRE_TURF_CHANGE, path, new_baseturfs, flags, post_change_callbacks)

	// Preserve overlapping clouds across replacement
	var/list/antiair_weather
	if(length(GLOB.antiair_fields) && length(vis_contents))
		for(var/obj/effect/weather_vfx_holder/skyspit/cloud in vis_contents)
			LAZYADD(antiair_weather, cloud)

	changing_turf = TRUE
	qdel(src) //Just get the side effects and call Destroy
	var/turf/new_self = new path(src)

	new_self.weak_reference = old_ref
	if(length(antiair_weather))
		new_self.vis_contents += antiair_weather

	for(var/datum/callback/callback as anything in post_change_callbacks)
		callback.InvokeAsync(new_self)

	if(new_baseturfs)
		new_self.baseturfs = new_baseturfs
	else
		new_self.baseturfs = old_baseturfs

	new_self.linked_pylons = pylons
	if(length(pylons))
		new_self.update_resin_drips()
	if(length(cells))
		LAZYOR(new_self.autocells, cells)

	new_self.hybrid_lights_affecting = old_hybrid_lights_affecting
	new_self.dynamic_lumcount = dynamic_lumcount

	lighting_corner_NE = old_lighting_corner_NE
	lighting_corner_SE = old_lighting_corner_SE
	lighting_corner_SW = old_lighting_corner_SW
	lighting_corner_NW = old_lighting_corner_NW

	//static Update
	if(SSlighting.initialized)
		recalculate_directional_opacity()

		new_self.static_lighting_object = old_lighting_object

		if(static_lighting_object && !static_lighting_object.needs_update)
			static_lighting_object.update()

	//Since the old turf was removed from hybrid_lights_affecting, readd the new turf here
	if(new_self.hybrid_lights_affecting)
		for(var/atom/movable/lighting_mask/mask as anything in new_self.hybrid_lights_affecting)
			LAZYADD(mask.affecting_turfs, new_self)

	if(new_self.directional_opacity != old_directional_opacity)
		new_self.reconsider_lights()

	new_self.levelupdate()
	if(!istransparentturf(new_self))
		for(var/obj/vis_contents_holder/thing in new_self.contents)
			src.contents -= thing
			QDEL_NULL(thing)
	return new_self

//If you modify this function, ensure it works correctly with lateloaded map templates.
/turf/proc/AfterChange(flags, oldType) //called after a turf has been replaced in ChangeTurf()
	return // Placeholder. This is mostly used by /tg/ code for atmos updates

// Take off the top layer turf and replace it with the next baseturf down
/turf/proc/ScrapeAway(amount=1, flags) //
	if(!amount)
		return
	if(length(baseturfs))
		var/list/new_baseturfs = baseturfs.Copy()
		var/turf_type = new_baseturfs[max(1, length(new_baseturfs) - amount + 1)]
		while(ispath(turf_type, /turf/baseturf_skipover))
			amount++
			if(amount > length(new_baseturfs))
				CRASH("The bottom-most baseturf of a turf is a skipover [src]([type])")
			turf_type = new_baseturfs[max(1, length(new_baseturfs) - amount + 1)]
		new_baseturfs.len -= min(amount, length(new_baseturfs) - 1) // No removing the very bottom
		if(length(new_baseturfs) == 1)
			new_baseturfs = new_baseturfs[1]
		return ChangeTurf(turf_type, new_baseturfs, flags)

	if(baseturfs == type)
		return src

	return ChangeTurf(baseturfs, baseturfs, flags) // The bottom baseturf will never go away

/turf/proc/ReplaceWithLattice()
	src.ChangeTurf(/turf/open/space)
	new /obj/structure/lattice( locate(src.x, src.y, src.z) )

/turf/proc/AdjacentTurfs()
	var/L[] = new()
	FOR_DOVIEW(var/turf/t, 1, src, HIDE_INVISIBLE_OBSERVER)
		if(!t.density)
			if(!LinkBlocked(src, t) && !TurfBlockedNonWindow(t))
				L.Add(t)
	FOR_DOVIEW_END
	return L

/turf/proc/AdjacentTurfsSpace()
	var/L[] = new()
	FOR_DOVIEW(var/turf/t, 1, src, HIDE_INVISIBLE_OBSERVER)
		if(!t.density)
			if(!LinkBlocked(src, t) && !TurfBlockedNonWindow(t))
				L.Add(t)
	FOR_DOVIEW_END
	return L

/turf/proc/Distance(turf/t)
	if(get_dist(src,t) == 1)
		var/cost = (src.x - t.x) * (src.x - t.x) + (src.y - t.y) * (src.y - t.y)
		return cost
	else
		return get_dist(src,t)


//for xeno corrosive acid, 0 for unmeltable, 1 for regular, 2 for strong walls that require strong acid and more time.
/turf/proc/can_be_dissolved()
	return 0

/turf/proc/ceiling_debris_check(size = 1)
	return

/turf/proc/ceiling_debris(size = 1) //debris falling in response to airstrikes, etc
	if(turf_flags & TURF_DEBRISED)
		return

	var/area/A = get_area(src)
	if(!A.ceiling)
		return

	var/amount = size
	var/spread = floor(sqrt(size)*1.5)

	var/list/turfs = list()
	for(var/turf/open/floor/F in range(spread, src))
		turfs += F

	switch(A.ceiling)
		if(CEILING_GLASS)
			playsound(src, "sound/effects/Glassbr1.ogg", 60, 1)
			spawn(8)
				if(amount >1)
					visible_message(SPAN_BOLDNOTICE("Shards of glass rain down from above!"))
				for(var/i=1, i<=amount, i++)
					new /obj/item/shard(pick(turfs))
					new /obj/item/shard(pick(turfs))
		if(CEILING_METAL, CEILING_REINFORCED_METAL)
			playsound(src, "sound/effects/metal_crash.ogg", 60, 1)
			spawn(8)
				if(amount >1)
					visible_message(SPAN_BOLDNOTICE("Pieces of metal crash down from above!"))
				for(var/i=1, i<=amount, i++)
					new /obj/item/stack/sheet/metal(pick(turfs))
		if(CEILING_UNDERGROUND_ALLOW_CAS, CEILING_UNDERGROUND_BLOCK_CAS, CEILING_DEEP_UNDERGROUND)
			playsound(src, "sound/effects/meteorimpact.ogg", 60, 1)
			spawn(8)
				if(amount >1)
					visible_message(SPAN_BOLDNOTICE("Chunks of rock crash down from above!"))
				for(var/i=1, i<=amount, i++)
					new /obj/item/ore(pick(turfs))
					new /obj/item/ore(pick(turfs))
		if(CEILING_UNDERGROUND_METAL_ALLOW_CAS, CEILING_UNDERGROUND_METAL_BLOCK_CAS, CEILING_DEEP_UNDERGROUND_METAL)
			playsound(src, "sound/effects/metal_crash.ogg", 60, 1)
			spawn(8)
				for(var/i=1, i<=amount, i++)
					new /obj/item/stack/sheet/metal(pick(turfs))
					new /obj/item/ore(pick(turfs))
	turf_flags |= TURF_DEBRISED

/turf/proc/ceiling_desc(mob/user)
	var/description = ceiling_protection_desc()
	var/list/fields = GLOB.antiair_fields_by_z["[z]"]
	if(!length(fields))
		return description
	var/list/descriptions = list()
	for(var/datum/antiair_field/field as anything in fields)
		if(field.covers_turf(src))
			field.add_ceiling_descriptions(descriptions)
	if(length(descriptions))
		description += " [jointext(descriptions, " ")]"
	return description

/turf/proc/ceiling_protection_desc()
	if(LAZYLEN(linked_pylons))
		switch(get_pylon_protection_level())
			if(TURF_PROTECTION_MORTAR)
				return "The ceiling above is made of light resin. Doesn't look like it's going to stop much."
			if(TURF_PROTECTION_CAS)
				return "The ceiling above is made of resin. Seems about as strong as a cavern roof."
			if(TURF_PROTECTION_OB)
				return "The ceiling above is made of thick resin. Nothing is getting through that."

	var/area/A = get_area(src)
	switch(A.ceiling)
		if(CEILING_GLASS)
			return "The ceiling above is glass. That's not going to stop anything."
		if(CEILING_METAL)
			return "The ceiling above is metal. You can't see through it with a camera from above. It will likely stop medevac pickups but not CAS."
		if(CEILING_UNDERGROUND_ALLOW_CAS)
			return "It is underground. A thin cavern roof lies above. It will likely stop medevac pickups but not CAS."
		if(CEILING_UNDERGROUND_BLOCK_CAS)
			return "It is underground. The cavern roof lies above. Can probably stop most ordnance."
		if(CEILING_UNDERGROUND_METAL_ALLOW_CAS)
			return "It is underground. The ceiling above is made of thin metal. It will likely stop medevac pickups but not CAS."
		if(CEILING_UNDERGROUND_METAL_BLOCK_CAS)
			return "It is underground. The ceiling above is made of metal. Can probably stop most ordnance."
		if(CEILING_DEEP_UNDERGROUND)
			return "It is deep underground. The cavern roof lies above. Nothing is getting through that."
		if(CEILING_DEEP_UNDERGROUND_METAL)
			return "It is deep underground. The ceiling above is made of thick metal. Nothing is getting through that."
		if(CEILING_REINFORCED_METAL)
			return "The ceiling above is heavy reinforced metal. Nothing is getting through that."
		if(CEILING_SANDSTONE_ALLOW_CAS)
			return "The ceiling above is sandstone. That's not going to stop anything."
		if(CEILING_UNDERGROUND_SANDSTONE_BLOCK_CAS)
			return "It is underground. The ceiling above is made of sandstone. Can probably stop most ordnance."
		else
			return "It is in the open."

/turf/proc/wet_floor()
	return

/turf/proc/get_cell(type)
	for(var/datum/automata_cell/existing_cell as anything in autocells)
		if(istype(existing_cell, type))
			return existing_cell
	return null

//////////////////////////////////////////////////////////


/turf/proc/can_dig_xeno_tunnel()
	return FALSE

/turf/open/gm/can_dig_xeno_tunnel()
	return TRUE

/turf/open/gm/river/can_dig_xeno_tunnel()
	return FALSE

/turf/open/mars/can_dig_xeno_tunnel()
	return TRUE

/turf/open/mars_cave/can_dig_xeno_tunnel()
	return TRUE

/turf/open/organic/can_dig_xeno_tunnel()
	return TRUE

/turf/open/floor/prison/can_dig_xeno_tunnel()
	return TRUE

/turf/open/desert/dirt/can_dig_xeno_tunnel()
	return TRUE

/turf/open/desert/rock/can_dig_xeno_tunnel()
	return TRUE

/turf/open/floor/ice/can_dig_xeno_tunnel()
	return TRUE

/turf/open/floor/wood/can_dig_xeno_tunnel()
	return TRUE

/turf/open/floor/corsat/can_dig_xeno_tunnel()
	return TRUE

/turf/closed/wall/almayer/research/containment/wall/divide/can_dig_xeno_tunnel()
	return FALSE

//what dirt type you can dig from this turf if any.
/turf/proc/get_dirt_type()
	return NO_DIRT

/turf/open/gm/get_dirt_type()
	return DIRT_TYPE_GROUND

/turf/open/organic/grass/get_dirt_type()
	return DIRT_TYPE_GROUND

/turf/open/gm/dirt/get_dirt_type()// looks like sand let it be sand
	return DIRT_TYPE_SAND

/turf/open/mars/get_dirt_type()
	return DIRT_TYPE_MARS

/turf/open/desert/dirt/get_dirt_type()
	return DIRT_TYPE_MARS

/turf/BlockedPassDirs(atom/movable/mover, target_dir)
	if(density)
		return BLOCKED_MOVEMENT
	return NO_BLOCKED_MOVEMENT

//whether the turf cancels a crusher charge
/turf/proc/stop_crusher_charge()
	return FALSE

/turf/proc/get_pylon_protection_level()
	var/protection_level = TURF_PROTECTION_NONE
	for(var/obj/effect/alien/resin/special/resin_structure in linked_pylons)
		if(QDELETED(resin_structure))
			LAZYREMOVE(linked_pylons, resin_structure)
			continue
		if(resin_structure.protection_level > protection_level)
			protection_level = resin_structure.protection_level
	return protection_level

GLOBAL_LIST_INIT(blacklisted_automated_baseturfs, typecacheof(list(
	/turf/open/space,
	/turf/baseturf_bottom,
	)))

/// Places a turf at the top of the stack
/turf/proc/place_on_top(turf/added_layer, flags)
	var/list/turf/new_baseturfs = list()

	new_baseturfs.Add(baseturfs)
	if(istype(src, /turf/open))
		new_baseturfs.Add(type)

	return ChangeTurf(added_layer, new_baseturfs, flags)

/// Places a turf on top - for map loading
/turf/proc/load_on_top(turf/added_layer, flags)
	var/area/our_area = get_area(src)
	flags = our_area.PlaceOnTopReact(list(baseturfs), added_layer, flags)

	if(flags & CHANGETURF_SKIP) // We haven't been initialized
		if(flags_atom & INITIALIZED)
			stack_trace("CHANGETURF_SKIP was used in a place_on_top call for a turf that's initialized. This is a mistake. [src]([type])")
		assemble_baseturfs()

	var/turf/new_turf
	if(!length(baseturfs))
		baseturfs = list(baseturfs)

	var/list/old_baseturfs = baseturfs.Copy()
	if(!isclosedturf(src))
		old_baseturfs += type

	new_turf = ChangeTurf(added_layer, null, flags)
	new_turf.assemble_baseturfs(initial(added_layer.baseturfs)) // The baseturfs list is created like roundstart
	if(!length(new_turf.baseturfs))
		new_turf.baseturfs = list(baseturfs)

	// The old baseturfs are put underneath, and we sort out the unwanted ones
	new_turf.baseturfs = baseturfs_string_list(old_baseturfs + (new_turf.baseturfs - GLOB.blacklisted_automated_baseturfs), new_turf)
	return new_turf

/turf/proc/insert_self_into_baseturfs()
	baseturfs += type

/// Remove all atoms except observers, landmarks, docking ports - clearing up the turf contents
/turf/proc/empty(turf_type=/turf/open/space, baseturf_type, list/ignore_typecache, flags)
	var/static/list/ignored_atoms = typecacheof(list(/mob/dead, /obj/effect/landmark, /obj/docking_port))
	var/list/removable_contents = typecache_filter_list_reverse(GetAllContentsIgnoring(ignore_typecache), ignored_atoms)
	removable_contents -= src
	for(var/i in 1 to length(removable_contents))
		var/thing = removable_contents[i]
		qdel(thing, force=TRUE)

	if(turf_type)
		ChangeTurf(turf_type, baseturf_type, flags)

// Copy an existing turf and put it on top
// Returns the new turf
/turf/proc/CopyOnTop(turf/copytarget, ignore_bottom=1, depth=INFINITY, copy_air = FALSE)
	var/list/new_baseturfs = list()
	new_baseturfs += baseturfs
	new_baseturfs += type

	if(depth)
		var/list/target_baseturfs
		if(length(copytarget.baseturfs))
			// with default inputs this would be Copy(clamp(2, -INFINITY, length(baseturfs)))
			// Don't forget a lower index is lower in the baseturfs stack, the bottom is baseturfs[1]
			target_baseturfs = copytarget.baseturfs.Copy(clamp(1 + ignore_bottom, 1 + length(copytarget.baseturfs) - depth, length(copytarget.baseturfs)))
		else if(!ignore_bottom)
			target_baseturfs = list(copytarget.baseturfs)
		if(target_baseturfs)
			target_baseturfs -= new_baseturfs & GLOB.blacklisted_automated_baseturfs
			new_baseturfs += target_baseturfs

	var/turf/newT = copytarget.copyTurf(src, copy_air)
	newT.baseturfs = new_baseturfs
	return newT

/turf/proc/copyTurf(turf/T)
	if(T.type != type)
		T.ChangeTurf(type)
	if(T.icon_state != icon_state)
		T.icon_state = icon_state
	if(T.icon != icon)
		T.icon = icon
	//if(color)
	// T.atom_colours = atom_colours.Copy()
	// T.update_atom_colour()
	if(T.dir != dir)
		T.setDir(dir)
	return T

/turf/open/shuttle/dropship/copyTurf(turf/open/shuttle/dropship/turfazoid)
	if(turfazoid.type != type)
		turfazoid.ChangeTurf(type)
	if(turfazoid.icon_state != icon_state)
		turfazoid.icon_state = icon_state
	if(turfazoid.icon != icon)
		turfazoid.icon = icon
	if(turfazoid.dir != dir)
		turfazoid.setDir(dir)
	if(turfazoid.linked_door != linked_door)
		turfazoid.linked_door = linked_door
	return turfazoid

/turf/proc/remove_flag(flag)
	turf_flags &= ~flag

/turf/proc/on_throw_end(atom/movable/thrown_atom)
	return TRUE

/turf/proc/z_impact(mob/living/victim, height, stun_modifier = 1, damage_modifier = 1, fracture_modifier = 0)
	if(ishuman_strict(victim))
		var/mob/living/carbon/human/human_victim = victim
		if(HAS_TRAIT(human_victim, TRAIT_HAULED))
			return

		if (stun_modifier > 0)
			human_victim.KnockDown(0.7 *height * stun_modifier)
			human_victim.Superslow(3 * height * stun_modifier)
			human_victim.Slow(5 * height * stun_modifier)

		if (damage_modifier > 0)
			var/total_damage = ((20 * height) ** 1.3) * damage_modifier
			human_victim.apply_damage(total_damage / 2, BRUTE, "r_leg", enviro=TRUE)
			human_victim.apply_damage(total_damage / 2, BRUTE, "l_leg", enviro=TRUE)

		if (fracture_modifier > 0)
			var/obj/limb/leg/found_rleg = locate(/obj/limb/leg/l_leg) in human_victim.limbs
			var/obj/limb/leg/found_lleg = locate(/obj/limb/leg/r_leg) in human_victim.limbs

			found_rleg?.fracture(100 * fracture_modifier)
			found_lleg?.fracture(100 * fracture_modifier)

	if(isxeno(victim))
		var/mob/living/carbon/xenomorph/xeno_victim = victim
		if(stun_modifier > 0)
			if(xeno_victim.mob_size >= MOB_SIZE_BIG)
				xeno_victim.KnockDown(height * 1.5 * stun_modifier)
				xeno_victim.Stun(height * 1.5 * stun_modifier)
				xeno_victim.Slow(height * 3.5 * stun_modifier)
				xeno_victim.Daze(height * 2.5 * stun_modifier)
			else
				xeno_victim.KnockDown(height * 0.5 * stun_modifier)
				xeno_victim.Stun(height * 0.5 * stun_modifier)
				xeno_victim.Superslow(height * 1 * stun_modifier)
				xeno_victim.Slow(height * 2 * stun_modifier)
				xeno_victim.Daze(height * 1.5 * stun_modifier)

	if(damage_modifier > 0.5)
		playsound(loc, "slam", 50, 1)

/// Validate that a type of object can be deployed on this turf
/turf/proc/validate_deployment(deployment_type)
	var/ret = SEND_SIGNAL(src, COMSIG_TURF_PRE_DEPLOYMENT, deployment_type)
	return !(ret & COMPONENT_TURF_PRE_DEPLOYMENT_BLOCKED)

/turf/proc/on_climb_down(victim)
	if(!isxeno(victim))
		return
	var/mob/living/carbon/xenomorph/xeno_victim = victim
	if(xeno_victim.mob_size >= MOB_SIZE_BIG)
		xeno_victim.Superslow(1.5)
		xeno_victim.Slow(2)
		xeno_victim.Daze(1.5)
		return

	xeno_victim.Superslow(1)
	xeno_victim.Slow(1.5)
	xeno_victim.Daze(1)

/turf/proc/is_signal_obstructed()
	var/area/laser_area = get_area(src)
	return !istype(laser_area) || CEILING_IS_PROTECTED(laser_area.ceiling, CEILING_PROTECTION_TIER_2)
