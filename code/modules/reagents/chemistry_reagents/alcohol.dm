
/*boozepwr chart
1-2 = non-toxic alcohol
3 = medium-toxic
4 = the hard stuff
5 = potent mixes
<6 = deadly toxic
*/


/datum/reagent/ethanol
	name = "Ethanol" //Parent class for all alcoholic reagents.
	id = "ethanol"
	description = "A well-known alcohol with a variety of applications."
	reagent_state = LIQUID
	nutriment_factor = 0 //So alcohol can fill you up! If they want to.
	color = "#404030" // rgb: 64, 64, 48
	chemfiresupp = TRUE
	burncolor = "#6897f7"
	burncolormod = 2
	properties = list(PROPERTY_ALCOHOLIC = 5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	overdose = HIGH_REAGENTS_OVERDOSE
	overdose_critical = HIGH_REAGENTS_OVERDOSE_CRITICAL
	///higher numbers mean the booze will have an effect faster.
	var/boozepwr = 5
	///If it's a normal drink, let them drink a bit before they start feeling it.
	var/accumulated_alcohol = 0
	///This is when the properties are gonna hit. Drink in moderation.
	var/effect_start = 150
	flavor = "sharp, bitter, and faintly sweet alcohol that intensely burns everything going down"


/datum/reagent/ethanol/on_mob_life(mob/living/M, alien)
	//This is all way too snowflake to accurately transition to the property system so it stays here
	if(alien == IS_YAUTJA || alien == IS_HORROR || !holder)
		return
	M:nutrition += nutriment_factor
	holder.remove_reagent(src.id, (alien ? FOOD_METABOLISM : ALCOHOL_METABOLISM)) // Catch-all for creatures without livers.

	accumulated_alcohol += boozepwr

	if(accumulated_alcohol >= effect_start)
		. = ..()

/datum/reagent/ethanol/reaction_obj(obj/O, volume)
	if(istype(O,/obj/item/paper))
		var/obj/item/paper/paperaffected = O
		paperaffected.clearpaper()
		to_chat(usr, "The solution dissolves the ink on the paper.")
	if(istype(O,/obj/item/book))
		if(volume >= 5)
			var/obj/item/book/affectedbook = O
			affectedbook.dat = null
			to_chat(usr, "The solution dissolves the ink on the book.")
		else
			to_chat(usr, "There wasn't enough alcohol to dissolve the ink...")
	return

/**
 * Sets only reagent ethanol to CHEM_CLASS_COMMON allowing for Turing machine to dispense it
 *
 * Sets ethanol to CHEM_CLASS_COMMON inheriting everything from /datum/reagent/ethanol.
 * seems wonky to do double naming but can't have turing be super booze disp
 */
/datum/reagent/ethanol/ethanol
	chemclass = CHEM_CLASS_BASIC

/datum/reagent/ethanol/beer
	name = "Beer"
	id = "beer"
	description = "An alcoholic beverage made from malted grains, hops, yeast, and water."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	nutriment_factor = 1 * FOOD_METABOLISM
	flavor = "bitter and yeasty fermented hops"

/datum/reagent/ethanol/beer/on_mob_life(mob/living/M)
	. = ..()
	if(!.)
		return
	M:jitteriness = max(M:jitteriness-3,0)

/datum/reagent/ethanol/kahlua
	name = "Kahlua"
	id = "kahlua"
	description = "A widely known, Mexican coffee-flavored liqueur. In production since 1936!"
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "a sweet, boozy, coffee with hints of vanilla, caramel, and chocolate, and a warm, rummy finish"

/datum/reagent/ethanol/kahlua/on_mob_life(mob/living/M)
	. = ..()
	if(!.)
		return
	M.make_jittery(5)

/datum/reagent/ethanol/whiskey
	name = "Whiskey"
	id = "whiskey"
	description = "A superb and well-aged single-malt whiskey. Damn."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "fermented and distilled grain; bold, fruity, smokey, and a hint of caramel"

/datum/reagent/ethanol/specialwhiskey
	name = "Special Blend Whiskey"
	id = "specialwhiskey"
	description = "Just when you thought regular station whiskey was good... This silky, amber goodness had to come along and ruin everything."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "fermented and distilled grain; toasty, fruity, silky, and notes of smooth caramel and sweet vanilla"

/datum/reagent/ethanol/sake
	name = "Sake"
	id = "sake"
	description = "Rice wine invented in the Orient."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "a mildly smooth, sweet, savory, fruity, and floral rice wine"

/datum/reagent/ethanol/thirteenloko
	name = "Thirteen Loko"
	id = "thirteenloko"
	description = "A potent mixture of caffeine and alcohol."
	color = "#102000" // rgb: 16, 32, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	nutriment_factor = 1 * FOOD_METABOLISM
	adj_temp = -1
	target_temp = 310
	flavor = "bold robust coffee, burning alcohol, and regret"

/datum/reagent/ethanol/vodka
	name = "Vodka"
	id = "vodka"
	description = "Number one drink AND fueling choice for Russians worldwide."
	color = "#0064C8" // rgb: 0, 100, 200
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	name = "fermented and distilled potato juice; clean and neutral that imparts a sudden warmth in your chest and belly"

/datum/reagent/ethanol/bilk
	name = "Bilk"
	id = "bilk"
	description = "This appears to be beer mixed with milk. Disgusting."
	color = "#895C4C" // rgb: 137, 92, 76
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	nutriment_factor = 2 * FOOD_METABOLISM
	flavor = "beer... and... milk... Eurgh, you regret your decisions"

/datum/reagent/ethanol/threemileisland
	name = "Three Mile Island Iced Tea"
	id = "threemileisland"
	description = "Made for a woman, strong enough for a man."
	color = "#666340" // rgb: 102, 99, 64
	properties = list(PROPERTY_ALCOHOLIC = 5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 5
	flavor = "many different alcohols and flavor profiles simultaneously, the tart acidity of lime juice, and something metallic"

/datum/reagent/ethanol/threemileisland/on_mob_life(mob/living/M)
	. = ..()
	if(!.)
		return
	M.druggy = max(M.druggy, 50)

/datum/reagent/ethanol/gin
	name = "Gin"
	id = "gin"
	description = "It's gin. In space. I say, good sir."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	flavor = "fermented juniper berries: exotic, peppery, sappy, and piny, and of course, sweet and fruity"

/datum/reagent/ethanol/rum
	name = "Rum"
	id = "rum"
	description = "Yohoho and all that."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "fruity, grassy, oaky, fermented and distilled cane sugar with molasses, vanilla, and caramel notes"

/datum/reagent/ethanol/tequila
	name = "Tequila"
	id = "tequila"
	description = "A strong and mildly flavored Mexican-produced spirit made by cooking, distilling, and fermenting blue agave. Feeling thirsty, hombre?"
	color = "#FFFF91" // rgb: 255, 255, 145
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "earthy, fruity, herbal, gently sweet and peppery cooked agave with notes of vanilla, caramel, and citrus"

/datum/reagent/ethanol/vermouth
	name = "Vermouth"
	id = "vermouth"
	description = "You suddenly feel a craving for a martini..."
	color = "#91FF91" // rgb: 145, 255, 145
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "a bittersweet and floral wine infused with many different herbs and spices"

/datum/reagent/ethanol/wine
	name = "Wine"
	id = "wine"
	description = "A premium alcoholic beverage made from fermented grape juice."
	color = "#7E4043" // rgb: 126, 64, 67
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "a simultaneously sweet and dry red wine; aromatic and fruity with a bitter farewell"

/datum/reagent/ethanol/cognac
	name = "Cognac"
	id = "cognac"
	description = "A sweet and strongly alcoholic drink, made after numerous distillations and years of maturing. Classy as fornication."
	color = "#AB3C05" // rgb: 171, 60, 5
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "fruity, oaky, and floral flavors with notes of vanilla and spice and a warm, sweet finish"

/datum/reagent/ethanol/hooch
	name = "Hooch"
	id = "hooch"
	description = "Either someone's failure at cocktail making or attempt in alcohol production. In any case, do you really want to drink that?"
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "sugar, alcohol, and welding fuel! CACK! AAARRGH, IT BURNS!!!"

/datum/reagent/ethanol/ale
	name = "Ale"
	id = "ale"
	description = "A dark alcoholic beverage made by malted barley and yeast."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	flavor = "bold and robust distilled barley; yeasty, bitter, and malty"

/datum/reagent/ethanol/absinthe
	name = "Absinthe"
	id = "absinthe"
	description = "Watch out that the Green Fairy doesn't come for you!"
	color = "#33EE00" // rgb: 51, 238, 0
	properties = list(PROPERTY_ALCOHOLIC = 4, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 4
	flavor = "a strong licorice and herbal spices with dry bitterness and brightness"


/datum/reagent/ethanol/pwine
	name = "Poison Wine"
	id = "pwine"
	description = "Is this even wine? Toxic! Hallucinogenic! Probably consumed in boatloads by your superiors!"
	color = COLOR_BLACK
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	flavor = "a sweet, almost too sweet... Metallically sweet... That's lead-laced wine"

/datum/reagent/ethanol/pwine/on_mob_life(mob/living/M,alien)
	M.druggy = max(M.druggy, 50)
	accumulated_alcohol++
	switch(accumulated_alcohol)
		if(1 to 25)
			if(!M.stuttering)
				M.stuttering = 1
			M.make_dizzy(1)
			M.hallucination = max(M.hallucination, 3)
			if(prob(1))
				M.emote(pick("twitch","giggle"))
		if(25 to 75)
			if(!M.stuttering)
				M.stuttering = 1
			M.hallucination = max(M.hallucination, 10)
			M.make_jittery(2)
			M.make_dizzy(2)
			M.druggy = max(M.druggy, 45)
			if(prob(5))
				M.emote(pick("twitch","giggle"))
		if(75 to 150)
			if(!M.stuttering)
				M.stuttering = 1
			M.hallucination = max(M.hallucination, 60)
			M.make_jittery(4)
			M.make_dizzy(4)
			M.druggy = max(M.druggy, 60)
			if(prob(10))
				M.emote(pick("twitch","giggle"))
			if(prob(30))
				M.apply_damage(2, TOX)
		if(150 to 300)
			if(!M.stuttering)
				M.stuttering = 1
			M.hallucination = max(M.hallucination, 60)
			M.make_jittery(4)
			M.make_dizzy(4)
			M.druggy = max(M.druggy, 60)
			if(prob(10))
				M.emote(pick("twitch","giggle"))
			if(prob(30))
				M.apply_damage(2, TOX)
			if(prob(5))
				if(ishuman(M))
					var/mob/living/carbon/human/H = M
					var/datum/internal_organ/heart/L = H.internal_organs_by_name["heart"]
					if(L && istype(L))
						L.take_damage(5, 0)
		if(300 to INFINITY)
			if(ishuman(M))
				var/mob/living/carbon/human/H = M
				var/datum/internal_organ/heart/L = H.internal_organs_by_name["heart"]
				if(L && istype(L))
					L.take_damage(100, 0)
	holder.remove_reagent(src.id, FOOD_METABOLISM)
	return 1

/datum/reagent/ethanol/deadrum
	name = "Deadrum"
	id = "rum"
	description = "Popular with the sailors. Not very popular with everyone else."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	flavor = "rum that had little to no contact with an oak barrel to develop any complex flavors"

/datum/reagent/ethanol/deadrum/on_mob_life(mob/living/M)
	. = ..()
	if(!.)
		return
	M.dizziness +=5

/datum/reagent/ethanol/blackout //Added for testing the property quickly
	name = "Blackout Stout"
	id = "blackout"
	description = "You probably shouldn't drink this."
	color = "#34220F"
	properties = list(PROPERTY_ALCOHOLIC = 50) //You WILL die in record time
	boozepwr = 250
	flavor = "death and regret"

//*****************************************************************************************************/
//***************************************Cocktail Entities*********************************************/
//*****************************************************************************************************/

/datum/reagent/ethanol/goldschlager
	name = "Goldschlager"
	id = "goldschlager"
	description = "100 proof cinnamon schnapps, made for alcoholic teen girls on spring break."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "sugary sweetness, fiery cinnamon spice, and opulence"

/datum/reagent/ethanol/patron
	name = "Patron"
	id = "patron"
	description = "Tequila with silver in it, a favorite of alcoholic women in the club scene."
	color = "#585840" // rgb: 88, 88, 64
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "a mix of wonderful flavors, including nutty, earthy, herbal, fruity, and sweet"

/datum/reagent/ethanol/gintonic
	name = "Gin and Tonic"
	id = "gintonic"
	description = "An all-time classic, mild cocktail."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	flavor = "piny, peppery, herbal, and dry gin and sweet tonic water"

/datum/reagent/ethanol/cuba_libre
	name = "Cuba Libre"
	id = "cubalibre"
	description = "Rum, mixed with cola. Viva la revolucion."
	color = "#3E1B00" // rgb: 62, 27, 0
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "sweet, oaky, silky rum and classic cola"

/datum/reagent/ethanol/whiskey_cola
	name = "Whiskey Cola"
	id = "whiskeycola"
	description = "Whiskey, mixed with cola. Surprisingly refreshing."
	color = "#3E1B00" // rgb: 62, 27, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "bold, fruity, and smokey whiskey and classic cola"

/datum/reagent/ethanol/martini
	name = "Classic Martini"
	id = "martini"
	description = "Vermouth with Gin. Not quite how 007 enjoyed it, but still delicious."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "piny, peppery, herbal gin mixed with a bitter herbal wine. Cold and dry"

/datum/reagent/ethanol/vodkamartini
	name = "Vodka Martini"
	id = "vodkamartini"
	description = "Vodka with Gin. Not quite how 007 enjoyed it, but still delicious."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 4, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 4
	flavor = "piny, peppery, herbal gin and the warmth of vodka. A little dry, but clean"

/datum/reagent/ethanol/white_russian
	name = "White Russian"
	id = "whiterussian"
	description = "That's just, like, your opinion, man..."
	color = "#A68340" // rgb: 166, 131, 64
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "boozy and roasted, creamy, velvety, and vanilla-sweet iced coffee with a warm kick of vodka that goes down smooth"

/datum/reagent/ethanol/screwdrivercocktail
	name = "Screwdriver"
	id = "screwdrivercocktail"
	description = "Vodka, mixed with plain ol' orange juice. The result is surprisingly delicious."
	color = "#A68310" // rgb: 166, 131, 16
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "sweet, tangy, citrusy orange juice with a warm vodka kick"

/datum/reagent/ethanol/booger
	name = "Booger"
	id = "booger"
	description = "A tropical and silly-sounding drink that is much more delicious than its namesake." //man this sounds bomb asl, give me some - Puckaboo2
	color = "#8CFF8C" // rgb: 140, 255, 140
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "a fruity, creamy, and tropical blend of coconut rum, melons, bananas, and Irish cream... Nothing like a booger"

/datum/reagent/ethanol/bloody_mary
	name = "Bloody Mary"
	id = "bloodymary"
	description = "A strange yet pleasurable mixture made of vodka, tomato, and lime juice. Or at least you THINK the red stuff is tomato juice."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "savory, juicy tomatoes, citrusy limes, and a warm kick of vodka"

/datum/reagent/ethanol/brave_bull
	name = "Brave Bull"
	id = "bravebull"
	description = "It's just as effective as Dutch-Courage!"
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "bold, roasted coffee with a smooth, sweet, nutty, and fruity tequila finish"

/datum/reagent/ethanol/tequila_sunrise
	name = "Tequila Sunrise"
	id = "tequilasunrise"
	description = "Tequila and orange juice. Much like a Screwdriver, only Mexican~"
	color = "#FFE48C" // rgb: 255, 228, 140
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "sweet, citrusy orange juice with complex notes from the tequila"

/datum/reagent/ethanol/toxins_special
	name = "Toxins Special"
	id = "phoronspecial"
	description = "This thing is ON FIRE! CALL THE DAMN SHUTTLE!"
	reagent_state = LIQUID
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 5
	adj_temp = 5
	target_temp = 330
	flavor = "something like a roaring fire in your mouth and your belly"

/datum/reagent/ethanol/irish_cream
	name = "Irish Cream"
	id = "irishcream"
	description = "Whiskey-imbued cream. What else would you expect from the Irish?"
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "oaky, fruity, and smokey whiskey and sweet milk cream"

/datum/reagent/ethanol/manly_dorf
	name = "The Manly Dorf"
	id = "manlydorf"
	description = "Beer and Ale, brought together in a delicious mix. Intended for true men only."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "beer and ale, bitter and malty"

/datum/reagent/ethanol/longislandicedtea
	name = "Long Island Iced Tea"
	id = "longislandicedtea"
	description = "The liquor cabinet, brought together in a delicious mix. Intended for middle-aged alcoholic women only."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 4, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 4
	flavor = "many different alcohols and flavor profiles simultaneously, the tart acidity of lime juice bringing it all together"

/datum/reagent/ethanol/moonshine
	name = "Moonshine"
	id = "moonshine"
	description = "You've really hit rock bottom now... Your liver packed its bags and left last night."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 4, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 4
	flavor = "a sweet, clean, grain-forward alcohol with a strong burn going down that puts hair on ya chest"

/datum/reagent/ethanol/b52
	name = "B-52"
	id = "b52"
	description = "Coffee, Irish Cream, and cognac. You will get bombed."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 4, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 4
	flavor = "layers of robust coffee, sweet Irish cream, and fruity cognac"

/datum/reagent/ethanol/irishcoffee
	name = "Irish Coffee"
	id = "irishcoffee"
	description = "Coffee, and alcohol. More fun than a Mimosa to drink in the morning."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "a warm, spicy, boozy coffee with a creamy-smooth finish"

/datum/reagent/ethanol/margarita
	name = "Margarita"
	id = "margarita"
	description = "On the rocks with salt on the rim. Arriba~!"
	color = "#8CFF8C" // rgb: 140, 255, 140
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "a classic party of lime juice, tequila, and simple sugar"

/datum/reagent/ethanol/black_russian
	name = "Black Russian"
	id = "blackrussian"
	description = "For the lactose-intolerant. Still as classy as a White Russian."
	color = "#360000" // rgb: 54, 0, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "mildly sweet and bitter roasted iced coffee with a clean and smooth kick from the vodka"

/datum/reagent/ethanol/manhattan
	name = "Manhattan"
	id = "manhattan"
	description = "The Detective's undercover drink of choice. He never could stomach gin..."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "a blend of whiskey's warmth and vermouth's herbal sweetness with some vanilla and spice"

/datum/reagent/ethanol/manhattan_proj
	name = "Manhattan Project"
	id = "manhattan_proj"
	description = "A scientist's drink of choice, for pondering ways to blow up the station."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 5
	flavor = "a blend of whiskey's warmth and vermouth's herbal sweetness, some vanilla and spice, and something metallic"

/datum/reagent/ethanol/manhattan_proj/on_mob_life(mob/living/M)
	. = ..()
	if(!.)
		return
	M.druggy = max(M.druggy, 30)

/datum/reagent/ethanol/whiskeysoda
	name = "Whiskey Soda"
	id = "whiskeysoda"
	description = "For the more refined griffon."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "smooth and mild whiskey and sweet bubbly"

/datum/reagent/ethanol/antifreeze
	name = "Anti-freeze"
	id = "antifreeze"
	description = "Ultimate refreshment."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 4, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 4
	adj_temp = 5
	target_temp = 330
	flavor = "smooth cream and the warm kick of vodka, yet cooled by ice. Contradictorily refreshing"

/datum/reagent/ethanol/barefoot
	name = "Barefoot"
	id = "barefoot"
	description = "Barefoot and pregnant."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "something that reminds you of your first love. It's bittersweet, floral, fruity, tangy, very-berry, and dreamily creamy"

/datum/reagent/ethanol/snowwhite
	name = "Snow White"
	id = "snowwhite"
	description = "A cold refreshment."
	color = COLOR_WHITE
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "bitter fermented hops and grains and citrusy limes"

/datum/reagent/ethanol/melonliquor
	name = "Melon Liquor"
	id = "melonliquor"
	description = "A relatively sweet and fruity 46 proof liquor."
	color = "#138808" // rgb: 19, 136, 8
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	flavor = "sweet and fruity blends of different melons with a cucumber and a spirit-forward finish"

/datum/reagent/ethanol/bluecuracao
	name = "Blue Curacao"
	id = "bluecuracao"
	description = "Exotically blue, fruity drink, distilled from oranges."
	color = "#0000CD" // rgb: 0, 0, 205
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "sweet oranges and the subtle, spirit-forward, bitter finish of orange peels"

/datum/reagent/ethanol/suidream
	name = "Sui Dream"
	id = "suidream"
	description = "Comprised of: White soda, blue curacao, melon liquor."
	color = "#00A86B" // rgb: 0, 168, 107
	properties = list(PROPERTY_ALCOHOLIC = 0.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 0.5
	flavor = "a tropical and citrusy melon and orange soda"

/datum/reagent/ethanol/demonsblood
	name = "Demon's Blood"
	id = "demonsblood"
	description = "AHHHH!!!!"
	color = "#820000" // rgb: 130, 0, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "smooth and oaky rum, soda with several complex flavors, and something irony--yeah, that's blood"

/datum/reagent/ethanol/vodkatonic
	name = "Vodka and Tonic"
	id = "vodkatonic"
	description = "For when a gin and tonic isn't russian enough."
	color = "#0064C8" // rgb: 0, 100, 200
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "a hot kick of warm and clean vodka with a hint of sweetness and bitterness from the tonic water"

/datum/reagent/ethanol/ginfizz
	name = "Gin Fizz"
	id = "ginfizz"
	description = "Refreshingly lemony, deliciously dry."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "piny, fruity, and citrusy flavors with a peppery, bubbly kick"

/datum/reagent/ethanol/bahama_mama
	name = "Bahama Mama"
	id = "bahama_mama"
	description = "Tropical cocktail."
	color = "#FF7F3B" // rgb: 255, 127, 59
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "a fruity, rummy tropical dream, like reclining on a beach chair while watching the sun set over the ocean"

/datum/reagent/ethanol/singulo
	name = "Singulo"
	id = "singulo"
	description = "A blue-space beverage!"
	color = "#2E6671" // rgb: 46, 102, 113
	properties = list(PROPERTY_ALCOHOLIC = 5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 5
	flavor = "something like wanting to call the shuttle because Lord Singulo got loose again"

/datum/reagent/ethanol/sbiten
	name = "Sbiten"
	id = "sbiten"
	description = "A spicy vodka! Might be a little hot for the little guys!"
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	adj_temp = 5
	target_temp = 360
	flavor = "a warm kick of vodka and a fiery kick from the hot sauce. The vodka intensifies the heat tremendously"

/datum/reagent/ethanol/devilskiss
	name = "Devil's Kiss"
	id = "devilskiss"
	description = "Creepy time!"
	color = "#A68310" // rgb: 166, 131, 16
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "smooth and sweet tropical rum, robust coffee liquor, and something irony--yeah, that's blood"

/datum/reagent/ethanol/red_mead
	name = "Red Mead"
	id = "red_mead"
	description = "The true Viking's drink! Even though it has a strange red color."
	color = "#C73C00" // rgb: 199, 60, 0
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "floral honey, sweet wine, and--the red color is blood, isn't it? Yeah, it is"

/datum/reagent/ethanol/mead
	name = "Mead"
	id = "mead"
	description = "A Viking's drink, though a cheap one."
	reagent_state = LIQUID
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	nutriment_factor = 1 * FOOD_METABOLISM
	flavor = "floral honey and sweet wine that puts a gentle warmth in your belly"

/datum/reagent/ethanol/iced_beer
	name = "Iced Beer"
	id = "iced_beer"
	description = "A beer that is so cold the air around it freezes."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	adj_temp = -2
	target_temp = 270
	flavor = "cold, refreshing, and bitter fermented hops and grains"

/datum/reagent/ethanol/grog
	name = "Grog"
	id = "grog"
	description = "Watered-down rum, Weyland-Yutani approves!"
	reagent_state = LIQUID
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 0.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 0.5
	flavor = "the slightest suggestion of rum"

/datum/reagent/ethanol/aloe
	name = "Aloe"
	id = "aloe"
	description = "So very, very, very good."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "warm and smooth whiskey, sweet and juicy watermelons, and a silky, dreamy cream finish"

/datum/reagent/ethanol/andalusia
	name = "Andalusia"
	id = "andalusia"
	description = "A nice, strangely named drink."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "warm whiskey, smooth rum, and zesty lime juice"

/datum/reagent/ethanol/alliescocktail
	name = "Allies' Cocktail"
	id = "alliescocktail"
	description = "A drink made from your allies, not as sweet as when made from your enemies."
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "a nonoffending combination of clean and mild vodka and tonic water"

/datum/reagent/ethanol/acid_spit
	name = "Acid Spit"
	id = "acidspit"
	description = "A drink for the daring, can be deadly if incorrectly prepared!"
	reagent_state = LIQUID
	color = "#365000" // rgb: 54, 80, 0
	properties = list(PROPERTY_ALCOHOLIC = 1.5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1.5
	flavor = "spoiled wine and rotten eggs... Ewww. Disgusting"

/datum/reagent/ethanol/amasec
	name = "Amasec"
	id = "amasec"
	description = "Official drink of the Weyland-Yutani Gun-Club!"
	reagent_state = LIQUID
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 2, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 2
	flavor = "dry wine, burning vodka, and gunpowder. There's a war going on in your esophagus and in your belly"

/datum/reagent/ethanol/changelingsting
	name = "Changeling Sting"
	id = "changelingsting"
	description = "You take a tiny sip and feel a burning sensation..."
	color = "#2E6671" // rgb: 46, 102, 113
	properties = list(PROPERTY_ALCOHOLIC = 5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 5
	flavor = "something caustic and suspicious"

/datum/reagent/ethanol/irishcarbomb
	name = "Irish Car Bomb"
	id = "irishcarbomb"
	description = "Mmm, tastes like a chocolate milkshake..."
	color = "#2E6671" // rgb: 46, 102, 113
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "a smooth and creamy chocolate milkshake... Oh, man, that's dangerous"

/datum/reagent/ethanol/syndicatebomb
	name = "Syndicate Bomb"
	id = "syndicatebomb"
	description = "Tastes like terrorism!"
	color = "#2E6671" // rgb: 46, 102, 113
	properties = list(PROPERTY_ALCOHOLIC = 5, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 5
	flavor = "something acrid and suspicious"

/datum/reagent/ethanol/spikedeggnog
	name = "Spiked Eggnog"
	id = "spikedeggnog"
	description = "A rich and sweet alcoholic beverage traditionally consumed around Christmastime."
	color = "#DFD7AF" // rgb: 223, 215, 175
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	flavor = "rich and creamy sweet custard with cinnamon, nutmeg, a subtle touch of vanilla, and a sweet rum finish"

/datum/reagent/ethanol/erikasurprise
	name = "Erika Surprise"
	id = "erikasurprise"
	description = "The surprise is it's green!"
	color = "#2E6671" // rgb: 46, 102, 113
	properties = list(PROPERTY_ALCOHOLIC = 3, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 3
	flavor = "complex flavors from bitter ale, smooth whiskey, and citrusy lime juice, but the banana makes it go down smoothly"

/datum/reagent/ethanol/driestmartini
	name = "Driest Martini"
	id = "driestmartini"
	description = "Only for the experienced. You think you see sand floating in the glass."
	nutriment_factor = 1 * FOOD_METABOLISM
	color = "#2E6671" // rgb: 46, 102, 113
	properties = list(PROPERTY_ALCOHOLIC = 4, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 4
	flavor = "the absolute absence of sweetness after fermentation that makes you obsessively smack your lips and salivate"

/datum/reagent/ethanol/bananahonk
	name = "Banana Mama"
	id = "bananahonk"
	description = "A drink from Clown Heaven."
	nutriment_factor = 1 * REAGENTS_METABOLISM
	color = "#FFFF91" // rgb: 255, 255, 140
	properties = list(PROPERTY_ALCOHOLIC = 4, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 4
	flavor = "the creamiest and sugariest banana shake--HONK!!!"

/datum/reagent/ethanol/silencer
	name = "Silencer"
	id = "silencer"
	description = "A drink from Mime Heaven."
	nutriment_factor = 1 * FOOD_METABOLISM
	color = "#664300" // rgb: 102, 67, 0
	properties = list(PROPERTY_ALCOHOLIC = 4, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 4
	flavor = "... ... ... ... ... .."

/datum/reagent/ethanol/silencer/on_mob_life(mob/living/M)
	. = ..()
	if(!.)
		return
	accumulated_alcohol++
	M.dizziness +=10
	if(accumulated_alcohol >= 55 && accumulated_alcohol <115)
		if(!M.stuttering)
			M.stuttering = 1
		M.stuttering += 10
	else if(accumulated_alcohol >= 115 && prob(33))
		M.confused = max(M.confused+15,15)

/datum/reagent/ethanol/mojito
	name = "Mojito"
	id = "mojito"
	description = "You can almost feel the old fresh winds of Cuba with this one."
	color = "#C0FF00" // rgb: 192, 255, 0
	properties = list(PROPERTY_ALCOHOLIC = 1, PROPERTY_FUELING = 3, PROPERTY_OXIDIZING = 3, PROPERTY_FLOWING = 2)
	boozepwr = 1
	flavor = "fresh, rummy, limey, minty goodness. It makes you wish you had some ceviche and empanadas to go with it"
