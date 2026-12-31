# October Hunters 0.7 performance handoff

Use /Users/mohamedhany/Games/OctoberHunters-smooth on branch smooth-07, base 8c2f6c7. Keep the working tree including new dev files. A checkout of HEAD alone misses this work. The other OctoberHunters-join tree has independent changes. Compare its current tip before integrating, especially traffic, race and network changes. Leave that tree untouched. The project uses Godot 4.8.

## Scope

Prioritize Android, keep desktop working. Keep graphics, features, traffic density, physics, gameplay and online behavior. Run from source only. Do not export, package, or replace build/0.7. It predates the latest changes. No measured Android FPS yet. The earlier 30–50% was an aspiration.

## Work sequence

1. Preserve existing edits to menu pacing, staged road loading, lane and item queries, replay, vehicle updates and networking. Inspect git status and git diff HEAD.
2. Reduce road vertex processing and buffer use by indexing identical complete vertices after cell splitting. Retain triangle order, normals, UV seams, tangents, colors, material groups, distances and compression settings. Bound temporary allocations. Verify with expanded arrays.
3. Share paint-independent NPC materials inside each traffic batch. Keep painted surfaces and individual damage independent. Release cache references after setup. Check multiple paints and race restarts.
4. Measure day and night with the same seed and settings. Record P99, memory, loading time and throughput separately. Compare on a real Android device and desktop before claiming a platform gain. Check menu, garage, collisions, headlights, replay, multiplayer and repeated race exits. Profile the biggest remaining cost before further changes.

## Implemented in this pass

- world/merge.gd uses Godot 4.8 SurfaceTool.index on complete per-cell attributes at 96–65535 corners. Keep original arrays when savings would be too small. UV compression uses the same strict limit of 140 on both channels, now scanned after indexing with early exit. No change to draw distances, triangle count or shader resolution. Indexing trades some extra CPU work at load time for smaller buffers. Reassess scratch memory on low-RAM Android devices.
- game/npc.gd and game/traffic.gd share non-tinted overrides by model and source within the creation batch. Painted and Far materials remain paint-specific. Dents still clone per car. The temporary cache releases references after spawning.
- ui/tiles.gd and ui/main.gd pair each threaded sheet request with one get. A menu exit marks pending results for disposal. Reopening before completion can reuse the pending request. Collection runs on the main thread after loading completes.
- dev/render_checks.gd covers exact attribute reconstruction including tangent signs and UV2, fallback for unique vertices, two car models and paint colors, isolated damage, menu interruption and both sheet sizes. dev/road_checks.gd covers road and item queries.
- A snapshot of code changes including the two new checks is in /Volumes/New Volume/Projects/OctoberHunters/smooth-07.patch relative to 8c2f6c7. It is already reflected in this working tree. Use git apply --check only against a separate clean base if recovering it. Review conflicts manually when reconciling with OctoberHunters-join (observed at df4a09d).

## Reproduce locally without packaging

Run from the smooth tree. The graphics wrapper is specific to this Mac. Use fresh log names to preserve evidence.

```zsh
cd ~/Games/OctoberHunters-smooth
export GODOT=~/Games/tools/src/godot-4.8-talk/bin/godot.macos.editor.x86_64
export ENGINE="$GODOT"
mkdir -p build/check
git diff HEAD --check
python3 dev/cloud/check_pack.py programs build/check/programs-recheck.log
"$GODOT" --headless --script res://dev/render_checks.gd
"$GODOT" --headless --script res://dev/road_checks.gd
dev/godot_nvk.sh --fixed-fps 60 --rendering-method mobile --resolution 1600x720 --windowed --audio-driver Dummy res://dev/smooth_test.tscn -- --phone --drive > build/check/recheck.log 2>&1
grep -E 'MENU ready|piece |TRAFFIC|Physics|SAMPLE|ERROR' build/check/recheck.log
```

For menu and garage omit --fixed-fps 60 and replace --drive with --sample recheck. For the real desktop path omit --phone too and select the target renderer. The scripted test overrides preferences and disables saving. Use the logs as evidence, including shutdown errors.

## Evidence

Godot 4.8 custom build, RTX 3050 NVK on Mac, Forward Mobile, --phone, 1600×720 at scale 0.84, quality 1, five rivals, 170 traffic cars. Each segment measures 900 frames after 60 warmup frames. Fixed simulation speed with uncapped rendering measures throughput. Video and static memory are Godot monitors in MiB, with different accounting. Do not add them. Single runs are noisy. Baseline includes the earlier optimizations.

The first regular menu run (menu_complete.log) measured menu and garage at 60 FPS and then stalled before saving the garage screenshot. The test now limits the frame_post_draw wait to 120 process frames and supports --no-capture to skip screenshots. Use this switch for timing runs. Keep the game window visible and verify draw counts. A hidden window can invalidate measurements.

## Run log

Logs under build/check. The normal pacing row uses 300 frames per scene and includes menu and garage. Compare only the fixed simulations to Before.

| Pass | File | Scene | FPS | Median ms | P99 ms | Max ms | Static MiB | Video MiB |
|---|---|---|---:|---:|---:|---:|---:|---:|
| Before | GPU_before.log | race | 105.49 | 9.27 | 14.95 | 21.06 | 520.8 | 1203.7 |
| Before | GPU_before.log | night | 104.41 | 9.30 | 14.00 | 73.28 | 529.5 | 1203.7 |
| First index pass | GPU_indexed.log | race | 99.17 | 9.71 | 16.61 | 21.17 | 515.8 | 1174.0 |
| First index pass | GPU_indexed.log | night | 100.00 | 9.68 | 14.98 | 44.82 | 524.5 | 1174.0 |
| UV scan revised, before tile fix | GPU_final.log | race | 107.43 | 9.16 | 12.79 | 16.24 | 516.0 | 1169.7 |
| UV scan revised, before tile fix | GPU_final.log | night | 108.19 | 9.10 | 11.82 | 23.63 | 524.7 | 1169.7 |
| All changes A | GPU_complete.log | race | 93.48 | 10.64 | 13.86 | 17.66 | 516.8 | 1161.2 |
| All changes A | GPU_complete.log | night | 82.81 | 11.94 | 15.84 | 27.06 | 525.6 | 1161.2 |
| All changes B | GPU_repeat.log | race | 100.00 | 9.67 | 15.35 | 58.15 | 516.4 | 1197.5 |
| All changes B | GPU_repeat.log | night | 106.12 | 9.34 | 11.63 | 14.00 | 525.1 | 1197.6 |
| Normal pacing | menu_retry.log | menu | 60.00 | 16.66 | 16.89 | 24.44 | 405.0 | 445.6 |
| Normal pacing | menu_retry.log | garage | 60.00 | 16.66 | 16.88 | 16.95 | 431.1 | 638.5 |
| Normal pacing | menu_retry.log | race | 59.99 | 16.68 | 18.36 | 18.58 | 519.1 | 1163.4 |
| Normal pacing | menu_retry.log | night | 60.01 | 16.72 | 18.58 | 19.20 | 527.6 | 1163.5 |

The memory reduction is repeatable in these runs. Throughput varies materially. Keep FPS improvement unconfirmed. In run A, merging road pieces 2 and 1 took 2434 and 1448 ms versus 1709 and 924 ms before. Menu readiness changed from 16286 to 16633 ms. The two worker measurements are separate from player-visible loading time.

Script checks passed. Road and render checks each reported zero failures, including 50 shared and 6 paint-dependent test surfaces. The custom renderer already reported a render-thread finalize error and eight leaked ObjectDB instances at shutdown in the baseline. The same shutdown issue remains. Mobile renderer warnings about desktop effects also predate this pass.

## Continue here

1. Use separate source copies and alternate baseline and candidate runs at least three times under the same load. Keep the same engine, seed, route, weather, warm-up and cache state. Record median and P99, loading time, peak process memory, video memory and frame counts above 25 and 40 ms. Separate GPU timing from physics. Compare the road change on its own by bypassing the indexed(a) call in the comparison copy.
2. Check loading cost first. Consider preserving original indices for unsplit meshes to avoid expanding and re-indexing them. Preserve the old sampled bounds and every vertex attribute. Compare screenshots with a fixed camera across daylight, wet roads and night. Keep the menu request lifecycle and NPC fixes independently testable.
3. Run the same route on real Android hardware when available, including a longer heated run. Check desktop separately. Stress menu switches, garage, quality changes, multiple race exits, multiplayer, replay and crash damage. Track memory after each return to menu. Investigate shutdown in a separate engine test.
4. Retain only changes with an acceptable measured tradeoff. Report any unresolved regression and keep the user’s no-build instruction until they change it.

## Taken over by Claude, 30 December 2026

Joined with the garage kinds and songs, and `join` moved to it. Changes to the above: road vertices use two jobs only behind the loading screen; `steady` starts on for phones and off for computers, a saved choice wins; spawn rows finished and checked (same layouts, 27.7 to 15.4 ms in one run).

Old `join` (df4a09d) against this, same Mac, mobile renderer, 170 cars. 9 old and 11 new drives, some alone, some in old/new pairs at the same time.

- Race speed: no gain shown. Alone 87 / 67 / 91 fps before, 77 / 77 / 98 after. In the six pairs the two are level.
- Physics by day, median of the runs alone: 9.1 before, 7.7 ms after.
- Video memory in the pairs: about 20 MB less in the middle, once 8 MB more.
- First road piece: 12.1 s before, 13.7 s after (median of three, noisy).
- Stalls of 0.2 to 1.7 s come in both. A one-second one was recorded in both; the driver was compiling shaders on other threads, the cause is not proven.
- OPEN: one new drive of 11 froze after the weather turned to night (perf_new_2, no picture of the threads). None of 9 old ones did. It did not come back.
- Never measured on a real Android phone.

`dev/smooth_test` now prints a STALL line with the place and the state of the road for each frame over 40 ms.

## Distant city and weather, 31 December 2026

Worktree OctoberHunters-smooth at b1b79d4 plus the local edits below. Older instructions about 8c2f6c7 refer to earlier passes. A self-contained patch against b1b79d4 is in /Volumes/New Volume/Projects/OctoberHunters/distant-city.patch. It already matches this working copy and passed git apply --check in OctoberHunters-join at 9ce11cd. The join tree was left untouched. Include world/surface_noise.res with the scripts. No game builds or exports.

- Kept the actual 3D geometry, original cell sizes, visibility, random sequence and day/night shader. No flat skyline, lower detail or static lighting. world/build.gd avoids per-quad array allocation. world/corridor.gd generates independent far blocks on two workers during loading with at least six logical CPUs. Streaming and smaller machines stay serial. Scene attachment remains ordered.
- Baked the seamless noise texture shared by walls, roads and cabin materials with all 10 mip levels. The texture adds 1,277,683 bytes on disk. Continuous sand height sampling still uses the same FastNoiseLite settings. dev/bake_noise.gd verifies the texture against the generator. Use -- --write only to regenerate after an intentional change.
- Weather.warm renders the rain and street halo meshes in a private 32×32 viewport once during startup. The world releases that viewport after the first stage loads. Geometry is shared, animated rain uniforms remain local. The test option --weather-check adds rainy day, rainy night, day and night with no skipped frames between the switch and sampling.

### Evidence and reproduction

Run the desktop Vulkan wrapper from the smooth tree. The test renderer here is Forward Mobile on an RTX 3050. This is not a real phone.

```zsh
export ENGINE=~/Games/tools/src/godot-4.8-talk/bin/godot.macos.editor.x86_64
dev/godot_nvk.sh --rendering-method mobile --windowed --audio-driver Dummy --script res://dev/bake_noise.gd
dev/godot_nvk.sh --rendering-method mobile --resolution 1280x720 --windowed --audio-driver Dummy res://dev/city_checks.tscn -- --phone --tag city_recheck
dev/godot_nvk.sh --fixed-fps 60 --rendering-method mobile --resolution 1600x720 --windowed --audio-driver Dummy res://dev/smooth_test.tscn -- --phone --drive --weather-check
```

Repeat the city command with --serial and a different tag to exercise the streaming path. In build/check compare city_legacy, city_single and city_prepared. The baseline waited for the original asynchronous texture to finish. All four PNG files matched byte for byte on both paths. Same 5,729 buildings, 126,038 triangles, geometry hash 66633111, same final RNG state. Generation plus merge in this isolated test took 528 + 194 ms before, 327 + 230 ms serial and 219 + 221 ms in the final parallel run. The timings are individual samples. Do not translate them to game FPS or full load-time percentages. Road, rendering and spawn checks passed.

Final weather run GPU_weather_full.log completed with 170 traffic cars. In the extra switches to rain, rainy night, day and night, draw pipeline counts increased by 2, 0, 0 and 1 respectively. Setup took 8.5, 23.4, 6.3 and 26.3 ms. There were still stalls of 82 and 48 ms at night and 44 ms entering rain. Another engine process was running during part of this test. No claim of improved race FPS, elimination of stalls, or Android results. The existing custom renderer shutdown error and two leaked objects remain. Next isolate the cost of adding lamp nodes and updating signs versus driver compilation, then retest on Android. Preserve the existing game graphics and do not export.

## Five further changes, 31 December 2026

These changes are in the smooth working tree. To reconstruct from clean b1b79d4, apply distant-city.patch then five.patch from /Volumes/New Volume/Projects/OctoberHunters. Both include checks. Do not apply them again on this working copy. Leave other worktrees alone. No packaging.

1. Weather.LampBank keeps halos, the special plaza lights and the original fades. Ordinary pole spotlights are activated in 128 m cells around the camera, other player views, rear view and reflection probe. The 290 m activation radius exceeds the 135 m fade cutoff plus the 91 m cell radius and 24 m update margin. Loaded pieces keep hidden groups for future weather changes. Unloading a piece releases those groups.
2. Rear syncs the sky, haze and duplicate sun only on mirror frames and skips unchanged values. Same resolution and cadence. The existing single-view desktop path creates the mirror. Phone mode does not instantiate it.
3. A piece supplies inset crossed occlusion panels for large solid skyline blocks. Attach only after all geometry arrives and remove before unloading. The city test counted 434 panels on piece 2. All four day and night PNGs from five_city matched city_prepared byte for byte.
4. Fx.burst recycles finished flour, melon and splash effects within a race. Three retained per type. Overlapping bursts beyond that still use the original transient path.
5. Traffic snapshots valid racer positions once per physics tick for host and guest distance tests. Original collision rules, distances, update cadence and traffic counts remain.

Run res://dev/five_checks.tscn with the graphical wrapper at --fixed-fps 60. It passed with 23 of 100 synthetic spotlights initially created across two views, all lights within fade range present, and checks for reuse, mirror sync, pooled particle overlap and racer distances. Use --phone --drive --weather-check on smooth_test for rain/night, and --phone --drive --visibility-check for an off/on/on/off comparison in the same paused view. Use --headless --fixed-fps 60 res://dev/crowd_test.tscn -- 850 for multiplayer.

Two-player test at 850 m passed. The guest missed 0 of 2,903 near-car samples. The largest packet was 1,254 bytes. The weather run completed without script errors. In GPU_five_before.log vs GPU_five_after.log the return to night took 22.9 vs 11.5 ms and rainy night 22.0 vs 9.3 ms in Weather.apply. Day rain was slower, 7.4 vs 26.9 ms. The drive was slower overall at 53 vs 79 FPS by day and 58 vs 76 at night with a one-second stall. Machine contention varied dramatically with multiple other Godot instances running. Retest in isolation before claiming speed changes. The custom engine shutdown error persists. No Android hardware measurement or build.

The initial always-on occlusion test (GPU_five_sync.log) showed 1,242 draws in both modes, about 3.65 ms off vs 4.47 ms on. Ignore the earlier paused-window and unsynchronized timing logs. Final code gates occlusion on proximity to solid convex building walls, checked every 20 rendered frames in a single view. It skips open highway sections without these nearby walls and leaves split screen at the original setting. Panels are inserted inside opaque walls, and concave footprints are excluded. The final five_checks scene covers activation, deactivation and concave rejection. Measure the benefit near buildings on target devices before claiming a gain.

Final GPU_five_gated.log completed all six samples with no script errors. Returning to night took 6.68 ms and rainy night 7.01 ms. Day/night throughput was 37.16/44.74 FPS, lower than the 79.02/75.78 baseline. The first road piece alone took 30.36 s and there were up to 13 simultaneous graphical processes observed on the host. The slowest measured frame was 361 ms. Treat the regression as unresolved and repeat on an idle machine and Android. Compare both off and on in a dense street. The isolated city captures cover distant buildings only.

## Sparse oncoming traffic, 31 December 2026

Apply opposite.patch after five.patch only when reconstructing from a clean base. The smooth worktree already contains these changes. Solo, offline, non-roaming races on the standard route keep one in ten accepted stream 1 placements. The others stay asleep and hidden with an inexpensive longitudinal reservation so they cannot immediately respawn in the player's lane. The pool stays allocated. Service roads, online, custom routes and split screen retain their selection rules.

Run the editor headless with --fixed-fps 60 --script res://dev/opposite_checks.gd. In 12 alternating tests across three positions, active oncoming counts changed from 58/49/40 to 6/5/4. Non-opposing initial placements matched. Median headless traffic scene tick time fell from 9.302 to 7.736 ms (16.8%). Render-only timing under varying machine load was inconclusive. The full mobile-renderer source run GPU_opposite_real.log recorded 7 and 6 oncoming cars in day and night samples. No Android or overall FPS gain established. Existing renderer shutdown error remains. No build.

## Static streets, distant traffic and repeated objects, 31 December 2026

The smooth worktree already has this wave. On a clean reconstruction apply map-traffic.patch after opposite.patch. Both forward and reverse checks passed. No build or export was made.

- world/baked/p0.res through p8.res store 45.27 MiB of compressed road, bridge, kerb and strip arrays. Materials and pillars still come from the live piece. Missing resources or a mismatched road data signature select procedural generation. Bump the revision in street_key when changing geometry or vertex format. Regenerate with the editor using --headless --script res://dev/bake_streets.gd. The resources are included by all_resources. Check installed size at the next authorized export.
- Run --headless --fixed-fps 60 --script res://dev/section_checks.gd. All nine sweeps matched cached material keys, visibility and geometry. The old and new runtime paths also produced matching hashes and RNG states. Sum of street preparation times was 4.42 to 1.50 seconds in separate runs, 4.35 to 0.92 in a warm paired test. These exclude merge, rendering and other loading.
- Parked car paint is per instance. Empty bays retain their stripes. Both lamp arms and heads now share one fixture mesh. Across isolated parking tests, 540 to 304 batches and 6316 instances both times. dev/fixtures_checks.tscn with the mobile renderer at 1280x720 and -- --phone --tag sample captures isolated fixtures without variable ads. Two parking views matched byte for byte. Lamp views changed 23 and 2 channel values. The fixture test uses unfiltered slots, excluding the actual first-piece cutouts from this comparison.
- Offline solo excluding fare can disable distant on-rail physics past 300 m and restore inside 240 m of racers or cameras. Wrecks have a 100 m guard. Check dev/distance_checks.gd for body space, transitions, motion, impact and recycling. dev/opposite_checks.gd -- --distance compares both simulation modes with the same sparse traffic. Placement checks passed. Median CPU time varied from 5.83 to 5.76 ms and 6.92 to 7.03 ms across runs. No repeatable CPU win established. Next compare on Android and revisit the cost of per-tick interpolation if needed.
- build/check/GPU_map_done.log records 68 and 69 simplified vehicles in the day and night drive with 1080 and 1062 draw calls. Desktop NVIDIA mobile renderer only. The preexisting render thread finalize error and two leaked objects appeared at shutdown. No overall FPS or device gain established.
