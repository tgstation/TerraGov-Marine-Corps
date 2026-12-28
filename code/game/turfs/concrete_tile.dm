/turf/open/floor/concrete
	name = "concrete tile"
	desc = "A concrete tile under construction"
	icon = 'icons/turf/concrete_tile.dmi'
	icon_state = "tile_frame"
	floor_tile = /obj/item/stack/tile/concrete_frame
	var/speed_change = 0
	var/build_state = CONCRETE_BUILDING1_CURING
	var/curable = TRUE
	resistance_flags = PROJECTILE_IMMUNE|XENO_DAMAGEABLE

/turf/open/floor/concrete/Initialize(mapload)
	. = ..()
	RegisterSignals(src, list(COMSIG_TURF_JUMP_ENDED_HERE, COMSIG_TURF_THROW_ENDED_HERE), PROC_REF(atom_entered))
	if(curable)
		AddComponent(/datum/component/concrete, CALLBACK(src, PROC_REF(on_stage_change)))

/turf/open/floor/concrete/Entered(atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	. = ..()
	return atom_entered(src, arrived)

/turf/open/floor/concrete/pry_tile(obj/item/I, mob/user, silent = FALSE)
	return null

///Effects applied to anything that lands in the concrete
/turf/open/floor/concrete/proc/atom_entered(datum/source, atom/movable/arrived)
	SIGNAL_HANDLER
	if(!speed_change)
		return

	if(isliving(arrived))
		var/mob/living_target = arrived
		if(living_target.throwing || arrived.buckled)
			return
		if(living_target.pass_flags & PASS_LOW_STRUCTURE)
			return
		if(living_target.lying_angle)
			return
		living_target.next_move_slowdown -= ((speed_change > 0) ?  living_target.get_concrete_speedboost() : living_target.get_wet_concrete_slowdown())
		return

	if(isvehicle(arrived))
		var/obj/vehicle/vehicle = arrived
		COOLDOWN_INCREMENT(vehicle, cooldown_vehicle_move, ((speed_change > 0) ?  -vehicle.get_concrete_speedboost() : -vehicle.get_wet_concrete_slowdown()))

///Handles unique behaviour on construction stage changes
/turf/open/floor/concrete/proc/on_stage_change(build_state)
	switch(build_state)
		if(CONCRETE_BUILDING1_BUILT)
			speed_change = 1
			icon_state = pick("concrete_0", "concrete_1", "concrete_2")
			resistance_flags = PROJECTILE_IMMUNE
			desc = "A freshly laid concrete tile built by military forces, it speeds them up."
		if(CONCRETE_BUILDING1_CURING)
			speed_change = -1

/turf/open/floor/concrete/attack_alien(mob/living/carbon/xenomorph/xeno_attacker, damage_amount = xeno_attacker.xeno_caste.melee_damage, damage_type = BRUTE, armor_type = MELEE, effects = TRUE, armor_penetration = xeno_attacker.xeno_caste.melee_ap, isrightclick = FALSE)
	. = ..()
	if(resistance_flags & XENO_DAMAGEABLE)
		xeno_attacker.do_attack_animation(src, ATTACK_EFFECT_CLAW)
		xeno_attacker.visible_message(span_danger("\The [xeno_attacker] slashes \the [src]!"), \
		span_danger("We slash \the [src]!"), null, 5)
		ScrapeAway()

/turf/open/floor/concrete/broken_states()
	return icon_state

/turf/open/floor/concrete/burnt_states()
	return icon_state
