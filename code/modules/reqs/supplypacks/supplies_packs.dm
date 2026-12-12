/*******************************************************************************
SUPPLIES
*******************************************************************************/
/datum/supply_packs/supplies
	group = "Supplies"
	containertype = /obj/structure/closet/crate/supply

/datum/supply_packs/supplies/crayons
	name = "PFC Jim Special Crayon Pack"
	contains = list(/obj/item/storage/fancy/crayons)
	cost = 40

/datum/supply_packs/supplies/janitor
	name = "Assorted janitorial supplies"
	contains = list(
		/obj/item/reagent_containers/glass/bucket,
		/obj/item/reagent_containers/glass/bucket,
		/obj/item/reagent_containers/glass/bucket,
		/obj/item/tool/mop,
		/obj/item/tool/wet_sign,
		/obj/item/tool/wet_sign,
		/obj/item/tool/wet_sign,
		/obj/item/storage/bag/trash,
		/obj/item/reagent_containers/spray/cleaner,
		/obj/item/reagent_containers/glass/rag,
		/obj/item/explosive/grenade/chem_grenade/cleaner,
		/obj/item/explosive/grenade/chem_grenade/cleaner,
		/obj/item/explosive/grenade/chem_grenade/cleaner,
		/obj/structure/mopbucket,
		/obj/item/paper/janitor,
	)
	cost = 50

/datum/supply_packs/supplies/carpplush
	name = "Carp plushie"
	contains = list(/obj/item/toy/plush/carp)
	cost = 10

/datum/supply_packs/supplies/lizplush
	name = "Lizard plushie"
	contains = list(/obj/item/toy/plush/lizard)
	cost = 10

/datum/supply_packs/supplies/slimeplush
	name = "Slime plushie"
	contains = list(/obj/item/toy/plush/slime)
	cost = 10

/datum/supply_packs/supplies/mothplush
	name = "Moth plushie"
	contains = list(/obj/item/toy/plush/moth)
	cost = 10

/datum/supply_packs/supplies/rounyplush
	name = "Rouny plushie"
	contains = list(/obj/item/toy/plush/rouny)
	cost = 10

/datum/supply_packs/supplies/queenplushie
	name = "Royal queen plushie"
	contains = list(/obj/item/toy/plush/royalqueen)
	cost = 10

/datum/supply_packs/supplies/expie_variety_pack
	name = "Expie plushie variety pack"
	contains = list(/obj/item/toy/plush/expie, /obj/item/toy/plush/expie/spinny_hat, /obj/item/toy/plush/expie/milky, /obj/item/toy/plush/expie/dune)
	cost = 30 // 25% off, wowza!

/datum/supply_packs/supplies/games
	name = "Games crate"
	contains = list(
		/obj/item/toy/beach_ball/basketball,
		/obj/item/toy/bikehorn,
		/obj/item/toy/spinningtoy,
		/obj/item/toy/dice/d20,
		/obj/item/toy/dice,
		/obj/item/toy/dice,
		/obj/item/toy/sword,
		/obj/item/toy/sword,
		/obj/item/toy/crossbow,
		/obj/item/toy/crossbow,
		/obj/item/toy/deck,
		/obj/item/toy/deck/kotahi,
	)
	cost = 80

/datum/supply_packs/supplies/games
	name = "Therapy doll crate"
	contains = list(
		/obj/item/toy/plush/therapy_red,
		/obj/item/toy/plush/therapy_orange,
		/obj/item/toy/plush/therapy_yellow,
		/obj/item/toy/plush/therapy_green,
		/obj/item/toy/plush/therapy_blue,
		/obj/item/toy/plush/therapy_purple,
	)
	cost = 40

/datum/supply_packs/supplies/dollarten
	name = "10 dollars"
	contains = list(/obj/item/spacecash/c10)
	cost = 1

/datum/supply_packs/supplies/dollartwenty
	name = "20 dollars"
	contains = list(/obj/item/spacecash/c20)
	cost = 2

/datum/supply_packs/supplies/dollarfifty
	name = "50 dollars"
	contains = list(/obj/item/spacecash/c50)
	cost = 5

/datum/supply_packs/supplies/dollarhundred
	name = "100 dollars"
	contains = list(/obj/item/spacecash/c100)
	cost = 10

/datum/supply_packs/supplies/dollartwohundred
	name = "200 dollars"
	contains = list(/obj/item/spacecash/c200)
	cost = 20

/datum/supply_packs/supplies/dollarfivehundred
	name = "500 dollars"
	contains = list(/obj/item/spacecash/c500)
	cost = 50
