import {NodeIO} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';import {MeshoptDecoder} from 'meshoptimizer';import {dequantize} from '@gltf-transform/functions';import fs from 'fs';
await MeshoptDecoder.ready;const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const [,,i,o]=process.argv;fs.mkdirSync(o,{recursive:true});
for(const f of fs.readdirSync(i)){if(!f.endsWith('.glb'))continue;const d=await io.read(i+'/'+f);for(const e of d.getRoot().listExtensionsUsed())e.dispose();await io.write(o+'/'+f,d);}
