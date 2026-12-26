/datum/tech/arc
	name = "M540-B Armored Recon Carrier"
	desc = "Purchase an M540-B Armored Recon Carrier, specialized in assisting groundside command. Able to be driven by Squad Leaders, Chief Engineers, Intelligence Officers, Auxiliary Support Officers, Staff Officers, Executive Officers, and Commanding Officers."
	icon_state = "arc"

	required_points = 5

	tier = /datum/tier/one

	announce_name = "M540-B ARC ACQUIRED"
	announce_message = "An M540-B Armored Recon Carrier has been authorized and will be delivered in the vehicle bay."

	flags = TREE_FLAG_MARINE

	// ARC component crate for Forward Base instead of the entire vehicle
	var/supply_pack_type


/datum/tech/arc/can_unlock(mob/unlocking_mob)
	. = ..()
	if(!.)
		return FALSE

	var/obj/structure/machinery/cm_vending/gear/vehicle_crew/gearcomp = GLOB.VehicleGearConsole

	if(gearcomp?.selected_vehicle == "TANK")
		to_chat(unlocking_mob, SPAN_WARNING ("A vehicle has already been selected for this operation."))
		return FALSE

	return TRUE


/datum/tech/arc/on_unlock()
	. = ..()

	if(supply_pack_type)
		var/datum/supply_order/new_order = new()
		new_order.ordernum = GLOB.supply_controller.ordernum++
		new_order.objects = list(GLOB.supply_packs_datums[supply_pack_type])
		new_order.orderedby = MAIN_AI_SYSTEM
		new_order.approvedby = MAIN_AI_SYSTEM
		GLOB.supply_controller.shoppinglist += new_order
		return TRUE

	var/obj/structure/machinery/computer/supply/asrs/vehicle/comp = GLOB.VehicleElevatorConsole
	var/obj/structure/machinery/cm_vending/gear/vehicle_crew/gearcomp = GLOB.VehicleGearConsole

	if(!comp || !gearcomp)
		return FALSE

	comp.spent = FALSE
	QDEL_NULL_LIST(comp.vehicles)
	comp.vehicles = list(
		new /datum/vehicle_order/arc()
	)
	comp.allowed_roles = list(JOB_SYNTH, JOB_SEA, JOB_SO, JOB_XO, JOB_CO, JOB_GENERAL, JOB_AUXILIARY_OFFICER, JOB_INTEL, JOB_CHIEF_ENGINEER, JOB_SQUAD_LEADER)
	comp.req_access = list(ACCESS_MARINE_COMMAND)
	comp.req_one_access = list()
	comp.spent = FALSE

	gearcomp.req_access = list(ACCESS_MARINE_COMMAND)
	gearcomp.req_one_access = list()
	gearcomp.vendor_role = list()
	gearcomp.selected_vehicle = "ARC"
	gearcomp.available_categories = VEHICLE_ALL_AVAILABLE

	return TRUE
