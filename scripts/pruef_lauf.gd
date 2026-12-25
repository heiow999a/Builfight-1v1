class_name PruefLauf
extends PruefBeweg
# Lauf und Sprung als Bildfolge von hinten und von der Seite, dazu Zahlen: wie ruhig Kopf und Brust sind und wie weit aufgesetzte Füße rutschen
var sp_br: Array[float] = []; var sp_ko: Array[float] = []; var rutsch := 0.0; var weg := 0.0; var f_alt := {}; var tief := 9.0
func pruefe() -> void:
	super(); var sol := a.sol; var BI := Soldat.BI; Soldat._ruhe()
	var br: Basis = Basis(sol.gq[BI.Spine2] * Soldat.GR[BI.Spine2].inverse()); var ko: Basis = Basis(sol.gq[BI.Head] * Soldat.GR[BI.Head].inverse()); sp_br.append(rad_to_deg(atan2(br.z.x, br.z.z))); sp_ko.append(rad_to_deg(asin(clampf(ko.x.y, -1, 1))))
	var u := {}
	for S: String in ["Left", "Right"]: u[S] = sol.global_transform * sol.gp[BI[S + "ToeBase"]]
	tief = minf(tief, minf(sol.gp[BI.LeftToeBase].y, sol.gp[BI.RightToeBase].y))
	if f_alt.size(): var S := "Left" if u.Left.y < u.Right.y else "Right"; if (u[S] as Vector3).y - a.global_position.y < .09: rutsch += Vector2(u[S].x - f_alt[S].x, u[S].z - f_alt[S].z).length(); weg += Vector2(a.velocity.x, a.velocity.z).length() * DT
	f_alt = u
func zahlen(n: String) -> void:
	print("     Tempo %.1f gang %.2f spurt %.2f" % [Vector2(a.velocity.x, a.velocity.z).length(), a.sol.gang, a.sol.spurt])
	if sp_br.size(): print("LAUF %-22s Brust dreht %5.1f Grad, Kopf kippt %5.1f Grad, Fußrutschen %3.0f %%, tiefster Zehenballen %.3f m" % [n, sp_br.max() - sp_br.min(), sp_ko.max() - sp_ko.min(), 100.0 * rutsch / maxf(weg, .01), tief])
	if weg > 0: print("     Tempo %.1f gang %.2f spurt %.2f" % [Vector2(a.velocity.x, a.velocity.z).length(), a.sol.gang, a.sol.spurt])
	sp_br.clear(); sp_ko.clear(); rutsch = 0; weg = 0; f_alt = {}; tief = 9.0
func lauf() -> void:
	mitbild = DisplayServer.get_name() != "headless"; m.beginnen("bau", 5); s = m.spiel; a = s.ich; await p.phys(5); await p.warte(3); s.set_process(false); s.set_physics_process(false); m.hud.visible = false; G.args["auto"] = "1"; G.adm.speed = 100.0; a.tempo_f = 1.0; var O := Vector3(-150, 0, 60); auf(O); a.gier = 0; a.neig = 0; s.waehlen(1, true); a.sol.kleide(str(G.args.get("skin", "s08")))
	s.fahrz[902].queue_free(); s.fahrz.erase(902); G.E.fps_an = 0.0
	if mitbild:
		m.welt.visible = false; bo = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); bo.mesh = pm; var bm := StandardMaterial3D.new(); bm.albedo_color = Color(.45, .47, .45); bm.roughness = 1; bo.material_override = bm; m.add_child(bo); m.sonne.directional_shadow_max_distance = 20; m.leistung.set_process(false); RenderingServer.render_loop_enabled = false
	neu(8); var geh := func(x: float, y: float, spr := false) -> void: a.wunsch = Vector2(x, y); a.sprint = spr
	for q: Array in [["Laufen hinten", .25, 0.0, -1.0, false], ["Laufen seitlich", 1.6, 0.0, -1.0, false], ["Sprint hinten", .25, 0.0, -1.0, true], ["Sprint seitlich", 1.6, 0.0, -1.0, true], ["Quer rechts hinten", .25, 1.0, 0.0, false], ["Rückwärts seitlich", 1.6, 0.0, 1.0, false]]:
		auf(O); blickw = q[1]; name_ = "Einlaufen"; for i in 45: geh.call(q[2], q[3], q[4]); await schritt()
		sp_br.clear(); sp_ko.clear(); rutsch = 0; weg = 0; tief = 9.0; await reihe(q[0], .62, func(_z: float) -> void: geh.call(q[2], q[3], q[4])); zahlen(q[0])
	for q: Array in [["Sprung hinten", .25], ["Sprung seitlich", 1.6]]:
		auf(O); blickw = q[1]; for i in 45: geh.call(0.0, -1.0, true); await schritt()
		await reihe(q[0], 1.1, func(z: float) -> void: geh.call(0.0, -1.0, true); a.spr = absf(z - .05) < DT * .6); zahlen(q[0])
	sichern("lauf_1"); neu(5)
	for q: Array in [["Standsprung hinten", .25], ["Standsprung seitlich", 1.6]]:
		auf(O); blickw = q[1]; for i in 60: geh.call(0.0, 0.0); await schritt()
		await reihe(q[0], 1.1, func(z: float) -> void: geh.call(0.0, 0.0); a.spr = absf(z - .05) < DT * .6); zahlen(q[0])
	for q: Array in [["Rutschen seitlich", 1.6], ["Rutschen hinten", .25]]:
		auf(O); blickw = q[1]; for i in 60: geh.call(0.0, -1.0, true); await schritt()
		await reihe(q[0], 1.1, func(z: float) -> void: geh.call(0.0, -1.0, true); if absf(z - .05) < DT * .6: a.rutschen()); a.ducken = false; zahlen(q[0])
	await reihe("Stehen seitlich", .3, func(_z: float) -> void: geh.call(0.0, 0.0)); sichern("lauf_2"); neu(4)
	for q: Array in [["Umfallen seitlich", 1.6, false, Vector3(0, .9, 4.6)], ["Umfallen im Lauf", 1.6, true, Vector3(0, .9, 2.6)], ["Umfallen von hinten", .25, false, Vector3(2.6, .9, -1)], ["Umfallen Kopf", 2.6, true, Vector3(0, .9, 4.6)]]:
		if a.rag: a.lebt = true; a.modus = "boden"; await schritt()
		auf(O); blickw = q[1]; for i in 60: geh.call(0.0, -1.0 if q[2] else 0.0, q[2]); await schritt()
		a.stoss = q[3]; a.lebt = false; await reihe(q[0], 1.7, func(_z: float) -> void: pass, .6); print("LAUF %s: Ragdoll %s, Hüfte %.2f m über Boden" % [q[0], a.rag != null, (a.sol.sk.global_transform * a.sol.sk.get_bone_global_pose(0)).origin.y - m.welt.hoch(a.global_position.x, a.global_position.z)])
	a.lebt = true; sichern("lauf_3")
	print("LAUF T-Pose: ", tpose, " Sprünge: ", spruenge)
