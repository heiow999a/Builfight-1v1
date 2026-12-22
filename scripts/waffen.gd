class_name Waffen
const W := {
	hacke = {name = "Spitzhacke", sch = 20.0, takt = .55, weit = 2.9, mag = 0, streu = 0.0, kopf = 1.0, n = 1, bau = 50.0},
	gewehr = {name = "Sturmgewehr", sch = 27.0, takt = .105, weit = 240.0, mag = 30, streu = .016, kopf = 1.6, n = 1, bau = 27.0, laden = 2.1, auto = true, rueck = .011},
	flinte = {name = "Schrotflinte", sch = 10.5, takt = .92, weit = 45.0, mag = 6, streu = .055, kopf = 1.35, n = 9, bau = 9.0, laden = 2.6, auto = false, rueck = .04},
	praezision = {name = "Repetiergewehr", sch = 98.0, takt = 1.45, weit = 420.0, mag = 5, streu = .002, kopf = 2.2, n = 1, bau = 60.0, laden = 2.8, auto = false, rueck = .05},
	pistole = {name = "Pistole", sch = 23.0, takt = .19, weit = 120.0, mag = 15, streu = .013, kopf = 1.5, n = 1, bau = 18.0, laden = 1.5, auto = false, rueck = .014}}
const VORRAT := {gewehr = 120, flinte = 18, praezision = 15, pistole = 45}
const DINGE := {verband = "Verband", platte = "Schutzplatte"}
