class_name Lane
# A carriageway as a line: `at(s, off)` with off = metres to the LEFT of its middle, seen in the driving direction.
var p := PackedVector2Array()
var s := PackedFloat32Array()
var y := 0.10
var lanes := 4
var length := 0.0
var step := 4.0
static func make(pts: Array, lanes_: int, y_: float) -> Lane:
	var l := Lane.new(); l.lanes = lanes_; l.y = y_
	for q in pts:
		var v := Vector2(q[0], q[1]) if q is Array else q as Vector2
		if l.p.size() and l.p[-1].distance_to(v) < 0.01: continue
		l.s.append(l.s[-1] + l.p[-1].distance_to(v) if l.p.size() else 0.0); l.p.append(v)
	l.length = l.s[-1]; l.step = l.length / (l.p.size() - 1); return l
func idx(q: float) -> int:
	var i := clampi(int(q / step), 0, s.size() - 2)   # points are almost evenly spaced: start from the guess
	while i > 0 and s[i] > q: i -= 1
	while i < s.size() - 2 and s[i + 1] < q: i += 1
	return i
func at(q: float, off := 0.0) -> Vector3:
	var i := idx(q); var f := (q - s[i]) / (s[i + 1] - s[i]); var a := p[i].lerp(p[i + 1], f); var t := (p[mini(i + 2, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
	return Vector3(a.x + t.y * off, y, a.y - t.x * off)
func dir(q: float) -> Vector3:
	var i := idx(q); var f := (q - s[i]) / (s[i + 1] - s[i]); var n := p.size() - 1
	var a := (p[i + 1] - p[maxi(i - 1, 0)]).normalized(); var b := (p[mini(i + 2, n)] - p[i]).normalized(); var t := a.lerp(b, clampf(f, 0, 1)).normalized(); return Vector3(t.x, 0, t.y)
func frame(q: float, off := 0.0) -> Transform3D:
	var d := dir(q); return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), at(q, off))
func lane_off(i: int) -> float: return (i - (lanes - 1) * 0.5) * (3.6 if lanes == 4 else 3.3)   # lane 0 = far right
# where is `pos`: x = metres along, y = metres left. `hint` makes it fast.
func find(pos: Vector3, hint := -1.0) -> Vector2:
	var v := Vector2(pos.x, pos.z); var a := 0; var b := p.size() - 1
	if hint >= 0:
		var i := idx(hint); a = maxi(0, i - 14); b = mini(b, i + 14)
	var best := 1e12; var at_ := Vector2.ZERO
	for i in range(a, b):
		var e := p[i + 1] - p[i]; var l := e.length(); e /= l; var r := v - p[i]; var t := clampf(r.dot(e), 0.0, l); var d := v.distance_squared_to(p[i] + e * t)
		if d < best: best = d; at_ = Vector2(s[i] + r.dot(e) if i == 0 or i == p.size() - 2 else s[i] + t, r.x * e.y - r.y * e.x)
	return find(pos) if hint >= 0 and best > 120.0 * 120.0 else at_
func bend(q: float, ahead := 40.0) -> float: return dir(q).signed_angle_to(dir(minf(q + ahead, length - 1)), Vector3.UP) / ahead   # + = left, 1/m
