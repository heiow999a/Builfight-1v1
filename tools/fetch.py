#!/usr/bin/env python3
"""Lädt CC0-Assets von Poly Haven (polyhaven.com/license). Aufruf: fetch.py <ziel>"""
import json, os, sys, urllib.request, concurrent.futures as cf
OUT = sys.argv[1]; UA = {'User-Agent': 'SturmfrontBuild/1.0'}
TEX = "damaged_plaster worn_plaster_wall rough_plaster_brick_04 red_brick_03 broken_brick_wall rusty_corrugated_iron worn_corrugated_iron rusty_metal_04 cracked_concrete asphalt_02 concrete_floor_damaged_01 concrete_wall_008 clay_roof_tiles_03 roof_09 weathered_planks brown_planks_03 old_planks_02 weathered_brown_planks forrest_ground_01 grass_path_2 leafy_grass stony_dirt_path dirt forest_ground_04 rock_face_03 pine_bark bark_brown_02 concrete_debris withered_grass".split()
PROPS = "concrete_road_barrier_02 wooden_military_crate old_military_crate ammo_box metal_jerrycan_green barrel_03 Barrel_01 barrel_stove wooden_crate_02 cement_bag covered_car old_tyre WoodenTable_01 painted_wooden_table painted_wooden_chair_01 painted_wooden_cabinet Shelf_01 old_bed_frame cardboard_box_01 namaqualand_boulder_05 boulder_01 dead_tree_trunk bolt_action_rifle_7_62 service_pistol utility_box_01".split()
PLANTS = "fir_sapling fir_tree_01 pine_sapling_small pine_sapling_medium tree_small_02 jacaranda_tree searsia_lucida shrub_02 shrub_03 shrub_04 grass_medium_01 grass_medium_02 weed_plant_02 nettle_plant fern_02".split()
def get(u, p=None):
    for i in range(4):
        try:
            d = urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=300).read(); break
        except Exception as e:
            if i == 3: raise
    if p is None: return json.loads(d)
    os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(d)
jobs = []
for a in TEX:
    f = get('https://api.polyhaven.com/files/' + a)
    for k, s in (('Diffuse', 'c'), ('nor_gl', 'n'), ('arm', 'r')): jobs.append((f[k]['1k']['jpg']['url'], f'{OUT}/tex/{a}_{s}.jpg'))
for a in PROPS + PLANTS:
    f = get('https://api.polyhaven.com/files/' + a); fmt = 'gltf' if a in PROPS else 'blend'; e = f[fmt]['1k'][fmt]; d = f'{OUT}/src/{a}'
    jobs.append((e['url'], f'{d}/{a}.{fmt}')); jobs += [(v['url'], f'{d}/{k}') for k, v in e.get('include', {}).items()]
f = get('https://api.polyhaven.com/files/kloofendal_48d_partly_cloudy_puresky'); jobs.append((f['hdri']['2k']['hdr']['url'], f'{OUT}/sky/a.hdr'))
f = get('https://api.polyhaven.com/files/overcast_soil_puresky'); jobs.append((f['hdri']['2k']['hdr']['url'], f'{OUT}/sky/b.hdr'))
f = get('https://api.polyhaven.com/files/kloofendal_overcast_puresky'); jobs.append((f['hdri']['2k']['hdr']['url'], f'{OUT}/sky/c.hdr'))
with cf.ThreadPoolExecutor(12) as ex: list(ex.map(lambda j: get(*j), jobs))
print(len(jobs), 'Dateien')
