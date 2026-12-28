// Exercise the real offline documents through the exported Web UI.
import {chromeTest} from './cdp.mjs';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
import {setTimeout as wait} from 'node:timers/promises';

const load = async name => JSON.parse(await readFile('lab/'+name+'.json','utf8'));
const locales = await load('locales');
const {components} = await load('credits');
const entries = components.filter(c=>!c.platform || c.platform==='web');
const font = entries.findIndex(c=>c.documents['SIL OFL 1.1']==='JetBrainsMono.txt');
assert(font>=0,'Missing JetBrains Mono license');
const sha = text=>createHash('sha256').update(text).digest('hex');
await chromeTest(async ({send,until,evaluate,shot,resize,log,record,requests,url})=>{
  const page = code => evaluate('(()=>{const $=s=>document.querySelector(s);'+code+'})()');
  const key = async (key,windowsVirtualKeyCode)=>{
    for (const type of ['keyDown','keyUp'])
      await send('Input.dispatchKeyEvent',{type,key,code:key,windowsVirtualKeyCode,
        text:type==='keyDown' && key==='Enter'?'\r':''});
  };
  const source = 'https://github.com/takuma-komatsu/MapSynth-CSharp/tree/964011755772766949d45f6d1521e8de83a3e803';
  await until(()=>page('return $("#state").className==="ready"'));
  await send('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0});
  assert.deepEqual(await page('return [...document.querySelectorAll("footer a")].map(a=>a.href)'),
    ['https://github.com/takuma-komatsu/MapSynthLab','https://godotengine.org/']);
  await page('$("#code").value+="\\n-- draft";$("#code").dispatchEvent(new Event("input"));$("#code").setSelectionRange(9,17)');
  const draft = ()=>page('return [$("#code").value,$("#code").selectionStart,$("#code").selectionEnd,$("#state").className]');
  const original = await draft();
  for (const tag of Object.keys(locales)) {
    const {strings} = await load('i18n/'+tag);
    const t = text => strings?.[text] || text;
    await page('$("#language").value='+JSON.stringify(tag)+';$("#language").dispatchEvent(new Event("change"))');
    await page('$("#credits-button").focus()');
    await key('Enter',13);
    assert(await page('return $("#credits").open && document.activeElement===$("#credit-list button")'));
    assert.equal(await page('return $("#credits-title").textContent'),t('Credits'));
    assert.deepEqual(await page('return [...document.querySelectorAll("#credit-list strong")].map(b=>b.textContent)'),entries.map(e=>e.name));
    await shot('credits-'+tag);
    await key('Tab',9);
    await key('Enter',13);
    assert.equal(await page('return $("#credit-links a").href'),source);
    assert.equal(await page('return $("#credit-summary").textContent'),t(entries[1].summary));
    assert.match(await page('return $("#notice").textContent'),/Mozilla Public License Version 2.0/);
    await shot('license-'+tag);
    await page('$("#notice").focus()');
    await key('PageDown',34);
    await until(()=>page('return $("#notice").scrollTop > 0'));
    await page('$("#notice-select").focus()');
    await key('ArrowDown',40);
    assert.match(await page('return $("#notice").textContent'),/xirtus\/Mapsynth/);
    assert.equal(await page('return $("#notice").scrollTop'),0);
    await page('$("#credit-back").click()');
    assert(await page('return document.activeElement===$("#credit-list").children[1]'));
    await key('Tab',9);
    await key('Enter',13);
    assert.deepEqual(await page('return [...$("#notice-select").options].map(o=>o.text)'),
      ['MIT',t('Component copyrights'),t('Third-party licenses')]);
    const notice=()=>page('return $("#notice").textContent');
    const mit=await notice();
    assert.equal(sha(mit),'b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80');
    await shot('godot-'+tag);
    await page('$("#notice-select").focus()');
    await key('ArrowDown',40);
    const copyrights=await notice();
    for (const name of ['libpng','FreeType','Jolt Physics','zlib','Zstandard','Jean-loup Gailly','thirdparty/zlib/*','Expat and Zlib'])
      assert(copyrights.includes(name),name);
    assert(copyrights.includes(await readFile('lab/licenses/Godot-pitch-shift.txt','utf8')));
    await shot('components-'+tag);
    await key('ArrowDown',40);
    const licenses=await notice();
    for (const name of ['Apache-2.0','Expat','FTL','MPL-2.0','WOL','Zlib','The Wide Open License','copyright © <year> The FreeType'])
      assert(licenses.includes(name),name);
    await shot('licenses-'+tag);
    record('PASS engine '+tag+' MIT='+sha(mit)+' copyrights='+sha(copyrights)+' licenses='+sha(licenses));
    await page('$("#notice").focus()');
    await key('End',35);
    await until(()=>page('const d=$("#notice");return d.scrollTop>1000 && d.scrollTop+d.clientHeight>=d.scrollHeight-1'));
    await shot('notices-end-'+tag);
    await page('$("#credit-back").click()');
    await page('$("#credit-list").children['+font+'].click()');
    assert.equal(await page('return $("#credit-summary").textContent'),t(entries[font].summary));
    assert.equal(await notice(),await readFile('lab/licenses/JetBrainsMono.txt','utf8'));
    await shot('font-license-'+tag);
    await page('$("#credit-back").click()');
    if (tag==='en') {
      let count=0;
      for (const [i,entry] of entries.entries()) {
        await page('$("#credit-list").children['+i+'].click()');
        assert.deepEqual(await page('return [...document.querySelectorAll("#credit-links a")].map(a=>a.href)'),
          Object.values({...entry.links,...entry.web_links}));
        for (const [j,file] of Object.values(entry.documents).entries()) {
          if (file.startsWith('engine:')) continue;
          await page('const d=$("#notice-select");d.selectedIndex='+j+';d.dispatchEvent(new Event("change"))');
          const text=await page('return $("#notice").textContent');
          assert(text===await readFile('lab/licenses/'+file,'utf8'),file);
          count++;
        }
        await page('$("#credit-back").click()');
      }
      record('PASS '+count+' Web license documents match the complete source text');
    }
    await key('Escape',27);
    assert(await page('return !$("#credits").open && document.activeElement===$("#credits-button")'));
    await resize(320,690);
    await wait(180);
    await page('window.scrollTo(0,document.body.scrollHeight)');
    await shot('footer-'+tag);
    assert(await page('return document.documentElement.scrollWidth<=innerWidth && $("footer").scrollWidth<=$("footer").clientWidth'));
    await page('$("#credits-button").click();$("#credit-list").children[1].click()');
    await shot('license-narrow-'+tag);
    assert(await page('return ["#credits","#credit-detail","#notice"].every(s=>$(s).scrollWidth<=$(s).clientWidth+1)'));
    await page('$("#credits-close").click();window.scrollTo(0,0)');
    await resize(1440,900);
    await wait(160);
    assert.deepEqual(await draft(),original);
    record('PASS '+tag+' footer, accessible dialog, links, keyboard navigation, scroll and 320px detail');
  }
  assert.equal(log.filter(s=>s.includes('LAB baked')).length,1);
  assert(!log.some(s=>/THROWN|^error |SCRIPT ERROR|FATAL|RuntimeError/.test(s)));
  assert(requests.every(r=>r.url.startsWith(url) || /^(data|blob):/.test(r.url)));
  record('PASS offline credits, no external requests, no bake or draft changes');
},pathToFileURL(process.argv[2]),'credits',process.argv[3]);
