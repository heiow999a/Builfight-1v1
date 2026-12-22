import json,os,sys,urllib.request,concurrent.futures as cf
OUT=sys.argv[1]; UA={'User-Agent':'BuildRoyale/8.1'}
def get(u,p=None):
    d=urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=200).read()
    if p is None: return json.loads(d)
    os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(d)
al=get('https://api.polyhaven.com/assets?t=textures'); os.makedirs(OUT,exist_ok=True)
json.dump({k:[v.get('categories'),v.get('download_count')] for k,v in al.items() if any(c in ('terrain','outdoor','aerial','natural','ground') for c in v.get('categories',[]))},open(OUT+'/liste.json','w'))
mo=get('https://api.polyhaven.com/assets?t=models'); json.dump({k:v.get('categories') for k,v in mo.items()},open(OUT+'/modelle.json','w'))
hd=get('https://api.polyhaven.com/assets?t=hdris'); json.dump({k:v.get('categories') for k,v in hd.items() if 'pure skies' in v.get('categories',[]) or 'puresky' in k},open(OUT+'/himmel.json','w'))
J=[]
for a in 'sparse_grass leafy_grass aerial_grass_rock grass_path_2 grass_path_3 brown_mud_leaves_01 brown_mud_02 brown_mud_dry forrest_ground_01 forest_leaves_02 forest_ground_04 rocky_terrain_02 asphalt_02 asphalt_04 aerial_rocks_02 dirt mud_forest coast_sand_rocks_02 gravel_floor'.split():
    try:
        f=get('https://api.polyhaven.com/files/'+a)
        for k,s in (('Diffuse','c'),('nor_gl','n'),('arm','r')):
            if k in f: J.append((f[k]['2k']['jpg']['url'],f'{OUT}/tex/{a}_{s}.jpg'))
            else: print(a,'ohne',k,list(f))
    except Exception as e: print('FEHLT',a,e)
for a in ('kloofendal_48d_partly_cloudy_puresky','kloofendal_43d_clear_puresky','autumn_field_puresky','table_mountain_2_puresky','qwantani_puresky'):
    try: f=get('https://api.polyhaven.com/files/'+a); J.append((f['hdri']['8k' if a.startswith('kloofendal_48') else '4k']['hdr']['url'],f'{OUT}/sky/{a}.hdr'))
    except Exception as e: print('FEHLT',a,e)
def g(j):
    try: get(*j)
    except Exception as e: print('FEHLER',j,e)
with cf.ThreadPoolExecutor(12) as ex: list(ex.map(g,J))
for r,_,fs in os.walk(OUT):
    for x in fs:
        p=os.path.join(r,x)
        if os.path.getsize(p)>95e6: os.system(f'split -b 80M "{p}" "{p}.teil" && rm "{p}"')
print(len(J))
