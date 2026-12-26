/*****************************Shovels********************************/

/obj/item/tool/shovel
	name = "shovel"
	desc = "A large tool for digging and moving dirt."
	icon = 'icons/obj/items/tools.dmi'
	icon_state = "shovel"
	worn_icon_state = "shovel"
	atom_flags = CONDUCT
	equip_slot_flags = ITEM_SLOT_BELT
	force = 8
	throwforce = 4
	w_class = WEIGHT_CLASS_NORMAL
	attack_verb = list("bashes", "bludgeons", "thrashes", "whacks")
	var/dirt_overlay = "shovel_overlay"
	var/folded = FALSE
	var/dirt_type = NO_DIRT
	var/shovelspeed = 15
	var/dirt_amt = 0
	var/dirt_amt_per_dig = 5

/obj/item/tool/shovel/update_overlays()
	. = ..()
	if(!dirt_amt)
		return
	var/image/I = image(icon,src,dirt_overlay)
	switch(dirt_type) // We can actually shape the color for what enviroment we dig up our dirt in.
		if(DIRT_TYPE_GROUND)
			I.color = "#512A09"
		if(DIRT_TYPE_MARS)
			I.color = "#FF5500"
		if(DIRT_TYPE_SNOW)
			I.color = "#EBEBEB"
		if(DIRT_TYPE_LAVALAND)
			I.color = "#7A6D6A"
		if(DIRT_TYPE_CONCRETE)
			I.color = "#5f5f5f"
	. += I

/obj/item/tool/shovel/examine(mob/user)
	. = ..()
	if(dirt_amt)
		. += "It holds [dirt_amt] layer\s of [dirt_type]."

/obj/item/tool/shovel/attack_self(mob/user)
	if(dirt_amt)
		balloon_alert(user, "dumping [dirt_type]")
		if(dirt_type == DIRT_TYPE_SNOW)
			var/turf/T = get_turf(user.loc)
			var/obj/item/stack/snow/S = locate() in T
			if(S?.amount < S?.max_amount)
				S.amount += dirt_amt
			else
				new /obj/item/stack/snow(T, dirt_amt)
		dirt_amt = 0

	update_appearance(UPDATE_ICON)

/obj/item/tool/shovel/afterattack(atom/target, mob/user, proximity)
	if(!proximity)
		return
	if(folded)
		return
	if(user.do_actions)
		return
	if(!isturf(target))
		return

	var/turf/target_turf = target

	if(dirt_amt && !target.GetComponents(/datum/component/concrete))
		balloon_alert(user, "dumping [dirt_type]")
		playsound(user.loc, SFX_RUSTLE, 30, 1, 6)
		if(dirt_type == DIRT_TYPE_SNOW)
			var/obj/item/stack/snow/S = locate() in target_turf
			if(S && (S.amount + dirt_amt < S.max_amount))
				S.amount += dirt_amt
			else
				new /obj/item/stack/snow(target_turf, dirt_amt)
		dirt_amt = 0
		update_appearance(UPDATE_ICON)
		return

	var/turfdirt = target_turf.get_dirt_type()
	if(turfdirt == NO_DIRT)
		return
	if(turfdirt == DIRT_TYPE_SNOW)
		var/turf/open/floor/plating/ground/snow/ST = target_turf
		if(!ST.slayer)
			return
	balloon_alert(user, "digging...")
	playsound(user.loc, 'sound/effects/thud.ogg', 40, 1, 6)
	if(!do_after(user, shovelspeed, NONE, target_turf, BUSY_ICON_BUILD))
		return
	var/transf_amt = dirt_amt_per_dig
	if(turfdirt == DIRT_TYPE_SNOW)
		var/turf/open/floor/plating/ground/snow/ST = target_turf
		if(!ST.slayer)
			return
		ST.slayer -= 1
		ST.update_appearance()
		ST.update_sides()
		balloon_alert(user, "dug up snow")
	else
		balloon_alert(user, "dug up dirt")
	dirt_amt = transf_amt
	dirt_type = turfdirt
	update_appearance(UPDATE_ICON)

///Remove material from a shovel
/obj/item/tool/shovel/proc/remove_material(amount)
	dirt_amt -= amount
	if(dirt_amt == 0)
		dirt_type = NO_DIRT
		update_appearance(UPDATE_ICON)
	return

///Does the shovel have conrete? True or false
/obj/item/tool/shovel/proc/has_concrete()
	return ((dirt_amt > 0) && dirt_type == DIRT_TYPE_CONCRETE)

///Use concrete to neutralize acid from an object
/obj/item/tool/shovel/proc/try_remove_acid(acid_nuetralization_cost, mob/user, atom/target)
	if(dirt_amt < acid_nuetralization_cost)
		balloon_alert(user, span_notice("You dont have enough concrete to neutralize the acid. You need [acid_nuetralization_cost] concrete."))
	else
		remove_material(acid_nuetralization_cost)
		target.remove_acid()
		return

// ///Use concrete to repair an object
// /obj/item/tool/shovel/proc/try_repair_object(repair_cost)
// 	if(dirt_amt)

/obj/item/tool/shovel/spade
	name = "spade"
	desc = "A small tool for digging and moving dirt."
	icon_state = "spade"
	force = 5
	throwforce = 7
	w_class = WEIGHT_CLASS_SMALL
	dirt_overlay = "spade_overlay"
	shovelspeed = 40
	dirt_amt_per_dig = 1

//Snow Shovel----------
/obj/item/tool/shovel/snow
	name = "snow shovel"
	desc = "I had enough winter for this year!"
	w_class = WEIGHT_CLASS_BULKY
	force = 5
	throwforce = 3

// Entrenching tool.
/obj/item/tool/shovel/etool
	name = "entrenching tool"
	desc = "Used to dig holes and bash heads in. Folds in to fit in small spaces. Use a sharp item on it to sharpen it."
	icon = 'icons/obj/items/tools.dmi'
	icon_state = "etool_c"
	worn_icon_state = "etool_c"
	force = 2
	throwforce = 2
	hitsound = "sound/weapons/shovel.ogg"
	w_class = WEIGHT_CLASS_SMALL //three for unfolded, 3 for folded. This should keep it outside backpacks until its folded, made it 3 because 2 lets you fit in pockets appearntly.
	folded = TRUE
	dirt_overlay = "etool_overlay"
	dirt_amt_per_dig = 5
	shovelspeed = 20

/obj/item/tool/shovel/etool/update_icon_state()
	if(!folded && !sharp)
		icon_state = "etool"
		worn_icon_state = "etool"
	else if(sharp)
		icon_state = "etool_s"
		worn_icon_state = "etool"
	else
		icon_state = "etool_c"
		worn_icon_state = "etool_c"
	return ..()

/obj/item/tool/shovel/etool/attack_self(mob/user as mob)
	if(sharp)
		balloon_alert(user, "sharpened, can't fold!")
		return
	folded = !folded
	if(!folded)
		w_class = WEIGHT_CLASS_BULKY
		force = 30
	else
		w_class = WEIGHT_CLASS_SMALL
		force = 2
	..()

/obj/item/tool/shovel/etool/attackby(obj/item/I, mob/user, params)
	if(!I.sharp && !folded)
		return ..()
	if(sharp)
		balloon_alert(user, "already sharpened!")
		return
	if(folded)
		balloon_alert(user, "it's folded!")
		return
	if(user.do_actions)
		balloon_alert(user, "busy!")
		return
	user.balloon_alert_to_viewers("sharpening...")
	if(!do_after(user, 2 SECONDS, NONE, src, BUSY_ICON_FRIENDLY))
		return
	sharp = IS_SHARP_ITEM_SIMPLE
	name = "sharpened " + name
	shovelspeed = 10
	force = 60
	update_icon()

/obj/item/tool/shovel/etool/examine(mob/user)
	. = ..()
	if(sharp)
		. += span_notice("This one has been sharpened and can no longer be folded.")
