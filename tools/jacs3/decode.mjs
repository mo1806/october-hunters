import fs from 'fs'; const {MeshoptDecoder: D} = await import(process.env.MESHOPT+'/meshopt_decoder.mjs');
await D.ready; const [,,src,out]=process.argv; const b=fs.readFileSync(src); const n=b.readUInt32LE(12); const j=JSON.parse(b.subarray(20,20+n)); const bin=b.subarray(20+n+8);
console.log(JSON.stringify({bv:j.bufferViews,ac:j.accessors,me:j.meshes,mat:j.materials,im:j.images,no:j.nodes},null,0));
const views=j.bufferViews.map((v,i)=>{const e=v.extensions?.EXT_meshopt_compression; if(!e) return bin.subarray(v.byteOffset||0,(v.byteOffset||0)+v.byteLength); const t=new Uint8Array(e.count*e.byteStride); D.decodeGltfBuffer(t,e.count,e.byteStride,bin.subarray(e.byteOffset||0,(e.byteOffset||0)+e.byteLength),e.mode,e.filter); return t;});
views.forEach((v,i)=>fs.writeFileSync(`${out}/view${i}.bin`,v)); fs.writeFileSync(out+'/gltf.json',JSON.stringify(j));
