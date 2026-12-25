

//*****************************************************************************************************/
//****************************************Food Reagents************************************************/
//*****************************************************************************************************/
// Part of the food code. Nutriment is used instead of the old "heal_amt" code. Also is where all the food
// condiments, additives, and such go.

/datum/reagent/nutriment
	name = "Nutriment"
	id = "nutriment"
	description = "All the vitamins, minerals, and carbohydrates the body needs in pure form."
	reagent_state = SOLID
	nutriment_factor = 15 * REAGENTS_METABOLISM
	color = "#664330" // rgb: 102, 67, 48
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_NEOGENETIC = 1, PROPERTY_NUTRITIOUS = 2, PROPERTY_HEMOGENIC = 1)
	flags = REAGENT_SCANNABLE

/datum/reagent/nutriment/reaction_hydro_tray_reagent(obj/structure/machinery/portable_atmospherics/hydroponics/processing_tray, volume)
	. = ..()
	if(!processing_tray.seed)
		return
	processing_tray.plant_health += 0.5*volume
	processing_tray.yield_mod += 0.1*volume
	processing_tray.nutrilevel += 1*volume

/datum/reagent/nutriment/process_non_property_effects(mob/living/M, list/mods, delta_time)
	var/first_collective_volume = 0
	for(var/datum/reagent/nutriment/nutri in M.reagents.reagent_list)
		first_collective_volume += nutri.volume
	if(first_collective_volume >= HIGH_REAGENTS_OVERDOSE)
		var/second_collective_volume = 0
		for(var/datum/reagent/nutriment/nutri in M.reagents.reagent_list)
			holder.remove_reagent(nutri.id, max(first_collective_volume / 10, 5) * delta_time, TRUE)
			second_collective_volume += nutri.volume
		var/mob/living/carbon/human/subject = M
		if(ishuman(M) && subject.lastpuke == FALSE && second_collective_volume >= HIGH_REAGENTS_OVERDOSE)
			subject.Superslow(20)
			subject.vomit()

/datum/reagent/nutriment/egg
	name = "Egg"
	id = "egg"
	description = "The contents of an egg. Salmonella not included."
	flags = REAGENT_NO_GENERATION
	flavor = "salty, umami, eggs"

/datum/reagent/nutriment/tofu
	name = "Tofu"
	id = "tofu"
	description = "Meat substitute."
	flags = REAGENT_NO_GENERATION
	flavor = "mild, nutty, and earthy tofu"

/datum/reagent/nutriment/cheese
	name = "Cheese"
	id = "cheese"
	description = "This used to be milk."
	flags = REAGENT_NO_GENERATION
	flavor = "umami, salty cheese"

/datum/reagent/nutriment/meat
	name = "Meat Protein"
	id = "meatprotein"
	description = "Proteins found in various types of meat."
	chemclass = CHEM_CLASS_RARE
	flavor = "umami, irony, and meaty flavors"

/datum/reagent/nutriment/meat/fish
	name = "Fish Meat"
	id = "fish"
	description = "It used to swim."
	flags = REAGENT_NO_GENERATION
	flavor = "umami, iron, and something like the ocean"

/datum/reagent/nutriment/grown
	name = "Plant Matter"
	id = "plantmatter"
	description = "Some sort of plant."
	chemclass = CHEM_CLASS_RARE
	flavor = "something very bitter and herbal, like grazing on a pasture"

/datum/reagent/nutriment/grown/vegetable
	name = "Vegetable"
	id = "vegetable"
	description = "Some sort of vegetable."
	flags = REAGENT_NO_GENERATION
	flavor = "an herbal, vegetal, bitter, and earthy veggie"

/datum/reagent/nutriment/grown/fruit
	name = "Fruit"
	id = "fruit"
	description = "Some sort of fruit."
	flags = REAGENT_NO_GENERATION
	flavor = "sweet, tart, and juicy fruit"

/datum/reagent/nutriment/grown/mushroom
	name = "Mushroom"
	id = "mushroom"
	description = "Some sort of fungus."
	flags = REAGENT_NO_GENERATION
	flavor = "mild, earthy, shroomy, almost nutty flavors"

/datum/reagent/nutriment/dough
	name = "Dough"
	id = "dough"
	description = "Wet flour."
	flags = REAGENT_NO_GENERATION
	flavor = "starchy, lightly-salted, uncooked dough"

/datum/reagent/nutriment/dough/bread
	name = "Bread"
	id = "bread"
	description = "Cooked bread."
	flags = REAGENT_NO_GENERATION
	flavor = "yeasty, crunchy, salty, and fluffy bread"

/datum/reagent/nutriment/dough/noodles
	name = "Noodles"
	id = "noodles"
	description = "Cooked noodles."
	flags = REAGENT_NO_GENERATION
	flavor = "bland, lightly salted noodles"

/datum/reagent/nutriment/nuts
	name = "Nuts"
	id = "nuts"
	description = "Some sort of ground nut, smells like almonds."
	flags = REAGENT_NO_GENERATION
	flavor = "nutty, earthy, sweet, and salty nuts"


/datum/reagent/lipozine
	name = "Lipozine" // The anti-nutriment.
	id = "lipozine"
	description = "Lowers satiation and reduces body weight by increasing ketosis and the rate of which fat is metabolized. Use to treat obesity. Large doses can cause extreme weight loss."
	reagent_state = LIQUID
	nutriment_factor = 10 * REAGENTS_METABOLISM
	color = "#BBEDA4" // rgb: 187, 237, 164
	overdose = REAGENTS_OVERDOSE
	overdose_critical = REAGENTS_OVERDOSE_CRITICAL
	chemclass = CHEM_CLASS_UNCOMMON
	properties = list(PROPERTY_KETOGENIC = 4)
	flavor = "something... sweet? You can't tell"

/datum/reagent/soysauce
	name = "Soysauce"
	id = "soysauce"
	description = "A salty sauce made from the soy plant."
	reagent_state = LIQUID
	nutriment_factor = 2 * REAGENTS_METABOLISM
	color = "#792300" // rgb: 121, 35, 0
	chemclass = CHEM_CLASS_RARE
	flags = REAGENT_NO_GENERATION
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flavor = "salty, savory soy sauce"

/datum/reagent/ketchup
	name = "Ketchup"
	id = "ketchup"
	description = "Ketchup is a sweet and tangy sauce typically made from tomatoes, sugar, and vinegar, with assorted seasonings and spices."
	reagent_state = LIQUID
	nutriment_factor = 5 * REAGENTS_METABOLISM
	color = "#731008" // rgb: 115, 16, 8
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flavor = "sweet, tart, tangy, and 'tomatoey' ketchup"

/datum/reagent/vegemite
	name = "Vegemite"
	id = "vegemite"
	description = "A thick yeast extract food spread, salty, slightly bitter, malty, and has an umami flavour similar to beef bouillon, with a hint of radiation."
	reagent_state = LIQUID
	nutriment_factor = 7 * REAGENTS_METABOLISM
	color = "#312007" // rgb: 115, 16, 8
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_NUTRITIOUS = 3)
	flags = REAGENT_NO_GENERATION
	flavor = "yeasty, extremely salty, a little bitter, and umami vegemite."

/datum/reagent/vegemite/reaction_mob(mob/target_mob, method=TOUCH, volume, permeable)
	if(target_mob.faction != FACTION_TWE)
		to_chat(target_mob, (SPAN_ALERTWARNING("God... it's disgusting... eating that was not a good idea.")))

/datum/reagent/vegemite/on_mob_life(mob/living/carbon/target_mob, potency = 1, delta_time)
	. = ..()
	if(!.)
		return
	if(prob(4) && ishuman(target_mob) && target_mob.faction != FACTION_TWE)
		var/mob/living/carbon/human/target_human = target_mob
		target_mob.make_dizzy(10)
		target_human.vomit()

/datum/reagent/capsaicin
	name = "Capsaicin Oil"
	id = "capsaicin"
	description = "Capsaicin is a chili pepper extract with analgesic properties. Capsaicin is a neuropeptide releasing agent selective for primary sensory peripheral neurons."
	reagent_state = LIQUID
	color = "#B31008" // rgb: 179, 16, 8
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_HYPERTHERMIC = 1)
	flavor = "a terrible heat spreading down your tongue, throat, and esophagus."

/datum/reagent/condensedcapsaicin
	name = "Condensed Capsaicin"
	id = "condensedcapsaicin"
	description = "A chemical agent used for self-defense and in police work."
	reagent_state = LIQUID
	color = "#B31008" // rgb: 179, 16, 8
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_HYPERTHERMIC = 4)
	spray_warning = TRUE
	flavor = "an intense, burning heat that leaves your tongue and throat numb and your esophagus and ears screaming for mercy. That was not a good idea."

/datum/reagent/hotsauce
	name = "Hot Sauce"
	id = "hotsauce"
	description = "Hot sauce is a pungent condiment sauce made from hot peppers."
	reagent_state = LIQUID
	color = "#B31008" // rgb: 179, 16, 8
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_HYPERTHERMIC = 1)
	flavor = "vinegary, piquant, peppery, and tangy hot sauce"

/datum/reagent/condensedcapsaicin/reaction_mob(mob/living/M, method=TOUCH, volume, permeable)
	if(!istype(M, /mob/living) || has_species(M,"Horror"))
		return

	if(method == TOUCH)
		if(istype(M, /mob/living/carbon/human))
			var/mob/living/carbon/human/victim = M
			if(skillcheck(victim, SKILL_POLICE, SKILL_POLICE_SKILLED))
				victim.AdjustEyeBlur(5)
				to_chat(victim, SPAN_WARNING("Your training protects you from the pepper spray!"))
				return

			if(victim.pain.feels_pain)
				victim.emote("scream")
				to_chat(victim, SPAN_WARNING("You're sprayed directly in the eyes with pepper spray!"))
				victim.EyeBlur(25)
				victim.EyeBlind(10)
				victim.Stun(3)
				victim.KnockDown(3)

/datum/reagent/frostoil
	name = "Frost Oil"
	id = "frostoil"
	description = "A special oil that noticeably chills the body. Extracted from Ice Peppers."
	reagent_state = LIQUID
	color = "#9dc0d8"
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_HYPOTHERMIC = 6)
	flavor = "bitter, biting, even burning cold that spreads across your mouth and throat and makes your brain hurt"

// HYDRO HARD TIER CHEMS

/datum/reagent/atropine //poppy
	name = "Atropine"
	id = "atropine"
	description = "Plant based chemical replaced and superseded by Epinephrine, it has a plethora of side effects but is considerably stronger than epinephrine" //I know, now stay shush
	reagent_state = LIQUID
	color = "#B31008" // rgb: 139, 166, 233
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_ELECTROGENETIC = 7, PROPERTY_INTRAVENOUS = 1, PROPERTY_NEUROTOXIC = 0.5)
	flavor = "something extremely bitter"

/datum/reagent/thymol //some kind of thyme
	name = "Thymol"
	id = "thymol"
	description = "Known chemical used in the 20th century as innovative way to combat hookworm parasites and generally all kinds of infections, it was since used as natural pesticide."
	reagent_state = LIQUID
	color = "#badb9e" // rgb: 139, 166, 233
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_ANTIPARASITIC = 1.5)
	flavor = "pungence, spicy and sharp."

/datum/reagent/psoralen //cabbage, doesn't make sense but eh
	name = "Psoralen"
	id = "psoralen"
	description = "Naturally occurring carcinogenic, used commonly as mutagen for DNA research."
	reagent_state = LIQUID
	color = "#c9ca75" // rgb: 139, 166, 233
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_CARCINOGENIC = 6)

/datum/reagent/coniine //carrot
	name = "Coniine"
	id = "coniine"
	description = "Potent toxic chemical causing loss of consciousness and respiratory failure in matter of seconds, although it was studied for a long time, it could have some undocumented use."
	reagent_state = LIQUID
	overdose = LOW_REAGENTS_OVERDOSE
	overdose_critical = LOW_REAGENTS_OVERDOSE_CRITICAL
	color = "#8f947b" // rgb: 139, 166, 233
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_HYPNOTIC = 7, PROPERTY_HYPOXEMIC = 6, PROPERTY_EXCRETING = 2, PROPERTY_HEPATOPEUTIC = 2)
	flavor = "a sharp acridity that burns your mouth and throat"

/datum/reagent/zygacine
	name = "Zygacine"
	id = "zygacine"
	description = "Causes convulsing of the heart muscles before blocking the contractions entirely."
	reagent_state = LIQUID
	overdose = LOW_REAGENTS_OVERDOSE
	overdose_critical = LOW_REAGENTS_OVERDOSE_CRITICAL
	color = "#aaaaaa" // rgb: 139, 166, 233
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_CARDIOTOXIC = 3)
	flavor = "something horrendously bitter that lingers in the back of your tongue as if you had just ingested it"

/datum/reagent/digoxin
	name = "Digoxin"
	id = "digoxin"
	description = "One of the oldest chemicals to enter the field in treating many heart conditions; besides a few side effects, it can be used to great effect."
	reagent_state = LIQUID
	overdose = LOWM_REAGENTS_OVERDOSE
	overdose_critical = LOWM_REAGENTS_OVERDOSE_CRITICAL
	color = "#9ec265" // rgb: 139, 166, 233
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_CARDIOPEUTIC = 3, PROPERTY_TRICHOGENIC = 1)
	flavor = "an exceedingly bitter, chemical flavor that lingers on the back of your tongue"

/datum/reagent/urushiol
	name = "Urushiol"
	id = "urushiol"
	description = "Potent skin and tissue irritant causing burns that last weeks after the contact is made, commonly encountered in plants like poison ivy, poison oak, and similar toxicodendrons."
	overdose = LOW_REAGENTS_OVERDOSE
	overdose_critical = LOW_REAGENTS_OVERDOSE_CRITICAL
	custom_metabolism = AMOUNT_PER_TIME(15, 20 MINUTES)
	reagent_state = LIQUID
	color = "#c0bf90" // rgb: 139, 166, 233
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_ALLERGENIC = 6, PROPERTY_CORROSIVE = 3)
	flavor = "and immediate prickling, burning, and itching, like you ate poison ivy"

/datum/reagent/phenol
	name = "Phenol"
	id = "phenol"
	description = "Skin analgesic used for targeted operation and mild pain relief of an area. While safe on the skin, extremely lethal on injection."
	overdose = LOWM_REAGENTS_OVERDOSE
	overdose_critical = LOWM_REAGENTS_OVERDOSE_CRITICAL
	reagent_state = LIQUID
	color = "#c095c9" // rgb: 139, 166, 233
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_INTRAVENOUS = 1, PROPERTY_NEUROTOXIC = 5)
	flavor = "something sharp and burning--never mind, it's making your mouth numb"


//HARD TIER HYDRO END.
/datum/reagent/sodiumchloride
	name = "Table Salt"
	id = "sodiumchloride"
	description = "A salt made of sodium chloride. Commonly used to season food."
	reagent_state = SOLID
	color = COLOR_WHITE
	chemfiresupp = TRUE
	intensitymod = 0.1
	burncolor = "#ffff00"
	burncolormod = 2
	overdose = REAGENTS_OVERDOSE
	overdose_critical = REAGENTS_OVERDOSE_CRITICAL
	chemclass = CHEM_CLASS_COMMON
	flavor = "salty salt"

/datum/reagent/blackpepper
	name = "Black Pepper"
	id = "blackpepper"
	description = "Black pepper is the world's most traded spice and is one of the most common spices added to cuisines around the world. Its spiciness is due to the chemical compound piperine, which is a different kind of spicy from the capsaicin characteristic of chili peppers."
	reagent_state = SOLID
	chemclass = CHEM_CLASS_RARE
	// no color (ie, black)
	flavor = "aromatic, pungent, and tropical black pepper"

/datum/reagent/coco
	name = "Cocoa Powder"
	id = "coco"
	description = "The cocoa bean or simply cocoa, which is also called the cacao bean or cacao, is the dried and fully fermented seed of Theobroma cacao, from which cocoa solids and cocoa butter can be extracted."
	reagent_state = SOLID
	nutriment_factor = 5 * REAGENTS_METABOLISM
	color = "#302000" // rgb: 48, 32, 0
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flavor = "the distinctly natural, bitter, earthy, and nutty flavors of unsweetened cocoa powder"

/datum/reagent/coco_drink_hazelnut
	name = "Chocolate Hazelnut Drink"
	id = "coco_drink_hazelnut"
	description = "Smooth and creamy chocolate drink, with a hint of hazelnut flavor."
	reagent_state = LIQUID
	nutriment_factor = 2 * REAGENTS_METABOLISM
	color = "#865e2a" // rgb: 48, 32, 0
	chemclass = CHEM_CLASS_RARE
	flags = REAGENT_NO_GENERATION
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flavor = "the distinctly rich, buttery, sweet, and mildly bitter flavor of chocolate and earthy, nutty hazelnuts"

/datum/reagent/coco_drink
	name = "Chocolate Drink"
	id = "coco_drink"
	description = "Smooth and creamy chocolate drink."
	reagent_state = LIQUID
	nutriment_factor = 2 * REAGENTS_METABOLISM
	color = "#61450e" // rgb: 48, 32, 0
	chemclass = CHEM_CLASS_RARE
	flags = REAGENT_NO_GENERATION
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flavor = "the distinctly rich, buttery, sweet, and mildly bitter flavor of chocolate"

/datum/reagent/psilocybin
	name = "Psilocybin"
	id = "psilocybin"
	description = "Psilocybin is a naturally occurring psychedelic prodrug compound produced by more than 200 species of mushrooms, collectively known as psilocybin mushrooms or Magic Mushrooms."
	color = "#E700E7" // rgb: 231, 0, 231
	overdose = REAGENTS_OVERDOSE
	overdose_critical = REAGENTS_OVERDOSE_CRITICAL
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_HALLUCINOGENIC = 3)
	flavor = "something like ammonia but it's not ammonia"

/datum/reagent/sprinkles
	name = "Sprinkles"
	id = "sprinkles"
	description = "Multi-colored little bits of sugar, commonly found on donuts. Loved by cops."
	nutriment_factor = 1 * REAGENTS_METABOLISM
	color = COLOR_MAGENTA
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flags = REAGENT_NO_GENERATION
	flavor = "flecks of sugar"

/datum/reagent/cornoil
	name = "Corn Oil"
	id = "cornoil"
	description = "An oil derived from various types of corn."
	reagent_state = LIQUID
	nutriment_factor = 20 * REAGENTS_METABOLISM
	color = "#302000" // rgb: 48, 32, 0
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flavor = "mild, slightly buttery and sweet flavors" //corn oil doesn't taste like corn, surprisingly

/datum/reagent/enzyme
	name = "Universal Enzyme"
	id = "enzyme"
	description = "A universal enzyme used in the preparation of certain chemicals and foods."
	reagent_state = LIQUID
	color = "#365E30" // rgb: 54, 94, 48
	overdose = REAGENTS_OVERDOSE
	overdose_critical = REAGENTS_OVERDOSE_CRITICAL
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_UNKNOWN = 2)
	flavor = "yeast"

/datum/reagent/dry_ramen
	name = "Dry Ramen"
	id = "dry_ramen"
	description = "Space age food, since August 25, 1958. Contains dried noodles, vegetables, and chemicals that boil in contact with water."
	reagent_state = SOLID
	nutriment_factor = 1 * REAGENTS_METABOLISM
	color = "#302000" // rgb: 48, 32, 0
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flags = REAGENT_NO_GENERATION
	flavor = "salty, umami, noodly goodness"

/datum/reagent/hot_ramen
	name = "Hot Ramen"
	id = "hot_ramen"
	description = "The noodles are boiled, the flavors are artificial, just like being back in school."
	reagent_state = LIQUID
	nutriment_factor = 5 * REAGENTS_METABOLISM
	color = "#302000" // rgb: 48, 32, 0
	properties = list(PROPERTY_NUTRITIOUS = 2, PROPERTY_HYPERTHERMIC = 1)
	flags = REAGENT_NO_GENERATION
	flavor = "hot, salty, umami, noodly goodness"

/datum/reagent/hell_ramen
	name = "Hell Ramen"
	id = "hell_ramen"
	description = "The noodles are boiled, the flavors are artificial, just like being back in school."
	reagent_state = LIQUID
	nutriment_factor = 5 * REAGENTS_METABOLISM
	color = "#302000" // rgb: 48, 32, 0
	properties = list(PROPERTY_NUTRITIOUS = 2, PROPERTY_HYPERTHERMIC = 4)
	flags = REAGENT_NO_GENERATION
	flavor = "exceedingly hot, salty, umami, noodly goodness"

/datum/reagent/rice
	name = "Rice"
	id = "rice"
	description = "The most widely consumed staple food on Earth. Rice is the most important grain regarding human nutrition and caloric intake."
	reagent_state = SOLID
	nutriment_factor = 1 * REAGENTS_METABOLISM
	color = COLOR_WHITE
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flavor = "starchy rice"

/datum/reagent/buckwheat
	name = "Buckwheat"
	id = "buckwheat"
	description = "A grain porridge made from buckwheat."
	reagent_state = SOLID
	nutriment_factor = 1 * REAGENTS_METABOLISM
	color = COLOR_BROWN
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flags = REAGENT_NO_GENERATION
	flavor = "rich, starchy, almost gummy buckwheat"

/datum/reagent/cherryjelly
	name = "Cherry Jelly"
	id = "cherryjelly"
	description = "Sweet jelly made from the cherry fruit."
	reagent_state = LIQUID
	nutriment_factor = 1 * REAGENTS_METABOLISM
	color = "#801E28" // rgb: 128, 30, 40
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flavor = "sugary tart cherry"

/datum/reagent/honey
	name = "Honey"
	id = "honey"
	description = "Honey is a natural sweet, viscous food substance composed of mainly fructose and glucose."
	color = COLOR_YELLOW
	chemclass = CHEM_CLASS_RARE
	flags = REAGENT_NO_GENERATION
	flavor = "natural, mild, sweet, and floral flavors"

/datum/reagent/electrolyte_grape_beverage
	name = "Grape Beverage"
	id = "dehydrated_grape_beverage"
	description = "Powderized electrolyte beverage with a grape flavor, ready to be mixed with water."
	reagent_state = SOLID
	color = "#74206f" // rgb: 116, 32, 111
	chemclass = CHEM_CLASS_SPECIAL
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flags = REAGENT_NO_GENERATION
	flavor = "artifical concord grape flavor"

/datum/reagent/electrolyte_orange_beverage
	name = "Orange Beverage"
	id = "electrolyte_orange_beverage"
	description = "Powderized electrolyte beverage with an orange flavor, ready to be mixed with water. Smells of, surprise surprise, oranges."
	reagent_state = SOLID
	color = "#FFA500" // rgb: 255, 165, 0
	chemclass = CHEM_CLASS_SPECIAL
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flags = REAGENT_NO_GENERATION
	flavor = "artificial orange flavor"

/datum/reagent/electrolyte_lemonlime_beverage
	name = "Lemon-Lime Beverage"
	id = "electrolyte_lemonlime_beverage"
	description = "Powderized electrolyte beverage with a lemon-lime flavor, ready to be mixed with water. Smells of, surprise surprise, lemons and limes."
	reagent_state = SOLID
	color = "#35b435" // rgb: 53, 180, 53
	chemclass = CHEM_CLASS_SPECIAL
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flags = REAGENT_NO_GENERATION
	flavor = "artificial lemon-lime flavor"

/datum/reagent/hazelnut_beverage
	name = "Chocolate Hazelnut Protein Beverage"
	id = "hazelnut_beverage"
	description = "Powderized chocolate and hazelnut protein drink beverage, ready to be mixed with water."
	reagent_state = SOLID
	color = "#ac4729" // rgb: 172, 71, 41
	chemclass = CHEM_CLASS_SPECIAL
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flags = REAGENT_NO_GENERATION
	flavor = "chalky, earthy, sweet, nutty, and chocolatey with artificial sweetener"

/datum/reagent/coco_beverage
	name = "Chocolate Protein Beverage"
	id = "chocolate_beverage"
	description = "Powderized chocolate drink beverage, ready to be mixed with water."
	reagent_state = SOLID
	color = "#46271e" // rgb: 70, 39, 30
	chemclass = CHEM_CLASS_SPECIAL
	properties = list(PROPERTY_NUTRITIOUS = 2)
	flags = REAGENT_NO_GENERATION
	flavor = "chalky, sweet, and chocolatey with artificial sweetener"
