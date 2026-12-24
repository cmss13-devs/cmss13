/*
	Cellular automaton explosions!

	Often in life, you can't have what you wish for. This is one massive, huge,
	gigantic, gaping exception. With this, you get EVERYTHING you wish for.

	This thing is AWESOME. It's made with super simple rules, and it still produces
	highly complex explosions because it's simply emergent behavior from the rules.
	If that didn't amaze you (it should), this also means the code is SUPER short,
	and because cellular automata is handled by a subsystem, this doesn't cause
	lagspikes at all.

	Enough nerd enthusiasm about this. Here's how it actually works:

		1. You start the explosion off with a given power

		2. The explosion begins to propagate outwards in all 8 directions

		3. Each time the explosion propagates, it loses power_falloff power

		4. Each time the explosion propagates, atoms in the tile the explosion is in
		may reduce the power of the explosion by their explosive resistance

	That's it. There are some special rules, though, namely:

		* If the explosion occurred in a wall, the wave is strengthened
		with power *= reflection_multiplier and reflected back in the
		direction it came from

		* If two explosions meet, they will either merge into an amplified
		or weakened explosion
*/

/datum/automata_cell/explosion
	// Explosions only spread outwards and don't need to know their neighbors to propagate properly
	neighbor_type = NEIGHBORS_NONE

	// Power of the explosion at this cell
	var/power = 0
	// How much will the power drop off when the explosion propagates?
	var/power_falloff = 20
	// Falloff shape is used to determines whether or not the falloff will change during the explosion traveling.
	var/falloff_shape = EXPLOSION_FALLOFF_SHAPE_LINEAR
	// How much power does the explosion gain (or lose) by bouncing off walls?
	var/reflection_power_multiplier = 0.4
	/// Whether the damage is considered to be from an environmental source
	var/enviro = FALSE
	/// Whether the explosion has been smothered
	var/smothered = FALSE

	//Diagonal cells have a small delay when branching off from a non-diagonal cell. This helps the explosion look circular
	var/delay = 0

	// Which direction is the explosion traveling?
	// Note that this will be null for the epicenter
	var/direction = null

	// Whether or not the explosion should merge with other explosions
	var/should_merge = TRUE

	// For stat tracking and logging purposes
	var/datum/cause_data/explosion_cause_data

	// Workaround to account for the fact that this is subsystemized
	// See on_turf_entered
	var/list/atom/exploded_atoms = list()

	var/obj/effect/particle_effect/shockwave/shockwave = null

// If we're on a fake z teleport, teleport over
/datum/automata_cell/explosion/birth()
	shockwave = new(in_turf)

	var/obj/effect/step_trigger/teleporter_vector/V = locate() in in_turf
	if(!V)
		return

	var/turf/new_turf = locate(in_turf.x + V.vector_x, in_turf.y + V.vector_y, in_turf.z)
	transfer_turf(new_turf)

/datum/automata_cell/explosion/death()
	if(shockwave)
		qdel(shockwave)
	exploded_atoms.Cut()

/datum/automata_cell/explosion/propagate(dir)
	var/datum/automata_cell/explosion/new_cell = ..()
	new_cell?.exploded_atoms += exploded_atoms
	return new_cell

// Attempts to merge explosions. Will compare directions to determine effects on power.
// If the other explosion is traveling in the same direction, the explosion is amplified.
// If not, it's weakened
// Returns TRUE if this explosion survived.
/datum/automata_cell/explosion/merge(datum/automata_cell/explosion/other)
	if(QDELETED(other))
		return TRUE

	// Non-merging explosions take priority
	if(!should_merge || !other.should_merge)
		return TRUE

	// The strongest of the two explosions should survive the merge
	// This prevents a weaker explosion merging with a strong one,
	// the strong one removing all the weaker one's power and just killing the explosion
	var/is_stronger = (power >= other.power)
	var/datum/automata_cell/explosion/survivor = is_stronger ? src : other
	var/datum/automata_cell/explosion/dying = is_stronger ? other : src

	// Two epicenters merging, or a new epicenter merging with a traveling wave
	if((!survivor.direction && !dying.direction) || (survivor.direction && !dying.direction))
		survivor.power += dying.power

	// A traveling wave hitting the epicenter weakens it
	if(!survivor.direction && dying.direction)
		survivor.power -= dying.power

	// Two traveling waves meeting each other
	// Note that we don't care about waves traveling perpendicularly to us
	// I.e. they do nothing

	// Two waves traveling the same direction amplifies the explosion
	if(survivor.direction == dying.direction)
		survivor.power += dying.power
		survivor.exploded_atoms |= dying.exploded_atoms

	// Two waves travling towards each other weakens the explosion
	if(survivor.direction == GLOB.reverse_dir[dying.direction])
		survivor.power -= dying.power

	qdel(dying)

	return is_stronger

// Get a list of all directions the explosion should propagate to before dying
/datum/automata_cell/explosion/proc/get_propagation_dirs(reflected)
	var/list/propagation_dirs = list()

	// If the cell is the epicenter, propagate in all directions
	if(isnull(direction))
		return GLOB.alldirs

	var/dir = reflected ? GLOB.reverse_dir[direction] : direction

	if(dir in GLOB.cardinals)
		propagation_dirs += list(dir, turn(dir, 45), turn(dir, -45))
	else
		propagation_dirs += dir

	return propagation_dirs

// If you need to set vars on the new cell other than the basic ones
/datum/automata_cell/explosion/proc/setup_new_cell(datum/automata_cell/explosion/E)
	if(E.shockwave)
		E.shockwave.alpha = E.power
	return

/datum/automata_cell/explosion/update_state(list/turf/neighbors)
	if(delay > 0)
		delay--
		return
	// The resistance here will affect the damage taken and the falloff in the propagated explosion
	var/resistance = max(0, in_turf.get_explosion_resistance(direction))
	for(var/atom/thing in in_turf)
		resistance += max(0, thing.get_explosion_resistance())

	// Blow stuff up
	INVOKE_ASYNC(in_turf, TYPE_PROC_REF(/atom, ex_act), power, direction, explosion_cause_data, 0, enviro)
	for(var/atom/thing in in_turf)
		if(thing.gc_destroyed)
			continue
		if(thing in exploded_atoms)
			continue
		exploded_atoms += thing
		INVOKE_ASYNC(thing, TYPE_PROC_REF(/atom, ex_act), power, direction, explosion_cause_data, 0, enviro)
		log_explosion(thing, src)

	var/reflected = FALSE

	// Epicenter is inside a wall if direction is null.
	// Prevent it from slurping the entire explosion
	if(!isnull(direction))
		// Bounce off the wall in the opposite direction, don't keep phasing through it
		// Notice that since we do this after the ex_act()s,
		// explosions will not bounce if they destroy a wall!
		if(power < resistance)
			reflected = TRUE
			power *= reflection_power_multiplier
		else
			power -= resistance

	if(smothered)
		power -= power_falloff * EXPLOSION_SMOTHER_FALLOFF_MULTIPLIER // Smothered explosions have higher falloff!

	if(power <= 0)
		qdel(src)
		return

	// Propagate the explosion
	var/list/to_spread = get_propagation_dirs(reflected)
	for(var/dir in to_spread)
		// Diagonals are longer, that should be reflected in the power falloff
		var/dir_falloff = 1
		if(dir in GLOB.diagonals)
			dir_falloff = 1.414

		if(isnull(direction))
			dir_falloff = 0

		var/new_power = power - (power_falloff * dir_falloff)

		// Explosion is too weak to continue
		if(new_power <= 0)
			continue

		var/datum/automata_cell/explosion/new_cell = propagate(dir)
		if(!QDELETED(new_cell))
			var/new_falloff = power_falloff
			// Handle our falloff function.
			switch(falloff_shape)
				if(EXPLOSION_FALLOFF_SHAPE_EXPONENTIAL)
					new_falloff += new_falloff * dir_falloff
				if(EXPLOSION_FALLOFF_SHAPE_EXPONENTIAL_HALF)
					new_falloff += (new_falloff*0.5) * dir_falloff
				if(EXPLOSION_FALLOFF_SHAPE_EXPONENTIAL_IN_PYLON)
					if(new_cell.in_turf.get_pylon_protection_level() >= TURF_PROTECTION_OB)
						new_falloff += new_falloff * dir_falloff
				if(EXPLOSION_FALLOFF_SHAPE_EXPONENTIAL_HALF_IN_PYLON)
					if(new_cell.in_turf.get_pylon_protection_level() >= TURF_PROTECTION_OB)
						new_falloff += (new_falloff*0.5) * dir_falloff

			new_cell.power = new_power
			new_cell.power_falloff = new_falloff
			new_cell.falloff_shape = falloff_shape
			new_cell.explosion_cause_data = explosion_cause_data

			// Set the direction the explosion is traveling in
			new_cell.direction = dir
			//Diagonal cells have a small delay when branching off the center. This helps the explosion look circular
			if(!direction && (dir in GLOB.diagonals))
				new_cell.delay = 1

			setup_new_cell(new_cell)

	// We've done our duty, now die pls
	qdel(src)

/*
The issue is that between the cell being birthed and the cell processing,
someone could potentially move through the cell unharmed.

To prevent that, we track all atoms that enter the explosion cell's turf
and blow them up immediately once they do.

When the cell processes, we simply don't blow up atoms that were tracked
as having entered the turf.
*/

/datum/automata_cell/explosion/proc/on_turf_entered(atom/movable/thing)
	// Once is enough
	if(thing.gc_destroyed)
		return
	if(thing in exploded_atoms)
		return

	exploded_atoms += thing

	// Note that we don't want to make it a directed ex_act because
	// it could toss them back and make them get hit by the explosion again
	// so we indicate this with a direction < 0
	INVOKE_ASYNC(thing, TYPE_PROC_REF(/atom, ex_act), power, -1, explosion_cause_data, 0, enviro)
	log_explosion(thing, src)

// I'll admit most of the code from here on out is basically just copypasta from DOREC

// Spawns a cellular automaton of an explosion
/proc/cell_explosion(turf/epicenter, power, falloff, falloff_shape = EXPLOSION_FALLOFF_SHAPE_LINEAR, direction, datum/cause_data/explosion_cause_data, enviro=FALSE)
	if(!istype(epicenter))
		epicenter = get_turf(epicenter)

	if(!epicenter)
		return

	var/cause = explosion_cause_data?.resolve_cause() // What caused the explosion?
	var/containable = istype(cause, /obj/item/explosive/grenade) // Is the cause containable? (currently, only grenades)
	var/smothered = FALSE // Given to automata_cell/explosion later to check against

	if(containable)
		var/obj/item/explosive/grenade/cause_grenade = cause
		var/obj/item/explosive/grenade/high_explosive/airburst/cause_airburst = cause_grenade
		if(istype(cause_grenade) && !istype(cause_airburst) && power < EXPLOSION_DANGEROUS_POWER)
			// An alive human or xenomorph lying flat on the epicenter smothers the blast with their body.
			for(var/mob/living/blocker in epicenter)
				if(blocker.resting && blocker.stat == CONSCIOUS && blocker.a_intent ==  INTENT_DISARM)
					if(blocker.mob_size == MOB_SIZE_XENO_VERY_SMALL) // Could be interesting to see allowed tbh
						continue

					for(var/mob/shielded_mob in range(EXPLOSION_SMOTHER_MESSAGE_TRIGGER_RANGE, epicenter))
						if(shielded_mob == blocker || shielded_mob.stat == DEAD)
							continue
						var/gender_object_pronoun = blocker.gender == MALE ? "himself" : blocker.gender == PLURAL ? "herself" : "themselves"
						var/gender_possessive_pronoun = blocker.gender == MALE ? "his" : blocker.gender == PLURAL ? "her" : "their"
						epicenter.visible_message(SPAN_HIGHDANGER("<b>[blocker]</b> throws [gender_object_pronoun] onto the grenade to shield [gender_possessive_pronoun] fellow [ishuman(blocker) ? "people" : "sisters"]!"), null, 7)
						break

					// Simulates additional shrapnel damage, trying to do this in create_shrapnel() causes the mob to die before the exposion ever happens (since shrapnel is created after the explosion)
					var/obj/item/explosive/grenade/high_explosive/cause_grenade_high_explosive = cause_grenade
					if(istype(cause_grenade_high_explosive))
						for(var/i=0;i<round(cause_grenade_high_explosive.shrapnel_count * EXPLOSION_SMOTHER_SHRAPNEL_PERCENT);i++)
							var/obj/projectile/S = new(epicenter, explosion_cause_data)
							S.generate_bullet(new cause_grenade_high_explosive.shrapnel_type)
							S.projectile_flags |= PROJECTILE_SHRAPNEL
							blocker.bullet_act(S, null)

					blocker.take_overall_damage(power * EXPLOSION_SMOTHER_DAMAGE_MULTIPLIER) // Adds ontop of the already existing explosive damage from face-tanking
					if((power >= EXPLOSION_DANGEROUS_POWER - 30) && blocker.health < 300)
						blocker.gib() // goodbye cruel world

					smothered = TRUE
					break

	if(!istype(explosion_cause_data))
		if(explosion_cause_data)
			stack_trace("cell_explosion called with string cause ([explosion_cause_data]) instead of datum")
			explosion_cause_data = create_cause_data(explosion_cause_data)
		else
			stack_trace("cell_explosion called without cause_data.")
			explosion_cause_data = create_cause_data("Explosion")

	falloff = max(falloff, power/100)

	var/obj/causing_obj = explosion_cause_data?.resolve_cause()
	var/mob/causing_mob = explosion_cause_data?.resolve_mob()
	msg_admin_attack("Explosion with Power: [power], Falloff: [falloff], Shape: [falloff_shape],[causing_obj ? " from [causing_obj]" : ""][causing_mob ? " by [key_name(causing_mob)]" : ""] in [epicenter.loc.name] ([epicenter.x],[epicenter.y],[epicenter.z]).", epicenter.x, epicenter.y, epicenter.z)

	playsound(epicenter, 'sound/effects/explosionfar.ogg', 100, 1, round(power^2,1))

	if(power >= 300) //Make BIG BOOMS
		playsound(epicenter, SOUND_BIGBOOM, 80, 1, max(round(power,1),7))
	else
		playsound(epicenter, SOUND_EXPLOSION, 90, 1, max(round(power,1),7))

	var/datum/automata_cell/explosion/E = new /datum/automata_cell/explosion(epicenter)
	if(power > EXPLOSION_MAX_POWER)
		log_debug("[explosion_cause_data.cause_name] exploded with force of [power]. Overriding to capacity of [EXPLOSION_MAX_POWER].")
		power = EXPLOSION_MAX_POWER

	// something went wrong :(
	if(QDELETED(E))
		return

	if(power >= EXPLOSION_DANGEROUS_POWER) //shockwave for anything over 150* power
		new /obj/effect/shockwave(epicenter, power/60)

	E.power = power
	E.power_falloff = falloff
	E.falloff_shape = falloff_shape
	E.direction = direction
	E.explosion_cause_data = explosion_cause_data
	E.enviro = enviro
	E.smothered = smothered

	if(power >= 100 && !smothered) // powerful explosions send out some special effects
		epicenter = get_turf(epicenter) // the ex_acts might have changed the epicenter
		new /obj/shrapnel_effect(epicenter)

/// Handle all logging for an automata_cell explosion.
/proc/log_explosion(mob/living/affected, datum/automata_cell/explosion/explosion)
	if(!istype(affected))
		return

	var/turf/location = get_turf(affected)

	if(QDELETED(affected) || !location)
		return

	affected.last_damage_data = explosion.explosion_cause_data
	var/explosion_source = explosion.explosion_cause_data?.cause_name
	var/mob/firing_mob = explosion.explosion_cause_data?.resolve_mob()

	if(!firing_mob)
		log_attack("[key_name(affected)] was harmed by unknown explosion in [location.loc.name] at ([location.x],[location.y],[location.z])")
		return

	log_attack("[key_name(affected)] was harmed by explosion in [location.loc.name] caused by [explosion_source] at ([location.x],[location.y],[location.z])")
	if(!ismob(firing_mob))
		CRASH("Statistics attempted to track a source mob incorrectly: [firing_mob] ([explosion_source])")

	var/area/thearea = get_area(affected)
	if(affected == firing_mob)
		affected.attack_log += "\[[time_stamp()]\] <b>[key_name(affected)]</b> blew themself up with \a <b>[explosion_source]</b> in [get_area(location)]."
	// One human blew up another, be worried about it but do everything basically the same
	else if(ishuman(firing_mob) && ishuman(affected) && affected.faction == firing_mob.faction && !thearea?.statistic_exempt)
		affected.attack_log += "\[[time_stamp()]\] <b>[key_name(firing_mob)]</b> blew up <b>[key_name(affected)]</b> with \a <b>[explosion_source]</b> in [get_area(location)]."
		firing_mob.attack_log += "\[[time_stamp()]\] <b>[key_name(firing_mob)]</b> blew up <b>[key_name(affected)]</b> with \a <b>[explosion_source]</b> in [get_area(location)]."

		var/ff_msg = "[key_name(firing_mob)] blew up [key_name(affected)] with \a [explosion_source] in [get_area(location)] [ADMIN_JUMP_COORDS(location.x, location.y, location.z)] [ADMIN_JMP_USER(firing_mob)] [ADMIN_PM(firing_mob)]"
		var/ff_living = TRUE
		if(affected.stat == DEAD)
			ff_living = FALSE
		msg_admin_ff(ff_msg, ff_living, firing_mob.loc.z)

		if(ishuman(firing_mob))
			var/mob/living/carbon/human/attacking_human = firing_mob
			attacking_human.track_friendly_fire(explosion_source)
	else
		affected.attack_log += "\[[time_stamp()]\] <b>[key_name(firing_mob)]</b> blew up <b>[key_name(affected)]</b> with \a <b>[explosion_source]</b> in [get_area(location)]."
		firing_mob.attack_log += "\[[time_stamp()]\] <b>[key_name(firing_mob)]</b> blew up <b>[key_name(affected)]</b> with \a <b>[explosion_source]</b> in [get_area(location)]."
		msg_admin_attack("[key_name(firing_mob)] blew up [key_name(affected)] with \a [explosion_source] in [get_area(location)] ([location.x],[location.y],[location.z]).", location.x, location.y, location.z)

/obj/effect/particle_effect/shockwave
	name = "shockwave"
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = FLY_LAYER
