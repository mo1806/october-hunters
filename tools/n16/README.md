# Sunny N16 2013 (sunny13): from the scan (one fused skin, 4.9 million triangles, no inside) to a car of the game

Same way as `tools/jacs3`. Work folder `W` (environment `JAC_WORK=W`) with `site/`, `raw/`, `w/`, `car/`; `M` = folder of the npm package meshoptimizer.

1. `MESHOPT=M node decode.mjs "nissan sunny n16.glb" W/raw`
2. `cc -O3 -shared -fPIC -o W/w/rast.so rast.c`, then `python comp.py` -> `W/w/a.npz` (copy it to `W/car/a.npz`)
3. `python clean.py W/car` : wheels off, mud spikes away and the sides closed again, lumps flat, back arch 3.5 cm higher
4. `python split.py W/car` : cuts along the lines of `fields.py`
5. `python finish.py W/car W/w W/site node M W/car/sunny13.glb` : 215 000 triangles, pictures, four equal wheels
6. copy to `assets/cars/src/`, `tools/build_cars.tscn -- sunny13`, then far_fix, body_fix

Left out on purpose: the number plate of the photographs, the stickers on the glass (the user's word, 2026-12-30). Evening the skin out by averaging was tried: it tears the wheel arches.
