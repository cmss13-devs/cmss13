//from base of atom/movable/onTransitZ(): (old_z, new_z)
#define COMSIG_MOVABLE_Z_CHANGED "movable_ztransit"
/// From /turf/open_space/check_fall just before moving to the landing turf (turf/landing, height).
#define COMSIG_MOVABLE_Z_FALL "movable_z_fall"

//from base of /area/Entered(): (/atom, old_area, new_area)
#define COMSIG_MOVABLE_ENTERED_AREA "movable_entered_area"

/// From /atom/movable/proc/launch_towards
#define COMSIG_MOVABLE_PRE_THROW "movable_pre_throw"
	#define COMPONENT_CANCEL_THROW (1<<0)
/// From /atom/movable/proc/throw_atom after the landing turf has resolved any fall.
#define COMSIG_MOVABLE_THROW_ENDED "movable_throw_ended"
///from base of atom/movable/Moved(): (/atom, dir, forced)
#define COMSIG_MOVABLE_MOVED "movable_moved"
/// From /atom/movable/Move(): (atom/NewLoc)
#define COMSIG_MOVABLE_PRE_MOVE "movable_pre_move"
	#define COMPONENT_CANCEL_MOVE (1<<0)
/// From /turf/open/gm/river/Entered(): (turf/open/gm/river/river, covered)
#define COMSIG_MOVABLE_ENTERED_RIVER "movable_entered_river"
/// From /atom/movable/proc/doMove: I think it only works with forceMove so watch out
#define COMSIG_MOVABLE_FORCEMOVE_PRE_CROSSED "movable_forcemove_pre_crossed"
	#define COMPONENT_IGNORE_CROSS (1<<0)

///from /mob/living/carbon/xenomorph/start_pulling(): (mob/living/carbon/xenomorph/X)
#define COMSIG_MOVABLE_XENO_START_PULLING "movable_xeno_start_pulling"
	#define COMPONENT_ALLOW_PULL (1<<0)

#define COMSIG_MOVABLE_PRE_PICKUP "movable_pre_pickup"
	#define COMPONENT_PICKUP_CANCELED_ACID (1<<0)
	#define COMPONENT_PICKUP_CANCELED_TETHER (1<<1)

#define COMSIG_MOVABLE_PULLED "movable_pulled"
	#define COMPONENT_IGNORE_ANCHORED (1<<0)

#define COMSIG_MOVABLE_PRE_LAUNCH "movable_pre_launch"
	#define COMPONENT_LAUNCH_CANCEL (1<<0)

/// shuttle crushing something
#define COMSIG_MOVABLE_SHUTTLE_CRUSH "movable_shuttle_crush"

/// From base of /atom/movable/afterShuttleMove (turf/oldT)
#define COMSIG_ATOM_AFTER_SHUTTLE_MOVE "movable_after_shuttle_move"

///from base of /atom/movable/proc/set_glide_size(): (target)
#define COMSIG_MOVABLE_UPDATE_GLIDE_SIZE "movable_glide_size"

#define COMSIG_MOVABLE_TURF_ENTER "movable_turf_enter"
	/// Resolve blocking mobs together, after all other entry checks succeed.
	#define COMPONENT_TURF_DEFER_MOB_COLLISIONS (1<<2)

#define COMSIG_MOVABLE_PREBUCKLE "prebuckle" // this is the last chance to interrupt and block a buckle before it finishes
	#define COMPONENT_BLOCK_BUCKLE	(1<<0)

#define COMSIG_MOVABLE_BUCKLE "buckle" //from base of atom/movable/buckle_mob(): (mob, force)
	#define COMPONENT_MOVABLE_BUCKLE_STOPPED (1<<0)

#define COMSIG_MOVABLE_UNBUCKLE "unbuckle"

/// Fired by the [/datum/mapcoords] component when its attached movable moved on the map irrespective of its exact location
#define COMSIG_MOVABLE_MAPCOORDS_UPDATED "movable_mapcoords_updated"

///from /turf/proc/launched_landing(atom/movable/launched)
#define COMSIG_MOVABLE_LAUNCHED_LANDED "movable_launched_landed"

//from /atom/movable/screen/minimap/clicked(): (minimap, mob/user, list/mods, world_x, world_y, world_z)
#define COMSIG_MINIMAP_SCREEN_CLICKED "minimap_screen_clicked"
