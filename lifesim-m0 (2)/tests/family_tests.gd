extends SceneTree
## Stand-alone checks for the character / family system (not part of the CI test gate; run it yourself with
##   godot --headless --path . --script res://tests/family_tests.gd
## Prints TEST_RESULT lines and exits with code 1 if anything failed. Uses short "years" (30 days) so it is fast.

const DPY := 30
const TEST_PATH := "user://family_test_save.json"

var results: Array = []


func _initialize() -> void:
    _t_new_family()
    _t_appearance()
    _t_growth_and_look_stays_constant()
    _t_move_out_and_messages()
    _t_needs_mood_wants()
    _t_save_load()
    _t_determinism()
    var failed := false
    for r in results:
        print("TEST_RESULT %s %s %s" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
        if not r[1]:
            failed = true
    quit(1 if failed else 0)


func _check(test_name: String, ok: bool, detail: String = "") -> void:
    results.append([test_name, ok, detail])


func _t_new_family() -> void:
    var fam := FamilyState.create_new("father", 12345, 0, DPY)
    var me := fam.player()
    _check("player_chooses_father", me != null and me.role == "father" and me.is_player, str(me.display_name))
    var spouse := fam.get_spouse_of_player()
    _check("other_parent_is_npc_spouse", spouse != null and spouse.role == "mother" and not spouse.is_player, str(spouse.display_name))
    var fam2 := FamilyState.create_new("mother", 777, 0, DPY)
    _check("player_chooses_mother", fam2.player().role == "mother" and fam2.get_father().is_player == false)
    _check("parents_are_adults", fam.get_mother().stage == LifeStage.ADULT and fam.get_father().stage == LifeStage.ADULT)


func _t_appearance() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 4242
    var skins := {}
    var eyes := {}
    var hairs := {}
    var styles := {}
    var textures := {}
    var feature_ok := true
    for i in range(300):
        var look := CharacterAppearance.generate(rng, "female" if i % 2 == 0 else "male")
        skins[look.skin_tone] = true
        eyes[look.eye_color] = true
        hairs[look.hair_color] = true
        styles[look.hair_style] = true
        textures[look.hair_texture] = true
        var n := look.features.size()
        if n < 1 or n > 3:
            feature_ok = false
    _check("random_looks_vary_in_skin", skins.size() >= 5, str(skins.keys()))
    _check("random_looks_vary_in_eyes", eyes.size() >= 4, str(eyes.keys()))
    _check("random_looks_vary_in_hair_colour", hairs.size() >= 4, str(hairs.keys()))
    _check("random_looks_vary_in_hair_style", styles.size() >= 8, str(styles.keys()))
    _check("random_looks_vary_in_hair_texture", textures.size() >= 3, str(textures.keys()))
    _check("looks_have_one_to_three_features", feature_ok)
    var deep := CharacterAppearance.new()
    deep.skin_tone = 6
    var inherited_ok := true
    for i in range(60):
        var child_look := CharacterAppearance.generate(rng, "male", deep, deep)
        if child_look.skin_tone < 5 or child_look.skin_tone > 7:
            inherited_ok = false
    _check("child_skin_tone_stays_close_to_parents", inherited_ok)
    var fam := FamilyState.create_new("mother", 4242, 0, DPY)
    var babies_ok := true
    for i in range(20):
        var baby := fam.add_baby()
        if baby == null or baby.appearance.fingerprint() == "" or baby.stage != LifeStage.BABY:
            babies_ok = false
    _check("twenty_babies_created_with_complete_looks", babies_ok and fam.children().size() == 20)
    var teeth := CharacterAppearance.new()
    teeth.features = ["gap_toothed_smile", "dimples"]
    var visible_baby: Array[String] = teeth.visible_features(LifeStage.BABY)
    _check("gap_teeth_not_visible_on_a_baby", visible_baby.size() == 1 and visible_baby[0] == "dimples" and teeth.visible_features(LifeStage.CHILD).size() == 2)


func _t_growth_and_look_stays_constant() -> void:
    var fam := FamilyState.create_new("mother", 2024, 0, DPY)
    var baby := fam.add_baby()
    var look := baby.appearance.fingerprint()
    var personality_before := JSON.stringify(baby.personality.to_dict(), "", true, true)
    _check("newborn_is_baby", baby.stage == LifeStage.BABY and baby.mother_id == fam.get_mother().id and baby.father_id == fam.get_father().id)
    var expected := [[1, LifeStage.BABY], [2, LifeStage.TODDLER], [4, LifeStage.TODDLER], [5, LifeStage.CHILD], [12, LifeStage.CHILD], [13, LifeStage.TEENAGER], [17, LifeStage.TEENAGER], [18, LifeStage.YOUNG_ADULT], [20, LifeStage.YOUNG_ADULT]]
    var stages_ok := true
    var look_ok := true
    var detail := ""
    for e in expected:
        fam.advance_to_day(int(e[0]) * DPY)
        if baby.stage != int(e[1]):
            stages_ok = false
            detail += "age %d expected %d got %d; " % [e[0], e[1], baby.stage]
        if baby.appearance.fingerprint() != look:
            look_ok = false
    _check("stage_transitions_at_2_5_13_18", stages_ok, detail)
    _check("appearance_identical_in_every_stage", look_ok, look)
    _check("personality_identical_after_growing_up", JSON.stringify(baby.personality.to_dict(), "", true, true) == personality_before)
    var young := LifeStage.proportions(20.0, "female")
    var infant := LifeStage.proportions(0.0, "female")
    _check("proportions_change_with_age", float(infant["head_scale"]) > float(young["head_scale"]) and float(infant["height_m"]) < float(young["height_m"]))


func _t_move_out_and_messages() -> void:
    var fam := FamilyState.create_new("father", 99, 0, DPY)
    var first := fam.add_baby()
    fam.advance_to_day(100)
    var second := fam.add_baby()
    var events := fam.advance_to_day(21 * DPY + 1)
    var moved := false
    for e in events:
        if e["type"] == "moved_out" and e["id"] == first.id:
            moved = true
    _check("young_adult_moves_out_at_21", moved and not first.lives_at_home and first.moved_out_day > 0)
    _check("sibling_still_at_home", second.lives_at_home)
    var dash_ids := []
    for entry in fam.dashboard_entries():
        dash_ids.append(entry["id"])
    _check("moved_out_hidden_from_dashboard", not dash_ids.has(first.id) and dash_ids.has(second.id) and dash_ids.has(fam.player_id), str(dash_ids))
    var records := fam.moved_out_records()
    var record_ok: bool = records.size() == 1 and records[0]["id"] == first.id and not records[0].has("needs") and not records[0].has("mood")
    _check("moved_out_record_has_no_live_status", record_ok)
    var needs_before := JSON.stringify(first.needs.to_dict(), "", true, true)
    fam.advance_minutes(600)
    _check("moved_out_needs_not_simulated", JSON.stringify(first.needs.to_dict(), "", true, true) == needs_before)
    var fr := fam.family_record(first.id)
    _check("family_record_kept", fr.get("mother_id", "") == fam.get_mother().id and fr.get("father_id", "") == fam.get_father().id and not bool(fr.get("lives_at_home", true)))
    _check("farewell_messages_to_parents", fam.messages.inbox(fam.get_mother().id).size() >= 1 and fam.messages.inbox(fam.player_id).size() >= 1)
    var sent := fam.send_message(fam.player_id, first.id, "How is your new place?")
    _check("player_can_message_moved_out_child", bool(sent.get("ok", false)) and sent.has("reply"), str(sent.get("error", "")))
    var from_child := fam.send_message(first.id, fam.player_id, "Can you visit on Friday?")
    _check("moved_out_child_can_message_parent", bool(from_child.get("ok", false)))
    var stranger_ok := fam.send_message(fam.player_id, "nobody", "hello")
    _check("message_to_unknown_person_rejected", not bool(stranger_ok.get("ok", true)))
    var before := fam.messages.inbox(fam.player_id).size()
    fam.advance_to_day(first.moved_out_day + 30)
    _check("moved_out_child_checks_in_monthly", fam.messages.inbox(fam.player_id).size() > before)
    _check("event_log_records_life", fam.event_log.size() >= 4)


func _t_needs_mood_wants() -> void:
    var fam := FamilyState.create_new("mother", 31, 0, DPY)
    var baby := fam.add_baby()
    var hunger_before := baby.needs.get_value("hunger")
    baby.advance_minutes(240.0)
    _check("needs_decay_with_time", baby.needs.get_value("hunger") < hunger_before)
    var bounded := true
    for n in NeedsState.NEED_IDS:
        var v := baby.needs.get_value(n)
        if v < 0.0 or v > 100.0:
            bounded = false
    baby.advance_minutes(100000.0)
    for n in NeedsState.NEED_IDS:
        var v2 := baby.needs.get_value(n)
        if v2 < 0.0 or v2 > 100.0:
            bounded = false
    _check("needs_stay_between_0_and_100", bounded)
    var sleeper := fam.get_mother()
    sleeper.needs.set_value("energy", 20.0)
    sleeper.sleeping = true
    sleeper.advance_minutes(240.0)
    _check("sleeping_restores_energy", sleeper.needs.get_value("energy") > 50.0)
    baby.needs.satisfy("hunger", 100.0)
    _check("satisfy_raises_a_need", is_equal_approx(baby.needs.get_value("hunger"), 100.0))
    baby.needs.set_value("hunger", 5.0)
    baby.mood.update(baby.needs, baby.personality)
    var sad_value := baby.mood.value
    baby.needs.set_value("hunger", 100.0)
    baby.mood.update(baby.needs, baby.personality)
    _check("mood_follows_needs", baby.mood.value > sad_value, "%.1f -> %.1f" % [sad_value, baby.mood.value])
    baby.mood.add_event("hug", 20.0, 60.0)
    baby.mood.update(baby.needs, baby.personality)
    var hugged := baby.mood.value
    baby.mood.tick(120.0)
    baby.mood.update(baby.needs, baby.personality)
    _check("mood_events_fade", baby.mood.events.is_empty() and baby.mood.value <= hugged)
    _check("mood_labels", MoodState.label_for(75.0) == "Delighted" and MoodState.label_for(0.0) == "Neutral" and MoodState.label_for(-80.0) == "Miserable")
    var rng := RandomNumberGenerator.new()
    rng.seed = 5
    var wants_ok := true
    for stage in range(0, 6):
        var w := WantsState.new()
        w.refresh(rng, stage, baby.personality, baby.needs, 1)
        if w.active.size() != WantsState.MAX_ACTIVE:
            wants_ok = false
        for entry in w.active:
            if not (WantsState.WANT_DEFS[entry["id"]]["stages"] as Array).has(stage):
                wants_ok = false
    _check("wants_fit_the_life_stage", wants_ok)
    var w2 := WantsState.new()
    w2.refresh(rng, LifeStage.CHILD, baby.personality, baby.needs, 1)
    var first_want := str(w2.active[0]["id"])
    _check("fulfilling_a_want", w2.fulfill(first_want) and not w2.has_want(first_want) and w2.fulfilled_total == 1)
    var kid := PersonalityTraits.new()
    kid.values["mischief"] = 0.95
    _check("personality_labels", kid.is_mischievous() and kid.labels().has("Mischievous"))


func _t_save_load() -> void:
    var fam := FamilyState.create_new("mother", 8080, 0, DPY)
    fam.add_baby()
    fam.advance_to_day(150)
    fam.add_baby()
    fam.advance_to_day(21 * DPY + 5)
    fam.advance_minutes(300)
    var kids := fam.children()
    fam.send_message(fam.player_id, kids[0].id, "Hello from home")
    var err := FamilySave.save(fam, TEST_PATH)
    _check("save_writes_a_file", err == OK and FamilySave.exists(TEST_PATH), FamilySave.last_error)
    var loaded := FamilySave.load_family(TEST_PATH)
    _check("load_returns_a_family", loaded != null, FamilySave.last_error)
    if loaded == null:
        return
    var a := JSON.stringify(fam.to_dict(), "", true, true)
    var b := JSON.stringify(loaded.to_dict(), "", true, true)
    _check("save_load_round_trip_is_identical", a == b)
    _check("loaded_player_and_children", loaded.player_id == fam.player_id and loaded.children().size() == fam.children().size())
    _check("loaded_appearance_identical", loaded.children()[0].appearance.fingerprint() == kids[0].appearance.fingerprint() and loaded.children()[1].appearance.fingerprint() == kids[1].appearance.fingerprint())
    _check("loaded_moved_out_status", not loaded.children()[0].lives_at_home and loaded.children()[1].lives_at_home == kids[1].lives_at_home)
    _check("loaded_messages_kept", loaded.messages.messages.size() == fam.messages.messages.size())
    FamilySave.save(loaded, TEST_PATH)
    var again := FamilySave.load_family(TEST_PATH)
    _check("second_round_trip_stable", again != null and JSON.stringify(again.to_dict(), "", true, true) == a)
    var next_original := fam.add_baby()
    var next_loaded := loaded.add_baby()
    _check("random_state_restored", next_original.appearance.fingerprint() == next_loaded.appearance.fingerprint() and next_original.display_name == next_loaded.display_name)
    var bad := FileAccess.open(TEST_PATH, FileAccess.WRITE)
    bad.store_string("{ this is not json")
    bad.close()
    _check("corrupt_save_rejected", FamilySave.load_family(TEST_PATH) == null and FamilySave.last_error != "")
    var backup := FamilySave.load_with_backup(TEST_PATH)
    _check("backup_used_when_save_is_corrupt", backup != null and JSON.stringify(backup.to_dict(), "", true, true) == a, FamilySave.last_error)
    _check("missing_save_reported", FamilySave.load_family("user://does_not_exist.json") == null and FamilySave.last_error != "")
    var wrong := FamilyState.from_dict({"format_version": 99, "members": {"x": {}}})
    _check("unsupported_version_rejected", wrong == null and FamilyState.last_error != "")
    FamilySave.delete_save(TEST_PATH)
    _check("delete_save_removes_files", not FamilySave.exists(TEST_PATH))


func _t_determinism() -> void:
    var texts: Array[String] = []
    for i in range(2):
        var fam := FamilyState.create_new("mother", 555, 0, DPY)
        fam.add_baby()
        fam.advance_to_day(200)
        fam.add_baby()
        fam.advance_to_day(700)
        texts.append(JSON.stringify(fam.to_dict(), "", true, true))
    _check("same_seed_gives_same_family", texts[0] == texts[1])
    var other := FamilyState.create_new("mother", 556, 0, DPY)
    _check("different_seed_gives_different_family", JSON.stringify(other.to_dict(), "", true, true) != texts[0])
