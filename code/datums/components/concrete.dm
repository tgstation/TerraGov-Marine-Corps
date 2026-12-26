
/datum/component/concrete
	var/atom/source
	var/obj/source_obj
	var/build_action = CONCRETE_BUILDING1_CONCRETE
	//Health vars
	var/repair_cost = 1
	var/reinforcement_health = 15
	var/acid_nuetralization_cost = 1 //How much concrete to neutralize acid
	var/interruption_delay = 20 SECONDS //How much additional time does
	//Complete stage vars
	var/cured_state = "concrete_0"
	var/complete_max_integrity = CONCRETE_BARRICADE_HEALTH
	//Curing halfway vars
	var/halfway = FALSE
	var/half_wet_state = "concrete_half_wet"
	var/halfway_health = 135
	//Curing Stage vars
	var/cure_time = 30 SECONDS
	var/cure_timer
	var/concrete_cost = 1
	var/concrete_poured = 0
	var/curing_health = 15
	var/poured_state = "concrete_wet"
	var/poured_icon = 'icons/turf/concrete_tile.dmi'
	var/poured_health = 90
	//Reinforcement Stage vars
	var/reinforcement = /obj/item/stack/rods
	var/reinforcement_needed = 0

/datum/component/concrete/Initialize(atom/component_source, list/connections)
	. = ..()
	source = component_source
	if(istype(source, /obj))
		source_obj = source

/datum/component/concrete/RegisterWithParent()
	. = ..()
	RegisterSignal(parent, COMSIG_ATOM_ATTACKBY, PROC_REF(handle_attack))
	RegisterSignal(parent, COMSIG_ATOM_GET_SELF_ACID, PROC_REF(pause_curing))
	RegisterSignal(parent, COMSIG_MOB_EXAMINATE, PROC_REF(examine_info))

/datum/component/concrete/UnregisterFromParent()
	. = ..()
	UnregisterSignal(parent, COMSIG_ATOM_ATTACKBY)
	UnregisterSignal(parent, COMSIG_ATOM_GET_SELF_ACID)
	UnregisterSignal(parent, COMSIG_MOB_EXAMINATE)

///This proc starts the curing process for the concrete
/datum/component/concrete/proc/start_curing()
	cure_timer = addtimer(CALLBACK(src, PROC_REF(progress_curing)), (halfway ? cure_time : cure_time/2), TIMER_STOPPABLE)

///This proc progresses the curing process
/datum/component/concrete/proc/progress_curing()
	if(halfway)
		finish_curing()
		change_health(halfway_health)
	else
		halfway_cured()

///This proc is called when the curing is halfway through
/datum/component/concrete/proc/halfway_cured()
	halfway = TRUE
	source.icon_state = half_wet_state
	source.base_icon_state = half_wet_state
	change_health(halfway_health)
	cure_timer = addtimer(CALLBACK(src, PROC_REF(progress_curing)), (cure_time/2), TIMER_STOPPABLE)

///This proc pauses the curing process if it is interupted by acid
/datum/component/concrete/proc/pause_curing()
	SIGNAL_HANDLER
	if(!timeleft(cure_timer))
		return
	cure_time = timeleft(cure_timer) + interruption_delay
	deltimer(cure_timer)

///This proc finishes the curing process and spawns a cured concrete object
/datum/component/concrete/proc/finish_curing()
	source.icon_state = cured_state
	source.base_icon_state = cured_state
	change_health(complete_max_integrity)
	build_action = CONCRETE_BUILDING1_CURING
	deltimer(cure_timer)
	cure_timer = null

///This proc finishes the curing process and spawns a cured concrete object
/datum/component/concrete/proc/change_health(health)
	if(source_obj)
		var/health_percentage = source_obj.obj_integrity / source_obj.max_integrity
		source_obj.max_integrity = curing_health
		source_obj.obj_integrity = ROUND_UP(health_percentage*curing_health)

///Change construction state
/datum/component/concrete/proc/attempt_construction(action, mob/user, obj/item/item)
	switch(action)
		if(CONCRETE_BUILDING1_CONCRETE)
			if(!istype(item, /obj/item/tool/shovel))
				return
			var/obj/item/tool/shovel/shovel = item

			if(!shovel.has_concrete())
				return

			var/concrete_transfer = min(shovel.dirt_amt, concrete_cost-concrete_poured)

			if(!do_after(user, 1 SECONDS, NONE, source, BUSY_ICON_BUILD))
				return
			if(QDELETED(shovel) || shovel.dirt_amt < concrete_transfer)
				return
			concrete_poured += concrete_transfer
			shovel.remove_material(concrete_transfer)

			playsound(user.loc, SFX_RUSTLE, 30, 1, SHORT_SOUND_RANGE)

			if(concrete_poured != concrete_cost)
				return

			to_chat(user,"[source.name] begins curing after [user.name] shovels concrete into it")
			build_action = CONCRETE_BUILDING1_CURING
			start_curing()
			source.icon = poured_icon
			source.icon_state = poured_state
			source.base_icon_state = poured_state
			change_health(poured_health)

		if(CONCRETE_BUILDING1_REINFORCEMENT)
			var/obj/item/stack/sheet/stack = item
			if(stack.amount < reinforcement_needed)
				return
			to_chat(user, span_notice("Now adding metal support rods..."))
			if(!do_after(user, 4 SECONDS /(user.skills.getRating(SKILL_ENGINEER) + 1), NONE, source, BUSY_ICON_BUILD))
				return
			if(QDELETED(stack) || stack.amount < reinforcement_needed)
				return
			stack.use(reinforcement_needed)
			to_chat(user, span_notice("You added the plating!"))
			build_action = CONCRETE_BUILDING1_CONCRETE

// /datum/component/concrete/proc/progress_construction(action, mob/user, obj/item/item)
// 	switch(action)
// 		if(CONCRETE_BUILDING1_CONCRETE)


// 		if(CONCRETE_BUILDING1_REINFORCEMENT)


/datum/component/concrete/proc/handle_attack(attackby_source, obj/item/I, mob/user, params)
	if(istype(I, /obj/item/tool/shovel))
		var/obj/item/tool/shovel/shovel = I

		if(!shovel.has_concrete())
			return

		if(source.get_self_acid())
			shovel.try_remove_acid(acid_nuetralization_cost, user, source)

		if(build_action != CONCRETE_BUILDING1_CONCRETE && build_action != CONCRETE_BUILDING1_CURING)
			to_chat(user, span_notice("Concrete isn't added at this stage."))
			return

		if(build_action == CONCRETE_BUILDING1_CONCRETE)
			attempt_construction(CONCRETE_BUILDING1_CONCRETE, user, shovel)

	if(istype(I, reinforcement))
		if(build_action < CONCRETE_BUILDING1_REINFORCEMENT)
			to_chat(user, span_notice("Reinforcement isn't needed."))
		else if(build_action == CONCRETE_BUILDING1_REINFORCEMENT)
			attempt_construction(CONCRETE_BUILDING1_REINFORCEMENT, user, I)

/datum/component/concrete/proc/examine_info(source)
	SIGNAL_HANDLER
	var/result = list()
	if(build_action == CONCRETE_BUILDING1_CURING)
		result += "It is in the curing stage"
		if(cure_timer)
			result += "It has [timeleft(cure_timer)/10] seconds left to dry."
		else
			result += "The curing has been interrupted"
	if(build_action == CONCRETE_BUILDING1_CONCRETE)
		result += "It needs [concrete_poured]/[concrete_cost] concrete to progress construction"
	if(build_action == CONCRETE_BUILDING1_REINFORCEMENT)
		result += "It needs [reinforcement_needed] [reinforcement] to progress construction"
	return result

/datum/component/concrete/barricade_frame
	poured_icon = 'icons/obj/structures/concrete_molds.dmi'
	poured_state = "cade_frame_wet"
	half_wet_state = "cade_frame_half_wet"
	cured_state = "concrete_0"
	acid_nuetralization_cost = CONCRETE_BARRICADE_ACID_NEUTRALIZATION_COST
	build_action = CONCRETE_BUILDING1_REINFORCEMENT

/datum/component/concrete/barricade_frame/finish_curing()
	. = ..()
	var/obj/structure/barricade/concrete/cured/barricade = source
	barricade.barricade_flags = BARRICADE_DAMAGE_STATES

/datum/component/concrete/tile
	var/turf/open/floor/concrete/tile

/datum/component/concrete/tile/Initialize(atom/component_source, list/connections)
	. = ..()
	tile = source

/datum/component/concrete/tile/RegisterWithParent()
	. = ..()
	RegisterSignal(parent, COMSIG_XENOMORPH_ATTACK_TURF, PROC_REF(xeno_attack_tile))

/datum/component/concrete/tile/UnregisterFromParent()
	. = ..()
	UnregisterSignal(parent, COMSIG_XENOMORPH_ATTACK_TURF)

/datum/component/concrete/tile/start_curing()
	. = ..()
	tile.speed_change = -1

/datum/component/concrete/tile/finish_curing()
	. = ..()
	source.icon_state = pick("concrete_0", "concrete_1", "concrete_2")
	tile.speed_change = 1

/datum/component/concrete/tile/proc/xeno_attack_tile(datum/datum_source, mob/living/carbon/xenomorph/xeno_attacker)
	SIGNAL_HANDLER
	if(build_action > CONCRETE_BUILDING1_CONCRETE)
		xeno_attacker.do_attack_animation(tile, ATTACK_EFFECT_CLAW)
		xeno_attacker.visible_message(span_danger("\The [xeno_attacker] slashes \the [tile]!"), \
		span_danger("We slash \the [tile]!"), null, 5)
		tile.ScrapeAway()
