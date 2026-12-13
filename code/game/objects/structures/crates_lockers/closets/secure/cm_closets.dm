GLOBAL_LIST_EMPTY(co_secure_boxes)

//**********************Marine Gear**************************/

//MARINE COMMAND CLOSET
/obj/structure/closet/secure_closet/commander
	name = "commanding officer's locker"
	req_access = list(ACCESS_MARINE_CO)
	icon_state = "secure_locked_commander"
	icon_closed = "secure_unlocked_commander"
	icon_locked = "secure_locked_commander"
	icon_opened = "secure_open_commander"
	icon_broken = "secure_locked_commander"
	icon_off = "secure_closed_commander"

/obj/structure/closet/secure_closet/commander/Initialize()
	. = ..()
	new /obj/item/storage/backpack/mcommander(src)
	new /obj/item/clothing/glasses/sunglasses(src)
	new /obj/item/clothing/suit/storage/jacket/marine/dress/officer(src)
	new /obj/item/clothing/head/marine/peaked/captain(src)

/obj/structure/closet/secure_closet/securecom
	name = "commanding officer's secure box"
	req_access = list(ACCESS_MARINE_CO)
	desc = "A safe for the Commanding Officer to store any equipment they need to have ready at a moment's notice. There's a note inside saying that whatever was inside it before was moved out."
	icon = 'icons/obj/structures/safes.dmi'
	icon_state = "safe"
	icon_opened = "safe-open"
	icon_closed = "safe"
	icon_locked = "safe"

/obj/structure/closet/secure_closet/securecom/Initialize()
	. = ..()
	new /obj/item/storage/box/kit/honorguard(src)
	new /obj/item/storage/box/kit/honorguard(src)
	GLOB.co_secure_boxes += src

/obj/structure/closet/secure_closet/securecom/Destroy()
	GLOB.co_secure_boxes -= src
	return ..()

/obj/structure/closet/secure_closet/staff_officer
	name = "staff officer's locker"
	req_access = list(ACCESS_MARINE_COMMAND)
	icon_state = "secure_locked_staff"
	icon_closed = "secure_unlocked_staff"
	icon_locked = "secure_locked_staff"
	icon_opened = "secure_open_staff"
	icon_broken = "secure_locked_staff"
	icon_off = "secure_closed_staff"

/obj/structure/closet/secure_closet/staff_officer/gear/Initialize()
	. = ..()
	new /obj/item/clothing/head/beret/cm(src)
	new /obj/item/clothing/head/beret/cm(src)
	new /obj/item/clothing/head/cmcap/bridge(src)
	new /obj/item/clothing/head/cmcap/bridge(src)
	new /obj/item/clothing/under/marine/officer/bridge(src)
	new /obj/item/clothing/under/marine/officer/bridge(src)
	new /obj/item/clothing/shoes/marine(src)
	new /obj/item/clothing/shoes/marine(src)
	new /obj/item/storage/belt/marine(src)
	new /obj/item/storage/belt/marine(src)
	new /obj/item/clothing/under/marine/officer/boiler(src)
	new /obj/item/clothing/under/marine/officer/boiler(src)
	new /obj/item/clothing/gloves/combat(src)
	new /obj/item/clothing/gloves/combat(src)

/obj/structure/closet/secure_closet/staff_officer/armory
	name = "staff officer's armory locker"

/obj/structure/closet/secure_closet/staff_officer/armory/Initialize()
	. = ..()
	new /obj/item/clothing/head/helmet/marine/MP/SO(src)
	new /obj/item/clothing/head/helmet/marine/MP/SO(src)
	new /obj/item/clothing/suit/storage/marine/CIC(src)
	new /obj/item/clothing/suit/storage/marine/CIC(src)
	new /obj/item/device/radio/headset/almayer/mcom(src)
	new /obj/item/clothing/gloves/marine(src)
	new /obj/item/clothing/gloves/marine(src)
	new /obj/item/clothing/shoes/marine/knife(src)
	new /obj/item/clothing/shoes/marine/knife(src)

/obj/structure/closet/secure_closet/staff_officer/armory/m4a1/Initialize()
	. = ..()
	new /obj/item/storage/belt/marine(src)
	new /obj/item/storage/belt/marine(src)

/obj/structure/closet/secure_closet/staff_officer/armory/shotgun/Initialize()
	. = ..()
	new /obj/item/storage/belt/shotgun(src)
	new /obj/item/storage/belt/shotgun(src)
	new /obj/item/storage/large_holster/m37(src)

/obj/structure/closet/secure_closet/staff_officer/intel
	name = "intelligence officer's locker"

/obj/structure/closet/secure_closet/staff_officer/intel/Initialize()
	. = ..()
	new /obj/item/clothing/head/beret/cm(src)
	new /obj/item/clothing/head/beret/cm/tan(src)
	new /obj/item/clothing/head/cmcap/bridge(src)
	new /obj/item/clothing/head/helmet/marine/rto/intel(src)
	new /obj/item/clothing/under/marine/officer/intel(src)
	new /obj/item/clothing/shoes/marine(src)
	new /obj/item/storage/belt/gun/m4a3(src)
	new /obj/item/storage/backpack/marine/satchel/intel(src)
	new /obj/item/clothing/suit/storage/marine/medium/rto/intel(src)
	new /obj/item/storage/pouch/document(src)
	new /obj/item/storage/pouch/document(src)
	new /obj/item/device/motiondetector/intel(src)
	new /obj/item/tool/crowbar(src)
	new /obj/item/clothing/accessory/storage/webbing(src)
	new /obj/item/stack/fulton(src)

/obj/structure/closet/secure_closet/staff_officer/intel/select_gamemode_equipment(gamemode)
	if (SSmapping.configs[GROUND_MAP].environment_traits[MAP_COLD])
		new /obj/item/clothing/mask/rebreather/scarf(src)

/obj/structure/closet/secure_closet/pilot_officer
	name = "pilot officer's locker"
	req_access = list(ACCESS_MARINE_PILOT)
	icon_state = "secure_locked_pilot"
	icon_closed = "secure_unlocked_pilot"
	icon_locked = "secure_locked_pilot"
	icon_opened = "secure_open_pilot"
	icon_broken = "secure_locked_pilot"
	icon_off = "secure_closed_pilot"

/obj/structure/closet/secure_closet/pilot_officer/Initialize()
	. = ..()
	new /obj/item/clothing/head/helmet/marine/pilot(src)
	new /obj/item/clothing/under/marine/officer/pilot(src)
	new /obj/item/clothing/shoes/marine(src)
	new /obj/item/clothing/suit/storage/jacket/marine/pilot/armor(src)
	new /obj/item/storage/belt/gun/m39(src)
	new /obj/item/storage/backpack/marine/satchel(src)
	new /obj/item/clothing/gloves/yellow(src)
	new /obj/item/clothing/glasses/sunglasses(src)

/obj/structure/closet/secure_closet/pilot_officer/select_gamemode_equipment(gamemode)
	if (SSmapping.configs[GROUND_MAP].environment_traits[MAP_COLD])
		new /obj/item/clothing/mask/rebreather/scarf(src)
		new /obj/item/clothing/mask/rebreather/scarf(src)

//**********************Military Police Gear**************************/
/obj/structure/closet/secure_closet/military_police
	name = "military police's locker"
	req_access = list(ACCESS_MARINE_BRIG)
	icon_state = "secure_locked_police"
	icon_closed = "secure_unlocked_police"
	icon_locked = "secure_locked_police"
	icon_opened = "secure_open_police"
	icon_broken = "secure_broken_police"
	icon_off = "secure_closed_police"

/obj/structure/closet/secure_closet/military_police/Initialize()
	. = ..()
	new /obj/item/clothing/head/beret/marine/mp(src)
	new /obj/item/clothing/gloves/black(src)
	new /obj/item/clothing/accessory/storage/holster/armpit(src)
	new /obj/item/clothing/shoes/marine(src)
	new /obj/item/clothing/under/marine/mp(src)
	new /obj/item/clothing/suit/storage/marine/MP(src)
	new /obj/item/storage/belt/security/MP(src)
	new /obj/item/device/flashlight(src)
	new /obj/item/clothing/glasses/sunglasses/sechud(src)
	new /obj/item/device/radio/headset/almayer/mmpo(src)
	new /obj/item/weapon/gun/energy/taser(src)
	new /obj/item/weapon/baton(src)
	new /obj/item/device/flash(src)
	new /obj/item/restraint/handcuffs(src)
	new /obj/item/reagent_container/spray/pepper(src)
	new /obj/item/storage/pouch/general/medium(src)
	if(prob(50))
		new /obj/item/storage/backpack/security(src)
	else
		new /obj/item/storage/backpack/satchel/sec(src)

/obj/structure/closet/secure_closet/warrant_officer
	name = "chief MP's locker"
	req_access = list(ACCESS_MARINE_ARMORY)
	icon_state = "secure_locked_warrant"
	icon_closed = "secure_unlocked_warrant"
	icon_locked = "secure_locked_warrant"
	icon_opened = "secure_open_warrant"
	icon_broken = "secure_locked_warrant"
	icon_off = "secure_closed_warrant"

/obj/structure/closet/secure_closet/warrant_officer/Initialize()
	. = ..()
	new /obj/item/clothing/head/beret/marine/mp/cmp(src)
	new /obj/item/clothing/accessory/storage/holster/armpit(src)
	new /obj/item/clothing/shoes/marine(src)
	new /obj/item/clothing/under/marine/officer/warrant(src)
	new /obj/item/clothing/suit/storage/marine/MP/WO(src)
	new /obj/item/storage/belt/security/MP(src)
	new /obj/item/device/flashlight(src)
	new /obj/item/clothing/glasses/sunglasses/sechud(src)
	new /obj/item/device/radio/headset/almayer/mcom/cmp(src)
	new /obj/item/weapon/gun/energy/taser(src)
	new /obj/item/weapon/baton(src)
	new /obj/item/storage/backpack/security (src)
	new /obj/item/storage/backpack/satchel/sec(src)
	new /obj/item/device/flash(src)
	new /obj/item/reagent_container/spray/pepper(src)
	new /obj/item/restraint/handcuffs(src)
	new /obj/item/storage/pouch/general/large(src)

/obj/structure/closet/secure_closet/military_officer_spare
	name = "extra equipment locker"
	req_access = list(ACCESS_MARINE_BRIG)
	icon_state = "secure_locked_warrant"
	icon_closed = "secure_unlocked_warrant"
	icon_locked = "secure_locked_warrant"
	icon_opened = "secure_open_warrant"
	icon_broken = "secure_locked_warrant"
	icon_off = "secure_closed_warrant"

/obj/structure/closet/secure_closet/military_officer_spare/Initialize()
	. = ..()
	new /obj/item/clothing/accessory/storage/holster/armpit(src)
	new /obj/item/storage/backpack/security(src)
	new /obj/item/clothing/shoes/marine(src)
	new /obj/item/clothing/under/marine/mp(src)
	new /obj/item/clothing/suit/storage/marine/MP(src)
	new /obj/item/clothing/head/helmet/riot(src)
	new /obj/item/device/flashlight(src)
	new /obj/item/clothing/glasses/sunglasses(src)
	new /obj/item/device/radio/headset/almayer/mmpo(src)
	new /obj/item/clothing/gloves/black(src)
	new /obj/item/device/radio/headset/almayer/mmpo(src)
	new /obj/item/clothing/accessory/storage/holster/waist(src)

//ALMAYER MEDICAL CLOSET
/obj/structure/closet/secure_closet/medical_doctor
	name = "medical doctor's locker"
	req_access = list(ACCESS_MARINE_MEDBAY)
	icon_state = "secure_locked_medical"
	icon_closed = "secure_unlocked_medical"
	icon_locked = "secure_locked_medical"
	icon_opened = "secure_open_medical"
	icon_broken = "secure_broken_medical"
	icon_off = "secure_closed_medical"

/obj/structure/closet/secure_closet/medical_doctor/Initialize()
	. = ..()
	new /obj/item/storage/backpack/marine/satchel(src)
	if(!is_ground_level(z))
		new /obj/item/device/radio/headset/almayer/doc(src)
	new /obj/item/clothing/under/rank/medical(src)
	new /obj/item/clothing/suit/storage/labcoat(src)
	new /obj/item/clothing/suit/storage/labcoat/short(src)
	new /obj/item/clothing/suit/storage/labcoat/long(src)
	new /obj/item/clothing/shoes/white(src)
	new /obj/item/clothing/mask/breath(src)
	new /obj/item/clothing/mask/surgical(src)
	new /obj/item/clothing/glasses/hud/health(src)
	new /obj/item/storage/pouch/medical(src)
	new /obj/item/storage/pouch/syringe(src)
	new /obj/item/storage/pouch/medkit(src)
	new /obj/item/storage/pouch/chem(src)

/obj/structure/closet/secure_closet/medical_doctor/select_gamemode_equipment(gamemode)
	if (SSmapping.configs[GROUND_MAP].environment_traits[MAP_COLD])
		new /obj/item/clothing/suit/storage/snow_suit/doctor(src)
		new /obj/item/clothing/mask/rebreather/scarf(src)

/obj/structure/closet/secure_closet/hydroresearch
	name = "Hydroponics Research Locker"
	req_access = list(ACCESS_MARINE_RESEARCH)
	icon_state = "secure_locked_medical_white"
	icon_closed = "secure_unlocked_medical_white"
	icon_locked = "secure_locked_medical_white"
	icon_opened = "secure_open_medical_white"
	icon_broken = "secure_closed_medical_white"
	icon_off = "secure_closed_medical_white"

/obj/structure/closet/secure_closet/hydroresearch/Initialize()
	. = ..()
	new /obj/item/reagent_container/spray/hydro(src)
	new /obj/item/reagent_container/spray/hydro(src)
	new /obj/item/reagent_container/spray/hydro(src)
	new /obj/item/storage/box/botanydisk(src)
	new /obj/item/storage/box/botanydisk(src)
	new /obj/item/storage/bag/plants(src)
	new /obj/item/storage/bag/plants(src)
	new /obj/item/device/analyzer/plant_analyzer(src)
	new /obj/item/device/analyzer/plant_analyzer(src)
	new /obj/item/tool/minihoe(src)
	new /obj/item/tool/wirecutters/clippers(src)
	new /obj/item/tool/hatchet(src)
	new /obj/item/tool/shovel/spade(src)
	new /obj/item/reagent_container/glass/bucket(src)

//ALAMAYER CARGO CLOSET
/obj/structure/closet/secure_closet/req_officer
	name = "\improper RO's Locker"
	req_access = list(ACCESS_MARINE_RO)
	icon_state = "secure_locked_cargo"
	icon_closed = "secure_unlocked_cargo"
	icon_locked = "secure_locked_cargo"
	icon_opened = "secure_open_cargo"
	icon_broken = "secure_broken_cargo"
	icon_off = "secure_off_cargo"

/obj/structure/closet/secure_closet/req_officer/Initialize()
	. = ..()
	new /obj/item/device/radio/headset/almayer/mcom/qm(src)
	new /obj/item/clothing/under/rank/qm_suit(src)
	new /obj/item/clothing/shoes/marine(src)
	new /obj/item/storage/belt/marine(src)
	new /obj/item/clothing/head/cmcap/req(src)
	new /obj/item/device/flashlight(src)
	new /obj/item/storage/backpack/marine/satchel(src)

/obj/structure/closet/secure_closet/cargotech
	name = "Cargo Technician's Locker"
	req_access = list(ACCESS_MARINE_CARGO)
	icon_state = "secure_locked_cargo"
	icon_closed = "secure_unlocked_cargo"
	icon_locked = "secure_locked_cargo"
	icon_opened = "secure_open_cargo"
	icon_broken = "secure_broken_cargo"
	icon_off = "secure_off_cargo"

/obj/structure/closet/secure_closet/cargotech/Initialize()
	. = ..()
	new /obj/item/clothing/under/rank/cargotech(src)
	new /obj/item/clothing/shoes/marine(src)
	new /obj/item/device/encryptionkey/req(src)
	new /obj/item/clothing/gloves/yellow(src)
	new /obj/item/clothing/head/beanie(src)
	new /obj/item/device/flashlight(src)
	new /obj/item/storage/backpack/marine/satchel(src)
	return

/obj/structure/closet/secure_closet/sea
	name = "\improper SEA's Locker"
	req_access = list(ACCESS_MARINE_SEA)
	icon_state = "secure_locked_commander"
	icon_closed = "secure_unlocked_commander"
	icon_locked = "secure_locked_commander"
	icon_opened = "secure_open_commander"
	icon_broken = "secure_locked_commander"
	icon_off = "secure_closed_commander"

/obj/structure/closet/secure_closet/sea/Initialize()
	. = ..()
	new /obj/item/clothing/accessory/device/whistle(src)
	new /obj/item/device/binoculars/range(src)
	new /obj/item/clothing/suit/armor/bulletproof/badge(src)
	new /obj/item/clothing/under/marine/officer/bridge(src)
	new /obj/item/clothing/shoes/dress(src)
	new /obj/item/storage/backpack/marine/satchel(src)

/obj/structure/closet/secure_closet/cmdcabinet
	name = "heavyduty wall cabinet"
	desc = "A bulletproof cabinet containing whatever important goodies to justify locking it inside."
	req_one_access = list(ACCESS_MARINE_SENIOR)
	density = FALSE
	store_mobs = FALSE
	icon_state = "secure_locked_cmdcabinet"
	icon_closed = "secure_unlocked_cmdcabinet"
	icon_locked = "secure_locked_cmdcabinet"
	icon_opened = "secure_open_cmdcabinet"
	icon_broken = "secure_locked_cmdcabinet"
	icon_off = "secure_unlocked_cmdcabinet"
	wall_mounted = TRUE

/obj/structure/closet/secure_closet/forecon_uniform
	name = "FORECON uniform locker"
	desc = "A locker containing spare Force Recon uniforms and combat boots."
	icon_state = "secure"
	locked = FALSE
	storage_capacity = 40

/obj/structure/closet/secure_closet/forecon_uniform/Initialize()
	. = ..()
	if(SSticker.bug_hunt_platoon == FACTION_UPP)
		name = "173rd Recon uniform locker"
		desc = "A locker containing spare fatigues and combat boots for the UPP's 173rd Airborne Reconnaissance."
		for(var/i in 1 to 8)
			new /obj/item/clothing/under/marine/veteran/UPP(src)
			new /obj/item/clothing/shoes/marine/upp(src)
		return
	for(var/i in 1 to 8)
		var/obj/item/clothing/under/marine/uniform = new(src)
		uniform.add_forecon_patches()
		new /obj/item/clothing/shoes/marine(src)

/obj/structure/closet/secure_closet/cmdcabinet/marine
	name = "command tablet cabinet"
	desc = "A bulletproof cabinet containing the command tablet for usage by the CO and XO. Opens only to them and department heads."
	req_one_access = list(ACCESS_MARINE_SENIOR)
	var/headset_type = /obj/item/device/radio/headset/almayer/mcom/spare

/obj/structure/closet/secure_closet/cmdcabinet/marine/Initialize()
	. = ..()
	if(SSticker.bug_hunt_platoon == FACTION_UPP)
		new /obj/item/device/radio/headset/distress/UPP/bug_hunt/command(src)
		var/obj/item/device/cotablet/upp/tablet = new(src)
		tablet.req_access = list(ACCESS_MARINE_SENIOR)
	else
		new headset_type(src)
		new /obj/item/device/cotablet(src)
	for(var/i in 1 to 3)
		var/obj/item/device/radio/marine/command/radio = new(src)
		if(SSticker.bug_hunt_platoon == FACTION_UPP)
			radio.set_frequency(UPP_CMD_FREQ)

/obj/structure/closet/secure_closet/cmdcabinet/comms_mp
	name = "communications cabinet"
	desc = "A bulletproof cabinet containing communications equipment."
	req_one_access = list(ACCESS_MARINE_BRIG)

/obj/structure/closet/secure_closet/cmdcabinet/comms_mp/Initialize()
	. = ..()
	new /obj/item/device/radio(src)
	new /obj/item/device/radio/listening_bug/radio_linked/mp(src)
	new /obj/item/device/radio/listening_bug/radio_linked/mp(src)
	new /obj/item/device/motion_sensor/mp(src)
	new /obj/item/device/motion_sensor/mp(src)
	new /obj/item/device/motion_sensor/mp(src)

/obj/structure/closet/secure_closet/cmdcabinet/comms_cl
	name = "communications cabinet"
	desc = "A bulletproof cabinet containing communications equipment."
	req_one_access = list(ACCESS_WY_EXEC, ACCESS_WY_SECURITY)

/obj/structure/closet/secure_closet/cmdcabinet/comms_cl/Initialize()
	. = ..()
	new /obj/item/device/radio(src)
	new /obj/item/device/radio/listening_bug/radio_linked/wy(src)
	new /obj/item/device/radio/listening_bug/radio_linked/wy(src)
	new /obj/item/device/motion_sensor/wy(src)
