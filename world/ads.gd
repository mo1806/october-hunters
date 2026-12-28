class_name Ads
# Adverts along the road for things that really exist. Set in plain letters and simple drawings of our own (no copied logos, no made-up offers): the name and
# what it is. dev/ads.tscn draws them into assets/ads. Every race picks its own dozen from its seed, so no two games look the same and all players see the same.
# id, Arabic, English, what it is, ground, second colour, letters, drawing
const ALL := [
	["vodafone", "فودافون", "Vodafone", "موبايل وإنترنت", "#e60000", "#a80000", "#ffffff", "phone"], ["orange", "أورنچ", "Orange", "موبايل وإنترنت", "#141414", "#ff7900", "#ffffff", "phone"],
	["eand", "إي آند", "e& Egypt", "موبايل وإنترنت", "#e00800", "#4b0f0b", "#ffffff", "phone"], ["we", "وي", "WE", "موبايل وإنترنت أرضي", "#5c2d91", "#8c4fd0", "#ffffff", "phone"],
	["pepsi", "بيبسي", "Pepsi", "ساقعة", "#0b3fa8", "#d6001c", "#ffffff", "can"], ["coke", "كوكاكولا", "Coca-Cola", "ساقعة", "#e00012", "#8c000b", "#ffffff", "can"],
	["redbull", "ريد بول", "Red Bull", "مشروب طاقة", "#14285a", "#c9ced6", "#ffc906", "can"], ["schweppes", "شويبس", "Schweppes", "ساقعة", "#12472f", "#e8c43a", "#ffffff", "can"],
	["chipsy", "شيبسي", "Chipsy", "بطاطس", "#f4b400", "#c8102e", "#7a0a18", "bag"], ["doritos", "دوريتوس", "Doritos", "تورتيلا بالجبنة", "#16161a", "#e2531c", "#ffffff", "bag"],
	["bigchips", "بيج شيبس", "Big Chips", "بطاطس", "#c21a1f", "#f6c21b", "#ffffff", "bag"], ["molto", "مولتو", "Molto", "كرواسون", "#5a2413", "#e9a43a", "#ffffff", "bread"],
	["juhayna", "جهينة", "Juhayna", "لبن وعصير", "#0a62b0", "#7cc242", "#ffffff", "milk"], ["domty", "دومتي", "Domty", "جبنة وساندوتشات", "#d61f26", "#f8e9c8", "#ffffff", "bread"],
	["beyti", "بيتي", "Beyti", "لبن وعصير", "#0f7a43", "#e8f3e6", "#ffffff", "milk"], ["nescafe", "نسكافيه", "Nescafé", "قهوة", "#7a1418", "#3a1a12", "#ffffff", "cup"],
	["elaroosa", "شاي العروسة", "El Arosa Tea", "شاي", "#b8141c", "#f3c12c", "#ffffff", "cup"], ["abuauf", "أبو عوف", "Abu Auf", "مكسرات وقهوة", "#3b2314", "#c98a3a", "#ffffff", "cup"],
	["mcd", "ماكدونالدز", "McDonald's", "برجر", "#b5121b", "#ffc20e", "#ffffff", "burger"], ["bazooka", "بازوكا", "Bazooka", "فراخ وساندوتشات", "#ffcf00", "#d3121b", "#141414", "burger"],
	["cookdoor", "كوك دور", "Cook Door", "ساندوتشات", "#d4131b", "#ffd21f", "#ffffff", "burger"], ["buffalo", "بافلو برجر", "Buffalo Burger", "برجر", "#141416", "#f0a51c", "#ffffff", "burger"],
	["tahrir", "كشري التحرير", "Koshary El Tahrir", "كشري", "#a3141a", "#f2c230", "#ffffff", "bowl"], ["elabd", "العبد", "El Abd", "حلويات", "#5a1626", "#e8c37a", "#ffffff", "bread"],
	["talabat", "طلبات", "talabat", "أكل لحد باب البيت", "#ff5a00", "#fff1e6", "#ffffff", "box"], ["breadfast", "بريدفاست", "Breadfast", "بقالة لحد باب البيت", "#aa0082", "#f7d4ee", "#ffffff", "box"],
	["amazon", "أمازون", "Amazon.eg", "تسوّق أونلاين", "#141f2e", "#ff9900", "#ffffff", "box"], ["noon", "نون", "noon", "تسوّق أونلاين", "#f8e71c", "#2a2a2a", "#1b1b1b", "box"],
	["jumia", "جوميا", "Jumia", "تسوّق أونلاين", "#1f1f22", "#f68b1e", "#ffffff", "box"], ["btech", "بي تك", "B.TECH", "أجهزة", "#f36f21", "#1f3b7a", "#ffffff", "box"],
	["fawry", "فوري", "Fawry", "دفع الفواتير", "#ffd400", "#0d5fa8", "#0b3f7a", "card"], ["instapay", "إنستاباي", "InstaPay", "تحويل فلوس", "#4b1f7a", "#ef7f1a", "#ffffff", "card"],
	["cib", "البنك التجاري الدولي", "CIB", "بنك", "#0b3f7a", "#f08a1c", "#ffffff", "card"], ["nbe", "البنك الأهلي المصري", "NBE", "بنك", "#0a6b3c", "#f3c12c", "#ffffff", "card"],
	["bm", "بنك مصر", "Banque Misr", "بنك", "#7c1530", "#c9a227", "#ffffff", "card"], ["valu", "ڤاليو", "valU", "تقسيط", "#00a59b", "#0b3c49", "#ffffff", "card"],
	["palmhills", "بالم هيلز", "Palm Hills", "كمبوندات", "#1d4a37", "#c7a866", "#ffffff", "house"], ["sodic", "سوديك", "SODIC", "كمبوندات", "#20242c", "#d8432b", "#ffffff", "house"],
	["mountainview", "ماونتن فيو", "Mountain View", "كمبوندات", "#0f4c81", "#8fd0e8", "#ffffff", "house"], ["ora", "أورا", "ORA", "كمبوندات", "#1b1b1d", "#b9975b", "#ffffff", "house"],
	["kia", "كيا", "KIA", "عربيات", "#0d1418", "#bb162b", "#ffffff", "car"], ["toyota", "تويوتا", "TOYOTA", "عربيات", "#d8101e", "#1b1b1d", "#ffffff", "car"],
	["hyundai", "هيونداي", "HYUNDAI", "عربيات", "#0b2f6b", "#8fb0d8", "#ffffff", "car"], ["mg", "إم چي", "MG", "عربيات", "#8c0f16", "#d8d8dc", "#ffffff", "car"],
	["mobil1", "موبيل ١", "Mobil 1", "زيت موتور", "#101a4a", "#d01020", "#ffffff", "oil"], ["shell", "شل", "Shell Helix", "زيت موتور", "#ffd500", "#dd1d21", "#b01116", "oil"],
	["uber", "أوبر", "Uber", "مشاوير", "#000000", "#3a3a3e", "#ffffff", "car"], ["indrive", "إن درايف", "inDrive", "مشاوير", "#c1f11d", "#1b1d21", "#141414", "car"]]
const TALL := 8                 # different portrait adverts in one race
const WIDE := 12                # different billboards in one race
static var seed_ := 0
static var tall: Array[ShaderMaterial] = []   # the places a poster can hang; a new race changes what is on them
static var wide: Array[ShaderMaterial] = []
static var wrap: Array[ShaderMaterial] = []
static func mats() -> void:
	if tall.size(): return
	var sh: Shader = load("res://shaders/poster.gdshader")
	for i in TALL:
		for a in [tall, wrap]: var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("times", Vector2(1, 1) if a == tall else Vector2(2, 2)); m.set_shader_parameter("turn", 0.0 if a == tall else 0.5); a.append(m)
	for i in WIDE: var m := ShaderMaterial.new(); m.shader = sh; wide.append(m)
	pick(seed_ if seed_ else randi())
static func pick(s: int) -> void:   # called when the menu opens and before every race
	if tall.is_empty():
		seed_ = s; mats(); return
	seed_ = s; var r := RandomNumberGenerator.new(); r.seed = s * 7919 + 13; var bag := range(ALL.size())
	for i in range(bag.size() - 1, 0, -1): var j := r.randi_range(0, i); var x: int = bag[i]; bag[i] = bag[j]; bag[j] = x
	for i in TALL:
		var t: Texture2D = load("res://assets/ads/%s_t.png" % ALL[bag[i]][0])
		for a in [tall, wrap]: a[i].set_shader_parameter("pic", t)
	for i in WIDE: wide[i].set_shader_parameter("pic", load("res://assets/ads/%s_w.png" % ALL[bag[(i + TALL - 2) % bag.size()]][0]))
