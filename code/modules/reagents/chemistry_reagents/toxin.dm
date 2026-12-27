
//*****************************************************************************************************/
//****************************************Poison stuff*************************************************/
//*****************************************************************************************************/

/datum/reagent/toxin
	name = "Generic Toxin"
	id = "toxin"
	description = "General identification for many similar toxins, sometimes created as a byproduct through chemical reactions."
	reagent_state = LIQUID
	color = "#CF3600" // rgb: 207, 54, 0
	custom_metabolism = AMOUNT_PER_TIME(1, 20 SECONDS)
	properties = list(PROPERTY_TOXIC = 1)// Toxins are really weak, but without being treated, last very long.

/datum/reagent/toxin/hptoxin
	name = "Toxin"
	id = "hptoxin"
	description = "A toxic chemical."
	custom_metabolism = AMOUNT_PER_TIME(1, 2 SECONDS)

/datum/reagent/toxin/pttoxin
	name = "Toxin"
	id = "pttoxin"
	description = "A toxin produced by the body simultaneously processing paracetamol and tramadol."
	custom_metabolism = AMOUNT_PER_TIME(1, 2 SECONDS)

/datum/reagent/toxin/sdtoxin
	name = "Toxin"
	id = "sdtoxin"
	description = "A toxic chemical."
	properties = list(PROPERTY_HYPOXEMIC = 2)

/datum/reagent/toxin/amatoxin
	name = "Amatoxin"
	id = "amatoxin"
	description = "A powerful poison derived from certain species of mushroom."
	reagent_state = LIQUID
	color = "#792300" // rgb: 121, 35, 0
	chemclass = CHEM_CLASS_NONE

/datum/reagent/toxin/mutagen
	name = "Unstable mutagen"
	id = "mutagen"
	description = "A mutagenic compound used in experimental botany. Can cause unpredictable mutations in plants, but very lethal to humans. Keep away from children."
	reagent_state = LIQUID
	color = "#13BC5E" // rgb: 19, 188, 94
	chemclass = CHEM_CLASS_UNCOMMON
	properties = list(PROPERTY_CARCINOGENIC = 1)

/datum/reagent/toxin/phoron
	name = "Phoron"
	id = "phoron"
	description = "A special form of metallic plasma that is not found on Earth. While phoron is highly flammable and extremely toxic, its high-energy density makes it one of the best solid fuel alternatives. Liquid phoron is often used for research purposes and in the medical industry as a catalyst to many advanced chemicals."
	reagent_state = LIQUID
	color = "#E71B00" // rgb: 231, 27, 0
	chemfiresupp = TRUE
	intensitymod = 0.4
	durationmod = -0.8
	radiusmod = 0.05
	burncolor = "#e01e1e"
	burncolormod = 3
	chemclass = CHEM_CLASS_RARE
	flavor = "something horrendously metallic, acrid, and acidic"

/datum/reagent/toxin/lexorin
	name = "Lexorin"
	id = "lexorin"
	description = "Lexorin is an extremely dangerous compound that damages tissue and paralyzes the lungs, effectively stopping respiration. It can be deadly in even small doses. Lexorin is effectively countered by variants of dexalin."
	reagent_state = LIQUID
	color = "#C8A5DC" // rgb: 200, 165, 220
	overdose = REAGENTS_OVERDOSE
	overdose_critical = REAGENTS_OVERDOSE_CRITICAL
	chemclass = CHEM_CLASS_UNCOMMON
	properties = list(PROPERTY_HYPOXEMIC = 8, PROPERTY_BIOCIDIC = 1)

/datum/reagent/toxin/cyanide //Fast and Lethal
	name = "Cyanide"
	id = "cyanide"
	description = "Cyanide is a naturally occurring toxic chemical, that has been used as a means of killing for centuries because of its immediate effects. Symptoms include nausea, weakness, and difficulty breathing."
	reagent_state = LIQUID
	color = "#CF3600" // rgb: 207, 54, 0
	custom_metabolism = AMOUNT_PER_TIME(1, 5 SECONDS)
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_HYPOXEMIC = 12, PROPERTY_NEUROTOXIC = 4, PROPERTY_HYPNOTIC = 5)
	flavor = "something acrid and bitter that stings and smells like bitter almonds"

/datum/reagent/toxin/minttoxin
	name = "Mint Toxin"
	id = "minttoxin"
	description = "Useful for dealing with undesirable customers."
	reagent_state = LIQUID
	color = "#CF3600" // rgb: 207, 54, 0
	flags = REAGENT_NO_GENERATION
	flavor = "minty freshness"

/datum/reagent/toxin/carpotoxin
	name = "Carpotoxin"
	id = "carpotoxin"
	description = "A deadly neurotoxin produced by the dreaded space carp."
	reagent_state = LIQUID
	color = "#003333" // rgb: 0, 51, 51
	properties = list(PROPERTY_TOXIC = 2)
	flags = REAGENT_NO_GENERATION
	flavor = "a fishy chemical that numbs your tongue"

/datum/reagent/toxin/zombiepowder
	name = "Zombie Powder"
	id = "zombiepowder"
	description = "A strong neurotoxin that puts the subject into a death-like state."
	reagent_state = SOLID
	color = "#669900" // rgb: 102, 153, 0
	properties = list()
	flags = REAGENT_NO_GENERATION
	flavor = "something bitter and chalky and... oh... you're sleepy, now"

/datum/reagent/toxin/zombiepowder/on_mob_life(mob/living/carbon/M)
	. = ..()
	if(!. || deleted)
		return
	M.status_flags |= FAKEDEATH
	ADD_TRAIT(M, TRAIT_IMMOBILIZED, FAKEDEATH_TRAIT)
	M.apply_damage(0.5*REM, OXY)
	M.KnockDown(2)
	M.Stun(2)
	M.silent = max(M.silent, 10)

/datum/reagent/toxin/zombiepowder/on_delete()
	. = ..()
	if(!.)
		return

	var/mob/living/holder_mob = .

	holder_mob.status_flags &= ~FAKEDEATH
	REMOVE_TRAIT(holder_mob, TRAIT_IMMOBILIZED, FAKEDEATH_TRAIT)

/datum/reagent/toxin/mindbreaker
	name = "Mindbreaker Toxin"
	id = "mindbreaker"
	description = "A powerful hallucinogenic compound that is illegal under space law. Causes extreme hallucinations and is very addictive. Formerly known as LSD."
	reagent_state = LIQUID
	color = "#B31008" // rgb: 139, 166, 233
	overdose = REAGENTS_OVERDOSE
	overdose_critical = REAGENTS_OVERDOSE_CRITICAL
	chemclass = CHEM_CLASS_UNCOMMON
	properties = list(PROPERTY_HALLUCINOGENIC = 8)
	flavor = "something slightly bitter and metallic"


//Reagents used for plant fertilizers.
/datum/reagent/toxin/fertilizer
	name = "fertilizer"
	id = "fertilizer"
	description = "Industrial grade inorganic plant fertilizer."
	reagent_state = LIQUID
	color = "#664330" // rgb: 102, 67, 48
	flavor = "something earthy and chemical, like ammonia and dirt"

/datum/reagent/toxin/fertilizer/eznutrient
	name = "EZ Nutrient"
	description = "A fertilizer that is proficient in every aspect by a mild amount."
	id = "eznutrient"
	properties = list(PROPERTY_TOXIC = 0.5)
	flavor = "something earthy and chemical, like ammonia and dirt, with sugar crystals"

/datum/reagent/toxin/fertilizer/eznutrient/reaction_hydro_tray_reagent(obj/structure/machinery/portable_atmospherics/hydroponics/processing_tray, volume)
	. = ..()
	if(!processing_tray.seed)
		return
	processing_tray.plant_health += 0.05*volume
	processing_tray.yield_mod += 0.01*volume
	processing_tray.nutrilevel += 1*volume

/datum/reagent/toxin/fertilizer/left4zed
	name = "Left-4-Zed"
	description = "A fertilizer that sacrifices most of the nutrients in its contents to boost health and to prolong the life expectancy."
	id = "left4zed"
	flavor = "something earthy and chemical, like ammonia and dirt, with something herbal and grassy"

/datum/reagent/toxin/fertilizer/left4zed/reaction_hydro_tray_reagent(obj/structure/machinery/portable_atmospherics/hydroponics/processing_tray, volume)
	. = ..()
	if(!processing_tray.seed)
		return
	processing_tray.seed.lifespan += 0.2*volume
	processing_tray.plant_health += 0.1*volume
	processing_tray.nutrilevel += 0.25*volume

/datum/reagent/toxin/fertilizer/robustharvest
	name = "Robust Harvest"
	description = "A fertilizer that sacrifices most of the nutrients in its contents to boost product yield the plant gives at the cost of plant health."
	id = "robustharvest"
	flavor = "earthy and chemical, like ammonia and dirt, with something sweet and herbal"

/datum/reagent/toxin/fertilizer/robustharvest/reaction_hydro_tray_reagent(obj/structure/machinery/portable_atmospherics/hydroponics/processing_tray, volume)
	. = ..()
	if(!processing_tray.seed)
		return
	processing_tray.plant_health -= 0.01*volume
	processing_tray.yield_mod += 0.1*volume
	processing_tray.nutrilevel += 0.5*volume

/datum/reagent/toxin/dinitroaniline
	name = "Dinitroaniline"
	id = "dinitroaniline"
	description = "Dinitroanilines are a class of chemical compounds used industrially in the production of pesticides and herbicides."
	chemclass = CHEM_CLASS_UNCOMMON
	flavor = "something terribly bitter that makes you want to avoid what you just ate"

/datum/reagent/toxin/fertilizer/dinitroaniline/reaction_hydro_tray_reagent(obj/structure/machinery/portable_atmospherics/hydroponics/processing_tray, volume)
	. = ..()
	if(!processing_tray.seed)
		return
	processing_tray.yield_mod += 0.05*volume
	processing_tray.nutrilevel += 2*volume

/datum/reagent/toxin/plantbgone
	name = "Plant-B-Gone"
	id = "plantbgone"
	description = "A harmful toxic mixture used to kill plant life. Very toxic to animals."
	reagent_state = LIQUID
	color = "#49002E" // rgb: 73, 0, 46
	properties = list(PROPERTY_TOXIC = 4)
	flavor = "something that is bitter, lingers in the back, and burns your mouth and tongue"

/datum/reagent/toxin/plantbgone/reaction_hydro_tray_reagent(obj/structure/machinery/portable_atmospherics/hydroponics/processing_tray, volume)
	. = ..()
	if(!processing_tray.seed)
		return
	processing_tray.plant_health -= 4*volume

/datum/reagent/toxin/stoxin
	name = "Soporific"
	id = "stoxin"
	description = "An effective hypnotic used to treat insomnia. Concentrated soporific is used as a surgical anesthetic."
	reagent_state = LIQUID
	color = "#E895CC" // rgb: 232, 149, 204
	custom_metabolism = AMOUNT_PER_TIME(1, 20 SECONDS)
	overdose = REAGENTS_OVERDOSE
	overdose_critical = REAGENTS_OVERDOSE_CRITICAL
	chemclass = CHEM_CLASS_COMMON
	properties = list(PROPERTY_HYPNOTIC = 2, PROPERTY_PAINKILLING = 5)
	flags = REAGENT_SCANNABLE
	flavor = "something pleasantly milky, sweet, then bitter going down"

/datum/reagent/toxin/chloralhydrate
	name = "Chloral Hydrate"
	id = "chloralhydrate"
	description = "Chloral hydrate was the first synthetically produced sedative-hypnotic drug. It is a powerful sedative that causes near-instant sleepiness but can be deadly in large quantities. Often used together with other anesthetics for surgical procedures."
	reagent_state = SOLID
	color = "#000067" // rgb: 0, 0, 103
	custom_metabolism = AMOUNT_PER_TIME(1, 20 SECONDS) //Default 0.2
	overdose = REAGENTS_OVERDOSE/2
	overdose_critical = REAGENTS_OVERDOSE_CRITICAL/2
	chemclass = CHEM_CLASS_UNCOMMON
	properties = list(PROPERTY_HYPNOTIC = 6, PROPERTY_TOXIC = 1)
	flavor = "something dry, unbearably bitter, and caustic that burns going down"

/datum/reagent/toxin/potassium_chloride
	name = "Potassium Chloride"
	id = "potassium_chloride"
	description = "A bitter-tasting salt that can be used as a spice but can cause cardiac arrest in larger quantities. It has for this reason been used as a component in lethal injections for many years."
	reagent_state = SOLID
	color = COLOR_WHITE
	chemfiresupp = TRUE
	intensitymod = 0.1
	burncolor = COLOR_PURPLE
	burncolormod = 5
	overdose = 30
	chemclass = CHEM_CLASS_UNCOMMON
	properties = list(PROPERTY_HYPOXEMIC = 2, PROPERTY_ANTISPASMODIC = 4)
	flavor = "a salty, bitter, and metallic substance"

/datum/reagent/toxin/potassium_chlorophoride
	name = "Potassium Chlorophoride"
	id = "potassium_chlorophoride"
	description = "A specific chemical based on Potassium Chloride used to stop the heart for surgery. Causes instant cardiac arrest. Not safe to eat!"
	reagent_state = SOLID
	color = COLOR_WHITE
	overdose = 20
	chemclass = CHEM_CLASS_UNCOMMON
	properties = list(PROPERTY_ANTISPASMODIC = 8, PROPERTY_HYPOXEMIC = 4, PROPERTY_TOXIC = 2)
	flavor = "something mildly salty with a bitter, metallic, sour, and chemical aftertaste"
	
/datum/reagent/toxin/potassium_phorosulfate
	name = "Potassium Phorosulfate"
	id = "potassium_phorosulfate"
	description = "A chemical made from a violent reaction using sulfuric acid. Has specific industrial uses in sterilizing surfaces from biological contamination in nonhuman accessible areas. Not used in other areas due to its long-lasting corrosive effects unless treated."
	reagent_state = SOLID
	color = COLOR_WHITE
	overdose = 10
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_ANTISPASMODIC = 10, PROPERTY_HYPOXEMIC = 4, PROPERTY_BIOCIDIC = 5)
	flavor = "something salty with a distinctly bitter and metallic aftertaste"

/datum/reagent/toxin/beer2 //disguised as normal beer for use by emagged brobots
	name = "Beer"
	id = "beer2"
	description = "An alcoholic beverage made from malted grains, hops, yeast, and water. The fermentation appears to be incomplete." //If the players manage to analyze this, they deserve to know something is wrong.
	reagent_state = LIQUID
	color = "#664300" // rgb: 102, 67, 0
	custom_metabolism = AMOUNT_PER_TIME(3, 40 SECONDS) // Sleep toxins should always be consumed pretty fast
	overdose = REAGENTS_OVERDOSE/2
	overdose_critical = REAGENTS_OVERDOSE_CRITICAL/2
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_TOXIC = 6)
	flavor = "bitter, fermented, and distilled grains"

/datum/reagent/toxin/acid
	name = "Sulphuric acid"
	id = "sulphuric acid"
	description = "A common and very corrosive mineral acid used for many industrial purposes."
	reagent_state = LIQUID
	spray_warning = TRUE
	color = "#DB5008" // rgb: 219, 80, 8
	var/meltprob = 10
	chemclass = CHEM_CLASS_BASIC
	properties = list(PROPERTY_TOXIC = 1, PROPERTY_CORROSIVE = 3)
	flavor = "something like rotten egg vomit that is now burning your mouth and throat"

/datum/reagent/toxin/iron_sulfate
	name = "Iron Sulfate"
	id = "iron_sulfate"
	description = "A reactive sulfide material often used as an intermediate or starting component in various chemical processes."
	reagent_state = LIQUID
	color = "#303030"
	chemclass = CHEM_CLASS_UNCOMMON
	properties = list(PROPERTY_TOXIC = 1)
	flavor = "nothing, then a sweet and bitter, even astringent smell after it goes down"

/datum/reagent/toxin/iron_phoride_sulfate
	name = "Iron Phoride Sulfate"
	id = "iron_phoride_sulfate"
	description = "Iron Sulfate combined with Phoron to form a robust and durable substance, usually proposed as an additive to armor plates. Saw little actual use due to its flammability."
	reagent_state = LIQUID
	color = "#4b1f5e"
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_CORROSIVE = 5, PROPERTY_OXIDIZING = 3)
	flavor = "nothing, then a sweet and bitter, even astringent smell--your mouth is burning, now"

/datum/reagent/toxin/copper_sulfate
	name = "Copper Sulfate"
	id = "copper_sulfate"
	description = "A common fungicide that is widely used to treat wood and other organic materials to prevent rot, decay, and fungal growth."
	reagent_state = LIQUID
	spray_warning = TRUE
	color = "#1d39db"
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_CORROSIVE = 5)
	flavor = "something metallic, bitter, nauseatingly astringent, and now your tongue is burning" //odorless and tasteless

/datum/reagent/toxin/acid/polyacid
	name = "Polytrinic acid"
	id = "pacid"
	description = "An extremely corrosive acid that's capable of dissolving a broad range of materials very quickly."
	reagent_state = LIQUID
	spray_warning = TRUE
	color = "#8E18A9" // rgb: 142, 24, 169
	meltprob = 30
	chemclass = CHEM_CLASS_UNCOMMON
	properties = list(PROPERTY_TOXIC = 2, PROPERTY_CORROSIVE = 3)
	flavor = "nothing because, fuck, your tongue is melting away"

/datum/reagent/toxin/formaldehyde
	name = "Formaldehyde"
	id = "formaldehyde"
	description = "Formaldehyde is a toxic organic gas that is mostly used in making resins, polymers, and explosives. It is known to be a natural carcinogen."
	color = COLOR_GRAY
	reagent_state = GAS
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_TOXIC = 1, PROPERTY_CARCINOGENIC = 1)
	flavor = "something acrid, extremely pungent, and strongly of chemical, like a frog or rat you dissected in high school biology class"

/datum/reagent/toxin/phenolformaldehyde_resin
	name = "Phenol-Formaldehyde Resin"
	id = "phenol_formaldehyde"
	description = "Phenol-Formaldehyde Resin is a common molding polymer used in the production of many small parts. It has great stress capacity and proven itself over many decades."
	reagent_state = SOLID
	chemclass = CHEM_CLASS_NONE
	color = "#909648"
	properties = list(PROPERTY_TOXIC = 3)
	flavor = "nothing but a sweet and burning smell going down"

/datum/reagent/toxin/paraformaldehyde
	name = "Paraformaldehyde"
	id = "paraformaldehyde"
	description = "A polymerized form of formaldehyde, that is slowly formed in a cold aqueous solution."
	color = "#E0E0E0"
	reagent_state = SOLID
	chemclass = CHEM_CLASS_RARE
	properties = list(PROPERTY_TOXIC = 1)
	flavor = "something acrid, extremely pungent, and strongly of chemical, like a frog or rat you dissected in high school chemistry"

/datum/reagent/toxin/molecular_acid
	name = "Diluted Molecular Acid"
	id = "molecularacid"
	description = "An acid of unknown composition, this sample doesn't seem to be as dangerous those found within Xenomorph bloodstreams."
	color = "#669900"
	reagent_state = LIQUID
	chemclass = CHEM_CLASS_NONE
	properties = list(PROPERTY_CORROSIVE = 2, PROPERTY_TOXIC = 1, PROPERTY_CROSSMETABOLIZING = 3)
	flavor = "something acidic that sticks to the back of your throat most unpleasantly"
