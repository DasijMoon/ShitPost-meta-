#define THROW_COMBO "GD"
#define SPIN_COMBO "GGD"
#define WHIRL_COMBO "GEGE"

#define GROUND_COMBO "GG"
#define KNEE_STRIKE_COMBO "GD"
#define KNEE_BAR_COMBO "GH"
#define FISTING_COMBO "GEGH"

#define GB_SEG_1 "EDEG"
#define GB_SEG_2 "DDGE"
#define GB_SEG_3 "DDGH"

/datum/martial_art/judo
	name = "corporate judo"
	id = "corporate judo"
	help_verb = "Remember the basics of judo"
	smashes_tables = FALSE
	display_combos = TRUE
	max_streak_length = 10
	combo_timer = 5 SECONDS
	grab_escape_chance_modifier = -10

/datum/martial_art/judo/activate_style(mob/living/new_holder)
	. = ..()
	new_holder.AddComponent(/datum/component/judo_state)
	RegisterSignal(holder, COMSIG_MOB_EQUIPPED_ITEM, PROC_REF(check_baton))
	for(var/obj/item/item in new_holder.held_items)
		check_baton(equipped_item = item, slot = ITEM_SLOT_HANDS)
	to_chat(new_holder, span_userdanger("The nanites of this belt grant you mastery of corporate judo!"))

/datum/martial_art/judo/deactivate_style(mob/living/remove_from)
	var/datum/component/judo_state/state = remove_from.GetComponent(/datum/component/judo_state)
	if(state)
		state.reset()
		qdel(state)
	UnregisterSignal(holder, COMSIG_MOB_EQUIPPED_ITEM)
	to_chat(remove_from, span_userdanger("You are forgetting the mastery of corporate judo..."))
	return ..()

/datum/martial_art/judo/proc/check_baton(datum/source, obj/item/equipped_item, slot)
	SIGNAL_HANDLER
	if(!istype(equipped_item, /obj/item/melee/baton))
		return
	if(slot != ITEM_SLOT_HANDS)
		return
	to_chat(holder, span_warning("Your hands are rejecting the [equipped_item] against your will!"))
	holder.dropItemToGround(equipped_item)

// ==================== ИНТЕНТЫ ====================

/datum/martial_art/judo/harm_act(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return MARTIAL_ATTACK_FAIL

	if(state.grabbed_mob == defender)
		if(state.has_twisted)
			to_chat(attacker, span_warning("Already twisted [defender]!"))
			return FALSE
		return twist(attacker, defender)

	// Сбиваем с ног если стаггеред
	if(defender.has_status_effect(/datum/status_effect/staggered) && attacker.body_position == LYING_DOWN)
		defender.Knockdown(3 SECONDS)
		defender.apply_damage(10, BRUTE)
		defender.remove_status_effect(/datum/status_effect/staggered)
		to_chat(attacker, span_danger("You take down [defender]!"))
		reset_streak()
		return MARTIAL_ATTACK_SUCCESS

	if(defender.check_block(attacker, 10, attacker.name, UNARMED_ATTACK))
		return MARTIAL_ATTACK_FAIL

	add_to_streak("H", defender)
	if(check_streak(attacker, defender))
		return MARTIAL_ATTACK_SUCCESS

	attacker.do_attack_animation(defender)
	var/picked_hit_type = pick("robust", "strike", "punch")
	var/bonus_damage = 12
	defender.apply_damage(bonus_damage, BRUTE)
	playsound(defender, 'sound/effects/hit_punch.ogg', 50, TRUE, -1)
	defender.visible_message(
		span_danger("[attacker] [picked_hit_type]ed [defender]!"),
		span_userdanger("You're [picked_hit_type]ed by [attacker]!"),
		span_hear("You hear a sickening sound of flesh hitting flesh!"),
		COMBAT_MESSAGE_RANGE,
		attacker,
	)
	to_chat(attacker, span_danger("You [picked_hit_type] [defender]!"))
	log_combat(attacker, defender, "attacked ([picked_hit_type]'d)(judo)")
	return MARTIAL_ATTACK_SUCCESS

/datum/martial_art/judo/disarm_act(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return MARTIAL_ATTACK_FAIL

	add_to_streak("D", defender)
	if(check_streak(attacker, defender))
		return MARTIAL_ATTACK_SUCCESS

	if(defender.check_block(attacker, 0, attacker.name, UNARMED_ATTACK))
		return MARTIAL_ATTACK_FAIL

	if(attacker == defender)
		return MARTIAL_ATTACK_FAIL

	return MARTIAL_ATTACK_INVALID

/datum/martial_art/judo/grab_act(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return MARTIAL_ATTACK_FAIL

	if(attacker == defender)
		return MARTIAL_ATTACK_INVALID

	if(defender.check_block(attacker, 0, attacker.name, UNARMED_ATTACK))
		return MARTIAL_ATTACK_FAIL

	add_to_streak("G", defender)
	if(check_streak(attacker, defender))
		return MARTIAL_ATTACK_SUCCESS

	if(state.grabbed_mob)
		return MARTIAL_ATTACK_INVALID

	// ПАРТЕР (оба лежат)
	if(attacker.body_position == LYING_DOWN && defender.body_position == LYING_DOWN)
		defender.apply_damage(5, STAMINA)
		return MARTIAL_ATTACK_SUCCESS

	// АТАКУЮЩИЙ ЛЕЖИТ, ЦЕЛЬ СТОИТ
	if(attacker.body_position == LYING_DOWN)
		if(defender.has_status_effect(/datum/status_effect/staggered))
			defender.Knockdown(3 SECONDS)
			defender.remove_status_effect(/datum/status_effect/staggered)
			to_chat(attacker, span_danger("You drag [defender] down to the ground!"))
			reset_streak()
			return MARTIAL_ATTACK_SUCCESS
		else
			// Первый клик вешает стаггер
			defender.apply_status_effect(/datum/status_effect/staggered)
			to_chat(attacker, span_warning("You stagger [defender]! Any attack will bring them down."))
			return MARTIAL_ATTACK_SUCCESS

	return MARTIAL_ATTACK_INVALID

/datum/martial_art/judo/help_act(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return MARTIAL_ATTACK_FAIL

	add_to_streak("E", defender)
	if(check_streak(attacker, defender))
		return MARTIAL_ATTACK_SUCCESS

	if(defender.body_position == LYING_DOWN)
		defender.Stun(0.5 SECONDS)
		return MARTIAL_ATTACK_SUCCESS

	attacker.changeNext_move(CLICK_CD_MELEE / 4)
	return MARTIAL_ATTACK_SUCCESS

// ==================== ПРОВЕРКА КОМБО ====================

/datum/martial_art/judo/proc/check_streak(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return FALSE

	// === GOLDEN BLAST ===
	if(findtext(streak, GB_SEG_3))
		if(state.get_tier() >= 2)
			reset_streak()
			return golden_blast_3(attacker, defender)
		else
			reset_streak()
			return FALSE

	if(findtext(streak, GB_SEG_2))
		if(state.get_tier() >= 1)
			reset_streak()
			return golden_blast_2(attacker, defender)
		else
			reset_streak()
			return FALSE

	if(findtext(streak, GB_SEG_1))
		reset_streak()
		return golden_blast_1(attacker, defender)

	// === СТОЙКА ===
	if(attacker.body_position == STANDING_UP)
		if(streak == WHIRL_COMBO)
			if(state.get_tier() >= 2)
				reset_streak()
				return whirl(attacker, defender)
			else
				reset_streak()
				return FALSE

		if(streak == SPIN_COMBO)
			if(state.get_tier() >= 1)
				reset_streak()
				return Throw2(attacker, defender)
			else
				reset_streak()
				return FALSE

		if(streak == THROW_COMBO)
			reset_streak()
			return Throw(attacker, defender)

	// === ПАРТЕР ===
	if(attacker.body_position == LYING_DOWN && defender.body_position == LYING_DOWN)
		if(streak == FISTING_COMBO)
			if(state.get_tier() >= 2)
				reset_streak()
				return fisting(attacker, defender)
			else
				reset_streak()
				return FALSE

		if(streak == "GD")
			if(state.get_tier() >= 1)
				reset_streak()
				return knee_strike(attacker, defender)
			else
				reset_streak()
				return FALSE

		if(streak == "GH")
			if(state.get_tier() >= 1)
				reset_streak()
				return kneebar(attacker, defender)
			else
				reset_streak()
				return FALSE

		if(streak == "GG")
			reset_streak()
			return ground(attacker, defender)

	return FALSE

// ==================== GOLDEN BLAST ЭФФЕКТЫ ====================

/datum/martial_art/judo/proc/golden_blast_1(mob/living/attacker, mob/living/defender)
	defender.Stun(3 SECONDS)
	defender.apply_damage(20, STAMINA)
	to_chat(attacker, span_notice("GB1: control initiated"))
	do_sparks(5, FALSE, defender)
	defender.SpinAnimation(10, 1)
	defender.set_confusion(7 SECONDS)
	log_combat(attacker, defender, "golden blast1 ([src])")

	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	state.set_tier(1)
	state.refresh_timer(attacker, src)
	return TRUE

/datum/martial_art/judo/proc/golden_blast_2(mob/living/attacker, mob/living/defender)
	defender.Paralyze(3 SECONDS)
	defender.apply_damage(35, STAMINA)
	to_chat(attacker, span_notice("GB2: control intensified"))
	do_sparks(5, FALSE, defender)
	defender.SpinAnimation(10, 1)
	defender.set_confusion(7 SECONDS)
	log_combat(attacker, defender, "golden blast2 ([src])")

	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	state.set_tier(2)
	state.refresh_timer(attacker, src)
	return TRUE

/datum/martial_art/judo/proc/golden_blast_3(mob/living/attacker, mob/living/defender)
	defender.apply_damage(150, STAMINA)
	do_sparks(5, FALSE, defender)
	defender.SpinAnimation(10, 1)
	defender.Knockdown(30 SECONDS)
	defender.set_confusion(30 SECONDS)
	to_chat(attacker, span_notice("GB3: finisher"))
	attacker.say("GOLDEN BLAST!")
	log_combat(attacker, defender, "golden blast3 ([src])")

	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	state.set_tier(3)
	state.refresh_timer(attacker, src)
	return TRUE

// ==================== СТОЙКА ====================

/datum/martial_art/judo/proc/Throw(mob/living/attacker, mob/living/defender)
	if(defender.body_position != STANDING_UP)
		return FALSE

	var/turf/behind_attacker = get_step(attacker, turn(attacker.dir, 180))
	var/turf/target_turf = defender.loc
	var/has_obstacle = FALSE
	if(behind_attacker)
		for(var/atom/A in behind_attacker)
			if(A.density)
				has_obstacle = TRUE
				break
		if(behind_attacker.density)
			has_obstacle = TRUE
	if(!has_obstacle && behind_attacker)
		target_turf = behind_attacker

	attacker.do_attack_animation(defender)
	playsound(attacker, 'sound/items/weapons/slam.ogg', 50, TRUE, -1)
	playsound(attacker, 'sound/items/style/combo_dull1.ogg', 50, TRUE, -1)

	if(target_turf != defender.loc)
		defender.forceMove(target_turf)
		defender.SpinAnimation(10, 1)
		defender.dir = turn(defender.dir, 180)

	defender.Knockdown(5 SECONDS)
	log_combat(attacker, defender, "slammed (Judo)")

	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return FALSE
	state.set_tier(1)
	state.refresh_timer(attacker, src)
	return TRUE

/datum/martial_art/judo/proc/Throw2(mob/living/attacker, mob/living/defender)
	if(defender.body_position != LYING_DOWN)
		var/turf/behind_attacker = get_step(attacker, turn(attacker.dir, 180))
		var/turf/target_turf = defender.loc
		var/has_obstacle = FALSE
		if(behind_attacker)
			for(var/atom/A in behind_attacker)
				if(A.density)
					has_obstacle = TRUE
					break
			if(behind_attacker.density)
				has_obstacle = TRUE
		if(!has_obstacle && behind_attacker)
			target_turf = behind_attacker

		attacker.do_attack_animation(defender)
		playsound(attacker, 'sound/items/weapons/slam.ogg', 50, TRUE, -1)
		playsound(attacker, 'sound/items/style/combo_cool3.ogg', 50, TRUE, -1)

		if(target_turf != defender.loc)
			defender.forceMove(target_turf)
			defender.SpinAnimation(10, 1)
			defender.dir = turn(defender.dir, 180)
			defender.apply_damage(15, OXY)

		defender.Paralyze(7 SECONDS)
		defender.Knockdown(7 SECONDS)
		log_combat(attacker, defender, "slammed T2 (Judo)")

		var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
		if(!state)
			return FALSE
		state.set_tier(2)
		state.refresh_timer(attacker, src)
		return TRUE

	else
		attacker.do_attack_animation(defender)
		playsound(attacker, 'sound/items/weapons/slam.ogg', 50, TRUE, -1)
		playsound(attacker, 'sound/items/style/combo_cool3.ogg', 50, TRUE, -1)

		defender.SpinAnimation(10, 1)
		defender.dir = turn(defender.dir, 180)

		defender.apply_damage(30, STAMINA)
		defender.Paralyze(7 SECONDS)
		defender.Knockdown(7 SECONDS)
		log_combat(attacker, defender, "T2 ground strike (Judo)")

		var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
		if(!state)
			return FALSE
		state.set_tier(2)
		state.refresh_timer(attacker, src)
		return TRUE

/datum/martial_art/judo/proc/whirl(mob/living/attacker, mob/living/defender)
	if(attacker.body_position != STANDING_UP)
		return FALSE

	attacker.visible_message(span_danger("[attacker] grabs [defender] and starts spinning!"), \
	span_userdanger("[attacker] spins you!"), span_hear("You hear the sound of swirling air!"), null, attacker)
	to_chat(attacker, span_danger("You whirl [defender]!"))
	attacker.emote("scream")

	attacker.start_pulling(defender)
	defender.Stun(3 SECONDS)

	for (var/i in 1 to 8)
		if (QDELETED(attacker) || QDELETED(defender) || get_dist(attacker, defender) > 1)
			to_chat(attacker, span_warning("You loose [defender]!"))
			attacker.stop_pulling()
			return FALSE

		attacker.setDir(turn(attacker.dir, 90))
		var/turf/T = get_step(attacker, attacker.dir)
		var/turf/S = defender.loc
		var/direction = get_dir(defender, attacker)

		if ((S && isturf(S) && S.Exit(defender, direction)) && (T && isturf(T) && T.Enter(attacker)))
			defender.forceMove(T)
			defender.setDir(direction)

		sleep(0.4)

	if (attacker && defender)
		attacker.stop_pulling()
		defender.forceMove(attacker.loc)
		attacker.visible_message(span_danger("[attacker] throws [defender]!"), \
						span_userdanger("You were thrown!"), span_hear("You hear a loud crash!"), null, attacker)
		to_chat(attacker, span_danger("You throw [defender]!"))
		playsound(attacker.loc, 'sound/items/weapons/slam.ogg', 50, TRUE)

		var/turf/T = get_edge_target_turf(attacker, attacker.dir)
		if (T && isturf(T))
			if (!IS_UNCONSCIOUS_OR_CRIT(defender))
				defender.emote("scream")
			defender.throw_at(T, 4, 3, attacker, TRUE, TRUE, callback = CALLBACK(defender, TYPE_PROC_REF(/mob/living, Paralyze), 20))
			defender.apply_damage(90, STAMINA)
			log_combat(attacker, defender, "whirled (Judo)")

	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(state)
		state.set_tier(3)
		state.refresh_timer(attacker, src)
	return TRUE

// ==================== ПАРТЕР ====================

/datum/martial_art/judo/proc/ground(mob/living/attacker, mob/living/defender)
	if(attacker.body_position != LYING_DOWN || defender.body_position != LYING_DOWN)
		return FALSE

	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state || state.grabbed_mob)
		return FALSE

	attacker.visible_message(span_danger("[attacker] starts to grapple [defender]!"), span_notice("You start to grapple [defender]..."))
	if(!do_after(attacker, 1 SECONDS, target = defender))
		to_chat(attacker, span_warning("Your grapple was interrupted!"))
		return FALSE

	state.grabbed_mob = defender
	state.has_twisted = FALSE
	attacker.Immobilize(5 SECONDS)

	// ВМЕСТО Paralyze(5 SECONDS) используем Knockdown
	defender.Knockdown(5 SECONDS)

	defender.drop_all_held_items()
	to_chat(attacker, span_danger("You have [defender] in a hold! Use Harm to twist their arm, or wait to exhaust them."))

	for (var/i in 1 to 5)
		if (state.grabbed_mob != defender)
			break

		if (!do_after(attacker, 1 SECONDS, target = defender))
			to_chat(attacker, span_warning("Your hold on [defender] was broken!"))
			end_ground(attacker, defender)
			// ВАЖНО: обновляем Knockdown, чтобы он не встал сразу после прерывания
			defender.Knockdown(3 SECONDS)
			return FALSE

		defender.apply_damage(10, STAMINA)
		to_chat(attacker, span_notice("You continue to exhaust [defender]."))

	if (state.grabbed_mob == defender)
		to_chat(attacker, span_danger("You have fully exhausted [defender]!"))
		end_ground(attacker, defender)

	defender.Knockdown(3 SECONDS)

	state.set_tier(1)
	state.refresh_timer(attacker, src)
	return TRUE

/datum/martial_art/judo/proc/twist(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state || state.grabbed_mob != defender)
		return FALSE

	var/obj/item/bodypart/arm = pick(list(
		defender.get_bodypart(BODY_ZONE_L_ARM),
		defender.get_bodypart(BODY_ZONE_R_ARM)
	))
	if(!arm)
		return FALSE

	attacker.do_attack_animation(defender)
	defender.apply_damage(25, BRUTE, arm.body_zone)
	defender.apply_damage(20, STAMINA)
	defender.Paralyze(5 SECONDS)

	state.has_twisted = TRUE
	end_ground(attacker, defender)
	reset_streak()
	state.set_tier(1)
	state.refresh_timer(attacker, src)
	return TRUE

/datum/martial_art/judo/proc/knee_strike(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return FALSE
	if(attacker.body_position != LYING_DOWN || defender.body_position != LYING_DOWN)
		return FALSE

	attacker.set_body_position(STANDING_UP)
	attacker.transform = null
	attacker.emote("jump")
	attacker.do_attack_animation(defender)
	defender.apply_damage(20, BRUTE)
	defender.apply_damage(30, STAMINA)
	defender.Paralyze(3 SECONDS)

	attacker.visible_message(
		span_danger("[attacker] drives a knee into [defender] while getting up!"),
		span_userdanger("[attacker] drives a knee into you!"),
		span_hear("You hear a sickening sound of flesh hitting flesh!"),
		COMBAT_MESSAGE_RANGE,
		attacker
	)
	to_chat(attacker, span_danger("You drive a knee into [defender]!"))

	end_ground(attacker, defender)
	state.set_tier(2)
	state.refresh_timer(attacker, src)
	playsound(attacker, 'sound/effects/hit_punch.ogg', 50, TRUE, -1)
	return TRUE

/datum/martial_art/judo/proc/kneebar(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return FALSE
	if(attacker.body_position != LYING_DOWN || defender.body_position != LYING_DOWN)
		return FALSE

	to_chat(attacker, span_notice("You start to maneuver into a kneebar..."))

	for (var/i in 1 to 3)
		if(!do_after(attacker, 1.5 SECONDS, target = defender))
			to_chat(attacker, span_warning("Your kneebar attempt failed!"))
			return FALSE
		to_chat(attacker, span_notice("Step [i]/3: You apply pressure to the leg..."))

	var/obj/item/bodypart/leg = pick(list(
		defender.get_bodypart(BODY_ZONE_L_LEG),
		defender.get_bodypart(BODY_ZONE_R_LEG)
	))
	if(!leg)
		return FALSE

	attacker.do_attack_animation(defender)
	defender.apply_damage(20, BRUTE, leg.body_zone)
	defender.apply_damage(30, STAMINA)
	defender.Knockdown(10 SECONDS)
	attacker.visible_message(span_danger("[attacker] locks [defender]'s leg in a kneebar!"), span_userdanger("[attacker] locks your leg in a kneebar!"))

	end_ground(attacker, defender)
	state.set_tier(2)
	state.refresh_timer(attacker, src)
	playsound(attacker, 'sound/effects/hit_kick.ogg', 50, TRUE, -1)
	return TRUE

/datum/martial_art/judo/proc/fisting(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return FALSE

	defender.forceMove(attacker.loc)
	attacker.do_attack_animation(defender)
	attacker.say("Your ass is mine!")
	to_chat(attacker, span_danger("You have fisted [defender]!"))
	to_chat(defender, span_userdanger("You feel a painful sensation as [attacker] fisted you!"))
	defender.apply_damage(6, STAMINA)
	attacker.set_body_position(STANDING_UP)
	attacker.transform = null // СБРОС ПОВОРОТА
	attacker.emote("jump")
	defender.apply_damage(20, BRUTE)
	end_ground(attacker, defender)
	state.set_tier(3)
	state.refresh_timer(attacker, src)
	playsound(attacker, 'sound/items/weapons/thudswoosh.ogg', 50, TRUE, -1) // Более подходящий звук
	return TRUE

/datum/martial_art/judo/proc/end_ground(mob/living/attacker, mob/living/defender)
	var/datum/component/judo_state/state = attacker.GetComponent(/datum/component/judo_state)
	if(!state)
		return
	state.grabbed_mob = null
	state.grabbed_timer = null
	attacker.SetImmobilized(0)
	defender.SetImmobilized(0)

#undef THROW_COMBO
#undef SPIN_COMBO
#undef GROUND_COMBO
#undef KNEE_STRIKE_COMBO
#undef KNEE_BAR_COMBO
#undef WHIRL_COMBO
#undef FISTING_COMBO
#undef GB_SEG_1
#undef GB_SEG_2
#undef GB_SEG_3
