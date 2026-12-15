import assert from "node:assert/strict";
import {mkdtemp, writeFile, rm, utimes} from "node:fs/promises";
import {listScreenshots} from "../../extensions/screenshots/core.mjs";
const d=await mkdtemp("/tmp/lean-page-mobile-");
try {
 const xs=Array.from({length:61},(_,i)=>"image-"+String(i).padStart(2,"0")+".png");
 await Promise.all(xs.map(async n=>{await writeFile(d+"/"+n,"image");await utimes(d+"/"+n,200,200)}));
 let count=0;
 for(const limit of [1,2,7,10,50]) for(const offset of [0,1,7,11,50,59,60,61,62,Number.MAX_SAFE_INTEGER]){
  const r=await listScreenshots({limit,offset},d);
  let exact=BigInt(offset)+BigInt(limit);
  assert.equal(r.next_offset,exact<BigInt(xs.length)?Number(exact):null);
  assert.deepEqual(r.screenshots.map(y=>y.filename),xs.filter((_,i)=>i>=offset&&BigInt(i)<exact));
  count++;
 }
 console.log(count+" actual main API calls matched exact arithmetic and independent page selection");
}finally{await rm(d,{recursive:true,force:true})}
