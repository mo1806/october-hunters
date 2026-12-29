class_name Bench
# What an engine gives and what a car does with it, in plain numbers. Car drives with torque(); the garage and the workshop show run().
static func torque(s: Dictionary, rpm: float) -> float:   # Nm at the crank, full gas
	if not s.has("hp"): var x: float = rpm / s.redline; return s.torque * (0.62 + 1.491 * x - 1.12 * x * x) if x < 1.0 else 0.0
	if rpm >= s.redline: return 0.0
	var nm: float = s.torque; var watt: float = s.hp * 7024.0   # Nm times revs
	if s.kind == "e": return minf(nm, watt / maxf(rpm, 1.0))   # all of it from standing still
	var end: float = minf(nm, watt / s.hp_at)
	if rpm < s.nm_at: return nm * lerpf(0.52 if s.kind == "t" else 0.74, 1.0, smoothstep(600.0, s.nm_at, rpm))
	if rpm < s.hp_at: return minf(nm, watt / rpm) if s.kind == "t" else lerpf(nm, end, pow((rpm - s.nm_at) / (s.hp_at - s.nm_at), 1.5))
	return end * (1.0 - 1.5 * (rpm / s.hp_at - 1.0))
static func final(s: Dictionary, r: float) -> float:   # the last gearing step: full power is reached at the car's real top speed
	if not s.has("top"): return s.final
	if s.kind == "e": return s.redline * 0.95 / (s.top / 3.6 / r * 60.0 / TAU)
	var v: float = s.top / 3.6 * (1.12 if s.has("lim") else 1.0); var best: float = s.final; var gap := 99.0
	for g: float in s.gears:
		var f: float = s.hp_at / (v / r * 60.0 / TAU) / g
		if absf(log(f / s.final)) < gap: gap = absf(log(f / s.final)); best = f
	return best
static func hold(s: Dictionary, v: float) -> float: return 0.6 * s.get("cda", 0.68) * v * v + 0.012 * 9.81 * (s.mass + 75.0)   # N, air and rolling
static func leash(s: Dictionary, v: float) -> float: return clampf((s.lim / 3.6 + 0.25 - v) / 0.7, 0.0, 1.0) if s.has("lim") else 1.0   # the electronic limiter
static func kick(s: Dictionary, v: float) -> float:
	if s.get("kind", "") == "e": return lerpf(1.4, s.get("go", 1.0), smoothstep(6.0, 15.0, v))   # an electric car jumps off the line: all its pull at once
	return lerpf(s.get("go", 1.0), 1.0, smoothstep(26.0, 42.0, v))   # gearbox, turbo and launch of the real car: brings 0-100 to its real time
const R := 0.31
# full gas from standing still: top km/h and seconds to 100. `s` already carries the parts; `f` is its final gear for wheels of 0.31 m
static func run(s: Dictionary, f: float) -> Dictionary:
	var v := 0.0; var t := 0.0; var g := 0; var wait := 0.0; var z := 0.0; var d := 0.03; var m: float = s.mass + 75.0; var fr: float = s.get("front", 0.56)
	var on: float = {"fwd": fr - 0.05, "rwd": 1.0 - fr + 0.08, "awd": 1.0}[s.drive]; var most: float = s.mu * 9.81 * m * on * 0.97; var n: int = s.gears.size()
	while t < 90.0:
		var k: float = s.gears[g] * f; var rpm := v / R * 60.0 / TAU * k
		if rpm > s.redline * 0.955 and g < n - 1 and torque(s, rpm * s.gears[g + 1] / s.gears[g]) * s.gears[g + 1] * f * 0.88 / R > hold(s, v): g += 1; wait = s.get("shift", 0.22); continue
		var e := rpm if s.get("kind", "") == "e" else maxf(rpm, lerpf(3200.0, rpm, clampf(rpm / 1600.0, 0.0, 1.0)))
		var a := (minf(torque(s, e) * kick(s, v) * k * 0.88 / R * leash(s, v), most) if wait <= 0.0 else 0.0) - hold(s, v); var gap := wait > 0.0; wait -= d
		v = maxf(0.0, v + a / m / 1.05 * d); t += d
		if z == 0.0 and v > 27.78: z = t
		if t > 30.0 and not gap and a < 2.0: break
	return {"top": minf(v * 3.6, s.get("lim", 999.0)), "zero": z}
static var known := {}
static func stock(id: String) -> Dictionary:   # the car as it left the factory
	if not known.has(id): var s := Garage.spec(id); known[id] = run(s, final(s, R))
	return known[id]
