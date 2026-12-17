'use strict';
// Build bounded block deltas from the original GOD and supported previous port.
const fs=require('fs'),path=require('path'),crypto=require('crypto');
const [project,output,...previousVersions]=process.argv.slice(2);
if(!project||!output)throw Error('Usage: node build-game-update.cjs PROJECT OUTPUT [PREVIOUS_GAME_OR_PATCH_FOLDER...]');
const god='F:/Xenia X360/Games/PES 6/4B4E07DA/00007000/C0480797E00031CDCF2F.data';
const previousPatchSets=previousVersions.map(folder=>{
 const manifest=path.join(folder,'manifest.json');
 return fs.existsSync(manifest)?JSON.parse(fs.readFileSync(manifest,'utf8')):null;
});
const parts=new Map();
function read(at,size){const out=Buffer.alloc(size);let done=0;while(done<size){const pos=at+done,block=Math.floor(pos/4096),part=Math.floor(block/(204*203)),local=block%(204*203),physical=4096+Math.floor(local/204)*205*4096+4096+(local%204)*4096+pos%4096,n=Math.min(size-done,(204-local%204)*4096-pos%4096);let fd=parts.get(part);if(fd===undefined){fd=fs.openSync(path.join(god,'Data'+String(part).padStart(4,'0')),'r');parts.set(part,fd);}if(fs.readSync(fd,out,done,n,physical)!==n)throw Error('Incomplete original GOD');done+=n;}return out;}
function entries(){const result=new Map(),volume=read(32*2048,2048);if(volume.toString('ascii',0,20)!=='MICROSOFT*XBOX*MEDIA')throw Error('Invalid GOD');function directory(sector,size,prefix){const data=read(sector*2048,size),seen=new Set();function walk(at){if(seen.has(at)||at+14>data.length)return;seen.add(at);const left=data.readUInt16LE(at),right=data.readUInt16LE(at+2),len=data[at+13];if(left===65535||right===65535||!len)return;const name=prefix+data.toString('ascii',at+14,at+14+len),sector=data.readUInt32LE(at+4),size=data.readUInt32LE(at+8);if(left)walk(left*4);if(data[at+12]&16)directory(sector,size,name+'/');else result.set(name.toLowerCase(),{sector,size});if(right)walk(right*4);}walk(0);}directory(volume.readUInt32LE(20),volume.readUInt32LE(24),'');return result;}
function hash(b){return crypto.createHash('sha256').update(b).digest('hex');}
function applyOld(b,delta){const d=fs.readFileSync(delta);if(d.readUInt32LE(0)!==0x36534550)throw Error('Bad old delta');const result=Buffer.alloc(Number(d.readBigInt64LE(4)));b.copy(result);for(let p=12;p<d.length;){const at=Number(d.readBigInt64LE(p));p+=8;if(at===-1)break;const n=d.readInt32LE(p);p+=4;if(n<0||at<0||at+n>result.length||p+n>d.length)throw Error('Bad old block');d.copy(result,at,p,p+n);p+=n;}return result;}
function delta(from,to,file){const head=Buffer.alloc(12);head.writeUInt32LE(0x36534550);head.writeBigInt64LE(BigInt(to.length),4);const fd=fs.openSync(file,'wx');try{fs.writeSync(fd,head);for(let at=0;at<to.length;at+=65536){const block=to.subarray(at,at+65536);if(block.equals(from.subarray(at,at+block.length)))continue;const h=Buffer.alloc(12);h.writeBigInt64LE(BigInt(at));h.writeInt32LE(block.length,8);fs.writeSync(fd,h);fs.writeSync(fd,block);}const end=Buffer.alloc(8);end.writeBigInt64LE(-1n);fs.writeSync(fd,end);}finally{fs.closeSync(fd);}}
fs.mkdirSync(output,{recursive:true});const patchDir=path.join(project,'source/installer-assets/game-patches'),old=JSON.parse(fs.readFileSync(path.join(patchDir,'manifest.json'))),inventory=[];
try{const index=entries();for(const name of fs.readdirSync(path.join(project,'game')).filter(n=>/\.(img|xex|wmv)$/i.test(n)&&n.toLowerCase()!=='stadiums.img')){const source=index.get(name.toLowerCase());if(!source)throw Error('Missing original '+name);const native=read(source.sector*2048,source.size),target=fs.readFileSync(path.join(project,'game',name)),targetHash=hash(target),variants=[],candidates=[{label:'original',bytes:native}];const before=old.find(e=>e.Name.toLowerCase()===name.toLowerCase());if(before&&before.ResultSHA256.toLowerCase()!==before.OriginalSHA256.toLowerCase()){if(hash(native)!==before.OriginalSHA256.toLowerCase())throw Error('Original mismatch '+name);const bytes=applyOld(native,path.join(patchDir,before.Patch));if(hash(bytes)!==before.ResultSHA256.toLowerCase())throw Error('Previous baseline mismatch '+name);candidates.push({label:'legacy',bytes});}for(let i=0;i<previousVersions.length;i++){const previous=previousVersions[i];const previousFile=path.join(previous,name);
if(fs.existsSync(previousFile)){
 candidates.push({label:'previous'+i,bytes:fs.readFileSync(previousFile)});
}else if(previousPatchSets[i]){
 const entry=previousPatchSets[i].find(item=>item.name===name);
 if(!entry)throw Error('Missing previous manifest entry '+name);
 const originalHash=hash(native);
 if(originalHash!==entry.sha256){
  const variant=entry.variants.find(item=>item.sourceSha256===originalHash);
  if(!variant)throw Error('Previous manifest has no original variant for '+name);
  const bytes=applyOld(native,path.join(previous,path.basename(variant.path)));
  if(hash(bytes)!==entry.sha256)throw Error('Previous manifest mismatch '+name);
  candidates.push({label:'previous'+i,bytes});
 }
}}const seen=new Set();for(const c of candidates){const h=hash(c.bytes);if(seen.has(h)||h===targetHash)continue;seen.add(h);const filename=name+'.'+c.label+'.delta';const patch=path.join(output,filename);delta(c.bytes,target,patch);if(hash(applyOld(c.bytes,patch))!==targetHash)throw Error('Generated delta mismatch '+filename);variants.push({sourceSha256:h,path:'game-patches/'+filename});}inventory.push({name,sha256:targetHash,size:target.length,variants});console.log(name+': '+variants.length+' supported bases');}fs.writeFileSync(path.join(output,'manifest.json'),JSON.stringify(inventory,null,2));}finally{for(const fd of parts.values())fs.closeSync(fd);}
