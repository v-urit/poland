const fs = require('node:fs'), sharp = require('sharp'), assert = require('node:assert/strict')
const sha = b => require('node:crypto').createHash('sha256').update(b).digest('hex')
const subjects = {
  'herbal-tea':'A glass mug of golden chamomile tea with fresh chamomile flowers resting at its base',
  'tin':'An unlabeled ribbed steel food tin, pull tab lid partly peeled back to reveal green peas',
  'water-heater':'A vertical white cylindrical electric water heater with temperature dial and short red and blue pipe fittings',
  'board-game':'An open board game with a winding path of colorful squares, three wooden pawns and a die',
  'swim-trunks':'Navy swimming shorts with a drawstring, fine woven fabric and pale aqua side stripes',
  shutters:'A small window with two partly open teal louvered wooden shutters and a narrow frame',
  'reading-room':'A compact cutaway library reading room with two oak study desks, green reading lamps and full bookshelves',
  playground:'A compact outdoor playground on a grassy island, one yellow slide and a red swing set',
  villa:'A detached two-storey Mediterranean villa with a tiled roof, terrace and cypress tree',
  'toll-booth':'A single highway toll booth with a lowered striped barrier crossing a small strip of asphalt'
}
const refs = ['bread','soup','honey','juice','book','pen','key','coffee']
const out = 'pilot-review'
const model = 'gemini-3.1-flash-image'
async function reference() {
  const idx = fs.readFileSync('flutter_app/lib/system/art_index.dart','utf8')
  const images = new Map()
  for (const n of ['03','04']) {
    const pack = fs.readFileSync('backend/internal/transport/http/artpacks/'+n+'.pack')
    for(let i=0; i<pack.length;) {
      assert.equal(pack.toString('ascii',i,i+4),'RIFF')
      const end = i+8+pack.readUInt32LE(i+4)
      assert(end<=pack.length)
      const bytes=pack.subarray(i,end)
      images.set(sha(bytes),bytes)
      i=end
    }
  }
  const tiles = await Promise.all(refs.map(async (name,i)=>{
    const digest = idx.split("VisualConceptId."+name+": ('")[1].slice(0,64)
    const b=images.get(digest)
    assert(b,name)
    return {input:await sharp(b).resize(288,288).png().toBuffer(),left:i%4*300+6,top:Math.floor(i/4)*300+6}
  }))
  return sharp({create:{width:1200,height:600,channels:3,background:'#182230'}}).composite(tiles).png().toBuffer()
}
async function request(style,description,key) {
  const text = 'Use the attached eight Mestra objects strictly as a rendering style guide. Create ONE new isolated vocabulary asset: '+description+'. No grid, unrelated props or examples from the guide. Match realistic hand-painted detail, believable textures, natural proportions and soft upper-left studio light. Elevated three-quarter view. Compact readable silhouette, centered with 9 percent clear margin on every side. No floor, shadow outside the silhouette, outline, stickers, type, logo or plastic CGI. Render ONLY the empty background and gaps as perfectly flat solid chroma magenta #ff00ff for removal. No magenta in subject, reflections or rim light.'
  const body={contents:[{parts:[{inlineData:{mimeType:'image/png',data:style.toString('base64')}},{text}]}],generationConfig:{responseModalities:['IMAGE'],imageConfig:{aspectRatio:'1:1',imageSize:'1K'}}}
  const r=await fetch('https://generativelanguage.googleapis.com/v1beta/models/'+model+':generateContent',{
    method:'POST',redirect:'error',headers:{'Content-Type':'application/json','x-goog-api-key':key},
    body:JSON.stringify(body),signal:AbortSignal.timeout(180000)})
  if(!r.ok) {
    const err=(await r.json().catch(()=>({}))).error||{}
    const safe=x=>String(x||'').replaceAll(key,'***').replace(/[^a-zA-Z0-9._/-]/g,'').slice(0,120)
    console.error('Google status',r.status,safe(err.status))
    for(const d of err.details||[]){
      if(d.retryDelay) console.error('Retry after',safe(d.retryDelay))
      if(d.reason) console.error('Reason',safe(d.reason))
      for(const v of d.violations||[]) console.error('Quota',safe(v.quotaId),safe(v.quotaMetric),safe(v.quotaValue))
    }
    if(/limit:\s*0\b/i.test(err.message||'')) console.error('Zero quota confirmed')
    throw Error('Google HTTP '+r.status)
  }
  const part=(await r.json()).candidates?.[0]?.content?.parts?.find(p=>!p.thought && p.inlineData?.mimeType?.startsWith('image/'))
  assert(part,'No image returned')
  return Buffer.from(part.inlineData.data,'base64')
}
async function exportTile(raw,name) {
  const {data,info:{width,height}}=await sharp(raw).toColourspace('srgb').ensureAlpha().raw().toBuffer({resolveWithObject:true})
  const flags=[]
  if(width!==height || width<1024) flags.push('source-size')
  let area=0, border=0
  for(let i=0;i<data.length;i+=4) {
    const [r,g,b]=data.subarray(i,i+3)
    const spill=Math.min(r,b)-g
    const a=Math.max(0,Math.min(1,1-(spill-22)/185))
    if(a<1){
      data[i+3]=Math.round(data[i+3]*a)
      data[i]=Math.min(255,Math.round(Math.max(0,r-255*(1-a))/Math.max(.01,a)))
      data[i+2]=Math.min(255,Math.round(Math.max(0,b-255*(1-a))/Math.max(.01,a)))
      data[i+1]=Math.min(255,Math.round(g/Math.max(.01,a)))
    }
    if(data[i+3]>100){
      area++
      const x=(i/4)%width,y=Math.floor(i/4/width)
      if(Math.min(x,y,width-x-1,height-y-1)<5) border++
    }
  }
  if(border || area<width*height*.08 || area>width*height*.85) flags.push('check-mask')
  const tile=await sharp(data,{raw:{width,height,channels:4}}).resize(720,720,{fit:'contain',background:'#00000000',withoutEnlargement:true}).webp({lossless:true}).toBuffer()
  const check=await sharp(tile).metadata()
  if(check.width!==720||check.height!==720||!check.hasAlpha) flags.push('invalid-export')
  fs.writeFileSync(out+'/'+name+'.webp',tile)
  return {name,width,height,flags,sha256:sha(tile)}
}
async function main(){
  const style=await reference()
  const key=process.env.GEMINI_API_KEY?.trim()
  console.log('Verified all eight Mestra references')
  if(!key) throw Error('Missing GitHub Actions secret GEMINI_API_KEY. Add it and rerun this failed job.')
  assert.equal(Object.keys(subjects).length,10)
  fs.mkdirSync(out+'/originals',{recursive:true})
  fs.writeFileSync(out+'/reference.png',style)
  const records=[],tiles=[]
  for(const [name,subject] of Object.entries(subjects)){
    console.log('Rendering',name)
    const raw=await request(style,subject,key)
    fs.writeFileSync(out+'/originals/'+name+'.png',await sharp(raw).png().toBuffer())
    const rec=await exportTile(raw,name)
    if(records.some(x=>x.sha256===rec.sha256)) rec.flags.push('duplicate')
    records.push(rec)
    fs.writeFileSync(out+'/report.json',JSON.stringify({model,records},null,2))
    for(const bg of ['#192333','#f3f5f8']){
      const input=await sharp(out+'/'+name+'.webp').resize(260).flatten({background:bg}).png().toBuffer()
      tiles.push({input,left:tiles.length%4*260,top:Math.floor(tiles.length/4)*260})
    }
    await sharp({create:{width:1040,height:1300,channels:3,background:'#888888'}}).composite(tiles).png().toFile(out+'/review.png')
    console.log(name,rec.flags)
  }
}
if(require.main===module) main().catch(e=>{console.error(e.message);process.exitCode=1})
module.exports={reference,exportTile,main}
