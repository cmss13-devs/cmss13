/obj/docking_port/mobile/marine_dropship/serica
	var/list/exit_tiles = list()
	var/list/blast_doors = list()

/obj/docking_port/mobile/marine_dropship/serica/proc/initialize_ramps()
	for(var/obj/structure/machinery/door/poddoor/almayer/serica/door in GLOB.areas_by_type[/area/shuttle/serica/hallways/deck1])
		var/turf/tile = get_turf(door)
		var/obj/structure/machinery/door/poddoor/almayer/locked/serica/seal = locate() in tile
		blast_doors[seal] = door.id
		var/outward = door.y < y ? SOUTH : NORTH
		if(door.dir & (EAST|WEST))
			outward = door.x < x ? WEST : EAST
		var/turf/ramp = tile
		while(ramp && shuttle_areas[ramp.loc])
			if(SSmapping.configs[GROUND_MAP].map_name != MAP_FORT_MCNEIL)
				exit_tiles += ramp
			ramp = get_step(ramp, outward)
		exit_tiles += ramp

	for(var/obj/docking_port/stationary/emergency_response/external/dock in SSshuttle.stationary)
		if(ispath(dock.airlock_area, area_type))
			RegisterSignal(dock, list(COMSIG_SHUTTLE_ARRIVAL, COMSIG_SHUTTLE_DEPARTURE), PROC_REF(on_umbilical_change))

/obj/docking_port/mobile/marine_dropship/serica/proc/on_umbilical_change(obj/docking_port/stationary/emergency_response/external/dock)
	SIGNAL_HANDLER
	if(dock.z == z && is_mainship_level(z) && mode == SHUTTLE_IDLE && !ramps_locked)
		set_blast_doors(!dock.get_docked(), dock.airlock_id)

/obj/docking_port/mobile/marine_dropship/serica/proc/set_blast_doors(sealed, ramp_id)
	for(var/obj/structure/machinery/door/poddoor/almayer/locked/serica/shutter as anything in blast_doors)
		if(!ramp_id || blast_doors[shutter] == ramp_id)
			shutter.set_sealed(sealed)

/obj/structure/machinery/door/poddoor/almayer/locked/serica
	name = "hull blast door"
	desc = "An armored seal over the boarding ramp."
	icon_state = "almayer_pdoor1"
	base_icon_state = "almayer_pdoor"
	closed_layer = PODDOOR_CLOSED_LAYER + 0.001
	emp_proof = TRUE
	vehicle_resistant = TRUE
	var/sealed = TRUE

/obj/structure/machinery/door/poddoor/almayer/locked/serica/proc/set_sealed(new_state)
	if(sealed == new_state)
		return
	sealed = new_state
	operating = DOOR_OPERATING_IDLE
	if(sealed)
		close()
		var/obj/structure/machinery/door/poddoor/almayer/serica/door = locate() in loc
		door?.close(forced = TRUE)
	else
		open()

/obj/structure/machinery/door/poddoor/almayer/locked/serica/open(forced = FALSE)
	if(sealed)
		return FALSE
	return ..()

/obj/structure/machinery/door/poddoor/almayer/locked/serica/close(forced = FALSE)
	if(!sealed)
		return FALSE
	return ..()

/obj/structure/machinery/door/poddoor/almayer/locked/serica/update_icon()
	if(!density)
		icon_state = null
		return
	return ..()

/obj/structure/machinery/door/poddoor/almayer/serica/Destroy()
	for(var/obj/docking_port/stationary/emergency_response/external/dock in SSshuttle.stationary)
		dock.external_airlocks -= src
	return ..()

/obj/structure/machinery/door/poddoor/almayer/serica/open(forced = FALSE)
	var/obj/structure/machinery/door/poddoor/almayer/locked/serica/seal = locate() in loc
	if(seal?.sealed)
		return FALSE
	return ..()

/obj/structure/machinery/door/poddoor/almayer/serica/close(forced = FALSE)
	if(forced && operating == DOOR_OPERATING_OPENING)
		operating = DOOR_OPERATING_IDLE
	return ..()

/obj/docking_port/mobile/marine_dropship/serica/proc/deploy_ramp_sentry(turf/primary, turf/alternate, outward)
	for(var/turf/shoulder as anything in list(primary, alternate))
		for(var/turf/tile as anything in list(shoulder, get_step(shoulder, outward), get_step(shoulder, REVERSE_DIR(outward))))
			if(!can_sweep_tile(tile) || is_blocked_turf(tile) || SSwater_overlays.is_water(tile))
				continue
			var/obj/structure/machinery/sentry_holder/landing_zone/serica/holder = new(tile)
			holder.setDir(outward)
			holder.deploy_sentry()
			return

/obj/structure/machinery/sentry_holder/landing_zone/serica
	turret_path = /obj/structure/machinery/defenses/sentry/premade/deployable/colony/landing_zone/serica

/obj/structure/machinery/defenses/sentry/premade/deployable/colony/landing_zone/serica
	battery_duration = 10 MINUTES

/obj/structure/machinery/defenses/sentry/premade/deployable/colony/landing_zone/serica/set_battery_state(state)
	. = ..()
	if(state == TURRET_BATTERY_STATE_DEAD && deployment_system && loc != deployment_system)
		deployment_system.undeploy_sentry()

/obj/structure/barricade/handrail/no_vault/boarding_bridge
	name = "safety railing"
	icon = 'icons/obj/structures/doors/railing.dmi'
	icon_state = "railing1"
	climbable = FALSE
	can_be_reinforced = FALSE
