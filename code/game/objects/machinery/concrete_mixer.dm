/obj/machinery/concrete_mixer
	name = "concrete mixer"
	desc = "A NT brand mix-o-matic concrete mixer, fun for recreational spinning and bodily injuries as well. Used to hydrate and mix cement into usable concrete for construction projects."
	icon = 'icons/obj/machines/concrete_mixer.dmi'
	icon_state = "mixer_undeployed_empty"
	anchored = FALSE
	density = TRUE
	wrenchable = TRUE
	///How much cement can it hold? Mixed and unmixed cement added together
	var/max_cement = 60
	///Usable mixed cement
	var/mixed_cement = 0
	///Dry cement/unmixed cement waiting for the machine to run
	var/dry_cement = 0
	///Is it running?
	var/running = FALSE
	///The timer for the mixer
	var/mixing_timer
	///How fast the concrete mixer runs, mixes x concrete per second
	var/mixing_speed = 5

/obj/machinery/concrete_mixer/update_icon_state()
	. = ..()
	if(anchored)
		icon_state = "mixer_deployed_[((mixed_cement + dry_cement) == max_cement) ? "filled" : "empty"]"

		if(mixed_cement && !dry_cement)
			icon_state = "mixer_deployed_wet"

		if(running)
			icon_state = "mixer_deployed_running"
	else
		icon_state = "mixer_undeployed_[((mixed_cement + dry_cement) == max_cement) ? "filled" : "empty"]"

		if(mixed_cement && !dry_cement)
			icon_state = "mixer_undeployed_wet"

/obj/machinery/concrete_mixer/examine(mob/user)
	. = ..()
	if(running)
		. += "The machine hums and spins as it runs."
	if(dry_cement)
		. += "There's unmixed cement inside."
	. += "There's [mixed_cement + dry_cement] units of cement inside"

/obj/machinery/concrete_mixer/attackby(obj/item/I, mob/user, params)
	. = ..()
	if(.)
		return

	var/concrete_transfer

	if(istype(I, /obj/item/tool/shovel))
		var/obj/item/tool/shovel/ET = I

		if(ET.dirt_amt_per_dig <= 0)
			balloon_alert(user, span_warning("[ET.name] doesn't hold anything."))
			return

		if(ET.dirt_type != DIRT_TYPE_CONCRETE && ET.dirt_type != NO_DIRT)
			balloon_alert(user, span_warning("I shouldn't put [ET.dirt_type] in the [name]."))
			return

		if(ET.dirt_type == NO_DIRT)//Trying to take cement from the mixer
			if(dry_cement)
				balloon_alert(user, span_warning("There is unmixed cement in the [name]."))
				return

			if(!mixed_cement)
				balloon_alert(user, span_warning("There is nothing inside the [name]."))
				return

			if(ET.dirt_amt >= ET.dirt_amt_per_dig)
				balloon_alert(user, span_warning("My [ET.name] is already full."))
				return

			if(!do_after(user, 2 SECONDS, NONE, src, BUSY_ICON_HOSTILE))
				return

			concrete_transfer = min(ET.dirt_amt_per_dig - ET.dirt_amt, mixed_cement)
			mixed_cement -= concrete_transfer
			ET.dirt_amt += concrete_transfer
			ET.dirt_type = DIRT_TYPE_CONCRETE
			ET.update_appearance(UPDATE_ICON)
			update_icon_state()
			balloon_alert(user, span_notice("You take [concrete_transfer] layers of concrete from the [name]."))
			user.visible_message(span_notice("[user] shovels concrete from the [name]."))

		else//Trying to put cement in the mixer
			if(!ET.dirt_amt)
				ET.dirt_type = NO_DIRT
				return

			concrete_transfer = min(ET.dirt_amt, max_cement - mixed_cement - dry_cement)
			if(!concrete_transfer)
				balloon_alert(user, span_notice("The [name] is full."))
				return

			if(!do_after(user, 1 SECONDS, NONE, src, BUSY_ICON_BUILD))
				return

			concrete_transfer = min(ET.dirt_amt, max_cement - mixed_cement - dry_cement)
			mixed_cement += concrete_transfer
			ET.remove_material(concrete_transfer)

			playsound(user.loc, SFX_RUSTLE, 30, 1, SHORT_SOUND_RANGE)
			balloon_alert(user, span_notice("You shovel [concrete_transfer] layers of concrete into the [name]."))
			user.visible_message(span_notice("[user] shovels concrete into the [name]."))

	if(istype(I, /obj/item/concrete_bag))
		var/obj/item/concrete_bag/bag = I
		concrete_transfer = min(bag.concrete, max_cement - mixed_cement - dry_cement)
		if(!concrete_transfer)
			return

		if(!do_after(user, 3 SECONDS, NONE, src, BUSY_ICON_HOSTILE))
			return
		dry_cement += concrete_transfer
		bag.concrete -= concrete_transfer
		balloon_alert(user, span_notice("You unload the [bag.name] into the [name]."))
		user.visible_message(span_notice("[user] unloads a [bag.name] into the [name]."))

		if(bag.concrete <= 0)
			qdel(bag)

/obj/machinery/concrete_mixer/wrench_act(mob/user, obj/item/tool)
	if(running)
		return FALSE

	anchored = !anchored
	balloon_alert(user, "You [anchored ? "attach" : "detach"] the [name] [anchored ? "to" : "from"] the ground")
	tool.play_tool_sound(src)
	update_icon_state()
	return TRUE

/obj/machinery/concrete_mixer/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	if(!running)
		start_mixing()

/obj/machinery/concrete_mixer/process()
	if(!can_mix())
		stop_processing()
		return

///Check if everything is in order to mix the concrete into a usable state
/obj/machinery/concrete_mixer/proc/can_mix()
	if(machine_stat & (BROKEN|NOPOWER))
		running = FALSE
		update_icon_state()
		return FALSE
	if(!anchored)
		running = FALSE
		update_icon_state()
		return FALSE
	if(!dry_cement)
		running = FALSE
		update_icon_state()
		return FALSE
	return TRUE

///Starts the mixing operation
/obj/machinery/concrete_mixer/proc/start_mixing()
	if(!can_mix())
		return

	playsound(loc, 'sound/machines/ping.ogg', 25, 1, MEDIUM_SOUND_RANGE)

	start_processing()
	running = TRUE
	update_icon_state()
	say("Starting concrete mixing.")
	var/duration = (dry_cement / mixing_speed) SECONDS
	mixing_timer = addtimer(CALLBACK(src, PROC_REF(finish_mixing)), duration, TIMER_STOPPABLE)

///This proc generates the concrete once it is done mixing
/obj/machinery/concrete_mixer/proc/finish_mixing()
	if(!running)
		update_icon_state()
		return
	mixed_cement += dry_cement
	dry_cement = 0
	update_icon_state()
	say("Concrete has finished mixing.")
	playsound(src.loc, 'sound/machines/ding.ogg', 25, 1, MEDIUM_SOUND_RANGE)
