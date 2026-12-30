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
