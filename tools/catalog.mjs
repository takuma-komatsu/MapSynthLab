// Render every recipe with the actual single-threaded Web export in a private Chrome.
import {chromeTest} from './cdp.mjs';
import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
import {setTimeout as wait} from 'node:timers/promises';

const root = pathToFileURL((process.argv[2] || 'tmp/web') + '/');
const evidence = process.argv[3] || 'artifacts/expansion';
const generate = process.argv.includes('--swatches');
const data = JSON.parse(await readFile('lab/catalog.json', 'utf8'));
const tags = Object.keys(JSON.parse(await readFile('lab/locales.json','utf8')));
const labels = {};
for (const tag of tags) {
  const locale = JSON.parse(await readFile('lab/i18n/'+tag+'.json','utf8'));
  labels[tag] = locale.recipes || {};
  if (tag === 'en') continue;
  for (const category of data) {
    assert(locale.categories[category.en]?.trim(),tag+' '+category.en);
    for (const group of category.groups) {
      assert(locale.groups[group.en]?.trim(),tag+' '+group.en);
      for (const item of group.items) assert(locale.recipes[item.id]?.trim(),tag+' '+item.id);
    }
  }
}
const recipes = data.flatMap(c => c.groups.flatMap(g => g.items));
await chromeTest(async ({send, until, evaluate, record, log}) => {
  const bakes = () => log.filter(x => x.includes('LAB baked'));
  const ready = count => until(async () => bakes().length === count &&
    await evaluate('document.querySelector("#state").className === "ready"'));
  await ready(1);
  await evaluate('document.querySelector("#sizes button").click()');
  const swatches = {}, timings = [], renders = [];
  const box = await evaluate('document.querySelector("#canvas").getBoundingClientRect().toJSON()');
  const edge = Math.floor(Math.min(box.width,box.height)*0.83);
  const clip = {x:Math.round(box.x+(box.width-edge)/2), y:Math.round(box.y+(box.height-edge)/2),
    width:edge,height:edge,scale:0.56};
  for (const [index, {id,en}] of recipes.entries()) {
    const script = await readFile('lab/recipes/' + id + '.lua','utf8');
    if (generate) {
      // Authoring pass works even when adding new IDs to the catalog.
      await evaluate('(()=>{const c=document.querySelector("#code");c.value='+JSON.stringify(script)+
        ';c.dispatchEvent(new Event("input"));document.querySelector("#run").click()})()');
    } else {
      const tag = tags[index % tags.length];
      await evaluate('(()=>{const p=document.querySelector("#language");p.value='+JSON.stringify(tag)+
        ';p.dispatchEvent(new Event("change"));document.querySelector("#preset").click()})()');
      await evaluate('(()=>{const s=document.querySelector("#search");s.value='+JSON.stringify(id)+
        ';s.dispatchEvent(new Event("input"));document.querySelector(\'[data-recipe="'+id+'"]\').click()})()');
      assert.equal(await evaluate('document.querySelector("#code").value'),script);
      assert.equal(await evaluate('document.querySelector("#preset span").textContent'), labels[tag][id] || en);
    }
    await ready(index+2);
    const line = bakes().at(-1);
    assert.match(line,/seed=42 size=256/);
    timings.push({id,compute:+line.match(/compute_ms=(\d+)/)[1],elapsed:+line.match(/elapsed_ms=(\d+)/)[1]});
    const src = await evaluate(`(async()=>{
      const img=document.querySelector(".map img");
      await img.decode();
      const c=document.createElement("canvas");
      c.width=c.height=144;
      const ctx=c.getContext("2d");
      ctx.imageSmoothingQuality="high";
      ctx.drawImage(img,0,0,144,144);
      return c.toDataURL("image/jpeg",0.88).split(",")[1];
    })()`);
    swatches[id] = src;
    if (!generate) {
      const shipped = await evaluate('document.querySelector("#preset img").src');
      assert(shipped === 'data:image/jpeg;base64,'+src, 'Web export contains a stale swatch for '+id);
    }
    await wait(90);
    const {data} = await send('Page.captureScreenshot',{format:'png',clip});
    renders.push({en,ja:labels.ja[id],src,data});
    record('Rendered ' + id + ' ' + (index+1) + '/' + recipes.length);
  }
  assert.equal(new Set(Object.values(swatches)).size,recipes.length);
  if (generate) await writeFile('lab/swatches.json',JSON.stringify(swatches,null,2)+'\n');
  else {
    const saved = JSON.parse(await readFile('lab/swatches.json','utf8'));
    assert.deepEqual(Object.keys(saved),Object.keys(swatches));
    const mismatches = recipes.filter(({id}) => saved[id] !== swatches[id]).map(({id}) => id);
    record('Matching catalog JPEGs '+(recipes.length-mismatches.length)+'/'+recipes.length);
    assert.deepEqual(mismatches, [], 'Regenerate stale swatches with --swatches: '+mismatches.join(', '));
  }
  // Side by side albedo and live lit sphere, captured at the same seed and size.
  const sheet = await evaluate(`(async()=>{
    const tiles=${JSON.stringify(renders)};
    const c=document.createElement("canvas");
    c.width=1600;c.height=56+Math.ceil(tiles.length/5)*187;
    const ctx=c.getContext("2d");
    ctx.fillStyle="#101114";ctx.fillRect(0,0,c.width,c.height);
    ctx.fillStyle="#bcf58b";ctx.font="600 21px Segoe UI";
    ctx.fillText("MapSynth Lab    /    "+tiles.length+" presets    ·    256²    ·    Seed 42    /    Albedo + Godot PBR",18,34);
    for(const [i,t] of tiles.entries()){
      const x=320*(i%5)+14,y=56+Math.floor(i/5)*187;
      for (const [k,mime] of ["jpeg","png"].entries()){
        const img=new Image(); img.src="data:image/"+mime+";base64,"+(k?t.data:t.src);
        await img.decode();ctx.drawImage(img,x+146*k,y,144,144);
      }
      ctx.fillStyle="#edf0f2";ctx.font="600 14px Segoe UI";ctx.fillText(t.en,x,y+165);
      ctx.fillStyle="#bdc4cd";ctx.textAlign="right";ctx.font="13px Yu Gothic UI";ctx.fillText(t.ja,x+290,y+165);
      ctx.textAlign="left";
    }
    return c.toDataURL("image/jpeg",0.94).split(",")[1];
  })()`);
  await writeFile(evidence+'/screens/contact.jpg',Buffer.from(sheet,'base64'));
  await writeFile(evidence+'/logs/catalog-times.json',JSON.stringify(timings,null,2)+'\n');
  assert(!log.some(l=>/LAB rejected|^error |THROWN|FATAL|SCRIPT ERROR|RuntimeError/i.test(l)));
  for (const key of ['compute','elapsed']) {
    const ms = timings.map(t=>t[key]).sort((a,b)=>a-b);
    const mid = Math.floor(ms.length/2);
    record(key+' ms min '+ms[0]+', median '+(ms[mid]+ms[Math.floor((ms.length-1)/2)])/2+', max '+ms.at(-1));
  }
  record('PASS '+recipes.length+' distinct 256² real browser bakes and studio renders');
}, root, 'catalog', evidence);
