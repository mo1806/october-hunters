// Makes a mesh lighter. Args: folder with meshoptimizer, positions f32, indices u32, triangles wanted, greatest error in metres, lock (1: the open edge stays), output indices
import fs from 'fs';
const [,,lib,p,f,goal,err,lock,out]=process.argv; const {MeshoptSimplifier:M}=await import(lib+'/meshopt_simplifier.js'); await M.ready;
const rd=(q,T)=>{const b=fs.readFileSync(q); return new T(b.buffer.slice(b.byteOffset,b.byteOffset+b.length));}; const P=rd(p,Float32Array),F=rd(f,Uint32Array);
const s=M.getScale(P,3); const [I,e]=M.simplify(F,P,3,Math.min(F.length,+goal*3),+err/s,lock=='1'?['LockBorder']:[]);
fs.writeFileSync(out,Buffer.from(I.buffer,I.byteOffset,I.byteLength)); console.log(F.length/3,'->',I.length/3,'error mm',(e*s*1000).toFixed(2));
