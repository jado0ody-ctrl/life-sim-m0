# M2 report: seasons, weather, jump, calendar HUD, street details

Base: `main` of `jado0ody-ctrl/life-sim-m0` (last commit I saw: `236b12a`, "Update environment_polish.gd").
Every file I changed was first re-typed from GitHub and verified byte for byte by git blob SHA before editing, so
nothing else in those files changed.

## What I could NOT do (and why)

| Requested | Result |
|---|---|
| Work on a dedicated branch in the repo | **Not possible from here.** Every GitHub write fails with `403 Resource not accessible by integration` (tried `create_branch` three times, last one at the end of this work). The files are delivered as a ZIP with exact repo paths. |
| Run the GitHub Actions build | **Not run.** I have no tool to trigger or read Actions. There is therefore **no build link and no build result**. |
| Run the automated checks | **Not run.** No Godot in my sandbox (no network). I added the checks to `tests/run_tests.gd`; CI will run them. |
| Prove Android performance | **Not tested** on any device. |

Nothing below is claimed as "built" or "tested in Godot". What I did verify (locally): file hashes of the originals,
indentation style per file, bracket balance, absence of forbidden networking tokens (the CI test scans for them),
shell/YAML are untouched, and every cross-reference (class names, node groups, signal names, constants) by reading.

## How to get the APK (about 5 minutes)

1. Unzip `m2-update.zip`. The folder `lifesim-m0 (2)` inside is the project folder in the repo.
2. On GitHub: **Add file -> Upload files**, drag the **contents** so that paths match, choose
   **Create a new branch** named `feature/m2-world-gameplay`, commit.
   The workflow already triggers on `feature/**`, so the build starts by itself.
3. Open Actions -> the run -> Summary. Send me the Summary text (or the `lifesim-m0-logs` artifact) if it fails.
   The Summary shows probe + test results; the screenshot artifact now also has season/weather pictures (07 to 12).

Expected blob SHAs after upload (first 7 chars), to verify the upload:
game_clock da83b62, weather_model 7ad343c, main 5e57333, player fd1b333, hud 196864a, touch_controls 1dff74d,
day_night_controller f717db2, environment_polish e70a8b6, neighbourhood_details e9af227, season_controller 0d1fd8b,
run_tests f83b5f7, shots 4a2f1cc.

## Files (all under `lifesim-m0 (2)/`)

New:
- `game/core/weather_model.gd` deterministic weather per calendar date (8-hour blocks), season-dependent.
- `game/world/season_controller.gd` seasons + weather on the real world.
- `game/world/neighbourhood_details.gd` batched facade and street details.

Modified:
- `game/core/game_clock.gd` + `advance_days()`, `advance_to_next_season()` (same clock, no second clock).
- `game/world/day_night_controller.gd` + `daylight_amount` (read by the season controller).
- `game/world/environment_polish.gd` + node groups (window glass, ledges, soil, plants, flowers) + calls the new details.
- `game/ui/touch_controls.gd` JUMP button.
- `game/player/player.gd` jump (`request_jump()`).
- `game/ui/hud.gd` calendar card, weather/calendar menu buttons.
- `game/main.gd` wiring.
- `tests/run_tests.gd`, `tests/shots.gd` new automated checks and season screenshots.

Not touched: world.gd, toon_style.gd, shaders, workflow, export preset, project.godot, tools/.

## Implemented (in code; unverified until CI/phone)

1. Seasons tied to `GameClock` (month -> season, existing mapping). Visible effects, all created once in `setup()` and only toggled afterwards:
   - Trees: spring fresh green with blossom-pink trees, summer deep green, autumn orange/red/gold, winter snow-laden and slightly smaller.
   - Gardens: spring pink, summer yellow, autumn rust flowers; flowers hidden in winter, beds covered with snow.
   - Winter snow cover: ground, sidewalks, roof slabs, balcony slabs, door canopies, bench seats (created once, shown only in winter).
   - Grass tint per season; wet roads in rain, lighter roads in snow.
   - Sky colour, sun colour/strength, ambient light, fog colour/density per season.
   - Autumn falling leaves, spring falling petals.
2. Weather: Clear, Cloudy, Rain, Snow. Deterministic from the date, depends on the season (snow only in winter, rain rare in summer).
   Affects cloud cover, overcast sky, sun strength, fog, wet roads, rain / snow particles. Particles follow the camera and are hidden indoors.
3. Day/night: same cycle; windows and street lamps glow at night (and when very overcast).
4. Jump: visible JUMP button left of USE; grounded check, 0.10 s coyote time, 0.12 s input buffer, no second jump in the air,
   disabled during measured runs. Hit circles of JUMP, USE and MENU do not overlap (checked numerically: 156 px apart vs 140 px of radii).
5. Calendar card (top centre): time, weekday + day + month + year, season, weather, weekend and events, all from `GameClock.get_calendar_data()`.
6. Menu: "Weather: Auto/Clear/Cloudy/Rain/Snow", "skip 1 day", "skip to next season" (they call the real clock; needed because one season lasts 36 real hours).
7. Street/facade details (MultiMesh, no collision, no shadows): shutters in 4 colours per house, window sills, arched upper-window heads,
   arched door head with fanlight, rooftop water tanks, timber lattice on balconies, 12 street lamps.
8. Automated checks added: weather determinism and season rules, calendar (day skip, season skip, year roll, month->season map),
   controls API, "no duplicated objects after two full season/weather cycles", snow only in winter, tree colour changes per season,
   rain/snow particle state.

## Known gaps and honest limits

- **Not verified in Godot at all.** A single typo or API mismatch can still stop the CI test step (tests gate the APK) or the game.
- Performance on the Redmi Note 10S is unknown. New cost: fog, up to 600 + 380 + 70 GPU particles (only the active type emits),
  ~10 MultiMesh draw calls, ~70 snow cap meshes (winter only). Use the menu "5-min walk test" in each season and compare.
- "Anime-inspired, no primitive geometry" is only partly met: buildings are still assembled from boxes; this milestone added arches,
  shutters, tanks, lattice and lamps on top. Real modelled houses need assets we do not have (no free CC0 Egyptian kit was found).
- No Arabic shop signs (font/shaping not verified in CI), no market area, no tuk-tuk or traffic (out of scope here, not started).
- Interiors are not seasonal; weather is hidden indoors.
- Snow cover switches on at the season boundary (no gradual build-up).
- The old Kenney houses/trees stay hidden but their colliders remain (pre-existing behaviour, not changed).
- `tests/run_tests.gd` is a blocking gate: if one of my new tests is itself wrong, the build fails before export; send me the log.
