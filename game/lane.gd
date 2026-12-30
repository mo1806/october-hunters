class_name Lane
# A carriageway as a line: `at(s, off)` with off = metres to the LEFT of its middle, seen in the driving direction.
var p := PackedVector2Array()
var s := PackedFloat32Array()
var y := 0.10
var lanes := 4
var length := 0.0
# Geometry is immutable after make(). Share tangents and segment lengths across all cars.
var search_s := PackedFloat64Array() # Keep the query in double precision near float32 segment boundaries.
var tangents := PackedVector2Array()
var sides := PackedVector2Array()
var lengths := PackedFloat64Array()
var directions := PackedVector2Array()
var step := 4.0
var h := PackedFloat32Array()   # height of the road above the usual level at each point; empty = level all the way
static func make(pts: Array, lanes_: int, y_: float, high: Variant = null) -> Lane:
	var l := Lane.new(); l.lanes = lanes_; l.y = y_; var i := -1; var hilly: bool = high != null and high.size() == pts.size()
	for q in pts:
		var v := Vector2(q[0], q[1]) if q is Array else q as Vector2; i += 1
		if l.p.size() and l.p[-1].distance_to(v) < 0.01: continue
		if hilly: l.h.append(high[i])
		l.s.append(l.s[-1] + l.p[-1].distance_to(v) if l.p.size() else 0.0); l.p.append(v)
	l.search_s = PackedFloat64Array(Array(l.s))
	var last := l.p.size() - 1
	for j in l.p.size():
		var prev := l.p[maxi(0, j - 1)]
		l.tangents.append((l.p[mini(j + 1, last)] - prev).normalized())
		if j == last: break
		l.sides.append((l.p[mini(j + 2, last)] - prev).normalized())
		var segment := l.p[j + 1] - l.p[j]
		var dist := segment.length()
		l.lengths.append(dist)
		l.directions.append(segment / dist)
	l.length = l.s[-1]; l.step = l.length / (l.p.size() - 1); return l
func idx(q: float) -> int:
	var i := clampi(int(q / step), 0, s.size() - 2)   # points are almost evenly spaced: start from the guess
	# Unevenly sampled ramps can be hundreds of segments from the estimate.
	# Preserve the original side of a joint when q is exactly a sample.
	if s[i] > q: return maxi(0, search_s.bsearch(q, false) - 1)
	if s[i + 1] < q: return mini(s.size() - 2, search_s.bsearch(q) - 1)
	return i
func at(q: float, off := 0.0) -> Vector3:
	return _point(idx(q), q, off)
func _point(i: int, q: float, off: float) -> Vector3:
	var f := (q - s[i]) / (s[i + 1] - s[i]); var a := p[i].lerp(p[i + 1], f); var t := sides[i]
	return Vector3(a.x + t.y * off, y if h.is_empty() else y + lerpf(h[i], h[i + 1], clampf(f, 0, 1)), a.y - t.x * off)
func rise(q: float) -> float:   # height above the usual level
	if h.is_empty(): return 0.0
	var i := idx(q); return lerpf(h[i], h[i + 1], clampf((q - s[i]) / (s[i + 1] - s[i]), 0, 1))
func slope(q: float) -> float:   # metres up per metre, smooth from point to point
	if h.is_empty(): return 0.0
	return _grade(idx(q))
func _grade(i: int) -> float:
	var a := maxi(i - 1, 0); var b := mini(i + 2, h.size() - 1); return (h[b] - h[a]) / (s[b] - s[a])
func dir(q: float) -> Vector3:
	return _direction(idx(q), q)
func _direction(i: int, q: float) -> Vector3:
	var f := (q - s[i]) / (s[i + 1] - s[i])
	var a := tangents[i]; var b := tangents[i + 1]; var t := a.lerp(b, clampf(f, 0, 1)).normalized(); return Vector3(t.x, 0, t.y)
func frame(q: float, off := 0.0) -> Transform3D:
	var i := idx(q); var d := _direction(i, q); var b := Basis(Vector3.UP, atan2(-d.x, -d.z)); var g := 0.0 if h.is_empty() else _grade(i); return Transform3D(b * Basis(Vector3.RIGHT, atan(g)) if g != 0.0 else b, _point(i, q, off))
func lane_off(i: int) -> float: return (i - (lanes - 1) * 0.5) * (3.6 if lanes == 4 else 3.3)   # lane 0 = far right
# where is `pos`: x = metres along, y = metres left. `hint` makes it fast.
func find(pos: Vector3, hint := -1.0) -> Vector2:
	var v := Vector2(pos.x, pos.z); var a := 0; var b := p.size() - 1
	if hint >= 0:
		var i := idx(hint); a = maxi(0, i - 14); b = mini(b, i + 14)
	elif b > 400:   # a long road: first roughly, then exactly
		var far := 1e12; var k := 0
		for i in range(0, b, 12):
			var d := p[i].distance_squared_to(v)
			if d < far: far = d; k = i
		a = maxi(0, k - 14); b = mini(b, k + 14)
	var best := 1e12; var at_ := Vector2.ZERO
	for i in range(a, b):
		var e := directions[i]; var l := lengths[i]; var r := v - p[i]; var t := clampf(r.dot(e), 0.0, l); var d := v.distance_squared_to(p[i] + e * t)
		if d < best: best = d; at_ = Vector2(s[i] + r.dot(e) if i == 0 or i == p.size() - 2 else s[i] + t, r.x * e.y - r.y * e.x)
	return find(pos) if hint >= 0 and best > 120.0 * 120.0 else at_
func bend(q: float, ahead := 40.0) -> float: return dir(q).signed_angle_to(dir(minf(q + ahead, length - 1)), Vector3.UP) / ahead   # + = left, 1/m
