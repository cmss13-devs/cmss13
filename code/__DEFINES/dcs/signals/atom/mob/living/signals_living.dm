/// From /mob/living/verb/resist()
#define COMSIG_MOB_RESISTED "mob_resist"
/// From /mob/living/verb/resist()
#define COMSIG_MOB_RECALCULATE_CLIENT_COLOR "mob_recalc_client_color"

/// From /mob/living/rejuvenate
#define COMSIG_LIVING_REJUVENATED "living_rejuvenated"
/// Before a knockback applies its effects or moves the target.
#define COMSIG_AMMO_KNOCKBACK_TARGET "ammo_knockback_target"
/// From /mob/living/onZImpact after landing effects (turf/impact_turf, height).
#define COMSIG_LIVING_Z_IMPACT "living_z_impact"
/// From /mob/living/proc/IgniteMob
#define COMSIG_LIVING_PREIGNITION "living_preignition"
	#define COMPONENT_CANCEL_IGNITION (1<<0)
#define COMSIG_LIVING_IGNITION "living_ignition"

/// From /obj/flamer_fire/Crossed
#define COMSIG_LIVING_FLAMER_CROSSED "living_flamer_crossed"
/// From /obj/flamer_fire/Initialize
#define COMSIG_LIVING_FLAMER_FLAMED "living_flamer_flamed"
	#define COMPONENT_NO_BURN (1<<0)
	#define COMPONENT_NO_IGNITE (1<<1)
	#define COMPONENT_XENO_FRENZY (1<<2)
/// From /obj/item/proc/unzoom
#define COMSIG_LIVING_ZOOM_OUT "living_zoom_out"

#define COMSIG_LIVING_SPEAK "living_speak"
	#define COMPONENT_OVERRIDE_SPEAK (1<<0)

/// From /obj/structure/proc/do_climb(var/mob/living/user, mods)
#define COMSIG_LIVING_CLIMB_STRUCTURE "climb_over_structure"
/// From /mob/living/Collide(): (atom/A)
#define COMSIG_LIVING_PRE_COLLIDE "living_pre_collide"
	#define COMPONENT_LIVING_COLLIDE_HANDLED (1<<0)

/// From /mob/living/proc/do_ghost() : (mob/dead/observer/ghost)
#define COMSIG_LIVING_GHOSTED "living_ghosted"

/// From /mob/living/carbon/human/attack_hand() : (mob/living/carbon/human/attacked_mob)
#define COMSIG_LIVING_ATTACKHAND_HUMAN "living_attackhand_human"

/// From /obj/item/reagent_container/hypospray/attack() : (obj/item/reagent_container/hypospray/injector)
#define COMSIG_LIVING_HYPOSPRAY_INJECTED "living_hypospray_injected"

///from base of mob/living/set_buckled(): (new_buckled)
#define COMSIG_LIVING_SET_BUCKLED "living_set_buckled"
/// From /obj/structure/bed/buckle_mob() : (mob/living/carbon/human/mob)
#define COMSIG_LIVING_BED_BUCKLED "living_bed_buckled"
///from base of mob/living/set_body_position()
#define COMSIG_LIVING_SET_BODY_POSITION  "living_set_body_position"
///from /mob/living/proc/update_layer()
#define COMSIG_LIVING_LAYER_UPDATED  "living_later_updated"


/// from base of /mob/living/apply_status_effect(): (datum/status_effect/new_effect)
#define COMSIG_LIVING_APPLY_EFFECT "living_apply_effect"

/// from /datum/component/shimmy_around/proc/on_mob_move to determine if layer should be reset
#define COMSIG_LIVING_SHIMMY_LAYER "structure_shimmy_layer"
	/// Sent when a shimmy component is currently overriding the layer
	#define COMSIG_LIVING_SHIMMY_LAYER_CANCEL (1<<0)

// From /obj/limb/proc/apply_splints() : (mob/living/user)
#define COMSIG_LIVING_LIMB_SPLINTED "living_limb_splinted"

#define COMSIG_RIDDEN_DRIVER_MOVE "driver_move"
	#define COMPONENT_DRIVER_BLOCK_MOVE (1<<0)

///from /mob/living/proc/set_lying_angle
#define COMSIG_LIVING_SET_LYING_ANGLE "living_set_lying_angle"

///from do_after
#define COMSIG_LIVING_PRE_DOAFTER "living_pre_doafter"
