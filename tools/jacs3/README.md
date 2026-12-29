# JAC S3: from the scan (one fused skin, 5 million triangles, no inside) to a car of the game

Work folder `W` (environment `JAC_WORK=W`) with `site/` (numpy, scipy, pillow, trimesh), `raw/`, `w/`, `car/`; `M` = folder of the npm package meshoptimizer.

1. `MESHOPT=M node decode.mjs "jac s3.glb" W/raw` : unpacks the file
2. `cc -O3 -shared -fPIC -o W/w/rast.so rast.c`, then `python comp.py` : joins the points, metres, nose to -z -> `W/w/a.npz` (copy it to `W/car/a.npz`)
3. `python split.py W/car` : cuts the skin along the lines of `fields.py` (windows, lamps, grille, plastics, mirrors, rails, badges) and names every triangle
4. `python finish.py W/car W/w W/site node M W/car/jacs3.glb` : 215 000 triangles, true surface directions, pictures, four equal wheels
5. copy to `assets/cars/src/jacs3.glb`, `tools/build_cars.tscn -- jacs3`, then `tools/far_fix.gd` and `tools/body_fix.gd`

The inside is drawn by `vehicles/cabin.gd` (`s3` in `tools/cabin_conf.py`) after the photographs of the Top Gear Philippines review of the 2020 car.
