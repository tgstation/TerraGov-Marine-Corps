/obj/item/concrete_bag
	name = "concrete bag"
	desc = "A durable bag of concrete."
	icon = 'icons/obj/items/concrete_bag.dmi'
	icon_state = "conc_bag"
	worn_icon_list = list(
		slot_l_hand_str = 'icons/mob/inhands/items/concrete_left.dmi',
		slot_r_hand_str = 'icons/mob/inhands/items/concrete_right.dmi',
	)
	force = 15
	throwforce = 5
	throw_speed = 1
	throw_range = 1
	w_class = WEIGHT_CLASS_HUGE
	var/concrete = 20

/obj/item/concrete_bag/examine(mob/user)
	. = ..()
	. += "The bag is [(concrete == 20) ? "full" : "partially empty"]."
