/datum/equipment_preset/upp/officer/major/dressed/bug_hunt
	name = "Bug Hunt UPP 173rd Recon Platoon Commander"
	skills = /datum/skills/commander/bug_hunt
	job_title = JOB_CO
	assignment = JOB_UPP_PLATOON_COMMANDER
	manifest_title = JOB_UPP_PLATOON_COMMANDER
	paygrades = list(PAY_SHORT_UO2 = JOB_PLAYTIME_TIER_0)
	role_comm_title = "173/RECON PltCo"
	utility_under = list(/obj/item/clothing/under/marine/veteran/UPP/officer)
	utility_over = list(/obj/item/clothing/suit/storage/marine/faction/UPP/officer, /obj/item/clothing/suit/storage/marine/faction/UPP/kapitan)
	utility_hat = list(/obj/item/clothing/head/uppcap/peaked, /obj/item/clothing/head/ivanberet)
	utility_shoes = list(/obj/item/clothing/shoes/marine/upp/black)
	utility_gloves = list(/obj/item/clothing/gloves/marine/veteran/upp)
	service_under = list(/obj/item/clothing/under/marine/veteran/UPP/service)
	service_over = list(/obj/item/clothing/suit/storage/jacket/marine/upp)

/datum/equipment_preset/upp/officer/major/dressed/bug_hunt/load_rank(mob/living/carbon/human/new_human, client/mob_client)
	if(mob_client?.check_whitelist_status(WHITELIST_COMMANDER_COUNCIL|WHITELIST_COMMANDER_COUNCIL_LEGACY|WHITELIST_COMMANDER_LEADER) && get_desired_status(mob_client.prefs.commander_status, WHITELIST_COUNCIL) == WHITELIST_COUNCIL)
		return PAY_SHORT_UO3
	return ..()

/datum/equipment_preset/upp/officer/kapitan/dressed/bug_hunt
	name = "Bug Hunt UPP 173rd Recon Operations Officer"
	skills = /datum/skills/XO/bug_hunt
	job_title = JOB_XO
	assignment = JOB_UPP_OPERATIONS_OFFICER
	manifest_title = JOB_UPP_OPERATIONS_OFFICER
	paygrades = list(PAY_SHORT_UO1 = JOB_PLAYTIME_TIER_0)
	role_comm_title = "173/RECON Ops"
	utility_under = list(/obj/item/clothing/under/marine/veteran/UPP/officer)
	utility_over = list(/obj/item/clothing/suit/storage/marine/faction/UPP/officer, /obj/item/clothing/suit/storage/marine/faction/UPP/kapitan)
	utility_hat = list(/obj/item/clothing/head/uppcap/peaked, /obj/item/clothing/head/ivanberet)
	utility_shoes = list(/obj/item/clothing/shoes/marine/upp/black)
	utility_gloves = list(/obj/item/clothing/gloves/marine/veteran/upp)
	service_under = list(/obj/item/clothing/under/marine/veteran/UPP/service)
	service_over = list(/obj/item/clothing/suit/storage/jacket/marine/upp)

/datum/equipment_preset/upp/leader/dressed/bug_hunt
	name = "Bug Hunt UPP 173rd Recon Platoon Sergeant"
	skills = /datum/skills/sl_pve/bug_hunt/upp
	job_title = JOB_SQUAD_LEADER
	assignment = JOB_UPP_PLATOON_SERGEANT
	manifest_title = JOB_UPP_PLATOON_SERGEANT
	paygrades = list(PAY_SHORT_UE5 = JOB_PLAYTIME_TIER_0, PAY_SHORT_UE6 = JOB_PLAYTIME_TIER_3)
	role_comm_title = "173/RECON PltSgt"
	utility_under = list(/obj/item/clothing/under/marine/veteran/UPP)
	utility_hat = list(/obj/item/clothing/head/uppcap/beret)
	utility_shoes = list(/obj/item/clothing/shoes/marine/upp)
	utility_gloves = list(/obj/item/clothing/gloves/marine/veteran/upp)

/datum/equipment_preset/upp/leader/dressed/bug_hunt/section
	name = "Bug Hunt UPP 173rd Recon Squad Sergeant"
	skills = /datum/skills/tl_pve/bug_hunt/upp
	job_title = JOB_SQUAD_TEAM_LEADER
	assignment = JOB_UPP_SQUAD_SERGEANT
	manifest_title = JOB_UPP_SQUAD_SERGEANT
	paygrades = list(PAY_SHORT_UE4 = JOB_PLAYTIME_TIER_0, PAY_SHORT_UE5 = JOB_PLAYTIME_TIER_3)
	role_comm_title = "173/RECON SL"

/datum/equipment_preset/upp/medic/dressed/bug_hunt
	name = "Bug Hunt UPP 173rd Recon Sanitar"
	skills = /datum/skills/combat_medic_pve/bug_hunt/upp
	job_title = JOB_SQUAD_MEDIC
	assignment = JOB_UPP_PLATOON_SANITAR
	manifest_title = JOB_UPP_PLATOON_SANITAR
	role_comm_title = "173/RECON PltStr"
	paygrades = list(PAY_SHORT_UE2 = JOB_PLAYTIME_TIER_0, PAY_SHORT_UE3 = JOB_PLAYTIME_TIER_1, PAY_SHORT_UE4 = JOB_PLAYTIME_TIER_3)
	utility_under = list(/obj/item/clothing/under/marine/veteran/UPP/medic)
	utility_hat = list(/obj/item/clothing/head/cmcap/upp)
	utility_shoes = list(/obj/item/clothing/shoes/marine/upp)
	utility_gloves = list(/obj/item/clothing/gloves/marine/veteran/upp)

/datum/equipment_preset/upp/sapper/dressed/bug_hunt
	name = "Bug Hunt UPP 173rd Recon Sapper"
	skills = /datum/skills/rifleman_pve/bug_hunt/upp
	job_title = JOB_SQUAD_ENGI
	assignment = JOB_UPP_SAPPER
	manifest_title = JOB_UPP_SAPPER
	role_comm_title = "173/RECON Sap"
	paygrades = list(PAY_SHORT_UE3 = JOB_PLAYTIME_TIER_0, PAY_SHORT_UE4 = JOB_PLAYTIME_TIER_3)
	utility_under = list(/obj/item/clothing/under/marine/veteran/UPP/engi, /obj/item/clothing/under/marine/veteran/UPP/boiler)
	utility_hat = list(/obj/item/clothing/head/cmcap/upp)
	utility_shoes = list(/obj/item/clothing/shoes/marine/upp)
	utility_gloves = list(/obj/item/clothing/gloves/marine/veteran/upp)

/datum/equipment_preset/upp/tank/dressed/bug_hunt
	name = "Bug Hunt UPP 173rd Recon Vehicle Crewman"
	skills = /datum/skills/tank_crew/bug_hunt
	job_title = JOB_TANK_CREW
	assignment = JOB_UPP_RECON_CREWMAN
	manifest_title = JOB_UPP_RECON_CREWMAN
	role_comm_title = "173/RECON CRMN"
	paygrades = list(PAY_SHORT_UWO = JOB_PLAYTIME_TIER_0, PAY_SHORT_UCWO = 75 HOURS)
	utility_under = list(/obj/item/clothing/under/marine/veteran/UPP, /obj/item/clothing/under/marine/veteran/UPP/boiler)
	utility_hat = list(/obj/item/clothing/head/cmcap/upp)
	utility_shoes = list(/obj/item/clothing/shoes/marine/upp)
	utility_gloves = list(/obj/item/clothing/gloves/marine/veteran/upp)

/datum/equipment_preset/upp/machinegunner/dressed/bug_hunt
	name = "Bug Hunt UPP 173rd Recon Machinegunner"
	skills = /datum/skills/upp/specialist/bug_hunt
	job_title = JOB_SQUAD_SMARTGUN
	assignment = JOB_UPP_MACHINEGUNNER
	manifest_title = JOB_UPP_MACHINEGUNNER
	role_comm_title = "173/RECON MG"
	paygrades = list(PAY_SHORT_UE2 = JOB_PLAYTIME_TIER_0, PAY_SHORT_UE3 = JOB_PLAYTIME_TIER_1, PAY_SHORT_UE4 = JOB_PLAYTIME_TIER_3)
	utility_under = list(/obj/item/clothing/under/marine/veteran/UPP)
	utility_hat = list(/obj/item/clothing/head/cmcap/upp)
	utility_shoes = list(/obj/item/clothing/shoes/marine/upp)
	utility_gloves = list(/obj/item/clothing/gloves/marine/veteran/upp)

/datum/equipment_preset/upp/soldier/dressed/bug_hunt
	name = "Bug Hunt UPP 173rd Recon Trooper"
	skills = /datum/skills/rifleman_pve/bug_hunt/upp
	job_title = JOB_SQUAD_MARINE
	assignment = JOB_UPP_RECON_TROOPER
	manifest_title = JOB_UPP_RECON_TROOPER
	role_comm_title = "173/RECON"
	paygrades = list(PAY_SHORT_UE1 = JOB_PLAYTIME_TIER_0, PAY_SHORT_UE2 = JOB_PLAYTIME_TIER_1, PAY_SHORT_UE3 = JOB_PLAYTIME_TIER_3)
	utility_under = list(/obj/item/clothing/under/marine/veteran/UPP)
	utility_hat = list(/obj/item/clothing/head/cmcap/upp)
	utility_shoes = list(/obj/item/clothing/shoes/marine/upp)
	utility_gloves = list(/obj/item/clothing/gloves/marine/veteran/upp)

/datum/equipment_preset/synth/upp/dressed/bug_hunt
	name = "Bug Hunt UPP 173rd Recon Support Synthetic"
	job_title = JOB_SYNTH
	assignment = JOB_UPP_PLATOON_SYNTHETIC
	manifest_title = JOB_UPP_PLATOON_SYNTHETIC
	role_comm_title = "173/RECON Syn"
	paygrades = list(PAY_SHORT_UWO = JOB_PLAYTIME_TIER_0)
	utility_under = list(/obj/item/clothing/under/marine/veteran/UPP/medic)
	utility_hat = list(/obj/item/clothing/head/cmcap/upp)
	utility_shoes = list(/obj/item/clothing/shoes/marine/upp)
	utility_gloves = list(/obj/item/clothing/gloves/marine/veteran/upp)

/datum/equipment_preset/synth/upp/dressed/bug_hunt/load_rank(mob/living/carbon/human/new_human, client/mob_client)
	if(mob_client?.check_whitelist_status(WHITELIST_SYNTHETIC_COUNCIL|WHITELIST_SYNTHETIC_COUNCIL_LEGACY|WHITELIST_SYNTHETIC_LEADER) && get_desired_status(mob_client.prefs.synth_status, WHITELIST_COUNCIL) == WHITELIST_COUNCIL)
		return PAY_SHORT_UCWO
	return ..()

/datum/equipment_preset/proc/get_bug_hunt_upp_headset()
	if(job_title in list(JOB_CO, JOB_XO, JOB_SQUAD_LEADER, JOB_SQUAD_TEAM_LEADER, JOB_TANK_CREW, JOB_SYNTH))
		return /obj/item/device/radio/headset/distress/UPP/bug_hunt/command
	return /obj/item/device/radio/headset/distress/UPP/bug_hunt

/datum/equipment_preset/proc/load_bug_hunt_upp_cryo(mob/living/carbon/human/new_human)
	var/headset = get_bug_hunt_upp_headset()
	new_human.equip_to_slot_or_del(new /obj/item/storage/backpack/lightpack/upp(new_human), WEAR_BACK)
	new_human.equip_to_slot_or_del(new headset(new_human), WEAR_L_EAR)
	if(!issynth(new_human))
		new_human.nutrition = rand(NUTRITION_VERYLOW, NUTRITION_LOW)

/datum/equipment_preset/upp/officer/major/dressed/bug_hunt/load_gear(mob/living/carbon/human/new_human)
	load_bug_hunt_upp_cryo(new_human)

/datum/equipment_preset/upp/officer/kapitan/dressed/bug_hunt/load_gear(mob/living/carbon/human/new_human)
	load_bug_hunt_upp_cryo(new_human)

/datum/equipment_preset/upp/leader/dressed/bug_hunt/load_gear(mob/living/carbon/human/new_human)
	load_bug_hunt_upp_cryo(new_human)

/datum/equipment_preset/upp/medic/dressed/bug_hunt/load_gear(mob/living/carbon/human/new_human)
	load_bug_hunt_upp_cryo(new_human)

/datum/equipment_preset/upp/sapper/dressed/bug_hunt/load_gear(mob/living/carbon/human/new_human)
	load_bug_hunt_upp_cryo(new_human)

/datum/equipment_preset/upp/tank/dressed/bug_hunt/load_gear(mob/living/carbon/human/new_human)
	load_bug_hunt_upp_cryo(new_human)

/datum/equipment_preset/upp/machinegunner/dressed/bug_hunt/load_gear(mob/living/carbon/human/new_human)
	load_bug_hunt_upp_cryo(new_human)

/datum/equipment_preset/upp/soldier/dressed/bug_hunt/load_gear(mob/living/carbon/human/new_human)
	load_bug_hunt_upp_cryo(new_human)

/datum/equipment_preset/synth/upp/dressed/bug_hunt/load_gear(mob/living/carbon/human/new_human)
	load_bug_hunt_upp_cryo(new_human)
