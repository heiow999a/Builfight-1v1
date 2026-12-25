class_name Ragdoll
extends Node3D
# Ausgeschaltete Figuren fallen als Gliederkette aus elf Körpern (Jolt): Hüfte und Schultern als Kugelgelenk, Knie und Ellbogen als Scharnier.
# Höchstens HOECHST gleichzeitig und nur in Kameranähe. Sobald alles ruht, spätestens nach DAUER, verschwinden die Körper und die Haltung bleibt stehen.
const HOECHST := 4; const DAUER := 3.2; const WEIT := 45.0
# Name: [Knochen Anfang, Knochen Ende, Verlängerung, Halbmesser, Masse, Elternteil, Gelenk]
const TEILE := {huefte = ["Hips", "Spine2", 0.0, .125, 15.0, "", ""], brust = ["Spine2", "Neck", .02, .145, 18.0, "huefte", "kugel"], kopf = ["Head", "", .20, .10, 5.0, "brust", "kugel"],
	armL = ["LeftArm", "LeftForeArm", 0.0, .05, 2.6, "brust", "kugel"], armR = ["RightArm", "RightForeArm", 0.0, .05, 2.6, "brust", "kugel"], uarmL = ["LeftForeArm", "LeftHand", .10, .042, 2.0, "armL", "scharnier"], uarmR = ["RightForeArm", "RightHand", .10, .042, 2.0, "armR", "scharnier"],
	beinL = ["LeftUpLeg", "LeftLeg", 0.0, .078, 8.0, "huefte", "kugel"], beinR = ["RightUpLeg", "RightLeg", 0.0, .078, 8.0, "huefte", "kugel"], ubeinL = ["LeftLeg", "LeftFoot", .06, .058, 5.0, "beinL", "scharnier"], ubeinR = ["RightLeg", "RightFoot", .06, .058, 5.0, "beinR", "scharnier"]}
static var aktiv := 0
var sol: Soldat; var teil := {}; var rel := {}; var t := 0.0; var fertig := false; var ruhig := 0.0
static func moeglich(p: Vector3, kam: Camera3D) -> bool: return aktiv < HOECHST and kam != null and kam.global_position.distance_to(p) < WEIT
func _init(s: Soldat) -> void: sol = s; top_level = true
func los(tempo: Vector3, stoss: Vector3) -> void: # erst aufrufen, wenn der Knoten im Baum hängt
	aktiv += 1; var sk := sol.sk; var W := sk.global_transform; var ort := {}
	for i in sk.get_bone_count(): ort[i] = W * sk.get_bone_global_pose(i)
	for n: String in TEILE:
		var d: Array = TEILE[n]; var i: int = Soldat.BI[d[0]]; var o: Vector3 = (ort[i] as Transform3D).origin; var e: Vector3 = (ort[Soldat.BI[d[1]]] as Transform3D).origin if d[1] != "" else o + (ort[i] as Transform3D).basis * (Soldat.GR[i].inverse() * Vector3.UP) * .20
		var r := (e - o).normalized(); if d[1] != "": e += r * float(d[2])
		var b := RigidBody3D.new(); b.mass = d[4]; b.collision_layer = 0; b.collision_mask = 1; b.linear_damp = .15; b.angular_damp = 1.6; b.can_sleep = true; var pm := PhysicsMaterial.new(); pm.friction = .85; pm.bounce = .04; b.physics_material_override = pm
		var f := CollisionShape3D.new(); var k := CapsuleShape3D.new(); k.radius = d[3]; k.height = maxf(o.distance_to(e), d[3] * 2.02); f.shape = k; b.add_child(f); add_child(b)
		var x := r.cross(Vector3.FORWARD if absf(r.z) < .9 else Vector3.RIGHT).normalized(); b.global_transform = Transform3D(Basis(x, r, x.cross(r)), (o + e) * .5); teil[n] = b; rel[i] = [b, b.global_transform.affine_inverse() * (ort[i] as Transform3D)]
		b.linear_velocity = tempo + stoss * (1.0 if n in ["brust", "kopf"] else (.55 if n == "huefte" else .25)); b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * .8
	for n: String in TEILE:
		var d: Array = TEILE[n]; if d[5] == "": continue
		var i: int = Soldat.BI["Neck" if n == "kopf" else d[0]]; var o: Vector3 = (ort[i] as Transform3D).origin; var a: RigidBody3D = teil[d[5]]; var b: RigidBody3D = teil[n]; var r := b.global_basis.y; var g: Joint3D
		if d[6] == "kugel":
			var c := ConeTwistJoint3D.new(); c.swing_span = {brust = .45, kopf = .55}.get(n, 1.15 if n.begins_with("arm") else .95); c.twist_span = .35; g = c; var z := r.cross(Vector3.UP if absf(r.y) < .9 else Vector3.RIGHT).normalized(); add_child(g); g.global_transform = Transform3D(Basis(r, z.cross(r), z), o)
		else: # Achse quer zum Glied; beim Bein beugt der Unterschenkel nach hinten, beim Arm nach vorn
			var h := HingeJoint3D.new(); g = h; var ra := a.global_basis.y; var quer: Vector3 = sol.global_basis.x.normalized(); var knick := ra.cross(r); var ax := knick.normalized() if knick.length() > .12 else (-quer if n.begins_with("ubein") else quer); var w := ra.angle_to(r); add_child(g); var y := r; var x := y.cross(ax).normalized(); y = ax.cross(x); g.global_transform = Transform3D(Basis(x, y, ax), o)
			h.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true); h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -w); h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, maxf(.1, 2.3 - w))
		g.node_a = g.get_path_to(a); g.node_b = g.get_path_to(b)
func _physics_process(dt: float) -> void:
	if fertig: return
	t += dt; var v := 0.0; for n: String in teil: v = maxf(v, (teil[n] as RigidBody3D).linear_velocity.length())
	ruhig = ruhig + dt if v < .12 else 0.0; if t > DAUER or ruhig > .4: folge(); ende()
func ende() -> void:
	if fertig: return
	fertig = true; aktiv -= 1; for c in get_children(): c.queue_free()
	teil = {}
func _exit_tree() -> void: if not fertig: fertig = true; aktiv -= 1
func folge() -> void: # Knochen drehen wie ihre Körper, die Hüfte gibt den Ort vor
	if fertig or teil.is_empty(): return
	var sk := sol.sk; var W := sk.global_transform; var wi := W.affine_inverse(); var q0 := W.basis.get_rotation_quaternion().inverse(); var gq: Array[Quaternion] = []
	for i in sk.get_bone_count():
		var p := sk.get_bone_parent(i); var e := gq[p] if p >= 0 else Quaternion.IDENTITY; var l := sk.get_bone_pose_rotation(i)
		if rel.has(i): var tr: Transform3D = (rel[i][0] as RigidBody3D).global_transform * (rel[i][1] as Transform3D); var g := (q0 * tr.basis.get_rotation_quaternion()).normalized(); l = (e.inverse() * g).normalized(); sk.set_bone_pose_rotation(i, l); if p < 0: sk.set_bone_pose_position(i, wi * tr.origin)
		gq.append((e * l).normalized())
