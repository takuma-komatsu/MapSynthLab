import {chromeTest} from './cdp.mjs';
import assert from 'node:assert/strict';
import {mkdir,mkdtemp,readdir,readFile,writeFile,copyFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {setTimeout as wait} from 'node:timers/promises';
import {createHash} from 'node:crypto';

const evidence = process.argv[3] || 'artifacts';
const normalOnly = process.argv.includes('--normal');
await chromeTest(async ({send, until, evaluate, shot, resize, log, record, requests, url}) => {
  const get = selector => 'document.querySelector(' + JSON.stringify(selector) + ')';
  const box = selector => evaluate(get(selector) + '.getBoundingClientRect().toJSON()');
  const originalIds = ['rock_face','bark','forest_floor','mud_leaves','sand','gravel','grass','leaves'];
  async function preset(id) {
    await click('#preset');
    await replace('#search',id);
    await evaluate(get('[data-recipe="'+id+'"]')+'.scrollIntoView({block:"nearest"})');
    await click('[data-recipe="'+id+'"]');
  }
  const select = (id, index) => id === '#preset' ? preset(originalIds[index]) : evaluate('(()=>{const el=' + get(id) +
    ';el.selectedIndex=' + index + ';el.dispatchEvent(new Event("change",{bubbles:true}));})()');
  async function click(selector) {
    const rect = await box(selector);
    assert(rect.width && rect.height, 'Invisible ' + selector);
    const x = rect.x + rect.width/2, y = rect.y + rect.height/2;
    for (const type of ['mouseMoved','mousePressed','mouseReleased'])
      await send('Input.dispatchMouseEvent',{type,x,y,button:'left',clickCount:1});
  }
  async function pressEnter() {
    for (const type of ['keyDown','keyUp'])
      await send('Input.dispatchKeyEvent',{type,code:'Enter',key:'Enter',modifiers:2,windowsVirtualKeyCode:13});
  }
  async function replace(id, text) {
    await evaluate(get(id) + '.focus();' + get(id) + '.select()');
    await send('Input.insertText',{text});
    assert.equal(await evaluate(get(id)+'.value'), text);
  }
  const bakes = () => log.filter(l => l.includes('LAB baked'));
  async function ready(match, action) {
    const count = bakes().length;
    if (action) await action();
    await until(async () => bakes().length > count && await evaluate(get('#state') + '.className==="ready"'),45000);
    assert.equal(bakes().length,count+1,'Overlapping or duplicated bake');
    assert.match(bakes().at(-1), match);
    await wait(260);
  }
  async function reject(source, reason) {
    const count = log.length;
    const start = Date.now();
    await replace('#code',source);
    await pressEnter();
    await until(() => log.slice(count).some(l => l.includes('LAB rejected')),4000);
    assert.match(await evaluate(get('#issue') + '.textContent'),reason);
    assert(await evaluate('!document.querySelector("#run").disabled'));
    record('Recovered after ' + reason + ' in ' + (Date.now()-start) + ' ms');
  }
  async function wasmCapacity() {
    const objectGroup = 'wasm';
    const {result} = await send('Runtime.evaluate',{expression:'WebAssembly.Memory.prototype',objectGroup});
    const {objects} = await send('Runtime.queryObjects',{prototypeObjectId:result.objectId,objectGroup});
    const sizes = await send('Runtime.callFunctionOn',{objectId:objects.objectId,returnByValue:true,
      functionDeclaration:'function(){return Array.from(this, m => m.buffer.byteLength)}'});
    await send('Runtime.releaseObjectGroup',{objectGroup});
    assert(sizes.result.value.some(n=>n>0),'Missing Wasm memory');
    return sizes.result.value.sort((a,b)=>a-b);
  }
  async function download(selector, ext) {
    const downloads = await mkdtemp(resolve('tmp/exports-'));
    await send('Browser.setDownloadBehavior',{behavior:'allow',downloadPath:downloads});
    await click(selector);
    let name;
    await until(async () => {
      name = (await readdir(downloads)).find(n => n.endsWith(ext));
      return name;
    },8000);
    const file = resolve(downloads,name);
    const bytes = await readFile(file);
    record('Downloaded ' + name + ' ' + bytes.length + ' bytes sha256=' + createHash('sha256').update(bytes).digest('hex'));
    return {bytes,file};
  }
  async function layout(width, height) {
    await resize(width,height);
    await wait(450);
    assert(await evaluate('document.documentElement.scrollWidth<=innerWidth'));
    assert(await evaluate('code.clientWidth===syntax.clientWidth && code.clientHeight===syntax.clientHeight && code.clientHeight===numbers.clientHeight'),
      'Mismatched editor viewports at '+width);
    assert(await evaluate(`Array.from(document.querySelectorAll(
      'header,nav,#editor .heading,.overlay,#model-tools,#sizing,#height-panel,#height-button,#sun,#sun label,#outputs .heading,.fields,#maps'
    )).every(parent=>{
      const p=parent.getBoundingClientRect();
      const controls=Array.from(parent.children,el=>el.getBoundingClientRect()).filter(r=>r.width);
      return controls.every((r,i)=>r.left>=p.left-1 && r.right<=p.right+1 &&
        r.top>=p.top-1 && r.bottom<=p.bottom+1 && controls.slice(i+1).every(s=>
          Math.min(r.right,s.right)-Math.max(r.left,s.left)<=1 ||
          Math.min(r.bottom,s.bottom)-Math.max(r.top,s.top)<=1));
    })`),'Overlapping or clipped controls at '+width);
    for (const reset of ['#relight','#reset-height'])
      if ((await box(reset)).width) assert((await box(reset+' svg')).width,'Missing icon '+reset);
    const bounds = await box('#outputs');
    for (let i=1;i<=4;i++) {
      const label = await box('.card:nth-child('+i+') span');
      assert(label.bottom <= bounds.bottom && label.right <= bounds.right,'Map caption clipped');
    }
    assert(await evaluate('canvas.width === canvas.clientWidth && canvas.height === canvas.clientHeight'));
  }
  const center = async () => {
    const r = await box('#canvas');
    return {x:Math.round(r.x+r.width/2),y:Math.round(r.y+r.height/2)};
  };
  async function pixels() {
    const {x,y} = await center();
    const {data} = await send('Page.captureScreenshot',{format:'png',clip:{x:x-90,y:y-90,width:180,height:180,scale:1}});
    return data;
  }
  // Decode screenshots and downloaded PNGs with Chrome's own image decoder.
  async function inspect(pngs, test) {
    return evaluate('(async()=>{'+
      'async function decode(p){const img=new Image();img.src="data:image/png;base64,"+p;await img.decode();'+
      'const ctx=new OffscreenCanvas(img.width,img.height).getContext("2d");ctx.drawImage(img,0,0);'+
      'return ctx.getImageData(0,0,img.width,img.height)}'+
      'return ('+test+')(...await Promise.all('+JSON.stringify(pngs)+'.map(decode)))})()');
  }
  async function compare(a,b,width,label,min=0.1) {
    const result = await inspect([a,b],(x,y)=>{
      let changed=0, delta=0, peak=0;
      for(let i=0;i<x.data.length;i+=4) {
        const d = Math.max(...[0,1,2].map(c=>Math.abs(x.data[i+c]-y.data[i+c])));
        if (d) changed++;
        delta += d;
        peak = Math.max(peak,d);
      }
      return [x.width,x.height,y.width,y.height,changed,delta,peak];
    });
    assert.deepEqual(result.slice(0,4),[width,width,width,width]);
    record(label+' RGB pixels changed '+result[4]+'/'+width**2+' mean peak channel delta '+(result[5]/width**2).toFixed(4)+' max '+result[6]);
    // A few WebGL samples vary by a quantization step between frames.
    // Verify the retained PNG byte-for-byte separately.
    if (min === 'restore') assert(result[5]/width**2 < 0.05 && result[6] <= 2,label);
    else if (min === 0) assert(result[4] < width**2 * 0.001,label);
    else assert(result[4] > min*width**2,label);
  }
  await ready(/rock_face seed=42 size=512/);
  assert(log.some(l=>l.includes('single-threaded, GDExtension support')));
  assert(log.some(l=>l.includes('WebGL 2.0') && l.includes('Compatibility')));
  const fonts = await evaluate('document.fonts.ready.then(set=>[...set].map(f=>[f.family,f.style,f.weight,f.status]))');
  assert.deepEqual(fonts,[['JetBrains Mono','normal','400','loaded']]);
  const editor = await evaluate(`(() => {
    const [code,syntax,comment] = ['#code','#syntax','#syntax .comment'].map(s=>document.querySelector(s));
    const metrics = el => {
      const s = getComputedStyle(el);
      return Object.fromEntries(['fontFamily','fontSize','fontSizeAdjust','lineHeight','fontWeight','fontStyle',
        'fontSynthesis','fontKerning','fontVariantLigatures','fontFeatureSettings','letterSpacing','tabSize','whiteSpace']
        .map(key=>[key,s[key]]));
    };
    const widths = [];
    const probe = document.createElement('span');
    probe.style.position = 'absolute';
    for (const parent of [syntax,comment]) {
      parent.append(probe);
      for (const text of ['iiii','WWWW','0000','->==']) {
        probe.textContent = text;
        widths.push(probe.getBoundingClientRect().width);
      }
      probe.remove();
    }
    const padding = [code,syntax].map(el=>getComputedStyle(el).padding);
    return {input:metrics(code),overlay:metrics(syntax),comment:metrics(comment),padding,widths};
  })()`);
  assert.deepEqual(editor.input,editor.overlay);
  assert.deepEqual(editor.input,editor.comment);
  assert.equal(editor.padding[0],editor.padding[1]);
  assert.equal(editor.input.fontStyle,'normal');
  assert.equal(editor.input.fontWeight,'400');
  assert.equal(editor.input.fontSynthesis,'none');
  assert.equal(editor.input.fontFamily,
    '"JetBrains Mono", Menlo, Monaco, "Cascadia Mono", Consolas, "Liberation Mono", "Courier New", monospace');
  assert.equal(editor.input.fontVariantLigatures,'none');
  assert.match(editor.input.fontFeatureSettings,/"calt" 0/);
  assert.match(editor.input.fontFeatureSettings,/"liga" 0/);
  assert.equal(new Set(editor.widths).size,1);
  assert(Math.abs(editor.widths[0]-4*0.6*parseFloat(editor.input.fontSize))<0.1);
  record('PASS matching Regular metrics for input, overlay and comments '+JSON.stringify(editor));
  // Observe real UI transitions. A second rAF gives the browser a paint
  // opportunity after Ready, without assuming GPU completion.
  await evaluate(`{
    const state = document.getElementById('state');
    let start;
    new MutationObserver(() => {
      if (state.textContent.startsWith('Checking recipe')) start = performance.now();
      if (state.className === 'error') start = undefined;
      if (start !== undefined && state.className === 'ready') {
        const t = start, ready = performance.now() - t;
        start = undefined;
        requestAnimationFrame(() => requestAnimationFrame(() =>
          console.log('LAB UI ready_ms='+Math.round(ready)+' second_raf_ms='+Math.round(performance.now()-t))));
      }
    }).observe(state,{childList:true});
  }`);
  await shot('studio');
  const keyPress = async (key,windowsVirtualKeyCode,modifiers=0)=>{
    for (const type of ['keyDown','keyUp'])
      await send('Input.dispatchKeyEvent',{type,key,code:key,windowsVirtualKeyCode,modifiers,
        text:type==='keyDown' && key==='Enter'?'\r':''});
  };
  async function tabTo(selector, reverse=false) {
    await keyPress('Tab',9,reverse ? 8 : 0);
    assert(await evaluate('document.activeElement === '+get(selector)),
      (reverse ? 'Shift+Tab' : 'Tab')+' did not reach '+selector);
  }
  await click('#seed');
  await tabTo('#code',true);
  await tabTo('#preset',true);
  await keyPress('Enter',13);
  assert(await evaluate('document.querySelector("#library").open && document.activeElement.id==="search"'));
  await keyPress('Tab',9);
  await keyPress('Enter',13);
  assert.equal(await evaluate('document.querySelectorAll("[data-recipe]").length'),100);
  await keyPress('Escape',27);
  assert(await evaluate('!document.querySelector("#library").open && document.activeElement.id==="preset"'));
  record('PASS keyboard browsing and focus return');
  const original = await evaluate(get('#code')+'.value');
  if (!normalOnly) {
    // Take the memory witness before any large bakes could mask growth.
    const initialCapacity = await wasmCapacity();
    await reject('return nil',/End with/);
    const control = await wasmCapacity();
    await reject('local samples={} for i=1,20 do samples[2^i+1]=i end return nil',/Table writes/);
    const sparse = await wasmCapacity();
    record('Wasm capacity bytes '+JSON.stringify({initialCapacity,control,sparse}));
    assert.deepEqual(sparse,control,'Sparse writes grew WebAssembly memory');
    assert.equal(bakes().length,1);
    await replace('#code',original);
  }
  const albedo = await download('.card [data-export="0"]','.png');
  await copyFile(albedo.file,evidence+'/albedo.png');
  await click('#export');
  const zip = await download('[data-export="-1"]','.zip');
  await copyFile(zip.file,evidence+'/material.zip');
  await click('#export');
  const lua = await download('[data-export="-2"]','.lua');
  assert.equal(lua.bytes.toString(),'local seed, size = 42, 512\n'+original);
  await copyFile(lua.file,evidence+'/recipe.lua');
  const originalMaps = [albedo.bytes];
  for (let i=1;i<4;i++) originalMaps.push((await download('.card [data-export="'+i+'"]','.png')).bytes);
  const pending = original+'\n-- preview only';
  await replace('#code',pending);

  const adjust = async (id,value)=>{
    await evaluate('(()=>{const input='+get(id)+';input.value='+JSON.stringify(value)+
      ';input.dispatchEvent(new Event("input",{bubbles:true}))})()');
    await wait(250);
  };
  const lightState = () => evaluate(`['light','color','energy'].map(id=>document.getElementById(id).value)`);
  const startMaps = await evaluate('Array.from(document.querySelectorAll(".map img"),img=>img.src)');
  const neutral = await pixels();
  await adjust('#color','#548bff');
  const cool = await pixels();
  await compare(neutral,cool,180,'Key light color');
  await adjust('#energy','4.4');
  await compare(cool,await pixels(),180,'Key light strength');
  assert.deepEqual(await lightState(),['-46','#548bff','4.4']);
  await shot('cool-light');
  await click('#relight');
  await wait(220);
  assert.deepEqual(await lightState(),['-46','#fff2d9','2.05']);
  await compare(neutral,await pixels(),180,'Reset light','restore');
  const models = () => evaluate('Array.from(document.querySelector("#models").options,o=>o.text)');
  const height = () => evaluate(get('#parallax-height')+'.valueAsNumber');
  assert.equal(await height(),100);
  assert.equal(await evaluate(get('#parallax-height')+'.ariaLabel'),'Parallax height');
  assert.deepEqual(await models(),['Sphere','Cube','Cylinder','Wall','Rock','Tree','Flat ground','Rolling ground']);
  assert.equal(await evaluate(get('#wireframe')+'.ariaPressed'),'false');
  let previousModel;
  await evaluate(get('#models')+'.focus()');
  for (const [i,name] of ['sphere','cube','cylinder','wall','rock','trunk','flat','hills'].entries()) {
    if (i) await keyPress('ArrowDown',40);
    assert.equal(await evaluate(get('#models')+'.selectedIndex'),i);
    assert.equal(await evaluate(get('#proportion')+'.parentElement.hidden'), ![2,3,5].includes(i));
    await wait(230);
    const raised = await pixels();
    if (previousModel) await compare(previousModel,raised,180,'Switch to '+name);
    previousModel = raised;
    await shot(name+'-on');
    await adjust('#parallax-height',0);
    const zero = await pixels();
    await compare(raised,zero,180,name+' default vs zero');
    assert.equal(await evaluate(get('#parallax')+'.ariaPressed'),'true');
    await shot(name+'-zero');
    await adjust('#parallax-height',200);
    const high = await pixels();
    await compare(raised,high,180,name+' default vs high');
    await compare(zero,high,180,name+' zero vs high');
    await shot(name+'-high');
    await click('#parallax');
    await wait(230);
    assert.equal(await evaluate(get('#parallax')+'.ariaPressed'),'false');
    assert.equal(await height(),200);
    await compare(zero,await pixels(),180,name+' zero matches off','restore');
    await shot(name+'-off');
    await click('#parallax');
    await wait(230);
    assert.equal(await height(),200);
    await compare(high,await pixels(),180,name+' high restored','restore');
    await shot(name+'-restored');
    await click('#wireframe');
    await wait(180);
    assert.equal(await evaluate(get('#wireframe')+'.ariaPressed'),'true');
    await compare(high,await pixels(),180,name+' wireframe',0.001);
    await shot(name+'-wire');
    await click('#wireframe');
    await wait(180);
    await compare(high,await pixels(),180,name+' wire off','restore');
    await click('#reset-height');
    await wait(230);
    assert.equal(await height(),100);
    await compare(raised,await pixels(),180,name+' default restored','restore');
    await evaluate(get('#models')+'.focus()');
  }
  await select('#models',2);
  await wait(250);
  const fullSize = await pixels();
  await click('#sizing');
  await tabTo('#object-size');
  await keyPress('End',35);
  assert.equal(await evaluate(get('#sizing b')+'.textContent'),'10.0');
  await keyPress('Home',36);
  assert.equal(await evaluate(get('#sizing b')+'.textContent'),'1.0');
  await keyPress('ArrowRight',39);
  assert.equal(await evaluate(get('#object-size')+'.ariaValueText'),'1.1');
  await adjust('#object-size',1.4);
  await adjust('#proportion',125);
  await shot('dimensions');
  await keyPress('Escape',27);
  assert(await evaluate('document.activeElement.id==="sizing" && document.querySelector("#dimensions").hidden'));
  await wait(200);
  const scaled = await pixels();
  await compare(fullSize,scaled,180,'Object size and height');
  const point = await center();
  await send('Input.dispatchMouseEvent',{type:'mouseWheel',...point,deltaX:0,deltaY:-120});
  await wait(250);
  await compare(scaled,await pixels(),180,'Zoom on scaled model');
  await click('#reset');
  await wait(200);
  await compare(scaled,await pixels(),180,'Camera reset keeps size','restore');
  await select('#tiles',2);
  await wait(250);
  const tiled = await pixels();
  await compare(scaled,tiled,180,'Tiling on scaled model');
  await adjust('#parallax-height',65);
  await compare(tiled,await pixels(),180,'Height on scaled, tiled model');
  const dimensions = () => evaluate(`['object-size','proportion','tiles'].map(id=>document.getElementById(id).value)`);
  assert.deepEqual(await dimensions(),['1.4','125','3']);
  await select('#models',3);
  assert.deepEqual(await dimensions(),['1.4','100','3']);
  await select('#models',2);
  assert.deepEqual(await dimensions(),['1.4','125','3']);
  await click('#sizing');
  await click('#reset-size');
  assert.deepEqual(await dimensions(),['1','100','3']);
  assert.equal(await height(),65);
  await click('#sizing');
  await click('#reset-height');
  assert.deepEqual(await dimensions(),['1','100','3']);
  await select('#tiles',1);
  await wait(220);
  await compare(fullSize,await pixels(),180,'Size and tiling restored','restore');
  record('PASS eight shapes, physical size, per-shape proportions, independent camera and tiling');
  await select('#models',0);
  await click('.map');
  await wait(230);
  const flatView = await pixels();
  assert(await evaluate('["model-tools","wireframe","sun","lighting","parallax","height-tools"].every(id=>document.getElementById(id).hidden)'));
  await click('#back');
  await click('#parallax');
  await adjust('#parallax-height',135);
  await adjust('#color','#ff5e42');
  await adjust('#energy','0.65');
  await click('.map');
  await wait(230);
  await compare(flatView,await pixels(),180,'Flat image independent of light and parallax',0);
  await click('#back');
  await select('#models',3);
  assert.equal(await evaluate(get('#parallax')+'.ariaPressed'),'false');
  assert.deepEqual(await lightState(),['-46','#ff5e42','0.65']);
  await select('#models',0);
  assert.equal(await height(),135);
  await click('#parallax');
  await click('#relight');
  assert.equal(await height(),135);
  await click('#reset-height');
  await wait(220);
  assert.deepEqual(await evaluate('Array.from(document.querySelectorAll(".map img"),img=>img.src)'),startMaps);
  assert.equal(bakes().length,1);
  await adjust('#parallax-height',160);
  for (const [i,bytes] of originalMaps.entries()) {
    const file = await download('.card [data-export="'+i+'"]','.png');
    assert(file.bytes.equals(bytes),'Preview changed exported PNG '+i);
  }
  await click('#export');
  assert((await download('[data-export="-2"]','.lua')).bytes.equals(lua.bytes),'Preview changed exported Lua');
  assert.equal(await evaluate(get('#code')+'.value'),pending);
  await click('#reset-height');
  await replace('#code',original);
  assert.equal(bakes().length,1);
  record('PASS preview changes retained all four PNGs and Lua byte-for-byte with a pending draft, no bake');
  await wait(230);
  const initial = await pixels();
  const {x,y} = await center();
  await send('Input.dispatchMouseEvent',{type:'mousePressed',x,y,button:'left',buttons:1,clickCount:1});
  for (let i=1;i<=8;i++) {
    await send('Input.dispatchMouseEvent',{type:'mouseMoved',x:x+16*i,y:y+6*i,button:'left',buttons:1});
    await wait(30);
  }
  await send('Input.dispatchMouseEvent',{type:'mouseReleased',x:x+128,y:y+48,button:'left',buttons:0,clickCount:1});
  await wait(240);
  const moved = await pixels();
  await compare(initial,moved,180,'Orbit');
  assert(await evaluate('document.activeElement === '+get('#canvas')),'Drag must focus the preview');
  await tabTo('#run',true);
  await tabTo('#canvas');
  await shot('keyboard-canvas');
  for (const selector of ['#models','#sizing','#wireframe','#spin','#reset','#expand','#parallax'])
    await tabTo(selector);
  await keyPress('Enter',13);
  assert.equal(await evaluate(get('#parallax')+'.ariaPressed'),'false');
  await wait(230);
  await compare(moved,await pixels(),180,'Keyboard parallax');
  await shot('keyboard-parallax');
  await tabTo('#parallax-height');
  await keyPress('Home',36);
  assert.equal(await height(),0);
  await keyPress('End',35);
  assert.equal(await height(),200);
  await keyPress('ArrowLeft',37);
  assert.equal(await height(),195);
  assert.equal(await evaluate(get('#parallax-height')+'.ariaValueText'),'195%');
  assert.equal(await evaluate(get('#parallax')+'.ariaPressed'),'false');
  await tabTo('#parallax',true);
  await keyPress('Enter',13);
  assert.equal(await evaluate(get('#parallax')+'.ariaPressed'),'true');
  await wait(230);
  assert.equal(await height(),195);
  await compare(moved,await pixels(),180,'Keyboard height while off');
  await tabTo('#parallax-height');
  await tabTo('#reset-height');
  await keyPress('Enter',13);
  assert.equal(await height(),100);
  await wait(230);
  await compare(moved,await pixels(),180,'Keyboard parallax restored','restore');
  assert.equal(bakes().length,1);
  assert.deepEqual(await evaluate('Array.from(document.querySelectorAll(".map img"),img=>img.src)'),startMaps);
  record('PASS orbit focus, Shift+Tab to Regenerate, Tab through canvas and models, keyboard parallax off/on, no bake');
  await send('Input.dispatchMouseEvent',{type:'mouseWheel',x,y,deltaX:0,deltaY:-120});
  await until(()=>log.some(l=>l.includes('LAB zoom')));
  await wait(180);
  await compare(moved,await pixels(),180,'Zoom');
  await click('#reset');
  await wait(200);
  const resetFrame = await pixels();
  await click('#light');
  await wait(200);
  await compare(resetFrame,await pixels(),180,'Studio light');
  await evaluate('light.value=-46;light.dispatchEvent(new Event("input"))');
  await click('#spin');
  const rotating = await pixels();
  await wait(420);
  await compare(rotating,await pixels(),180,'Auto rotate');
  await click('#spin');
  await click('#expand');
  await wait(250);
  assert((await box('#canvas')).width > 1380,'Preview did not expand');
  await click('#canvas');
  await keyPress('Escape',27);
  await wait(250);
  assert((await box('#canvas')).width < 1380,'Escape from canvas did not restore the preview');
  await select('#models',4);
  await wait(250);
  await shot('rock');
  await select('#models',6);
  await wait(250);
  await shot('terrain');
  await select('#models',0);
  await select('#tiles',2);
  let previous = await pixels();
  for (const [i,name] of ['albedo','normal','roughness','height'].entries()) {
    await click('.card:nth-child('+(i+1)+') .map');
    await wait(250);
    assert.equal(await evaluate(get('#channel')+'.textContent.toLowerCase()'),name);
    const tile = await pixels();
    await compare(previous,tile,180,'View '+name);
    previous = tile;
    await shot('tile-'+name);
  }
  await click('#back');
  await select('#tiles',1);
  await replace('#code',lua.bytes.toString());
  await ready(/rock_face seed=42 size=512/,pressEnter);
  const replayed = await download('.card [data-export="0"]','.png');
  assert(replayed.bytes.equals(albedo.bytes),'Exported recipe did not reproduce albedo');
  record('PASS replayed recipe reproduced albedo byte-for-byte');
  await click('#guide');
  await shot('api');
  await click('#close');
  await wait(250);
  const beforeErrors = await pixels();
  await reject('local rock = ',/Line 1/);
  await shot('syntax-error');
  await reject('return mapsynth.bark():bake(3072)',/256, 512, 1024 or 2048/);
  if (!normalOnly) {
    await reject('return os.time()',/nil/);
    await reject('while true do end',/budget/);
    await shot('loop-limited');
    await reject('local function f() return f() end return f()',/budget/);
  }
  await reject('return mapsynth.bark({years=300}):bake()',/years/);
  await reject('return mapsynth.rock({year=3}):bake()',/Unknown/);
  if (!normalOnly) {
    await reject('local t = "x" while true do t = t .. t end',/Concatenation/);
    await reject('local m = mapsynth.bark() for i=1,9 do m:weather(1) end', /eight/);
    await reject('local t={} local function put(n) t[n]=1 end put(64)', /Table writes/);
    await reject('local t={[2^19+1]=0} return nil', /Table writes/);
  }
  await reject('local seed, size = 73, 768\nreturn mapsynth.bark():bake()',/size/);
  await wait(350);
  await compare(beforeErrors,await pixels(),180,'Preview after rejected recipes','restore');
  const retained = await download('.card [data-export="0"]','.png');
  assert(retained.bytes.equals(albedo.bytes),'Invalid input replaced the baked map');
  await replace('#code',original.replace('0.16, 0.24, 0.06','0.82, 0.04, 0.01'));
  await ready(/rock_face seed=42 size=512/,async () => {
    await pressEnter();
    await pressEnter();
  });
  const edited = await download('.card [data-export="0"]','.png');
  await compare(albedo.bytes.toString('base64'),edited.bytes.toString('base64'),512,'Lua color edit');
  await shot('edited');
  await replace('#seed','73');
  await ready(/rock_face seed=73 size=512/,()=>click('#run'));
  const seeded = await download('.card [data-export="0"]','.png');
  await compare(edited.bytes.toString('base64'),seeded.bytes.toString('base64'),512,'Seed change');
  for (const [i,id] of ['bark','forest_floor','mud_leaves'].entries()) {
    const before = await pixels();
    await ready(new RegExp(id+' seed=73 size=512'),()=>select('#preset',i+1));
    await shot(id);
    await compare(before,await pixels(),180,id);
  }
  assert.deepEqual(await evaluate('Array.from(document.querySelectorAll("#sizes button"), b=>Number(b.textContent))'),[256,512,1024,2048]);
  await click('#sizes button:nth-child(3)');
  await ready(/bark seed=73 size=1024/,()=>select('#preset',1));
  await shot('bark-1024');
  const normal = await download('.card [data-export="1"]','.png');
  assert.equal(normal.bytes.readUInt32BE(16),1024);
  assert.equal(normal.bytes.readUInt32BE(20),1024);
  for (const [index,id] of [[2,'forest_floor'],[3,'mud_leaves'],[0,'rock_face']]) {
    await ready(new RegExp(id+' seed=73 size=1024'),()=>select('#preset',index));
    if (index === 0) await ready(/rock_face seed=73 size=1024/,()=>click('#revert'));
    await shot(id+'-1024');
  }
  await click('#sizes button:last-child');
  await ready(/sand seed=73 size=2048/,()=>preset('cracked_clay'));
  await shot('cracked-clay-2048');
  const roughness = await download('.card [data-export="2"]','.png');
  assert.deepEqual([roughness.bytes.readUInt32BE(16),roughness.bytes.readUInt32BE(20)],[2048,2048]);
  await click('#sizes button:first-child');
  for (const [i,id] of ['sand','gravel','grass','leaves'].entries()) {
    await ready(new RegExp(id+' seed=73 size=256'),()=>select('#preset',i+4));
    await shot(id);
  }
  await ready(/bark seed=73 size=256/,()=>select('#preset',1));
  await select('#models',5);
  await layout(1280,720);
  await shot('wide');
  await layout(390,844);
  await shot('narrow');
  const canvasBounds = await box('#canvas');
  await click('#height-button');
  assert.deepEqual(await box('#canvas'),canvasBounds,'Opening height changed camera framing');
  assert((await box('#height-panel')).top >= canvasBounds.bottom-12,'Height covers the model');
  await tabTo('#parallax-height');
  await keyPress('ArrowRight',39);
  assert.equal(await height(),105);
  await shot('narrow-height');
  await keyPress('Escape',27);
  assert(await evaluate('document.activeElement.id==="height-button" && document.activeElement.ariaExpanded==="false"'));
  await click('#height-button');
  await click('#reset-height');
  assert.equal(await height(),100);
  await click('#sizing');
  await adjust('#proportion',80);
  await shot('narrow-size');
  await click('#reset-size');
  await click('#sizing');
  await select('#models',0);
  await evaluate('window.scrollTo(0,document.body.scrollHeight)');
  await wait(180);
  await shot('mobile-editor');
  await layout(1440,900);

  // Export a real edit with both defaults implicit. Change even the active
  // preset before pasting the download. Verify.ps1 also checks the ZIP entries.
  const body = 'return mapsynth.bark():weather(0.8):bake()';
  await replace('#code',body);
  await ready(/bark seed=73 size=256/,pressEnter);
  await mkdir(evidence+'/replay',{recursive:true});
  const channels = ['albedo','normal','roughness','height'];
  const map = i => download('.card [data-export="'+i+'"]','.png');
  const saved = [];
  for (const [i,id] of channels.entries()) {
    const png = await map(i);
    saved.push(png.bytes);
    await copyFile(png.file,evidence+'/replay/'+id+'.png');
  }
  await click('#export');
  const recipe = await download('[data-export="-2"]','.lua');
  assert.equal(recipe.bytes.toString(),'local seed, size = 73, 256\n'+body);
  await copyFile(recipe.file,evidence+'/replay/recipe.lua');
  await click('#export');
  const bundle = await download('[data-export="-1"]','.zip');
  await copyFile(bundle.file,evidence+'/replay/material.zip');
  await replace('#seed','42');
  await click('#sizes button:nth-child(2)');
  await ready(/rock_face seed=42 size=512/,()=>select('#preset',0));
  await replace('#code',recipe.bytes.toString());
  await ready(/bark seed=73 size=256/,pressEnter);
  for (const [i,id] of channels.entries())
    assert((await map(i)).bytes.equals(saved[i]),'Replay changed '+id);
  if (!normalOnly) {
    await reject('leaked=1 mapsynth.bark=nil return nil', /End with/);
    await reject('local t={} for i=1,20 do t[2^i+1]=i end return nil',/Table writes/);
  }
  if (normalOnly) await reject('local material = ',/Line 1/);
  for (const [i,id] of channels.entries())
    assert((await map(i)).bytes.equals(saved[i]),'Error replaced '+id);
  await click('#export');
  assert((await download('[data-export="-2"]','.lua')).bytes.equals(recipe.bytes),'Changed or duplicate header');
  record('PASS edited bark 73/256 over rock 42/512, all four PNGs byte-identical on replay and after errors, stable Lua');

  // OpenGL +Y: increasing height toward the next image row gives positive green.
  const [samples,wrong] = await inspect([saved[1],saved[3]].map(b=>b.toString('base64')),(normal,height)=>{
    let samples=0, wrong=0;
    const w=height.width, n=w*height.height;
    for (let i=0;i<n;i++) {
      const dy=height.data[4*((i+w)%n)]-height.data[4*((i+n-w)%n)];
      if (Math.abs(dy)<2) continue;
      samples++;
      if (dy*(normal.data[4*i+1]-127.5)<=0) wrong++;
    }
    return [samples,wrong];
  });
  record('Bark +Y normal: '+samples+' significant wrapped height differences, '+wrong+' sign mismatches');
  assert(samples>10000 && wrong===0);
  await replace('#code',`local seed, size = 73, 256
if leaked or seed ~= 73 or size ~= 256 then return nil end
local opt = {["seed"]=seed}
local function setup() opt.years = 44 end
setup()
local m = mapsynth.bark(opt)
for i=1,3 do
  if i==2 then break end
  m:tint({0.4,0.2,0.1})
end
return m:relief(0):roughness(0.5):bake(size)`);
  await ready(/bark seed=73 size=256/,pressEnter);
  for (const [i,rgba] of [[1,[128,128,255,255]],[2,[128,128,128,255]]]) {
    const png = await map(i);
    const result = await inspect([png.bytes.toString('base64')],({data,width,height})=>
      [width,height,...data.slice(0,4),data.every((v,k)=>v===data[k%4])]);
    assert.deepEqual(result,[256,256,...rgba,true]);
    record('PASS controlled '+channels[i]+' all 65536 pixels RGBA '+rgba);
  }
  const comment = '-- Rock face / 岩肌 / 石材';
  const draft = comment+'\n'+original;
  await replace('#code',draft);
  // A fallback font can shift CJK glyphs even when ASCII advances match.
  await evaluate('code.scrollTop=0; code.scrollLeft=0');
  await until(()=>evaluate('syntax.scrollTop===0 && syntax.scrollLeft===0'));
  const offset = comment.indexOf('石');
  const glyph = await evaluate(`(() => {
    const text = document.querySelector('#syntax .comment').firstChild;
    const range = document.createRange();
    range.setStart(text,${offset});
    range.setEnd(text,${offset+1});
    const r = range.getBoundingClientRect();
    return {x:r.left+r.width*0.2,y:r.top+r.height/2};
  })()`);
  for (const type of ['mousePressed','mouseReleased'])
    await send('Input.dispatchMouseEvent',{type,...glyph,button:'left',clickCount:1});
  assert.deepEqual(await evaluate('[code.selectionStart,code.selectionEnd]'),[offset,offset]);
  record('PASS caret at the highlighted CJK glyph in a mixed comment');
  await replace('#seed','87');
  await click('#sizes button:first-child');
  const startCount = bakes().length;
  const locales = JSON.parse(await readFile('lab/locales.json','utf8'));
  const chooseLanguage = tag => select('#language',Object.keys(locales).indexOf(tag));
  assert.deepEqual(await evaluate('[...document.querySelector("#language").options].map(o=>[o.value,o.lang,o.text])'),
    Object.entries(locales).map(([id,entry])=>[id,id,entry.name]));
  await chooseLanguage('ja');
  assert.equal(await evaluate('document.documentElement.lang'),'ja');
  assert.deepEqual(await models(),['球体','立方体','円柱','壁','岩','木','地面（起伏なし）','地面（起伏あり）']);
  assert.equal(await evaluate(get('#preset span')+'.textContent'),'岩壁');
  assert.equal(await evaluate(get('#code')+'.value'),draft);
  assert.equal(await evaluate(get('#seed')+'.value'),'87');
  assert.equal(await evaluate(get('#sizes button')+'.ariaPressed'),'true');
  await click('#preset');
  await shot('catalog-ja');
  await click('#categories div:nth-of-type(2) button');
  await click('#categories div:nth-of-type(2) button:nth-child(3)');
  assert.equal(await evaluate('document.querySelectorAll("[data-recipe]").length'),3);
  await replace('#search','もみじ');
  assert.equal(await evaluate(get('[data-recipe]')+'.dataset.recipe'),'maple');
  await replace('#search','青磁');
  assert.equal(await evaluate(get('[data-recipe]')+'.dataset.recipe'),'celadon');
  await shot('search-celadon-ja');
  await replace('#search','cedar');
  assert.equal(await evaluate(get('[data-recipe]')+'.dataset.recipe'),'cedar');
  await click('#dismiss');
  assert.equal(await evaluate(get('#code')+'.value'),draft);
  assert.equal(bakes().length,startCount);
  await ready(/bark seed=87 size=256/,()=>preset('cedar'));
  await select('#models',5);
  await wait(220);
  await shot('studio-ja');
  await click('#guide');
  assert.match(await evaluate(get('article')+'.textContent'),/ベース素材/);
  await shot('guide-ja');
  await click('#close');
  await replace('#code','return mapsynth.bark({years=88}):bake()');
  await pressEnter();
  await until(async()=>await evaluate(get('#state')+'.className==="error"'));
  assert.match(await evaluate(get('#issue')+'.textContent'),/years.*整数/);
  await chooseLanguage('en');
  assert.match(await evaluate(get('#issue')+'.textContent'),/years must be an integer/);
  const before = bakes().length;
  const current = await evaluate('[code.value,code.selectionStart,code.selectionEnd,seed.value,models.selectedIndex]');
  for (const tag of ['zh-Hans','zh-Hant']) {
    const {strings,guide} = JSON.parse(await readFile('lab/i18n/'+tag+'.json','utf8'));
    await chooseLanguage(tag);
    assert.equal(await evaluate('document.documentElement.lang'),tag);
    assert.equal(await evaluate(get('#language')+'.ariaLabel'),strings.Language);
    assert.equal(await evaluate(get('#wireframe')+'.ariaLabel'),strings.Wireframe);
    assert.equal(await evaluate(get('#parallax-height')+'.ariaLabel'),strings['Parallax height']);
    assert.equal(await evaluate(get('#issue')+'.textContent'),strings['{name} must be an integer from {min} to {max}.']
      .replace('{name}','years').replace('{min}','1').replace('{max}','80'));
    await shot('error-'+tag);
    await click('#guide');
    assert.equal(await evaluate(get('article h3')+'.textContent'),guide[2]);
    await shot('guide-'+tag);
    await keyPress('Escape',27);
    await click('#preset');
    for (const query of [' CELADON ','青磁','开片','開片']) {
      await replace('#search',query);
      assert.equal(await evaluate(get('[data-recipe]')+'.dataset.recipe'),'celadon');
    }
    await shot('search-'+tag);
    await click('#dismiss');
    assert.deepEqual(await evaluate('[code.value,code.selectionStart,code.selectionEnd,seed.value,models.selectedIndex]'),current);
  }
  assert.equal(bakes().length,before);
  await chooseLanguage('ja');
  await reject('local wood = ',/1 行目/);
  await shot('error-ja');
  await ready(/rock_face seed=87 size=256/,()=>preset('rock_face'));
  assert.equal(await evaluate(get('#code')+'.value'),draft);
  assert.equal(bakes().length,startCount+2);
  await select('#models',7);
  await layout(1280,720);
  await shot('compact-ja');
  await layout(390,844);
  await click('#sizing');
  assert(await evaluate(get('#proportion')+'.parentElement.hidden'));
  assert.equal(await evaluate(get('#wireframe')+'.ariaLabel'),'ワイヤーフレーム');
  assert.equal(await evaluate(get('#parallax')+'.ariaLabel'),'パララックス');
  assert.equal(await evaluate(get('#object-size')+'.ariaLabel'),'モデルのサイズ');
  await shot('narrow-size-ja');
  await click('#height-button');
  assert.equal(await evaluate(get('#parallax-height')+'.ariaLabel'),'パララックスの高さ');
  assert.equal(await evaluate(get('#reset-height')+'.ariaLabel'),'パララックスの高さを戻す');
  assert((await box('#reset-height svg')).width);
  await click('#reset-height');
  await shot('narrow-height-ja');
  await click('#lighting');
  assert.equal(await evaluate(get('#height-button')+'.ariaExpanded'),'false');
  assert(await evaluate('document.querySelector("#dimensions").hidden && document.querySelector("#lighting").ariaExpanded==="true"'));
  await shot('narrow-ja');
  await adjust('#energy','1.4');
  await click('#lighting');
  await evaluate('window.scrollTo(0,document.body.scrollHeight)');
  await wait(250);
  await shot('editor-ja');
  await click('#preset');
  await shot('catalog-narrow-ja');
  await click('#dismiss');
  await layout(320,690);
  await layout(1440,900);
  assert.equal(bakes().length,startCount+2);
  await ready(/rock_face seed=42 size=512/,()=>send('Page.reload'));
  assert.equal(await evaluate('document.documentElement.lang'),'ja');
  assert.equal(await evaluate(get('#run span')+'.textContent'),'再生成');
  for (const tag of ['zh-Hans','zh-Hant']) {
    await evaluate(get('#language')+'.focus()');
    await keyPress('ArrowDown',40);
    assert.equal(await evaluate('localStorage.getItem("mapsynth.language")'),tag);
    await layout(320,690);
    await shot('narrow-'+tag);
    await layout(1440,900);
    await ready(/rock_face seed=42 size=512/,()=>send('Page.reload'));
    assert.equal(await evaluate('document.documentElement.lang'),tag);
    await shot('studio-'+tag);
  }
  for (const [saved,tag] of [[' JA ','ja'],['unknown','en']]) {
    await evaluate('localStorage.setItem("mapsynth.language",'+JSON.stringify(saved)+')');
    await ready(/rock_face seed=42 size=512/,()=>send('Page.reload'));
    assert.equal(await evaluate('document.documentElement.lang'),tag);
  }
  await chooseLanguage('en');
  assert.equal(await evaluate('document.documentElement.lang'),'en');
  assert.equal(await evaluate(get('#run span')+'.textContent'),'Regenerate');
  record('PASS nested browsing, multilingual search, drafts, labels, guide, language persistence and compact layout');
  assert(await evaluate('typeof window.dotnet==="undefined"'));
  const files = new Set();
  for (const r of requests) {
    if (/^(data|blob):/.test(r.url)) continue;
    assert(r.url.startsWith(url) && r.method==='GET', 'Unexpected network request '+r.url);
    files.add(r.url.slice(url.length));
  }
  for (const f of ['index.wasm','index.side.wasm','libdn2cpp.wasm','index.pck','index.js','lab.js','lab.css',
    'JetBrainsMono-Regular.woff2'])
    assert(files.has(f),f);
  assert(!log.some(l=>/^error |THROWN|FATAL|SCRIPT ERROR|RuntimeError|unreachable|aborted/i.test(l)));
  const timing = log.filter(l=>l.includes('LAB baked') || l.includes('LAB UI'));
  assert(timing.some(l=>l.includes('LAB UI ready_ms=')));
  await writeFile(evidence+'/logs/timing.txt',timing.join('\n')+'\n');
  record('PASS Chrome: local Wasm, orbit, zoom, maps, ZIP, recipe, errors, recovery, editor, pixels, controls and layout');
}, process.argv[2] ? pathToFileURL(process.argv[2]) : undefined, 'chrome', evidence);
