# Elantra HD (elantra10), Fiesta (fiesta), Corolla 2020 (corolla20): from a scan (one fused skin, about 5 million triangles, no inside) to a car of the game

Everything measured on a car (axles, cut lines, windows, lamps, emblems) stands in `cars.py`; the scripts are the same for all.
`S` = a work folder for one car with `raw/ w/ car/`, `M` = folder of the npm package meshoptimizer.

1. `MESHOPT=M node decode.mjs "file.glb" S/raw`
2. `cc -O3 -shared -fPIC -o S/w/rast.so rast.c`, then `python comp.py <length> <tilt>` (4.505 0, 3.969 -13.9, 4.63 0) -> `S/w/a.npz`
3. `./run.sh <id> S <python> <node> M` cuts and finishes, writes `assets/cars/src/<id>.glb`; `finish` as last word skips the cut
4. `tools/build_cars.tscn -- <id>`, then far_fix, body_fix and light_cars

`ruler.py`, `look.py` and `parts_look.py` draw the pictures the measurements are read from.
Never call a car `elantrahd`: dev/cloud deletes that file from every release (an older model without a clear licence).
The car files are not in git: copy `assets/cars/<id>.scn`, `assets/cars/src/<id>.glb*` and `assets/light/<id>.scn` when joining.
