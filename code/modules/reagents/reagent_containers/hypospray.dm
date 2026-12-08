////////////////////////////////////////////////////////////////////////////////
/// HYPOSPRAY
////////////////////////////////////////////////////////////////////////////////

/obj/item/reagent_containers/hypospray
	name = "Hypospray"
	desc = "The hypospray is a sterile, air-needle reusable autoinjector for rapid administration of drugs to patients with customizable dosages."
	icon = 'icons/obj/items/syringe.dmi'
	worn_icon_state = "hypo"
	icon_state = "hypo"
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(1, 3, 5, 10, 15, 20, 30, 60)
	volume = 60
	reagent_flags = OPENCONTAINER
	equip_slot_flags = ITEM_SLOT_BELT
	item_flags = NOBLUDGEON
	w_class = WEIGHT_CLASS_SMALL
	var/skilllock = 1
	var/inject_mode = HYPOSPRAY_INJECT_MODE_INJECT
	var/core_name = "hypospray"
	///If we add a custom label, our name becomes "[core_name] ([label])"
	var/label = null
	/// Small description appearing as an overlay
	var/description_overlay = ""

/obj/item/reagent_containers/hypospray/proc/empty(mob/user)
	if(tgui_alert(user, "Are you sure you want to empty [src]?", "Flush [src]:", list("Yes", "No")) != "Yes")
		return
	if(isturf(user.loc))
		user.balloon_alert(user, "Flushes hypospray.")
		reagents.reaction(user.loc)
		reagents.clear_reagents()

/obj/item/reagent_containers/hypospray/afterattack(atom/A, mob/living/user)
	if(!istype(user))
		return FALSE
	if(!in_range(A, user) || !user.Adjacent(A))
		return FALSE

	if(istype(A, /obj/item/storage/pill_bottle) && is_open_container()) //this should only run if its a pillbottle
		var/obj/item/storage/pill_bottle/bottle = A
		if(reagents.total_volume >= volume)
			balloon_alert(user, "Hypospray is full.")
			return  //early returning if its full

		if(!length(bottle.contents))
			return //early returning if its empty
		var/obj/item/pill = bottle.contents[1]

		if((pill.reagents.total_volume + reagents.total_volume) > volume)
			balloon_alert(user, "Can't hold that much.")
			return // so it doesnt let people have hypos more filled than their volume
		pill.reagents.trans_to(src, pill.reagents.total_volume)

		to_chat(user, span_notice("You dissolve [pill] from [bottle] in [src]."))
		bottle.storage_datum.remove_from_storage(pill,null,user)
		qdel(pill)
		return

	//For drawing reagents, will check if it's possible to draw, then draws.
	if(inject_mode == HYPOSPRAY_INJECT_MODE_DRAW)
		can_draw_reagent(A, user, FALSE)
		return

	if(!reagents.total_volume)
		balloon_alert(user, "Hypospray is Empty.")
		return
	if(iscarbon(A))
		var/mob/living/carbon/C = A
		if((C.species.species_flags & NO_CHEM_METABOLIZATION) || (C.species.species_flags & IS_SYNTHETIC))
			C.balloon_alert(user, "Can't inject (robot)")
			return
	if(!A.is_injectable() && !ismob(A))
		A.balloon_alert(user, "Can't fill.")
		return
	if(skilllock && user.skills.getRating(SKILL_MEDICAL) < SKILL_MEDICAL_NOVICE)
		user.visible_message(span_notice("[user] fumbles around figuring out how to use the [src]."),
		span_notice("You fumble around figuring out how to use the [src]."))
		if(!do_after(user, SKILL_TASK_EASY, NONE, A, BUSY_ICON_UNSKILLED) || (!in_range(A, user) || !user.Adjacent(A)))
			return
	if(ismob(A))
		var/mob/M = A
		if(reagents.has_reagent(/datum/reagent/medicalnanites) && M != user)
			user.balloon_alert(user, "nanites must be self-administered!")
			return
		if(!M.can_inject(user, TRUE, user.zone_selected, TRUE))
			return
		if(M.faction != user.faction && !M.incapacitated())
			user.visible_message(span_notice("[user] attempts to inject [M] with [src]."),
			span_notice("You attempt to inject [M] with [src]."))
			if(!do_after(user, SKILL_TASK_VERY_EASY, NONE, A, BUSY_ICON_HOSTILE) || (!in_range(A, user) || !user.Adjacent(A)))
				return

	var/list/injected = list()
	for(var/datum/reagent/R in reagents.reagent_list)
		injected += R.name
	log_combat(user, A, "injected", src, "Reagents: [english_list(injected)]")

	if(ismob(A))
		var/mob/M = A
		balloon_alert(user, "Injects [M]")
		to_chat(M, span_warning("You feel a tiny prick!")) // inject self doubleposting
		record_reagent_consumption(min(amount_per_transfer_from_this, reagents.total_volume), injected, user, M)

	// /mob/living/carbon/human/attack_hand causes
	// changeNext_move(7) which creates a delay
	// This line overrides the delay, and will absolutely break everything
	user.changeNext_move(3) // please don't break the game

	playsound(loc, 'sound/items/hypospray.ogg', 50, 1)
	reagents.reaction(A, INJECT, min(amount_per_transfer_from_this, reagents.total_volume) / reagents.total_volume)
	var/trans = reagents.trans_to(A, amount_per_transfer_from_this)
	to_chat(user, span_notice("[trans] units injected. [reagents.total_volume] units remaining in [src]. ")) // better to not balloon

	return TRUE

/obj/item/reagent_containers/hypospray/afterattack_alternate(atom/A, mob/living/user)
	if(!istype(user))
		return FALSE
	if(!in_range(A, user) || !user.Adjacent(A)) //So we arent drawing reagent from a container behind a window
		return FALSE
	can_draw_reagent(A, user, TRUE) //Always draws reagents on right click

/obj/item/reagent_containers/hypospray/is_refuelable()
	return FALSE

///If it's possible to draw from something. Will draw_blood() when targetting a carbon, or draw_reagent() when targetting a non-carbon
/obj/item/reagent_containers/hypospray/proc/can_draw_reagent(atom/A, mob/living/user)
	if(!A.reagents)
		return FALSE
	if(reagents.holder_full())
		balloon_alert(user, "Hypospray is full.")
		inject_mode = HYPOSPRAY_INJECT_MODE_INJECT
		update_icon() //So we now display as Inject
		return FALSE
	if(!A.reagents.total_volume)
		balloon_alert(user, "Hypospray is empty.")
		return
	if(!A.is_drawable())
		balloon_alert(user, "Can't remove reagents.")
		return

	if(iscarbon(A))
		draw_blood(A, user)
		return TRUE

	if(isobj(A)) //if not mob
		draw_reagent(A, user)
		return TRUE

///Checks if the carbon has blood, then tries to draw blood from it
/obj/item/reagent_containers/hypospray/proc/draw_blood(atom/A, mob/living/user)
	var/amount = min(reagents.maximum_volume - reagents.total_volume, amount_per_transfer_from_this)
	var/mob/living/carbon/C = A
	if(C.get_blood_id() && reagents.has_reagent(C.get_blood_id()))
		balloon_alert(user, "Already have a blood sample.")
		return
	if(!C.blood_type)
		balloon_alert(user, "Can't locate blood.")
		return
	if(C.blood_volume <= BLOOD_VOLUME_SURVIVE)
		balloon_alert(user, "No blood to draw.")
		return
	if(ishuman(C))
		var/mob/living/carbon/human/H = C
		if(H.species.species_flags & NO_BLOOD)
			balloon_alert(user, "Can't locate blood.")
			return
		else
			C.take_blood(src,amount)
	else
		C.take_blood(src,amount)
	reagents.handle_reactions()
	user.visible_message("<span clas='warning'>[user] takes a blood sample from [A].</span>",
						span_notice("You take a blood sample from [A]."), null, 4)
	on_reagent_change()

///Checks if a container is drawable, then draw reagents from the container
/obj/item/reagent_containers/hypospray/proc/draw_reagent(atom/A, mob/living/user)
	var/trans = A.reagents.trans_to(src, amount_per_transfer_from_this)
	balloon_alert(user, "Fills with [trans] units.")

	on_reagent_change()

/obj/item/reagent_containers/hypospray/on_reagent_change()
	if(reagents.holder_full())
		inject_mode = HYPOSPRAY_INJECT_MODE_INJECT
	update_icon()

/obj/item/reagent_containers/hypospray/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	update_icon()

/obj/item/reagent_containers/hypospray/on_enter_storage(mob/user, slot)
	. = ..()
	update_icon()

/obj/item/reagent_containers/hypospray/pickup(mob/user)
	. = ..()
	update_icon()

/obj/item/reagent_containers/hypospray/dropped(mob/user)
	. = ..()
	update_icon()

/obj/item/reagent_containers/hypospray/update_overlays()
	. = ..()
	if(isturf(loc) || !description_overlay)
		return
	var/mutable_appearance/desc = mutable_appearance('icons/misc/12x12.dmi')
	desc.pixel_w = 16
	desc.maptext = MAPTEXT(description_overlay)
	desc.maptext_width = 16
	. += desc

/obj/item/reagent_containers/hypospray/unique_action(mob/user, special_treatment)
	ui_interact(user)

/obj/item/reagent_containers/hypospray/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Hypospray", name)
		ui.open()

/obj/item/reagent_containers/hypospray/ui_data(mob/user)
	var/list/data = list()

	data["IsAdvanced"] = liquifier
	data["InjectMode"] = inject_mode
	data["CurrentLabel"] = label
	data["CurrentTag"] = description_overlay
	data["TransferAmount"] = amount_per_transfer_from_this

	return data

/obj/item/reagent_containers/hypospray/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("ActivateAutolabeler")
			var/mob/user = usr
			var/str = copytext(reject_bad_text(input(user,"Hypospray label text?", "Set label", "")), 1, MAX_NAME_LEN)
			if(!length(str))
				user.balloon_alert(user, "Invalid text.")
				return
			balloon_alert(user, "Labeled \"[str]\".")
			name = "[core_name] ([str])"
			label = str

		if("ActivateTagger")
			var/mob/user = usr
			var/str = copytext(reject_bad_text(input(user,"Hypospray tag text?", "Set tag", "")), 1, MAX_NAME_HYPO)
			if(!length(str))
				user.balloon_alert(user, "Invalid text.")
				return
			user.balloon_alert(user, "You tag [src] as \"[str]\".")
			description_overlay = str
			update_icon()

		if("ToggleMode")
			if(inject_mode)
				to_chat(usr, span_notice("[src] has been set to draw mode. It will now drain reagents."))

			else
				to_chat(usr, span_notice("[src] has been set to inject mode. It will now inject reagents."))
			inject_mode = !inject_mode
			update_icon()

		if("SetTransferAmount")
			var/N = tgui_input_list(usr, "Amount per transfer from this:", "[src]", possible_transfer_amounts)
			if(!N)
				return

			amount_per_transfer_from_this = N

		if("EmptyHypospray")
			empty(usr)

/obj/item/reagent_containers/hypospray/advanced
	name = "Advanced hypospray"
	desc = "The hypospray is a sterile, air-needle reusable autoinjector for rapid administration of drugs to patients with customizable dosages. Comes complete with an internal reagent analyzer, digital labeler and 2 letter tagger. Handy."
	core_name = "hypospray"
	icon_state = "hypo"
	reagent_flags = REFILLABLE|DRAINABLE
	liquifier = TRUE

/obj/item/reagent_containers/hypospray/advanced/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	if(action == "DisplayReagentContent")
		to_chat(usr, display_reagents())
		return TRUE

/obj/item/reagent_containers/hypospray/advanced/update_icon_state()
	. = ..()
	if(!reagents?.total_volume)
		icon_state = "[initial(icon_state)]_0"
		return
	var/percent = round((reagents.total_volume / volume) * 100)
	switch(percent)
		if(0 to 9)
			icon_state = initial(icon_state)
		if(10 to 24)
			icon_state = "[initial(icon_state)]_10"
		if(25 to 49)
			icon_state = "[initial(icon_state)]_25"
		if(50 to 64)
			icon_state = "[initial(icon_state)]_50"
		if(65 to 79)
			icon_state = "[initial(icon_state)]_65"
		if(80 to 90)
			icon_state = "[initial(icon_state)]_80"
		if(91 to INFINITY)
			icon_state = "[initial(icon_state)]_100"

/obj/item/reagent_containers/hypospray/advanced/update_overlays()
	. = ..()

	if(reagents?.total_volume)
		var/image/filling = image('icons/obj/reagentfillings.dmi', src, "[icon_state]10")

		var/percent = round((reagents.total_volume / volume) * 100)
		switch(percent)
			if(0 to 9)
				filling.icon_state = "[initial(icon_state)]-10"
			if(10 to 24)
				filling.icon_state = "[initial(icon_state)]10"
			if(25 to 49)
				filling.icon_state = "[initial(icon_state)]25"
			if(50 to 64)
				filling.icon_state = "[initial(icon_state)]50"
			if(65 to 79)
				filling.icon_state = "[initial(icon_state)]65"
			if(80 to 90)
				filling.icon_state = "[initial(icon_state)]80"
			if(91 to INFINITY)
				filling.icon_state = "[initial(icon_state)]100"

		filling.color = mix_color_from_reagents(reagents.reagent_list)
		. += filling

	if(ismob(loc))
		var/injoverlay
		switch(inject_mode)
			if(HYPOSPRAY_INJECT_MODE_DRAW)
				injoverlay = "draw"
			if(HYPOSPRAY_INJECT_MODE_INJECT)
				injoverlay = "inject"
		. += injoverlay

/obj/item/reagent_containers/hypospray/advanced/examine(mob/user as mob)
	. = ..()
	if(get_dist(user,src) > 2)
		. += span_warning("You're too far away to see [src]'s reagent display!")
		return
	. += span_notice("Use to inject into yourself. Unique Action to open the hypospray menu.")

	. += display_reagents(user)

/// The proc display_reagents controls the information utilised in the hypospray menu/. Specifically how much of a chem there is, what percent that entails, and what type of chem it is if that is a known chem.
/obj/item/reagent_containers/hypospray/advanced/proc/display_reagents(mob/user)
	if(isnull(reagents))
		return
	var/list/dat = list()
	dat += "\n \t [span_notice("<b>Total Reagents:</b> [reagents.total_volume]/[volume]. <b>Dosage Size:</b> [min(reagents.total_volume, amount_per_transfer_from_this)]")]</br>"
	if(length(reagents.reagent_list) > 0)
		for (var/datum/reagent/R in reagents.reagent_list)
			var/percent = round(R.volume / max(0.01 , reagents.total_volume * 0.01),0.01)
			var/dose = round(min(reagents.total_volume, amount_per_transfer_from_this) * percent * 0.01,0.01)
			if(R.scannable)
				dat += "\n \t <b>[R]:</b> [R.volume]|[percent]% <b>Amount per dose:</b> [dose]</br>"
			else
				dat += "\n \t <b>Unknown:</b> [R.volume]|[percent]% <b>Amount per dose:</b> [dose]</br>"
	return span_notice("[src]'s reagent display shows the following contents: [dat.Join(" ")]")


/obj/item/reagent_containers/hypospray/advanced/bicaridine
	name = "bicaridine hypospray"
	desc = "A hypospray loaded with bicaridine. A chemical that heal cuts and bruises."
	list_reagents = list(
		/datum/reagent/medicine/bicaridine = 60,
	)
	description_overlay = "Bi"
	item_flags = CAN_REFILL

/obj/item/reagent_containers/hypospray/advanced/kelotane
	name = "kelotane hypospray"
	desc = "A hypospray loaded with kelotane. A chemical that heal burns."
	list_reagents = list(
		/datum/reagent/medicine/kelotane = 60,
	)
	description_overlay = "Ke"
	item_flags = CAN_REFILL

/obj/item/reagent_containers/hypospray/advanced/tramadol
	name = "tramadol hypospray"
	desc = "A hypospray loaded with tramadol. A chemical that numbs pain."
	list_reagents = list(
		/datum/reagent/medicine/tramadol = 60,
	)
	description_overlay = "Ta"
	item_flags = CAN_REFILL

/obj/item/reagent_containers/hypospray/advanced/tricordrazine
	name = "tricordrazine hypospray"
	desc = "A hypospray loaded with tricordrazine. A chemical that heal cuts, bruises, burns, toxicity, and oxygen deprivation."
	list_reagents = list(
		/datum/reagent/medicine/tricordrazine = 60,
	)
	description_overlay = "Ti"
	item_flags = CAN_REFILL

/obj/item/reagent_containers/hypospray/advanced/dylovene
	name = "dylovene hypospray"
	desc = "A hypospray loaded with dylovene. A chemical that heal toxicity whilst purging toxins, hindering stamina in the process."
	list_reagents = list(
		/datum/reagent/medicine/dylovene = 60,
	)
	description_overlay = "Dy"
	item_flags = CAN_REFILL

/obj/item/reagent_containers/hypospray/advanced/inaprovaline
	name = "inaprovaline hypospray"
	desc = "A hypospray loaded with inaprovaline."
	amount_per_transfer_from_this = 15
	list_reagents = list(
		/datum/reagent/medicine/inaprovaline = 60,
	)
	description_overlay = "In"

/obj/item/reagent_containers/hypospray/advanced/meralyne
	name = "meralyne hypospray"
	desc = "A hypospray loaded with meralyne. An advanced chemical that heal cuts and bruises rapidly."
	amount_per_transfer_from_this = 5
	list_reagents = list(
		/datum/reagent/medicine/meralyne = 60,
	)
	description_overlay = "Mr"

/obj/item/reagent_containers/hypospray/advanced/dermaline
	name = "dermaline hypospray"
	desc = "A hypospray loaded with dermaline. An advanced chemical that heal burns rapdily."
	amount_per_transfer_from_this = 5
	list_reagents = list(
		/datum/reagent/medicine/dermaline = 60,
	)
	description_overlay = "Dr"

/obj/item/reagent_containers/hypospray/advanced/combat_advanced
	name = "advanced combat hypospray"
	desc = "A hypospray loaded with several doses of advanced healing and painkilling chemicals. Intended for use in active combat."
	list_reagents = list(
		/datum/reagent/medicine/meralyne = 20,
		/datum/reagent/medicine/dermaline = 20,
		/datum/reagent/medicine/tramadol = 20,
	)
	description_overlay = "Av"

/obj/item/reagent_containers/hypospray/advanced/meraderm
	name = "meraderm hypospray"
	desc = "A hypospray loaded with meralyne and dermaline."
	list_reagents = list(
		/datum/reagent/medicine/meralyne = 30,
		/datum/reagent/medicine/dermaline = 30,
	)
	description_overlay = "MD"

/obj/item/reagent_containers/hypospray/advanced/oxycodone
	name = "oxycodone hypospray"
	desc = "A hypospray loaded with oxycodone. An advanced but highly addictive chemical which almost entirely negates pain and shock."
	list_reagents = list(/datum/reagent/medicine/oxycodone = 60)
	description_overlay = "Ox"

/obj/item/reagent_containers/hypospray/advanced/hypervene
	name = "hypervene hypospray"
	desc = "A hypospray loaded with hypervene. A chemical that rapdidly flushes the body of all chemicals and toxins."
	amount_per_transfer_from_this = 3
	list_reagents = list(
		/datum/reagent/hypervene = 60,
	)
	description_overlay = "Hy"

/obj/item/reagent_containers/hypospray/advanced/nanoblood
	name = "nanoblood hypospray"
	desc = "A hypospray loaded with nanoblood. A chemical which rapidly restores blood at the cost of minor toxic damage."
	amount_per_transfer_from_this = 5
	list_reagents = list(
		/datum/reagent/medicine/nanoblood = 60,
	)
	description_overlay = "Na"

/obj/item/reagent_containers/hypospray/advanced/peridaxonplus
	name = "Peridaxon+ hypospray"
	desc = "A hypospray loaded with Peridaxon Plus, a chemical that heals organs while causing a buildup of toxins. Use with antitoxin. !DO NOT USE IN ACTIVE COMBAT!"
	amount_per_transfer_from_this = 3
	list_reagents = list(
		/datum/reagent/medicine/peridaxon_plus = 20,
		/datum/reagent/medicine/hyronalin = 40,
	)
	description_overlay = "Pe+"

/obj/item/reagent_containers/hypospray/advanced/peridaxonplus_medkit
	name = "Peridaxon+ hypospray"
	desc = "A hypospray loaded with Peridaxon Plus, a chemical that heals organs while causing a buildup of toxins. Use with antitoxin. !DO NOT USE IN ACTIVE COMBAT!"
	amount_per_transfer_from_this = 3
	list_reagents = list(
		/datum/reagent/medicine/peridaxon_plus = 6,
		/datum/reagent/medicine/hyronalin = 12,
	)
	description_overlay = "Pe+"

/obj/item/reagent_containers/hypospray/advanced/quickclotplus
	name = "Quickclot+ hypospray"
	desc = "A hypospray loaded with quick-clot plus, a chemical designed to remove internal bleeding. Use with antitoxin. !DO NOT USE IN ACTIVE COMBAT!"
	amount_per_transfer_from_this = 5
	list_reagents = list(
		/datum/reagent/medicine/quickclotplus = 60,
	)
	description_overlay = "Qk+"

/obj/item/reagent_containers/hypospray/advanced/quickclotplus_medkit
	name = "Quickclot+ hypospray"
	desc = "A hypospray loaded with quick-clot plus, a chemical designed to remove internal bleeding. Use with antitoxin. !DO NOT USE IN ACTIVE COMBAT!"
	amount_per_transfer_from_this = 5
	list_reagents = list(
		/datum/reagent/medicine/quickclotplus = 30,
	)
	description_overlay = "Qk+"

/obj/item/reagent_containers/hypospray/advanced/synaptizine
	name = "Synaptizine hypospray"
	desc = "A hypospray loaded with Synaptizine, a powerful stimulant that improves cardiovascular function, when used sparingly."
	amount_per_transfer_from_this = 3
	list_reagents = list(
		/datum/reagent/medicine/synaptizine = 20,
		/datum/reagent/medicine/hyronalin = 40,
	)
	description_overlay = "Sy"

/obj/item/reagent_containers/hypospray/advanced/big
	name = "big hypospray"
	desc = "MK2 medical hypospray, which manages to fit even more reagents. Comes complete with an internal reagent analyzer, digital labeler and 2 letter tagger. Handy. This one is a 120 unit version."
	worn_icon_state = "hypomed"
	icon_state = "hypomed"
	core_name = "hypospray"
	volume = 120
	possible_transfer_amounts = list(1, 3, 5, 10, 15, 20, 30, 60, 120)

/obj/item/reagent_containers/hypospray/advanced/big/bicaridine
	name = "big bicaridine hypospray"
	desc = "A hypospray loaded with bicaridine. A chemical that heal cuts and bruises."
	list_reagents = list(
		/datum/reagent/medicine/bicaridine = 120,
	)
	description_overlay = "Bi"

/obj/item/reagent_containers/hypospray/advanced/big/kelotane
	name = "big kelotane hypospray"
	desc = "A hypospray loaded with kelotane. A chemical that heal burns."
	list_reagents = list(
		/datum/reagent/medicine/kelotane = 120,
	)
	description_overlay = "Ke"

/obj/item/reagent_containers/hypospray/advanced/big/tramadol
	name = "big tramadol hypospray"
	desc = "A hypospray loaded with tramadol. A chemical that numbs pain."
	list_reagents = list(
		/datum/reagent/medicine/tramadol = 120,
	)
	description_overlay = "Ta"

/obj/item/reagent_containers/hypospray/advanced/big/tricordrazine
	name = "big tricordrazine hypospray"
	desc = "A hypospray loaded with tricordrazine. A chemical that heal cuts, bruises, burns, toxicity, and oxygen deprivation."
	list_reagents = list(
		/datum/reagent/medicine/tricordrazine = 120,
	)
	description_overlay = "Ti"

/obj/item/reagent_containers/hypospray/advanced/big/combatmix
	name = "big combat mix hypospray"
	desc = "A hypospray loaded with combat mix. There's a tag that reads BKTT 40:40:20:20."
	amount_per_transfer_from_this = 15
	list_reagents = list(
		/datum/reagent/medicine/bicaridine = 40,
		/datum/reagent/medicine/kelotane = 40,
		/datum/reagent/medicine/tramadol = 20,
		/datum/reagent/medicine/tricordrazine = 20,
	)
	description_overlay = "Cm"

/obj/item/reagent_containers/hypospray/advanced/big/dylovene
	name = "big dylovene hypospray"
	desc = "A hypospray loaded with dylovene. A chemical that heal toxicity whilst purging toxins, hindering stamina in the process."
	list_reagents = list(
		/datum/reagent/medicine/dylovene = 120,
	)
	description_overlay = "Dy"

/obj/item/reagent_containers/hypospray/advanced/big/inaprovaline
	name = "big inaprovaline hypospray"
	desc = "A hypospray loaded with inaprovaline. An emergency chemical used to stabilize and heal critical patients."
	amount_per_transfer_from_this = 15
	list_reagents = list(
		/datum/reagent/medicine/inaprovaline = 120,
	)
	description_overlay = "In"

/obj/item/reagent_containers/hypospray/advanced/big/isotonic
	name = "big isotonic hypospray"
	desc = "A hypospray loaded with isotonic. A chemical that aids in replenishing blood."
	list_reagents = list(
		/datum/reagent/medicine/saline_glucose = 120,
	)
	description_overlay = "Is"

/obj/item/reagent_containers/hypospray/advanced/big/spaceacillin
	name = "big spaceacillin hypospray"
	desc = "A hypospray loaded with spaceacillin. A chemical which fights viral and bacterial infections."
	list_reagents = list(
		/datum/reagent/medicine/spaceacillin = 120,
	)
	description_overlay = "Sp"

/obj/item/reagent_containers/hypospray/advanced/imialky
	name = "big imialky hypospray"
	desc = "A hypospray loaded with a mixture of imidazoline and alkysine. Chemicals that will heal brain, eyes, and ears."
	amount_per_transfer_from_this = 5
	list_reagents = list(
		/datum/reagent/medicine/imidazoline = 48,
		/datum/reagent/medicine/alkysine = 12,
	)
	description_overlay = "Im"

/obj/item/reagent_containers/hypospray/advanced/big/quickclot
	name = "big quick-clot hypospray"
	desc = "A hypospray loaded with quick-clot. A chemical that halts internal bleeding and restores blood."
	list_reagents = list(
		/datum/reagent/medicine/quickclot = 120,
	)
	description_overlay = "Qk"


// ***************************************
// *********** Hermetic Hypospray
// ***************************************
/obj/item/hermetic_hypospray
	name = "\improper TacMed hermetic hypospray"
	desc = "A unique hypospray designed to connect to compatible containers and draw chemicals directly from them. Attaches to the M276 TacMed Administration belt to prevent its loss."
	icon = 'icons/obj/items/syringe.dmi'
	icon_state = "hermetichypo"
	worn_icon_state = "hypo"
	equip_slot_flags = ITEM_SLOT_BELT
	item_flags = NOBLUDGEON
	/// The storage that this item is attached to.
	var/obj/item/storage/belt/hermetic_hypospray/attached_storage
	/// The canister currently equipped to this item.
	var/obj/item/reagent_containers/hermetic_bottle/equipped_container

/obj/item/hermetic_hypospray/Destroy()
	UnregisterSignal(src, list(COMSIG_MOVABLE_PRE_THROW, COMSIG_ITEM_REMOVED_INVENTORY))
	clear_storage()
	clear_container()
	return ..()

/obj/item/hermetic_hypospray/update_overlays()
	. = ..()
	if(!equipped_container?.reagents)
		return
	var/mutable_appearance/volume_text = mutable_appearance('icons/misc/12x12.dmi')
	volume_text.pixel_w = -1
	volume_text.pixel_y = 1
	volume_text.maptext = MAPTEXT_TINY_UNICODE("<div align='right'>[equipped_container.reagents.total_volume]</div>")
	. += volume_text
	var/mutable_appearance/transfer_text = mutable_appearance('icons/misc/12x12.dmi')
	transfer_text.pixel_w = -1
	transfer_text.pixel_z = 8
	transfer_text.maptext = MAPTEXT_TINY_UNICODE("<div align='right'>[equipped_container.amount_per_transfer_from_this]</div>")
	. += transfer_text
	if(!equipped_container.description_overlay)
		return
	var/mutable_appearance/tag_text = mutable_appearance('icons/misc/12x12.dmi')
	tag_text.pixel_w = 2
	tag_text.pixel_z = 23
	tag_text.maptext = MAPTEXT_TINY_UNICODE(equipped_container.description_overlay)
	. += tag_text

/obj/item/hermetic_hypospray/examine(mob/user)
	. = ..()
	if(!isxeno(user) && equipped_container)
		. += EXAMINE_SECTION_BREAK + "<b>Currently attached to:</b> [equipped_container]</br>" + equipped_container.get_examine_info(user)

/obj/item/hermetic_hypospray/attack_self(mob/user)
	. = ..()
	afterattack(user, user)

/obj/item/hermetic_hypospray/afterattack(atom/A, mob/user, has_proximity, click_parameters)
	. = ..()
	if(!istype(user) || !in_range(A, user) || !user.Adjacent(A))
		return FALSE
	if(!equipped_container)
		user.balloon_alert(user, "No container attached")
		return
	if(!equipped_container.reagents.total_volume)
		user.balloon_alert(user, "Container is empty")
		return
	if(equipped_container.reagents.has_reagent(/datum/reagent/medicalnanites) && A != user)
		user.balloon_alert(user, "Cannot inject nanites to others")
		return
	if(!iscarbon(A))
		A.balloon_alert(user, "[A] is an invalid target")
		return
	var/mob/living/carbon/C = A
	if(!C.is_injectable() || (C.species.species_flags & NO_CHEM_METABOLIZATION) || (C.species.species_flags & IS_SYNTHETIC))
		C.balloon_alert(user, "Cannot inject [C.name]")
		return
	var/list/injected = list()
	for(var/datum/reagent/R in equipped_container.reagents.reagent_list)
		injected += R.name
	log_combat(user, C, "injected", src, "Reagents: [english_list(injected)]")
	balloon_alert(user, "Injects [C]")
	to_chat(C, span_warning("You feel a tiny prick!")) // inject self doubleposting
	equipped_container.record_reagent_consumption(min(equipped_container.amount_per_transfer_from_this, equipped_container.reagents.total_volume), injected, user, C)
	user.changeNext_move(3)
	playsound(loc, 'sound/items/hypospray.ogg', 50, 1)
	equipped_container.reagents.reaction(C, INJECT, min(equipped_container.amount_per_transfer_from_this, equipped_container.reagents.total_volume) / equipped_container.reagents.total_volume)
	var/trans = equipped_container.reagents.trans_to(C, equipped_container.amount_per_transfer_from_this)
	to_chat(user, span_notice("[trans] units injected from [equipped_container]. [equipped_container.reagents.total_volume] units remaining."))
	update_icon()
	return TRUE

/obj/item/hermetic_hypospray/afterattack_alternate(atom/A, mob/living/user)
	. = ..()
	if(!istype(user) || !in_range(A, user) || !user.Adjacent(A))
		return FALSE
	if(A == attached_storage)
		clear_storage()
		user.balloon_alert(user, "Detached from [A]")
		return
	if(A == equipped_container)
		clear_container()
		user.balloon_alert(user, "[A] removed")
		return
	if(istype(A, /obj/item/storage/belt/hermetic_hypospray))
		attach_storage(A)
		user.balloon_alert(user, "Attached to [A]")
		return
	if(!istype(A, /obj/item/reagent_containers/hermetic_bottle))
		user.balloon_alert(user, "Invalid target")
		return
	if(!(A in attached_storage?.contents))
		A.balloon_alert(user, "Must be in your belt")
		return
	if(equipped_container)
		clear_container()
	equipped_container = A
	RegisterSignals(equipped_container, list(COMSIG_QDELETING, COMSIG_ITEM_REMOVED_INVENTORY), PROC_REF(clear_container))
	name = equipped_container.name_label ? "[initial(name)] ([equipped_container.name_label])" : "[initial(name)]"
	user.balloon_alert(user, "[equipped_container] equipped")
	icon_state = "[initial(icon_state)]_connected"
	update_icon()
	equipped_container.icon_state = "[equipped_container.icon_state]_connected"
	equipped_container.update_icon()

/// Attaches this item to a given storage option.
/obj/item/hermetic_hypospray/proc/attach_storage(obj/item/storage/belt/hermetic_hypospray/storage_option)
	if(!storage_option)
		return
	if(attached_storage)
		UnregisterSignal(attached_storage, COMSIG_QDELETING)
	attached_storage = storage_option
	RegisterSignal(attached_storage, COMSIG_QDELETING, PROC_REF(clear_storage))
	RegisterSignal(src, COMSIG_MOVABLE_PRE_THROW, PROC_REF(cancel_throw))
	RegisterSignal(src, COMSIG_ITEM_REMOVED_INVENTORY, PROC_REF(attempt_reequip))

/// Detaches this item from its storage.
/obj/item/hermetic_hypospray/proc/clear_storage(source, force)
	SIGNAL_HANDLER
	if(!attached_storage)
		return
	UnregisterSignal(attached_storage, COMSIG_QDELETING)
	attached_storage = null
	UnregisterSignal(src, list(COMSIG_MOVABLE_PRE_THROW, COMSIG_ITEM_REMOVED_INVENTORY))

/// Disconnects this item from its container.
/obj/item/hermetic_hypospray/proc/clear_container(source)
	SIGNAL_HANDLER
	if(!equipped_container || (equipped_container in attached_storage?.contents))
		return
	UnregisterSignal(equipped_container, COMSIG_QDELETING)
	equipped_container.icon_state = initial(equipped_container.icon_state)
	equipped_container.update_icon()
	equipped_container = null
	icon_state = initial(icon_state)
	update_icon()

/// Prevents this item from being thrown.
/obj/item/hermetic_hypospray/proc/cancel_throw(source)
	SIGNAL_HANDLER
	return COMPONENT_MOVABLE_BLOCK_PRE_THROW

/// Tries to reequip this item to the storage it is attached to.
/obj/item/hermetic_hypospray/proc/attempt_reequip(source, mob/user)
	SIGNAL_HANDLER
	if(!istype(user) || !isturf(loc))
		return
	INVOKE_ASYNC(attached_storage.storage_datum, TYPE_PROC_REF(/datum/storage, handle_item_insertion), src, FALSE, user)


/obj/item/reagent_containers/hermetic_bottle
	name = "\improper TacMed hermetic bottle"
	desc = "A hermetic bottle for medical chemicals, designed specifically for the M276 TacMed Administration set. Connects to a compatible hypospray and allows it to draw chemicals directly from this container's contents."
	icon = 'icons/obj/items/chemistry.dmi'
	icon_state = "hermeticbottle"
	worn_icon_state = "bottle"
	fill_icon_state = "hermetic"
	fill_icon_thresholds = list(0, 20, 40, 60, 80, 100)
	w_class = WEIGHT_CLASS_NORMAL
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(1, 5, 10, 15, 25, 50, 100, 200)
	volume = 200
	reagent_flags = REFILLABLE|DRAINABLE
	/// Label applied after this item's name. Used for the sake of distinction.
	var/name_label
	/// Small overlay shown on the item. Used to hint at its contents.
	var/description_overlay = ""

/obj/item/reagent_containers/hermetic_bottle/Initialize(mapload)
	. = ..()
	if(name_label)
		name = "[initial(name)] ([name_label])"
	if(reagents && description_overlay)
		update_icon()

/obj/item/reagent_containers/hermetic_bottle/update_overlays()
	. = ..()
	if(reagents)
		var/mutable_appearance/volume_text = mutable_appearance('icons/misc/12x12.dmi')
		volume_text.pixel_w = -1
		volume_text.pixel_z = 1
		volume_text.maptext = MAPTEXT_TINY_UNICODE("<div align='right'>[reagents.total_volume]</div>")
		. += volume_text
		var/mutable_appearance/transfer_text = mutable_appearance('icons/misc/12x12.dmi')
		transfer_text.pixel_w = -1
		transfer_text.pixel_z = 8
		transfer_text.maptext = MAPTEXT_TINY_UNICODE("<div align='right'>[amount_per_transfer_from_this]</div>")
		. += transfer_text
	if(description_overlay)
		var/mutable_appearance/tag_text = mutable_appearance('icons/misc/12x12.dmi')
		tag_text.pixel_w = 2
		tag_text.pixel_z = 23
		tag_text.maptext = MAPTEXT_TINY_UNICODE(description_overlay)
		. += tag_text

/obj/item/reagent_containers/hermetic_bottle/examine(mob/user)
	. = ..()
	if(!isxeno(user))
		. += get_examine_info(user)

/obj/item/reagent_containers/hermetic_bottle/unique_action(mob/user, special_treatment)
	ui_interact(user)

/obj/item/reagent_containers/hermetic_bottle/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Hermetic", initial(name))
		ui.open()

/obj/item/reagent_containers/hermetic_bottle/ui_data(mob/user)
	var/list/data = list()
	data["TransferAmount"] = amount_per_transfer_from_this
	data["CurrentLabel"] = name_label
	data["CurrentTag"] = description_overlay
	return data

/obj/item/reagent_containers/hermetic_bottle/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	switch(action)
		if("SetTransferAmount")
			change_transfer_amount(user)
		if("ChangeLabel")
			var/str = copytext(reject_bad_text(input(user,"Change the bottle's label?", "Set label", "")), 1, MAX_NAME_LEN)
			if(!length(str))
				user.balloon_alert(user, "Invalid text")
				return
			user.balloon_alert(user, "Labeled as \"[str]\".")
			name = "[initial(name)] ([str])"
			name_label = str
		if("ChangeTag")
			var/str = copytext(reject_bad_text(input(user,"Change the bottle's tag?", "Set tag", "")), 1, MAX_NAME_HYPO)
			if(!length(str))
				user.balloon_alert(user, "Invalid text")
				return
			user.balloon_alert(user, "Tagged as \"[str]\".")
			description_overlay = str
		if("EmptyBottle")
			if(tgui_alert(user, "Are you sure you want to empty [src]?", "Flush [src]:", list("Yes", "No")) != "Yes")
				return
			if(isturf(user.loc))
				user.balloon_alert(user, "[src] flushed")
				reagents.reaction(user.loc)
				reagents.clear_reagents()
	update_icon()

/obj/item/reagent_containers/hermetic_bottle/change_transfer_amount(mob/living/user)
	. = ..()
	if(!.)
		return
	update_icon()

/// Returns some additional information regarding its contents.
/obj/item/reagent_containers/hermetic_bottle/proc/get_examine_info(mob/user)
	var/list/data = list()
	data += "<b>Current transfer amount:</b> [amount_per_transfer_from_this]</br>"
	if(reagents.total_volume)
		data += "\n[span_notice("<b>Total Reagents:</b> [reagents.total_volume]/[volume]")]</br>"
		for(var/datum/reagent/R AS in reagents.reagent_list)
			data += "\t<b>[R.scannable ? R : "Unknown"]:</b> [R.volume] | [round(R.volume / max(0.01, reagents.total_volume * 0.01), 0.01)]%</br>"
	else
		data += "\n[span_notice("[src] is empty!")]"
	return span_notice("[data.Join(" ")]")

/obj/item/reagent_containers/hermetic_bottle/bicaridine
	list_reagents = list(/datum/reagent/medicine/bicaridine = 200)
	name_label = "Bicaridine"
	description_overlay = "Bi"

/obj/item/reagent_containers/hermetic_bottle/kelotane
	list_reagents = list(/datum/reagent/medicine/kelotane = 200)
	name_label = "Kelotane"
	description_overlay = "Ke"

/obj/item/reagent_containers/hermetic_bottle/tramadol
	list_reagents = list(/datum/reagent/medicine/tramadol = 200)
	name_label = "Tramadol"
	description_overlay = "Ta"

/obj/item/reagent_containers/hermetic_bottle/tricordrazine
	list_reagents = list(/datum/reagent/medicine/tricordrazine = 200)
	name_label = "Tricordrazine"
	description_overlay = "Ti"

/obj/item/reagent_containers/hermetic_bottle/dylovene
	list_reagents = list(/datum/reagent/medicine/dylovene = 200)
	amount_per_transfer_from_this = 3
	name_label = "Dylovene"
	description_overlay = "Dy"

/obj/item/reagent_containers/hermetic_bottle/meraderm
	list_reagents = list(/datum/reagent/medicine/meralyne = 100, /datum/reagent/medicine/dermaline = 100)
	amount_per_transfer_from_this = 20
	name_label = "MeraDerm"
	description_overlay = "MD"

/obj/item/reagent_containers/hermetic_bottle/inaprovaline
	list_reagents = list(/datum/reagent/medicine/inaprovaline = 200)
	amount_per_transfer_from_this = 15
	name_label = "Inaprovaline"
	description_overlay = "In"

/obj/item/reagent_containers/hermetic_bottle/isotonic
	list_reagents = list(/datum/reagent/medicine/saline_glucose = 200)
	amount_per_transfer_from_this = 15
	name_label = "Isotonic"
	description_overlay = "Is"

/obj/item/reagent_containers/hermetic_bottle/spaceacillin
	list_reagents = list(/datum/reagent/medicine/spaceacillin = 200)
	amount_per_transfer_from_this = 5
	name_label = "Spaceacillin"
	description_overlay = "Sp"

/obj/item/reagent_containers/hermetic_bottle/quick_clot
	list_reagents = list(/datum/reagent/medicine/quickclot = 200)
	name_label = "Quick Clot"
	description_overlay = "Qk"

/obj/item/reagent_containers/hermetic_bottle/imidazoline_alkysine
	list_reagents = list(/datum/reagent/medicine/imidazoline = 100, /datum/reagent/medicine/alkysine = 100)
	amount_per_transfer_from_this = 10
	name_label = "ImiAlky"
	description_overlay = "IA"

/obj/item/reagent_containers/hermetic_bottle/hypervene
	list_reagents = list(/datum/reagent/hypervene = 200)
	amount_per_transfer_from_this = 3
	name_label = "Hypervene"
	description_overlay = "Hy"
