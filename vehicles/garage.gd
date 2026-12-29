class_name Garage
# Every car in the game. Names and badges live only here and in the model files, so they are easy to swap.
# mass kg, torque Nm, gears, drive, mu = tyre grip, brake m/s2, front = weight share on the front axle.
const SPECS := {
	"evo9": {"title": "ميتسوبيشي لانسر Evo IX", "mass": 1410.0, "torque": 392.0, "redline": 7400.0, "gears": [2.79, 1.95, 1.41, 1.03, 0.76], "final": 4.65, "drive": "awd", "split": 0.42, "lsd": 0.09, "mu": 1.30, "brake": 12.0, "front": 0.58, "cg": 0.46, "cda": 0.72, "down": 0.55, "hz": 1.95, "bar": 1.2, "sound": "turbo", "price": 5},
	"lancermid": {"roof": 1.11, "title": "ميتسوبيشي لانسر Evo X وايد", "mass": 1520.0, "torque": 422.0, "redline": 7000.0, "gears": [2.85, 1.95, 1.44, 1.10, 0.83], "final": 4.69, "drive": "awd", "split": 0.45, "lsd": 0.09, "mu": 1.32, "brake": 12.2, "front": 0.57, "cg": 0.45, "cda": 0.76, "down": 0.75, "hz": 2.0, "bar": 1.3, "sound": "turbo", "price": 5},
	"e36": {"title": "بي إم دبليو E36 M3", "mass": 1440.0, "torque": 350.0, "redline": 7600.0, "gears": [4.21, 2.49, 1.66, 1.24, 1.0], "final": 3.23, "drive": "rwd", "lsd": 0.08, "mu": 1.24, "brake": 11.6, "front": 0.51, "cg": 0.47, "cda": 0.66, "down": 0.35, "hz": 1.85, "bar": 1.1, "sound": "six", "price": 4},
	"w124": {"title": "مرسيدس W124 كوبيه", "mass": 1490.0, "torque": 310.0, "redline": 6400.0, "gears": [3.87, 2.25, 1.44, 1.0, 0.8], "final": 3.27, "drive": "rwd", "lsd": 0.05, "mu": 1.12, "brake": 10.6, "front": 0.54, "cg": 0.50, "cda": 0.62, "hz": 1.5, "sound": "six", "price": 3},
	"x5m": {"roof": 1.06, "title": "بي إم دبليو X5 M", "mass": 2310.0, "torque": 750.0, "redline": 7200.0, "gears": [5.0, 3.2, 2.14, 1.72, 1.31, 1.0, 0.82, 0.64], "final": 3.15, "drive": "awd", "split": 0.35, "lsd": 0.08, "down": 0.3, "bar": 1.4, "mu": 1.27, "brake": 11.8, "front": 0.53, "cg": 0.6, "cda": 0.96, "hz": 1.9, "sound": "turbo", "price": 5},
	"gclass": {"roof": 1.05, "title": "مرسيدس G كلاس", "mass": 2480.0, "torque": 620.0, "redline": 6300.0, "gears": [4.15, 2.40, 1.58, 1.17, 0.88, 0.70], "final": 3.9, "drive": "awd", "split": 0.4, "lsd": 0.05, "mu": 1.08, "brake": 10.2, "front": 0.52, "cg": 0.74, "cda": 1.55, "hz": 1.6, "sound": "six", "price": 4},
	"corolla22": {"title": "تويوتا كورولا 2022", "mass": 1310.0, "torque": 205.0, "redline": 6800.0, "gears": [3.60, 2.15, 1.48, 1.12, 0.88, 0.72], "final": 4.2, "drive": "fwd", "mu": 1.14, "brake": 10.8, "front": 0.61, "cg": 0.50, "cda": 0.61, "hz": 1.7, "sound": "four", "price": 3},
	"carens": {"roof": 1.07, "title": "كيا كارنز 2011", "mass": 1540.0, "torque": 215.0, "redline": 6500.0, "gears": [3.60, 1.95, 1.33, 1.00, 0.79], "final": 4.3, "drive": "fwd", "mu": 1.09, "brake": 10.3, "front": 0.59, "cg": 0.56, "cda": 0.78, "hz": 1.55, "sound": "four", "price": 2},
	"cerato": {"title": "كيا سيراتو 2011", "mass": 1245.0, "torque": 208.0, "redline": 6700.0, "gears": [3.62, 2.05, 1.37, 1.03, 0.84], "final": 4.25, "drive": "fwd", "mu": 1.13, "brake": 10.7, "front": 0.61, "cg": 0.50, "cda": 0.63, "hz": 1.7, "sound": "four", "price": 2},
	"mazda3": {"title": "مازدا 3", "mass": 1290.0, "torque": 230.0, "redline": 6800.0, "gears": [4.15, 2.40, 1.58, 1.17, 0.88, 0.70], "final": 3.9, "drive": "fwd", "mu": 1.15, "brake": 10.9, "front": 0.61, "cg": 0.49, "cda": 0.62, "hz": 1.75, "sound": "four", "price": 3},
	"p3008": {"roof": 1.04, "title": "بيجو 3008", "mass": 1380.0, "torque": 265.0, "redline": 6400.0, "gears": [4.15, 2.40, 1.58, 1.17, 0.88, 0.70], "final": 4.0, "drive": "fwd", "mu": 1.12, "brake": 10.6, "front": 0.6, "cg": 0.56, "cda": 0.76, "hz": 1.65, "sound": "turbo", "price": 3},
	"sentra": {"title": "نيسان سنترا", "mass": 1260.0, "torque": 205.0, "redline": 6500.0, "gears": [3.60, 1.95, 1.33, 1.00, 0.79], "final": 4.3, "drive": "fwd", "mu": 1.11, "brake": 10.5, "front": 0.61, "cg": 0.51, "cda": 0.66, "hz": 1.6, "sound": "four", "price": 2},
	"tucson": {"roof": 1.03, "title": "هيونداي توسان", "mass": 1540.0, "torque": 280.0, "redline": 6600.0, "gears": [4.15, 2.40, 1.58, 1.17, 0.88, 0.70], "final": 4.0, "drive": "awd", "split": 0.65, "lsd": 0.05, "mu": 1.13, "brake": 10.6, "front": 0.58, "cg": 0.57, "cda": 0.8, "hz": 1.65, "sound": "turbo", "price": 3},
	"sportage": {"roof": 1.13, "title": "كيا سبورتاج", "mass": 1500.0, "torque": 235.0, "redline": 6600.0, "gears": [4.15, 2.40, 1.58, 1.17, 0.88, 0.70], "final": 4.2, "drive": "fwd", "mu": 1.11, "brake": 10.5, "front": 0.59, "cg": 0.57, "cda": 0.84, "hz": 1.65, "sound": "four", "price": 3},
	"fortuner": {"roof": 1.1, "title": "تويوتا فورتشنر", "mass": 2130.0, "torque": 420.0, "redline": 5800.0, "gears": [4.15, 2.40, 1.58, 1.17, 0.88, 0.70], "final": 3.7, "drive": "awd", "split": 0.45, "lsd": 0.05, "mu": 1.05, "brake": 10.0, "front": 0.54, "cg": 0.68, "cda": 1.1, "hz": 1.5, "sound": "four", "price": 3},
	"duster": {"roof": 1.05, "title": "رينو داستر", "mass": 1290.0, "torque": 215.0, "redline": 6300.0, "gears": [4.15, 2.40, 1.58, 1.17, 0.88, 0.70], "final": 4.3, "drive": "awd", "split": 0.65, "lsd": 0.05, "mu": 1.09, "brake": 10.3, "front": 0.59, "cg": 0.58, "cda": 0.88, "hz": 1.6, "sound": "four", "price": 2},
	"swift": {"roof": 1.12, "title": "سوزوكي سويفت", "mass": 1020.0, "torque": 180.0, "redline": 6900.0, "gears": [3.60, 1.95, 1.33, 1.00, 0.79], "final": 4.4, "drive": "fwd", "mu": 1.14, "brake": 10.7, "front": 0.61, "cg": 0.51, "cda": 0.66, "hz": 1.75, "sound": "four", "price": 2},
	"aveo": {"title": "شيفروليه أفيو", "mass": 1080.0, "torque": 158.0, "redline": 6400.0, "gears": [3.60, 1.95, 1.33, 1.00, 0.79], "final": 4.4, "drive": "fwd", "mu": 1.08, "brake": 10.2, "front": 0.61, "cg": 0.52, "cda": 0.68, "hz": 1.6, "sound": "four", "price": 1},
	"logan": {"roof": 1.24, "title": "رينو لوجان", "mass": 1040.0, "torque": 188.0, "redline": 6400.0, "gears": [3.73, 2.05, 1.39, 1.03, 0.80], "final": 4.5, "drive": "fwd", "mu": 1.10, "brake": 10.4, "front": 0.61, "cg": 0.52, "cda": 0.76, "hz": 1.6, "sound": "four", "price": 2},
	"corolla80": {"title": "تويوتا كورولا KE80", "mass": 900.0, "torque": 138.0, "redline": 6600.0, "gears": [3.55, 1.90, 1.31, 0.97, 0.82], "final": 4.3, "drive": "fwd", "mu": 1.08, "brake": 10.0, "front": 0.60, "cg": 0.49, "cda": 0.70, "hz": 1.6, "sound": "four", "price": 1},
	"lada2107b": {"title": "لادا 2107", "mass": 1030.0, "torque": 178.0, "redline": 6300.0, "gears": [3.67, 2.10, 1.36, 1.0, 0.82], "final": 3.9, "drive": "rwd", "lsd": 0.05, "mu": 1.05, "brake": 9.8, "front": 0.53, "cg": 0.52, "cda": 0.86, "hz": 1.5, "sound": "four", "price": 1},
	"vaz2104": {"title": "لادا 2104 ستيشن", "mass": 1060.0, "torque": 178.0, "redline": 6300.0, "gears": [3.67, 2.10, 1.36, 1.0, 0.82], "final": 4.1, "drive": "rwd", "lsd": 0.05, "mu": 1.05, "brake": 9.7, "front": 0.50, "cg": 0.54, "cda": 0.88, "hz": 1.5, "sound": "four", "price": 1},
	"punto": {"roof": 1.26, "title": "فيات بونتو GT", "mass": 1000.0, "torque": 168.0, "redline": 6600.0, "gears": [3.91, 2.24, 1.52, 1.16, 0.92], "final": 3.9, "drive": "fwd", "mu": 1.09, "brake": 10.3, "front": 0.62, "cg": 0.51, "cda": 0.66, "hz": 1.65, "sound": "four", "price": 1},
	"golf4": {"roof": 0.98, "title": "جولف 4 R32", "mass": 1480.0, "torque": 330.0, "redline": 6900.0, "gears": [3.36, 2.09, 1.47, 1.15, 0.93, 0.76], "final": 4.0, "drive": "awd", "split": 0.6, "lsd": 0.06, "mu": 1.20, "brake": 11.3, "front": 0.60, "cg": 0.48, "cda": 0.68, "down": 0.2, "hz": 1.85, "bar": 1.1, "sound": "six", "price": 4},
	"astra": {"roof": 1.03, "title": "أوبل أسترا GTC", "mass": 1410.0, "torque": 255.0, "redline": 6600.0, "gears": [3.82, 2.16, 1.48, 1.07, 0.88, 0.74], "final": 3.9, "drive": "fwd", "mu": 1.16, "brake": 11.0, "front": 0.61, "cg": 0.50, "cda": 0.67, "hz": 1.75, "sound": "turbo", "price": 3},
	"p930": {"roof": 0.95, "title": "بورش 911 تيربو 1975", "mass": 1210.0, "torque": 372.0, "redline": 6800.0, "gears": [2.25, 1.60, 1.08, 0.76], "final": 4.22, "drive": "rwd", "lsd": 0.10, "mu": 1.22, "brake": 11.2, "front": 0.42, "cg": 0.45, "cda": 0.68, "down": 0.3, "hz": 1.85, "bar": 1.1, "sound": "turbo", "price": 5},
	"w212": {"roof": 0.97, "title": "مرسيدس E كلاس", "mass": 1735.0, "torque": 400.0, "redline": 6400.0, "gears": [4.38, 2.86, 1.92, 1.37, 1.0, 0.82, 0.73], "final": 2.9, "drive": "rwd", "lsd": 0.05, "mu": 1.17, "brake": 11.1, "front": 0.52, "cg": 0.50, "cda": 0.60, "hz": 1.6, "sound": "six", "price": 4},
	"lc200": {"roof": 1.10, "title": "تويوتا لاند كروزر", "mass": 2580.0, "torque": 560.0, "redline": 5900.0, "gears": [3.33, 1.96, 1.35, 1.0, 0.73, 0.59], "final": 3.9, "drive": "awd", "split": 0.42, "lsd": 0.05, "mu": 1.08, "brake": 10.2, "front": 0.52, "cg": 0.70, "cda": 1.15, "hz": 1.55, "bar": 1.2, "sound": "six", "price": 4},
	"trackhawk": {"roof": 1.10, "title": "جيب تراك هوك", "mass": 2430.0, "torque": 870.0, "redline": 6300.0, "gears": [4.71, 3.14, 2.10, 1.67, 1.29, 1.0, 0.84, 0.67], "final": 3.1, "drive": "awd", "split": 0.40, "lsd": 0.08, "mu": 1.24, "brake": 11.6, "front": 0.55, "cg": 0.62, "cda": 1.0, "down": 0.25, "hz": 1.85, "bar": 1.4, "sound": "turbo", "price": 5},
	"amggt": {"roof": 0.95, "seat_z": 0.42, "title": "مرسيدس AMG GT", "mass": 1615.0, "torque": 650.0, "redline": 7200.0, "gears": [3.40, 2.19, 1.63, 1.29, 1.03, 0.84, 0.63], "final": 3.67, "drive": "rwd", "lsd": 0.10, "mu": 1.33, "brake": 12.4, "front": 0.47, "cg": 0.43, "cda": 0.70, "down": 0.7, "hz": 2.0, "bar": 1.3, "sound": "turbo", "price": 5},
	"sunny16": {"title": "نيسان صني N16", "mass": 1110.0, "torque": 178.0, "redline": 6500.0, "gears": [3.33, 1.96, 1.29, 0.98, 0.78], "final": 4.3, "drive": "fwd", "mu": 1.10, "brake": 10.3, "front": 0.61, "cg": 0.50, "cda": 0.66, "hz": 1.6, "sound": "four", "price": 1},
	"sunny17": {"roof": 1.13, "title": "نيسان صني N17", "mass": 1070.0, "torque": 182.0, "redline": 6500.0, "gears": [3.73, 2.05, 1.39, 1.03, 0.82], "final": 4.2, "drive": "fwd", "mu": 1.11, "brake": 10.5, "front": 0.61, "cg": 0.51, "cda": 0.64, "hz": 1.6, "sound": "four", "price": 2},
	"lanosh": {"title": "دايو لانوس 2009", "mass": 1050.0, "torque": 176.0, "redline": 6400.0, "gears": [3.60, 2.05, 1.36, 1.02, 0.80], "final": 4.2, "drive": "fwd", "mu": 1.1, "brake": 10.2, "front": 0.62, "cg": 0.5, "cda": 0.66, "hz": 1.6, "sound": "four", "price": 1},
	"lacetti": {"title": "أوبترا سبور 2008", "mass": 1190.0, "torque": 206.0, "redline": 6600.0, "gears": [3.60, 2.05, 1.36, 1.02, 0.80], "final": 4.3, "drive": "fwd", "mu": 1.14, "brake": 10.7, "front": 0.61, "cg": 0.48, "cda": 0.64, "hz": 1.75, "sound": "four", "price": 2},
	"gentra": {"title": "أوبترا 2013", "mass": 1240.0, "torque": 228.0, "redline": 6500.0, "gears": [3.77, 2.05, 1.37, 1.04, 0.84, 0.69], "final": 4.2, "drive": "fwd", "mu": 1.15, "brake": 10.7, "front": 0.61, "cg": 0.5, "cda": 0.63, "hz": 1.65, "sound": "four", "price": 2},
	"accent": {"title": "هيونداي أكسنت 2013", "mass": 1140.0, "torque": 196.0, "redline": 6700.0, "gears": [3.77, 2.05, 1.37, 1.04, 0.84, 0.69], "final": 4.3, "drive": "fwd", "mu": 1.12, "brake": 10.6, "front": 0.61, "cg": 0.5, "cda": 0.62, "hz": 1.65, "sound": "four", "price": 2},
	"k4": {"title": "كيا K4 هاتشباك 2025", "mass": 1390.0, "torque": 272.0, "redline": 6500.0, "gears": [4.71, 3.14, 2.10, 1.67, 1.29, 1.0, 0.84, 0.67], "final": 3.4, "drive": "fwd", "mu": 1.17, "brake": 11.0, "front": 0.6, "cg": 0.49, "cda": 0.6, "hz": 1.75, "sound": "turbo", "price": 3},
	"tiggo8": {"title": "شيري تيجو 8 برو 2022", "mass": 1650.0, "torque": 330.0, "redline": 5800.0, "gears": [3.60, 2.25, 1.55, 1.15, 0.90, 0.75, 0.62], "final": 4.2, "drive": "fwd", "mu": 1.14, "brake": 10.8, "front": 0.58, "cg": 0.57, "cda": 0.8, "hz": 1.6, "sound": "turbo", "price": 3},
	"id6": {"title": "فولكس ID.6 2021", "mass": 2280.0, "torque": 300.0, "redline": 9000.0, "gears": [1.0, 0.58], "final": 10.5, "drive": "awd", "split": 0.35, "lsd": 0.05, "mu": 1.17, "brake": 11.1, "front": 0.49, "cg": 0.5, "cda": 0.74, "hz": 1.6, "sound": "four", "price": 4},
	"p508gt": {"title": "بيجو 508 GT 2019", "mass": 1500.0, "torque": 330.0, "redline": 6300.0, "gears": [4.71, 3.14, 2.10, 1.67, 1.29, 1.0, 0.84, 0.67], "final": 3.4, "drive": "fwd", "mu": 1.18, "brake": 11.1, "front": 0.6, "cg": 0.47, "cda": 0.58, "hz": 1.75, "sound": "turbo", "price": 3},
	"p508": {"title": "بيجو 508 PSE 2021", "mass": 1800.0, "torque": 480.0, "redline": 6400.0, "gears": [4.71, 3.14, 2.10, 1.67, 1.29, 1.0, 0.84, 0.67], "final": 3.4, "drive": "awd", "split": 0.60, "lsd": 0.06, "down": 0.2, "bar": 1.2, "mu": 1.24, "brake": 11.7, "front": 0.58, "cg": 0.47, "cda": 0.6, "hz": 1.9, "sound": "turbo", "price": 4},
	"octrs": {"title": "سكودا أوكتافيا RS 2020", "mass": 1480.0, "torque": 372.0, "redline": 6600.0, "gears": [3.60, 2.25, 1.55, 1.15, 0.90, 0.75, 0.62], "final": 4.0, "drive": "fwd", "lsd": 0.06, "down": 0.15, "bar": 1.1, "mu": 1.2, "brake": 11.3, "front": 0.6, "cg": 0.47, "cda": 0.6, "hz": 1.85, "sound": "turbo", "price": 4},
	"octpro": {"title": "سكودا أوكتافيا برو 2021", "mass": 1470.0, "torque": 378.0, "redline": 6600.0, "gears": [3.60, 2.25, 1.55, 1.15, 0.90, 0.75, 0.62], "final": 4.0, "drive": "fwd", "lsd": 0.06, "down": 0.15, "bar": 1.1, "mu": 1.205, "brake": 11.35, "front": 0.6, "cg": 0.47, "cda": 0.6, "hz": 1.85, "sound": "turbo", "price": 4},
	"oct24": {"title": "سكودا أوكتافيا 2024", "mass": 1465.0, "torque": 388.0, "redline": 6700.0, "gears": [3.60, 2.25, 1.55, 1.15, 0.90, 0.75, 0.62], "final": 4.0, "drive": "fwd", "lsd": 0.07, "down": 0.18, "bar": 1.1, "mu": 1.215, "brake": 11.4, "front": 0.6, "cg": 0.47, "cda": 0.59, "hz": 1.85, "sound": "turbo", "price": 4},
	"formentor": {"title": "كوبرا فورمينتور 2021", "mass": 1640.0, "torque": 420.0, "redline": 6700.0, "gears": [3.60, 2.25, 1.55, 1.15, 0.90, 0.75, 0.62], "final": 4.1, "drive": "awd", "split": 0.60, "lsd": 0.06, "down": 0.2, "bar": 1.2, "mu": 1.22, "brake": 11.5, "front": 0.58, "cg": 0.51, "cda": 0.7, "hz": 1.85, "sound": "turbo", "price": 4},
	"leon": {"title": "كوبرا ليون 2025", "mass": 1470.0, "torque": 410.0, "redline": 6800.0, "gears": [3.60, 2.25, 1.55, 1.15, 0.90, 0.75, 0.62], "final": 4.1, "drive": "fwd", "lsd": 0.08, "down": 0.25, "bar": 1.2, "mu": 1.235, "brake": 11.6, "front": 0.6, "cg": 0.46, "cda": 0.63, "hz": 1.9, "sound": "turbo", "price": 4},
	"w204": {"title": "مرسيدس C300 W204", "mass": 1610.0, "torque": 350.0, "redline": 6700.0, "gears": [4.38, 2.86, 1.92, 1.37, 1.0, 0.82, 0.73], "final": 3.1, "drive": "rwd", "lsd": 0.05, "mu": 1.18, "brake": 11.1, "front": 0.52, "cg": 0.48, "cda": 0.6, "hz": 1.7, "sound": "six", "price": 4},
	"f30": {"title": "بي إم دبليو F30 340i", "mass": 1570.0, "torque": 475.0, "redline": 7000.0, "gears": [4.71, 3.14, 2.10, 1.67, 1.29, 1.0, 0.84, 0.67], "final": 3.0, "drive": "rwd", "lsd": 0.07, "down": 0.2, "bar": 1.1, "mu": 1.21, "brake": 11.4, "front": 0.51, "cg": 0.47, "cda": 0.58, "hz": 1.8, "sound": "six", "price": 5},
	"f80": {"title": "بي إم دبليو M3 F80", "mass": 1595.0, "torque": 550.0, "redline": 7600.0, "gears": [4.71, 3.14, 2.10, 1.67, 1.29, 1.0, 0.84, 0.67], "final": 3.0, "drive": "rwd", "lsd": 0.09, "down": 0.2, "bar": 1.1, "mu": 1.29, "brake": 12.2, "front": 0.51, "cg": 0.47, "cda": 0.58, "hz": 1.8, "sound": "six", "price": 5},
	"elantra": {"title": "هيونداي النترا MD 2016", "mass": 1225.0, "torque": 200.0, "redline": 6800.0, "gears": [3.77, 2.05, 1.37, 1.04, 0.84, 0.69], "final": 4.2, "drive": "fwd", "mu": 1.13, "brake": 10.7, "front": 0.61, "cg": 0.49, "cda": 0.60, "hz": 1.7, "sound": "four", "price": 2},
	"jact5": {"roof": 1.05, "title": "جاك T5", "mass": 1325.0, "torque": 225.0, "redline": 6000.0, "gears": [3.92, 2.30, 1.52, 1.13, 0.86, 0.69], "final": 4.4, "drive": "fwd", "mu": 1.10, "brake": 10.5, "front": 0.59, "cg": 0.56, "cda": 0.78, "hz": 1.6, "sound": "four", "price": 2},
	"jacs3": {"roof": 1.02, "title": "جاك S3", "mass": 1270.0, "torque": 200.0, "redline": 6300.0, "gears": [3.80, 2.18, 1.44, 1.06, 0.83, 0.68], "final": 4.4, "drive": "fwd", "mu": 1.10, "brake": 10.5, "front": 0.60, "cg": 0.55, "cda": 0.76, "hz": 1.6, "sound": "four", "price": 2},
	"xlv": {"roof": 1.12, "title": "تيفولي XLV 2018", "mass": 1405.0, "torque": 212.0, "redline": 6300.0, "gears": [4.04, 2.37, 1.56, 1.16, 0.85, 0.67], "final": 4.2, "drive": "fwd", "mu": 1.10, "brake": 10.5, "front": 0.59, "cg": 0.56, "cda": 0.80, "hz": 1.6, "sound": "four", "price": 2},
}
# work vehicles: driven only in their own kind of race, never bought. closed = nobody is seen through the glass, no cabin
const WORK := {
	"hiace": {"title": "تويوتا هايس", "mass": 2150.0, "torque": 330.0, "redline": 4800.0, "gears": [4.4, 2.5, 1.55, 1.0, 0.82], "final": 3.9, "drive": "rwd", "mu": 1.08, "brake": 10.2, "front": 0.52, "cg": 0.55, "cda": 1.15, "hz": 1.7, "bar": 1.5, "sound": "four", "price": 1, "closed": true},
}
static func spec(id: String) -> Dictionary: return SPECS.get(id, WORK.get(id, {}))
const PAINTS := [Color(0.40, 0.006, 0.008), Color(0.72, 0.73, 0.74), Color(0.012, 0.012, 0.014), Color(0.012, 0.055, 0.30), Color(0.75, 0.33, 0.01), Color(0.30, 0.31, 0.33), Color(0.02, 0.16, 0.07), Color(0.70, 0.52, 0.02), Color(0.16, 0.03, 0.22), Color(0.02, 0.34, 0.38), Color(0.34, 0.22, 0.12), Color(0.62, 0.10, 0.22)]
# what the owner may change: how it shines, rims, height, drawing, horn. The first of each is how the car came
const RIMS := [Color(0, 0, 0, 0), Color(0.012, 0.012, 0.014, 1), Color(0.72, 0.73, 0.75, 1), Color(0.62, 0.36, 0.06, 1), Color(0.50, 0.01, 0.012, 1), Color(0.02, 0.09, 0.42, 1), Color(0.80, 0.80, 0.80, 1)]
const RIM_NAMES := ["الأصلي", "أسود", "فضي", "دهبي", "أحمر", "أزرق", "أبيض"]
const ART_NAMES := ["سادة", "خطين", "خط جنب", "لونين", "مربعات", "نار"]
const LOWS := [0.0, 0.045, -0.05]        # metres the body comes down
const HORNS := ["horn", "horn_small", "horn_deep", "horn_old", "horn_sport", "horn_tune", "horn_bus"]
const HORN_NAMES := ["عادي", "رفيع", "تخين", "قديم", "سبور", "نغمة", "أتوبيس"]
static func trim(q: Variant) -> Dictionary:   # from the settings or another computer: only known choices pass
	var o := {"matt": 0, "rim": 0, "low": 0, "art": 0, "horn": 0, "plate": "", "kit": {}}
	if not q is Dictionary: return o
	var top := {"matt": 1, "rim": RIMS.size() - 1, "low": 2, "art": ART_NAMES.size() - 1, "horn": HORNS.size() - 1}
	for k in top: if (q as Dictionary).get(k) is int or q.get(k) is float: o[k] = clampi(int(q[k]), 0, top[k])
	if q.get("plate") is String: o.plate = plate(q.plate)
	o.kit = preload("res://visual/custom.gd").small(q.get("kit"))   # the workshop: only what is not as it left the factory
	if o.kit.get("low", 0): o.low = o.kit.low % 3
	return o
# ---- number plates: one to three letters and one to four digits, kept as "نبص ٤٦٢٩" ----
const LETTERS := "ابجدرسصطعفقلمنهوي"          # the letters real plates use
const DIGITS := "٠١٢٣٤٥٦٧٨٩"
static func letters(s: String) -> String:
	var o := ""; var same := {"أ": "ا", "إ": "ا", "آ": "ا", "ى": "ي", "ة": "ه", "ئ": "ي", "ؤ": "و"}
	for c in s:
		c = same.get(c, c)
		if LETTERS.contains(c) and o.length() < 3: o += c
	return o
static func digits(s: String) -> String:
	var o := ""
	for c in s:
		var i := "0123456789".find(c); if i < 0: i = "۰۱۲۳۴۵۶۷۸۹".find(c)
		if i >= 0: c = DIGITS[i]
		if DIGITS.contains(c) and o.length() < 4 and not (o == "" and c == "٠"): o += c
	return o
static func plate(s: String) -> String: var a := letters(s); var b := digits(s); return a + " " + b if a != "" and b != "" else ""
static func plate_price(s: String) -> int:   # fewer signs and nicer patterns cost more
	var a := letters(s); var b := digits(s); var n := b.length()
	if a == "" or n == 0: return 0
	var p: float = [9000.0, 3500.0, 1200.0, 500.0][n - 1] * [2.2, 1.5, 1.0][a.length() - 1]; var v := Array(b.split("")).map(func(c): return DIGITS.find(c)); var up := n > 2; var down := n > 2; var one := n > 1; var twin: bool = n == 4 and (v[0] == v[1] and v[2] == v[3] or v[0] == v[2] and v[1] == v[3])
	for i in range(1, n): up = up and v[i] == v[i - 1] + 1; down = down and v[i] == v[i - 1] - 1; one = one and v[i] == v[0]
	if one: p *= 5.0
	elif up or down: p *= 3.5
	elif n > 1 and int("".join(v.slice(1))) == 0: p *= 3.0                    # 7000, 500, 20
	elif twin: p *= 2.4
	elif n > 2 and b == b.reverse(): p *= 2.0
	if a.length() > 1 and a.count(a[0]) == a.length(): p *= 1.8
	return int(snappedf(minf(p, 60000.0), 100.0))
static func plate_rank(p: int) -> String: return "عادية" if p < 1000 else "مميزة" if p < 4000 else "نادرة" if p < 12000 else "أسطورية"
# traffic: weight = how common, v = usual speed m/s, tough = how hard it is to knock out of its lane
const TRAFFIC := {
	"hiace": {"mass": 1700.0, "w": 5, "v": 23.0, "paints": [Color(0.75, 0.75, 0.73)], "stops": true},
	"sunny16": {"driver": true, "mass": 1140.0, "w": 5, "v": 22.0, "paints": [Color(0.62, 0.63, 0.64), Color(0.75, 0.75, 0.74), Color(0.02, 0.06, 0.22), Color(0.35, 0.02, 0.02)]},
	"sunny17": {"roof": 1.13, "driver": true, "mass": 1100.0, "w": 5, "v": 23.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.45, 0.46, 0.48), Color(0.03, 0.03, 0.035), Color(0.33, 0.015, 0.02)]},
	"jact5": {"roof": 1.05, "driver": true, "mass": 1360.0, "w": 2, "v": 24.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.45, 0.46, 0.48), Color(0.55, 0.12, 0.01)]},
	"logan": {"driver": true, "mass": 1080.0, "w": 5, "v": 22.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.40, 0.41, 0.43), Color(0.30, 0.015, 0.02), Color(0.03, 0.03, 0.035), Color(0.55, 0.50, 0.40)]},
	"corolla80": {"driver": true, "mass": 930.0, "w": 1, "v": 18.0, "paints": [Color(0.75, 0.75, 0.72), Color(0.30, 0.02, 0.02), Color(0.45, 0.42, 0.30)]},
	"passatb3": {"roof": 1.0, "driver": true, "mass": 1250.0, "w": 1, "v": 23.0, "paints": [Color(0.1, 0.1, 0.2)]},
	"vaz2104": {"driver": true, "mass": 1080.0, "w": 1, "v": 16.0, "paints": [Color(0.05, 0.13, 0.35), Color(0.55, 0.53, 0.48), Color(0.33, 0.03, 0.02)]},
	"hilux": {"roof": 1.0, "driver": true, "mass": 1900.0, "w": 3, "v": 22.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.04, 0.04, 0.045), Color(0.38, 0.39, 0.40)]},
	"aveo": {"driver": true, "mass": 1100.0, "w": 5, "v": 21.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.45, 0.46, 0.48), Color(0.03, 0.03, 0.035), Color(0.33, 0.015, 0.02)]},
	"sentra": {"driver": true, "mass": 1290.0, "w": 5, "v": 24.0, "paints": [Color(0.45, 0.46, 0.48), Color(0.75, 0.75, 0.74), Color(0.16, 0.165, 0.175), Color(0.03, 0.03, 0.035)]},
	"jacs3": {"roof": 1.02, "driver": true, "mass": 1300.0, "w": 2, "v": 24.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.36, 0.13, 0.03), Color(0.45, 0.46, 0.48)]},
	"duster": {"roof": 1.05, "driver": true, "mass": 1330.0, "w": 4, "v": 23.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.42, 0.14, 0.03), Color(0.16, 0.165, 0.175)]},
	"tucson": {"roof": 1.03, "driver": true, "mass": 1580.0, "w": 3, "v": 25.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.03, 0.03, 0.035), Color(0.03, 0.08, 0.24), Color(0.45, 0.46, 0.48)]},
	"sportage": {"roof": 1.13, "driver": true, "mass": 1540.0, "w": 3, "v": 25.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.16, 0.165, 0.175), Color(0.03, 0.03, 0.035)]},
	"fortuner": {"roof": 1.1, "driver": true, "mass": 2180.0, "w": 2, "v": 26.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.03, 0.03, 0.035)]},
	"swift": {"roof": 1.12, "driver": true, "mass": 1050.0, "w": 3, "v": 21.0, "paints": [Color(0.33, 0.015, 0.02), Color(0.75, 0.75, 0.74), Color(0.03, 0.08, 0.24)]},
	"p3008": {"roof": 1.04, "driver": true, "mass": 1420.0, "w": 2, "v": 25.0, "paints": [Color(0.16, 0.165, 0.175), Color(0.75, 0.75, 0.74)]},
	"corolla22": {"driver": true, "mass": 1340.0, "w": 5, "v": 25.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.45, 0.46, 0.48), Color(0.03, 0.03, 0.035), Color(0.16, 0.165, 0.175)]},
	"carens": {"roof": 1.07, "driver": true, "mass": 1570.0, "w": 4, "v": 23.0, "paints": [Color(0.45, 0.46, 0.48), Color(0.75, 0.75, 0.74), Color(0.03, 0.03, 0.035), Color(0.03, 0.08, 0.24)]},
	"cerato": {"driver": true, "mass": 1275.0, "w": 5, "v": 24.0, "paints": [Color(0.45, 0.46, 0.48), Color(0.75, 0.75, 0.74), Color(0.03, 0.03, 0.035), Color(0.33, 0.015, 0.02)]},
	# no cabin inside: dark windows, one light piece from 32 m on
	"e90": {"mass": 1450.0, "w": 4, "v": 27.0, "paints": [Color(0.03, 0.03, 0.035), Color(0.75, 0.75, 0.74), Color(0.45, 0.46, 0.48), Color(0.03, 0.08, 0.24)]},
	"w222": {"mass": 2000.0, "w": 3, "v": 27.0, "paints": [Color(0.03, 0.03, 0.035), Color(0.45, 0.46, 0.48), Color(0.03, 0.08, 0.24)]},
	"amarok": {"mass": 2050.0, "w": 3, "v": 23.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.16, 0.165, 0.175), Color(0.45, 0.46, 0.48)]},
	"p504": {"mass": 1300.0, "w": 3, "v": 19.0, "paints": [Color(0.75, 0.75, 0.74), Color(0.20, 0.30, 0.42), Color(0.55, 0.50, 0.40)]},
	"sprinter2": {"mass": 2600.0, "w": 4, "v": 23.0, "paints": [Color(0.75, 0.75, 0.74)], "stops": true},
	"etalon": {"mass": 5200.0, "w": 2, "v": 18.0, "paints": [Color(0.75, 0.42, 0.03), Color(0.75, 0.75, 0.74), Color(0.05, 0.16, 0.38)], "stops": true},
	"kamaz": {"mass": 11000.0, "w": 2, "v": 16.0, "paints": [Color(0.62, 0.16, 0.02), Color(0.10, 0.22, 0.38), Color(0.12, 0.25, 0.14)]},
	"dump": {"mass": 12500.0, "w": 2, "v": 16.0, "paints": [Color.WHITE]},
	"tanker": {"mass": 14000.0, "w": 1, "v": 15.0, "paints": [Color.WHITE]},
	"bus": {"mass": 9500.0, "w": 1, "v": 17.0, "paints": [Color.WHITE]},
	"garbage": {"mass": 11000.0, "w": 1, "v": 14.0, "paints": [Color.WHITE]},
	"ambulance": {"mass": 4200.0, "w": 1, "v": 25.0, "paints": [Color.WHITE]},
}
static func powers(id: String) -> Array:   # speed, pull, grip, brakes: 0..1
	var s: Dictionary = SPECS[id]; var top: float = s.redline / 60 * TAU * 0.31 / (s.gears[-1] * s.final) * 3.6; var drag := pow(s.torque * s.redline / 9549.0 * 1000 * 0.62 / (0.6 * s.get("cda", 0.68)), 0.333) * 3.6
	return [clampf(minf(top, drag) / 285.0, 0.05, 1), clampf(s.torque / s.mass * 3.4, 0.05, 1), clampf((s.mu - 0.75) / 0.6, 0.05, 1), clampf((s.brake - 7) / 5.5, 0.05, 1)]
