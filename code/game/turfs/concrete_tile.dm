/turf/open/floor/concrete
	name = "concrete tile"
	desc = "A freshly built concrete tile built by military forces, it speeds up humanoids and vehicles."
	icon = 'icons/obj/structures/concrete_molds.dmi'
	icon_state = "tile_frame"
	floor_tile = /obj/item/stack/tile/concrete_frame
	var/speed_change = 0
	var/build_state = CONCRETE_BUILDING1_CURING

/turf/open/floor/concrete/Initialize(mapload)
	. = ..()
	RegisterSignals(src, list(COMSIG_TURF_JUMP_ENDED_HERE, COMSIG_TURF_THROW_ENDED_HERE), PROC_REF(atom_entered))
	var/static/list/connections = list(
		COMSIG_ATOM_ATTACKBY,
		COMSIG_MOB_EXAMINATE,
		COMSIG_XENOMORPH_ATTACK_TURF,
		COMSIG_ATOM_GET_SELF_ACID,
	)
	AddComponent(/datum/component/concrete/tile, src, connections)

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
		COOLDOWN_INCREMENT(vehicle, cooldown_vehicle_move, ((speed_change > 0) ?  vehicle.get_concrete_speedboost() : vehicle.get_wet_concrete_slowdown()))

/turf/open/floor/concrete/broken_states()
	return icon_state

/turf/open/floor/concrete/burnt_states()
	return icon_state
