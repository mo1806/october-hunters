The opening film (`ui/intro.gd`), played over the loading of the world.
- `film.ogv` is the picture, silent, 1344x768 at 24 a second. `join.gd` cuts it from two generated clips; `frames.swift` takes a clip apart into frames and sound.
- `mix.wav` is all of the sound, written by `score.py <samples> <recordings> assets/sound <out>`; `score_samples.py` lists the samples it wants. The cuts in `join.gd`, `score.py` and `ui/intro.gd` have to agree.
- Look at it over a real loading: `OUT=/tmp/x AT=1,5,9 dev/godot_nvk.sh --windowed --resolution 1920x1080 res://dev/film.tscn -- --film`
