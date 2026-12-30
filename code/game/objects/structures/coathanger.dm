/obj/structure/coatrack
	name = "coat rack"
	desc = "Rack that holds coats."
	icon = 'icons/obj/structures/props/furniture/misc.dmi'
	icon_state = "coatrack0"
	var/obj/item/clothing/suit/coat
	var/list/allowed = list(/obj/item/clothing/suit/storage/labcoat, /obj/item/clothing/suit/storage/CMB/trenchcoat, /obj/item/clothing/suit/storage/bomber, /obj/item/clothing/suit/storage/bomber/alt)

/obj/structure/coatrack/attack_hand(mob/user as mob)
	if(coat)
		user.visible_message("[user] takes [coat] off \the [src].", "You take [coat] off the \the [src].")
		if(!user.put_in_active_hand(coat))
			coat.forceMove(get_turf(user))
		coat = null
		update_icon()

/obj/structure/coatrack/attackby(obj/item/attacking_object as obj, mob/user as mob)
	var/can_hang = 0
	for (var/thing in allowed)
		if(istype(attacking_object,thing))
			can_hang = 1
	if (can_hang && !coat)
		user.visible_message("[user] hangs [attacking_object] on \the [src].", "You hang [attacking_object] on the \the [src].")
		coat = attacking_object
		user.drop_held_item(src)
		coat.forceMove(src)
		update_icon()
	else
		to_chat(user, SPAN_NOTICE("You cannot hang [attacking_object] on \the [src]."))
		return ..()

/obj/structure/coatrack/Crossed(atom/movable/AM)
	..()
	if(!coat)
		for(var/T in allowed)
			if(istype(AM,T))
				src.visible_message("[AM] lands on \the [src].")
				coat = AM
				coat.forceMove(src)
				update_icon()
				break


/obj/structure/coatrack/update_icon()
	overlays.Cut()
	if(istype(coat, /obj/item/clothing/suit/storage/labcoat))
		overlays += image(icon, icon_state = "coat_lab")
	if(istype(coat, /obj/item/clothing/suit/storage/CMB/trenchcoat/brown))
		overlays += image(icon, icon_state = "coat_det")
