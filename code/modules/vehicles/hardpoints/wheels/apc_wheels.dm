/obj/item/hardpoint/locomotion/apc_wheels
	name = "\improper APC Wheels"
	desc = "Integral to the movement of the APC."
	icon = 'icons/obj/vehicles/hardpoints/apc.dmi'

	damage_multiplier = 0.15

	icon_state = "tires"
	disp_icon = "apc"
	disp_icon_state = "wheels"

	health = 500

	move_delay = VEHICLE_SPEED_SUPERFAST
	move_max_momentum = 2
	move_momentum_build_factor = 1.5
	move_turn_momentum_loss_factor = 0.5

/obj/item/hardpoint/locomotion/apc_wheels/pmc
	icon_state = "tires_wy"
	disp_icon_state = "wheels_wy"

/obj/item/hardpoint/locomotion/apc_wheels/upp
	name = "\improper ZSL-68 Wheels"
	icon = 'icons/obj/vehicles/hardpoints/uppapc.dmi'
	icon_state = "upp_tires"
	disp_icon = "uppapc"
	damage_multiplier = 0.2
	health = 1650

	move_delay = VEHICLE_SPEED_VERYFAST
