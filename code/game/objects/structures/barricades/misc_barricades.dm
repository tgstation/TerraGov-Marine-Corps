/*----------------------*/
// SNOW
/*----------------------*/

/obj/structure/barricade/snow
	name = "snow barricade"
	desc = "A mound of snow shaped into a sloped wall. Statistically better than thin air as cover."
	icon = 'icons/obj/structures/barricades/snow.dmi'
	icon_state = "snow_0"
	base_icon_state = "snow"
	max_integrity = 75
	stack_type = /obj/item/stack/snow
	stack_amount = 5
	destroyed_stack_amount = 3

/obj/structure/barricade/snow/attackby(obj/item/I, mob/user, params)
	. = ..()
	if(.)
		return
	if(istype(I, /obj/item/tool/shovel))
		return shovel_decon(I, user)

/obj/structure/barricade/wooden/get_repair_amount()
	return max_integrity / stack_amount

/*----------------------*/
// GUARD RAIL
/*----------------------*/

/obj/structure/barricade/guardrail
	name = "guard rail"
	desc = "A short wall made of rails to prevent entry into dangerous areas."
	icon = 'icons/obj/structures/barricades/misc.dmi'
	icon_state = "railing_0"
	coverage = 25
	max_integrity = 150
	soft_armor = list(MELEE = 0, BULLET = 50, LASER = 50, ENERGY = 50, BOMB = 15, BIO = 100, FIRE = 100, ACID = 10)
	stack_type = /obj/item/stack/rods
	destroyed_stack_amount = 3
	hit_sound = "sound/effects/metalhit.ogg"
	base_icon_state = "railing"

/*----------------------*/
// RAILING
/*----------------------*/

/obj/structure/barricade/railing
	name = "railing"
	desc = "Basic railing meant to protect idiots like you from falling."
	icon = 'icons/obj/structures/prop/mainship.dmi'
	icon_state = "railing"
	base_icon_state = "railing"
	barricade_flags = NONE
	stack_type = null
	stack_amount = 0
	destroyed_stack_amount = 0
	resistance_flags = RESIST_ALL

/*----------------------*/
// WOOD
/*----------------------*/

/obj/structure/barricade/wooden
	name = "wooden barricade"
	desc = "A wall made out of wooden planks nailed together. Not very sturdy, but can provide some concealment."
	icon = 'icons/obj/structures/barricades/misc.dmi'
	icon_state = "wooden"
	max_integrity = 100
	layer = OBJ_LAYER
	stack_type = /obj/item/stack/sheet/wood
	stack_amount = 5
	destroyed_stack_amount = 3
	hit_sound = "sound/effects/natural/woodhit.ogg"
	base_icon_state = "wooden"
	barricade_flags = NONE

/obj/structure/barricade/wooden/add_debris_element()
	AddElement(/datum/element/debris, DEBRIS_WOOD, -40, 5)

/*----------------------*/
// CONCRETE
/*----------------------*/

/obj/structure/barricade/concrete
	name = "concrete barricade"
	desc = "A short wall made of reinforced concrete. It looks like it can take a lot of punishment."
	icon = 'icons/obj/structures/barricades/concrete.dmi'
	icon_state = "concrete_0"
	coverage = 100
	max_integrity = 500
	soft_armor = list(MELEE = 60, BULLET = 60, LASER = 60, ENERGY = 60, BOMB = 40, BIO = 100, FIRE = 100, ACID = 20)
	stack_type = null
	destroyed_stack_amount = 0
	hit_sound = "sound/effects/metalhit.ogg"
	acid_blocks_interaction = FALSE
	///How much health is regained per concret applied
	var/health_per_concrete = CAMPAIGN_CONCRETE_BARRICADE_HEALTH_REPAIR_PER_CONCRETE
	///How much concrete is needed to neutralize acid
	var/acid_neutralization_cost = CONCRETE_BARRICADE_ACID_NEUTRALIZATION_COST

/obj/structure/barricade/concrete/attackby(obj/item/I, mob/user, params)
	. = ..()
	if(istype(I, /obj/item/tool/shovel))
		var/obj/item/tool/shovel/shovel = I

		if(!shovel.has_concrete())
			return

		if(get_self_acid())
			shovel.try_remove_acid(acid_neutralization_cost)

		if(obj_integrity >= max_integrity)
			return

		var/damage = max_integrity - obj_integrity
		var/concrete_transfer = min(shovel.dirt_amt, ROUND_UP(damage/health_per_concrete))

		to_chat(user, span_notice("Repairing [name]..."))
		if(!do_after(user, 4 SECONDS, NONE, src, BUSY_ICON_BUILD))
			return
		if(QDELETED(shovel) || shovel.dirt_amt < concrete_transfer)
			return

		to_chat(user, span_notice("You repaired the [name]!"))
		shovel.remove_material(concrete_transfer)
		repair_damage(concrete_transfer*health_per_concrete, user)

/obj/structure/barricade/concrete/curable
	name = "reinforced concrete barricade"
	icon_state = "cade_frame"
	base_icon_state = "cade_frame"
	barricade_flags = null
	desc = "A hardcrete reinforced barricade, it is immovable without a power loader. Cannot be wired."
	max_integrity = 15
	health_per_concrete = CONCRETE_BARRICADE_HEALTH_REPAIR_PER_CONCRETE
	var/current_dissolvability = WEAK_ACID_STRENGTH

/obj/structure/barricade/concrete/curable/Initialize(mapload, mob/user)
	. = ..()
	AddComponent(/datum/component/concrete/object/barricade_frame, CALLBACK(src, PROC_REF(on_stage_change)))

///Handles unique behaviour on construction stage changes
/obj/structure/barricade/concrete/curable/proc/on_stage_change(build_action)
	if(build_action == CONCRETE_BUILDING1_BUILT)
		barricade_flags = BARRICADE_DAMAGE_STATES
		interaction_flags = INTERACT_CHECK_INCAPACITATED|INTERACT_POWERLOADER_PICKUP_ALLOWED_BYPASS_ANCHOR
		soft_armor = list(MELEE = 0, BULLET = 80, LASER = 80, ENERGY = 100, BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)
		current_dissolvability = STRONG_ACID_STRENGTH

/obj/structure/barricade/concrete/curable/dissolvability(acid_strength)
	return (current_dissolvability < acid_strength) ? 1 : 0.5

/*----------------------*/
// SANDBAGS
/*----------------------*/

/obj/structure/barricade/sandbags
	name = "sandbag barricade"
	desc = "A bunch of bags filled with sand, stacked into a small wall. Surprisingly sturdy, albeit labour intensive to set up. Trusted to do the job since 1914."
	icon = 'icons/obj/structures/barricades/sandbags.dmi'
	icon_state = "sandbag_0"
	max_integrity = 325
	soft_armor = list(MELEE = 0, BULLET = 30, LASER = 30, ENERGY = 30, BOMB = 0, BIO = 100, FIRE = 80, ACID = 40)
	coverage = 128
	stack_type = /obj/item/stack/sandbags
	hit_sound = "sound/weapons/genhit.ogg"
	base_icon_state = "sandbag"
	barricade_flags = parent_type::barricade_flags|BARRICADE_CAN_WIRE

/obj/structure/barricade/sandbags/setDir(newdir)
	. = ..()
	if(dir == SOUTH)
		pixel_z = -7
	else
		pixel_z = 0

/obj/structure/barricade/sandbags/attackby(obj/item/I, mob/user, params)
	. = ..()
	if(.)
		return
	if(istype(I, /obj/item/tool/shovel))
		return shovel_decon(I, user)
