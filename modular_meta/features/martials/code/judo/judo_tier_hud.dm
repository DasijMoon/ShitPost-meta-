/obj/screen/judo_tier_hud
	icon = 'icons/hud/style_meter.dmi'
	icon_state = "style_0"
	screen_loc = "CENTER,BOTTOM"
	layer = 20
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/judo_tier_hud/proc/update_tier(new_tier)
	switch(new_tier)
		if(0)
			icon_state = "style_0"
		if(1)
			icon_state = "style_1"
		if(2)
			icon_state = "style_2"
		if(3)
			icon_state = "style_3"
		else
			icon_state = "style_0"
