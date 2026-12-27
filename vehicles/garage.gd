class_name Garage
# Every car in the game. Names and badges live only here and in the model files, so they are easy to swap.
# mass kg, torque Nm, gears, drive, mu = tyre grip, brake m/s2, front = weight share on the front axle.
const SPECS := {
	"evo9": {"title": "ميتسوبيشي لانسر Evo IX", "mass": 1410.0, "torque": 392.0, "redline": 7400.0, "gears": [2.79, 1.95, 1.41, 1.03, 0.76], "final": 4.65, "drive": "awd", "split": 0.42, "lsd": 0.09, "mu": 1.30, "brake": 12.0, "front": 0.58, "cg": 0.46, "cda": 0.72, "down": 0.55, "hz": 1.95, "bar": 1.2, "sound": "turbo", "price": 5},
	"lancermid": {"title": "ميتسوبيشي لانسر Evo X وايد", "mass": 1520.0, "torque": 422.0, "redline": 7000.0, "gears": [2.85, 1.95, 1.44, 1.10, 0.83], "final": 4.69, "drive": "awd", "split": 0.45, "lsd": 0.09, "mu": 1.32, "brake": 12.2, "front": 0.57, "cg": 0.45, "cda": 0.76, "down": 0.75, "hz": 2.0, "bar": 1.3, "sound": "turbo", "price": 5},
	"e36": {"title": "بي إم دبليو E36 M3", "mass": 1440.0, "torque": 350.0, "redline": 7600.0, "gears": [4.21, 2.49, 1.66, 1.24, 1.0], "final": 3.23, "drive": "rwd", "lsd": 0.08, "mu": 1.24, "brake": 11.6, "front": 0.51, "cg": 0.47, "cda": 0.66, "down": 0.35, "hz": 1.85, "bar": 1.1, "sound": "six", "price": 4},
	"w124": {"title": "مرسيدس W124 كوبيه", "mass": 1490.0, "torque": 310.0, "redline": 6400.0, "gears": [3.87, 2.25, 1.44, 1.0, 0.8], "final": 3.27, "drive": "rwd", "lsd": 0.05, "mu": 1.12, "brake": 10.6, "front": 0.54, "cg": 0.50, "cda": 0.62, "hz": 1.5, "sound": "six", "price": 3},
	"logan": {"title": "رينو لوجان", "mass": 1040.0, "torque": 188.0, "redline": 6400.0, "gears": [3.73, 2.05, 1.39, 1.03, 0.80], "final": 4.5, "drive": "fwd", "mu": 1.10, "brake": 10.4, "front": 0.61, "cg": 0.52, "cda": 0.76, "hz": 1.6, "sound": "four", "price": 2},
	"nexia": {"title": "دايو نيكسيا", "mass": 1010.0, "torque": 192.0, "redline": 6500.0, "gears": [3.55, 1.95, 1.28, 0.97, 0.76], "final": 4.4, "drive": "fwd", "mu": 1.10, "brake": 10.2, "front": 0.62, "cg": 0.50, "cda": 0.66, "hz": 1.6, "sound": "four", "price": 2},
	"corolla80": {"title": "تويوتا كورولا KE80", "mass": 900.0, "torque": 170.0, "redline": 6600.0, "gears": [3.55, 1.90, 1.31, 0.97, 0.82], "final": 4.3, "drive": "fwd", "mu": 1.08, "brake": 10.0, "front": 0.60, "cg": 0.49, "cda": 0.70, "hz": 1.6, "sound": "four", "price": 1},
	"lada2107b": {"title": "لادا 2107", "mass": 1030.0, "torque": 178.0, "redline": 6300.0, "gears": [3.67, 2.10, 1.36, 1.0, 0.82], "final": 3.9, "drive": "rwd", "lsd": 0.05, "mu": 1.05, "brake": 9.8, "front": 0.53, "cg": 0.52, "cda": 0.86, "hz": 1.5, "sound": "four", "price": 1},
	"vaz2104": {"title": "لادا 2104 ستيشن", "mass": 1060.0, "torque": 178.0, "redline": 6300.0, "gears": [3.67, 2.10, 1.36, 1.0, 0.82], "final": 4.1, "drive": "rwd", "lsd": 0.05, "mu": 1.05, "brake": 9.7, "front": 0.50, "cg": 0.54, "cda": 0.88, "hz": 1.5, "sound": "four", "price": 1},
}
const PAINTS := [Color(0.40, 0.006, 0.008), Color(0.72, 0.73, 0.74), Color(0.012, 0.012, 0.014), Color(0.012, 0.055, 0.30), Color(0.75, 0.33, 0.01), Color(0.30, 0.31, 0.33), Color(0.02, 0.16, 0.07), Color(0.70, 0.52, 0.02), Color(0.16, 0.03, 0.22)]
# traffic: weight = how common, v = usual speed m/s, tough = how hard it is to knock out of its lane
const TRAFFIC := {
	"hiace": {"mass": 1700.0, "w": 5, "v": 23.0, "paints": [Color(0.75, 0.75, 0.73)], "stops": true},
	"nexia": {"mass": 1050.0, "w": 4, "v": 21.0, "paints": [Color(0.62, 0.63, 0.64), Color(0.02, 0.06, 0.22), Color(0.35, 0.02, 0.02), Color(0.75, 0.75, 0.74)]},
	"logan": {"mass": 1080.0, "w": 5, "v": 22.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.40, 0.41, 0.43), Color(0.30, 0.015, 0.02), Color(0.03, 0.03, 0.035), Color(0.55, 0.50, 0.40)]},
	"corolla80": {"mass": 930.0, "w": 2, "v": 18.0, "paints": [Color(0.75, 0.75, 0.72), Color(0.30, 0.02, 0.02), Color(0.45, 0.42, 0.30)]},
	"passatb3": {"mass": 1250.0, "w": 3, "v": 23.0, "paints": [Color(0.1, 0.1, 0.2)]},
	"vaz2104": {"mass": 1080.0, "w": 2, "v": 16.0, "paints": [Color(0.05, 0.13, 0.35), Color(0.55, 0.53, 0.48), Color(0.33, 0.03, 0.02)]},
	"hilux": {"mass": 1900.0, "w": 3, "v": 22.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.04, 0.04, 0.045), Color(0.38, 0.39, 0.40)]},
	"bus": {"mass": 9500.0, "w": 1, "v": 17.0, "paints": [Color.WHITE]},
	"garbage": {"mass": 11000.0, "w": 1, "v": 14.0, "paints": [Color.WHITE]},
	"ambulance": {"mass": 4200.0, "w": 1, "v": 25.0, "paints": [Color.WHITE]},
}
