/area/shuttle/serica
	name = "\improper USS Serica"
	icon = 'icons/turf/area_almayer.dmi'
	icon_state = "almayer"
	requires_power = TRUE
	unlimited_power = FALSE
	powernet_name = "almayer"
	unique = TRUE
	base_lighting_alpha = 0
	flags_area = AREA_NOBURROW|AREA_NOTUNNEL
	ceiling = CEILING_REINFORCED_METAL
	weather_enabled = FALSE
	soundscape_interval = 30
	var/monitored = TRUE
	var/static/intrusion_cooldown = 0
	var/static/list/intrusion_timers = list()

/proc/is_serica_interior(atom/location)
	var/area/shuttle/serica/deck = get_area(location)
	return istype(deck) && deck.monitored

/proc/is_serica_roof(atom/location)
	if(!istype(get_area(location), /area/shuttle/serica))
		return FALSE
	var/obj/docking_port/mobile/marine_dropship/serica/ship = SSshuttle.getShuttle(DROPSHIP_SERICA, warn = FALSE)
	return ship && location.z == ship.z + ship.zdepth

/proc/is_serica_intruder(mob/living/carbon/xenomorph/xeno, turf/position = SSinterior.get_exterior_turf(xeno))
	if(!is_serica_interior(position) || xeno.stat == DEAD)
		return FALSE
	return !(FACTION_MARINE in xeno.iff_tag?.faction_groups) && !xeno.hive?.faction_is_ally(FACTION_MARINE, TRUE)

/area/shuttle/serica/Entered(atom/movable/thing, atom/old_loc)
	. = ..()
	if(!monitored || !SSshuttle.landed_serica || !isxeno(thing) || is_serica_interior(old_loc))
		return
	if(!COOLDOWN_FINISHED(src, intrusion_cooldown) || !is_serica_intruder(thing))
		return
	intrusion_timers[thing] = addtimer(CALLBACK(src, PROC_REF(alert_intrusion), thing), 5 SECONDS, TIMER_STOPPABLE)

/area/shuttle/serica/Exited(atom/movable/thing, atom/new_loc)
	. = ..()
	if(!intrusion_timers[thing] || is_serica_interior(new_loc))
		return
	deltimer(intrusion_timers[thing])
	intrusion_timers -= thing

/area/shuttle/serica/proc/alert_intrusion(mob/living/carbon/xenomorph/xeno)
	intrusion_timers -= xeno
	if(!SSshuttle.landed_serica || QDELETED(xeno) || !COOLDOWN_FINISHED(src, intrusion_cooldown))
		return
	var/turf/position = SSinterior.get_exterior_turf(xeno)
	if(!is_serica_intruder(xeno, position))
		return
	COOLDOWN_START(src, intrusion_cooldown, 5 MINUTES)
	shipwide_ai_announcement("Unidentified lifesigns detected in [get_area(position)]. Recommendation: lockdown of exterior access ports, including ducting and ventilation.", "Unidentified Lifesigns", 'sound/AI/unidentified_lifesigns.ogg', ares_logging = ARES_LOG_SECURITY)

/area/shuttle/serica/hull
	monitored = FALSE
	name = "\improper USS Serica - Outer Hull"
	ceiling = CEILING_MAX
	is_resin_allowed = FALSE
	minimap_color = MINIMAP_AREA_OOB

/area/shuttle/serica/command
	minimap_color = MINIMAP_AREA_COMMAND

/area/shuttle/serica/command/cic
	name = "\improper USS Serica - Combat Information Center"
	icon_state = "cic"
	hijack_evacuation_area = TRUE
	hijack_evacuation_weight = 1.1
	hijack_evacuation_type = EVACUATION_TYPE_MULTIPLICATIVE
	soundscape_playlist = SCAPE_PL_CIC
	soundscape_interval = 50

/area/shuttle/serica/command/upper_cic
	name = "\improper USS Serica - Upper CIC"
	icon_state = "cic"
	soundscape_playlist = SCAPE_PL_CIC
	soundscape_interval = 50

/area/shuttle/serica/command/ai_reception
	name = "\improper USS Serica - AI Reception"
	icon_state = "airoom"

/area/shuttle/serica/command/ai_reception/synth
	name = "\improper USS Serica - Synthetic Bay"

/area/shuttle/serica/command/airoom
	name = "\improper USS Serica - AI Core"
	icon_state = "airoom"
	soundscape_playlist = SCAPE_PL_ARES
	soundscape_interval = 120
	flags_area = parent_type::flags_area|AREA_UNWEEDABLE|AREA_NOSECURECADES
	can_build_special = FALSE
	is_resin_allowed = FALSE
	resin_construction_allowed = FALSE

/area/shuttle/serica/command/cic_equipment
	name = "\improper USS Serica - Senior Officer Equipment Rooms"
	icon_state = "cic"
	soundscape_playlist = SCAPE_PL_CIC
	soundscape_interval = 50

/area/shuttle/serica/command/corporateliaison
	name = "\improper USS Serica - Corporate Liaison Office"
	icon_state = "corporatespace"

/area/shuttle/serica/command/corporateliaison/passage
	name = "\improper USS Serica - Service Passage"
	minimap_color = MINIMAP_AREA_OOB

/area/shuttle/serica/command/securestorage
	name = "\improper USS Serica - Intel Offices"
	icon_state = "corporatespace"

/area/shuttle/serica/command/telecomms
	name = "\improper USS Serica - Telecommunications"
	icon_state = "tcomms"
	flags_area = parent_type::flags_area|AREA_NOSECURECADES

/area/shuttle/serica/engineering
	minimap_color = MINIMAP_AREA_ENGI
	name = "\improper USS Serica - Engineering"
	icon_state = "lowerengineering"
	soundscape_playlist = SCAPE_PL_ENG
	soundscape_interval = 15
	hijack_evacuation_area = TRUE
	hijack_evacuation_weight = 0.2
	hijack_evacuation_type = EVACUATION_TYPE_ADDITIVE

/area/shuttle/serica/engineering/storage
	hijack_evacuation_area = FALSE
	name = "\improper USS Serica - Engineering Storage"
	icon_state = "workshop"

/area/shuttle/serica/vehicle_pump
	icon_state = "lifeboat_pump"
	minimap_color = MINIMAP_AREA_SERICA
	hijack_evacuation_area = TRUE
	hijack_evacuation_weight = 0.1
	hijack_evacuation_type = EVACUATION_TYPE_ADDITIVE

/area/shuttle/serica/vehicle_pump/port
	name = "\improper USS Serica - Deck One Workshop Port Fuel Pump"

/area/shuttle/serica/vehicle_pump/starboard
	name = "\improper USS Serica - Deck One Workshop Starboard Fuel Pump"

/area/shuttle/serica/vehicle_pump/lift_port
	name = "\improper USS Serica - Deck One Vehicle Lift Port Fuel Pump"

/area/shuttle/serica/vehicle_pump/lift_starboard
	name = "\improper USS Serica - Deck One Vehicle Lift Starboard Fuel Pump"

/area/shuttle/serica/hallways/deck1
	name = "\improper USS Serica - Deck One"
	icon_state = "port"
	minimap_color = MINIMAP_AREA_SERICA

/area/shuttle/serica/hallways/deck2
	name = "\improper USS Serica - Deck Two"
	icon_state = "port"

/area/shuttle/serica/hallways/deck3
	name = "\improper USS Serica - Deck Three"
	icon_state = "port"

/area/shuttle/serica/hallways/north_entrance
	monitored = FALSE
	name = "\improper USS Serica - North Exterior Ramp"
	icon_state = "starboard"
	minimap_color = MINIMAP_AREA_SERICA

/area/shuttle/serica/hallways/east_entrance
	monitored = FALSE
	name = "\improper USS Serica - East Exterior Ramp"
	icon_state = "starboard"
	minimap_color = MINIMAP_AREA_SERICA

/area/shuttle/serica/hallways/west_entrance
	monitored = FALSE
	name = "\improper USS Serica - West Exterior Ramp"
	icon_state = "starboard"
	minimap_color = MINIMAP_AREA_SERICA

/area/shuttle/serica/living/briefing
	name = "\improper USS Serica - Briefing Hall"
	icon_state = "briefing"

/area/shuttle/serica/living/kitchen
	name = "\improper USS Serica - Kitchen"
	icon_state = "gruntrnr"

/area/shuttle/serica/living/dorms
	name = "\improper USS Serica - Dormitory"
	icon_state = "gruntrnr"

/area/shuttle/serica/medical
	minimap_color = MINIMAP_AREA_MEDBAY
	soundscape_playlist = SCAPE_PL_ELEVATOR_MUSIC
	soundscape_interval = 120

/area/shuttle/serica/medical/chemistry
	name = "\improper USS Serica - Chemical Laboratory"
	icon_state = "chemistry"

/area/shuttle/serica/medical/medical_lobby
	name = "\improper USS Serica - Medical Triage Centre"
	icon_state = "medical"

/area/shuttle/serica/medical/medical_science
	name = "\improper USS Serica - Research Laboratory"
	icon_state = "science"

/area/shuttle/serica/medical/medical_science/containment
	monitored = FALSE
	name = "\improper USS Serica - Research Containment"
	flags_area = parent_type::flags_area|AREA_AVOID_BIOSCAN|AREA_CONTAINMENT|AREA_NOSECURECADES

/area/shuttle/serica/medical/morgue_storage
	name = "\improper USS Serica - Medical Storage"
	icon_state = "operating"

/area/shuttle/serica/medical/operating_theatres
	name = "\improper USS Serica - Operating Theatres"
	icon_state = "operating"

/area/shuttle/serica/shipboard/security
	name = "\improper USS Serica - Security"
	icon_state = "brig"
	minimap_color = MINIMAP_AREA_SEC

/area/shuttle/serica/shipboard/security/upper
	name = "\improper USS Serica - Upper Brig"

/area/shuttle/serica/shipboard/weapon_room
	name = "\improper USS Serica - Orbital Cannon Control"
	icon_state = "weaponroom"
	minimap_color = MINIMAP_AREA_SEC

/area/shuttle/serica/squads/lower
	name = "\improper USS Serica - Squad Preparation"
	icon_state = "ab_shared"

/area/shuttle/serica/squads/upper
	name = "\improper USS Serica - Cryogenics Bay"
	icon_state = "ab_shared"

/area/shuttle/serica/squads/req
	name = "\improper USS Serica - Requisitions"
	icon_state = "req"

/area/shuttle/serica/underdeck/hangar
	name = "\improper USS Serica - Hangar"
	icon_state = "hangar"
	soundscape_playlist = SCAPE_PL_HANGAR
	soundscape_interval = 50

/area/almayer/underdeck/vehicle/serica
	name = "USS Serica - Vehicle Storage"
