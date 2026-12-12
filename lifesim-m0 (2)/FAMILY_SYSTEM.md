# Family & character system (not wired into the game yet)

Nothing here touches main.gd or any existing file. All scripts are plain data (no scene nodes).

## Quick use (for whoever wires it into main.gd later)
```gdscript
var family := FamilyState.create_new("mother", 0, FamilyState.day_index_from_calendar(clock.get_calendar_data()))  # or "father"
var baby := family.add_baby()                       # random look + personality, fixed for life
# once per game minute, with the data from GameClock:
family.advance_minutes(1)
var events := family.sync_from_calendar(data)       # stage changes, birthdays, moving out
var cards := family.dashboard_entries()             # people at home only: needs, mood, wants, traits
family.send_message(family.player_id, child_id, "Hello")   # works for people who moved out
FamilySave.save(family)                              # user://family_save.json
family = FamilySave.load_with_backup()
```
* Life stages: Baby (0-1), Toddler (2-4), Child (5-12), Teenager (13-17), Young Adult (18-20); moves out at 21.
  One game year = `days_per_year` game days (360 = the GameClock year; pass a smaller number to test growth quickly).
* Appearance (skin, eyes, hair colour / texture / style, 1-3 features) is generated at birth from the parents and
  never changes; only body proportions change with age (`LifeStage.proportions`).
* Moved-out adults keep profile, relationships and messages but are not simulated and are not in `dashboard_entries()`.

## Run the checks yourself (not part of the CI gate)
`godot --headless --path . --script res://tests/family_tests.gd`
