
/datum/component/concrete
	var/atom/source
	var/build_action = CONCRETE_BUILDING1_CONCRETE
	var/repair_cost = 1
	var/reinforcement_health = 15
	var/acid_neutralization_cost = 1 //How much concrete to neutralize acid
	var/interruption_delay = 20 SECONDS //How much additional time does
	//Complete stage vars
	var/cured_state = "concrete_0"
	//Curing halfway vars
	var/halfway = FALSE
	var/half_wet_state = "concrete_half_wet"
	//Curing Stage vars
	var/cure_time = 30 SECONDS
	var/cure_timer
	var/concrete_cost = 1
	var/concrete_poured = 0
	var/poured_state = "concrete_wet"
	//Reinforcement Stage vars
	var/reinforcement = /obj/item/stack/rods
	var/reinforcement_needed = 0
	var/datum/callback/on_stage_change
	/*
	var/list/steps = list(
		list(
			curing_time = 10 SECONDS,
			icon_state = "concrete_0"
		),
		list(

		)
	)
	*/

/datum/component/concrete/Initialize(on_stage_change_callback)
	. = ..()
	source = parent
	on_stage_change = on_stage_change_callback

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
	else
		halfway_cured()

///This proc is called when the curing is halfway through
/datum/component/concrete/proc/halfway_cured()
	halfway = TRUE
	source.icon_state = half_wet_state
	source.base_icon_state = half_wet_state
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
	build_action = CONCRETE_BUILDING1_BUILT
	deltimer(cure_timer)
	cure_timer = null
	on_stage_change.Invoke(build_action)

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
			source.icon_state = poured_state
			source.base_icon_state = poured_state
			on_stage_change.Invoke(build_action)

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
			on_stage_change.Invoke(build_action)

/datum/component/concrete/proc/handle_attack(attackby_source, obj/item/I, mob/user, params)
	if(istype(I, /obj/item/tool/shovel))
		var/obj/item/tool/shovel/shovel = I

		if(!shovel.has_concrete())
			return

		if(source.get_self_acid())
			shovel.try_remove_acid(acid_neutralization_cost, user, source)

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

/datum/component/concrete/proc/examine_info(examine_source, user, examine_list)
	SIGNAL_HANDLER
	if(build_action == CONCRETE_BUILDING1_CURING)
		examine_list += "\nIt is in the curing stage"
		if(cure_timer)
			examine_list += "\nIt has [timeleft(cure_timer)] [(timeleft(cure_timer) + (halfway ? 0 : cure_time/2))/10] seconds left to dry."
		else
			examine_list += "\nThe curing has been interrupted"
	if(build_action == CONCRETE_BUILDING1_CONCRETE)
		examine_list += "\nIt needs [concrete_poured]/[concrete_cost] concrete to progress construction"
	if(build_action == CONCRETE_BUILDING1_REINFORCEMENT)
		examine_list += "\nIt needs [reinforcement_needed] [reinforcement] to progress construction"

/datum/component/concrete/object
	var/obj/source_obj
	var/curing_health = 90
	var/halfway_health = 135
	var/complete_max_integrity = CONCRETE_BARRICADE_HEALTH

/datum/component/concrete/object/Initialize(on_stage_change)
	. = ..()
	source_obj = source

/datum/component/concrete/object/start_curing()
	..()
	source_obj.increase_max_integrity(curing_health)

/datum/component/concrete/object/halfway_cured()
	..()
	source_obj.increase_max_integrity(halfway_health)

/datum/component/concrete/object/finish_curing()
	..()
	source_obj.increase_max_integrity(complete_max_integrity)

/datum/component/concrete/object/barricade_frame
	poured_state = "cade_frame_wet"
	half_wet_state = "cade_frame_half_wet"
	cured_state = "concrete_0"
	acid_neutralization_cost = CONCRETE_BARRICADE_ACID_NEUTRALIZATION_COST
	build_action = CONCRETE_BUILDING1_REINFORCEMENT
	reinforcement_needed = 4
	concrete_cost = 10
	//cure_time = 120 SECONDS
