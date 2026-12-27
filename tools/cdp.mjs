import {spawn} from 'node:child_process';
import {existsSync} from 'node:fs';
import {mkdir, mkdtemp, writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {once} from 'node:events';
import {setTimeout as wait} from 'node:timers/promises';
import {serve} from './serve.mjs';

export async function chromeTest(run, root, label = 'chrome', evidence = 'artifacts') {
  const roots = [process.env.ProgramFiles, process.env['ProgramFiles(x86)'], process.env.LOCALAPPDATA];
  const paths = process.env.CHROME ? [process.env.CHROME] :
    roots.filter(Boolean).map(dir => resolve(dir, 'Google/Chrome/Application/chrome.exe'));
  const chrome = paths.find(existsSync);
  if (!chrome) throw Error('Set CHROME to the full path to chrome.exe for browser checks.');
  const server = serve(0, root);
  await once(server, 'listening');
  const url = 'http://127.0.0.1:' + server.address().port + '/';
  const profile = await mkdtemp(resolve('tmp/chrome-'));
  await mkdir(evidence+'/screens', {recursive:true});
  await mkdir(evidence+'/logs', {recursive:true});
  const browser = spawn(chrome,
    ['--headless=new','--no-first-run','--no-default-browser-check','--disable-default-apps',
      '--disable-sync','--disable-background-networking','--disable-extensions',
      '--remote-debugging-pipe','--user-data-dir=' + profile, 'about:blank'],
    {windowsHide:true,stdio:['ignore','ignore','pipe','pipe','pipe']});
  const log = [], requests = [], pending = new Map();
  let sequence = 0, buffer = '', sessionId;
  function record(s) { log.push(s); console.log(s); }
  function send(method, params={}) {
    return new Promise((resolve,reject) => {
      const id = ++sequence;
      pending.set(id, {resolve, reject});
      browser.stdio[3].write(JSON.stringify({id,method,params,sessionId}) + '\0');
    });
  }
  browser.stderr.on('data', s => { if (/FATAL|CHECK failed/.test(s)) record(String(s)); });
  browser.stdio[4].setEncoding('utf8').on('data', part => {
    const list = (buffer + part).split('\0');
    buffer = list.pop();
    for (const line of list) {
      const {id, result, error, method, params:p} = JSON.parse(line);
      if (id) {
        const call = pending.get(id);
        if (error) call.reject(Error(error.message));
        else call.resolve(result);
        pending.delete(id);
      } else if (method === 'Runtime.consoleAPICalled') {
        record(p.type + ' ' + p.args.map(a => a.value ?? a.description).join(' '));
      } else if (method === 'Runtime.exceptionThrown') {
        record('THROWN ' + (p.exceptionDetails.exception?.description ?? p.exceptionDetails.text));
      } else if (method === 'Log.entryAdded' && p.entry.level !== 'info') {
        record(p.entry.level + ' ' + p.entry.text);
      } else if (method === 'Network.requestWillBeSent') {
        if (!p.request.url.startsWith('data:')) requests.push({url:p.request.url, method:p.request.method});
      } else if (method === 'Network.loadingFailed' || method === 'Inspector.targetCrashed') {
        record('error ' + method + ' ' + (p.errorText || ''));
      }
    }
  });
  const timeout = setTimeout(() => { browser.kill(); process.exit(2); }, 240000);
  async function until(test, ms=30000) {
    const start = Date.now();
    while (!(await test())) {
      if (Date.now()-start > ms || log.some(s => /THROWN|FATAL|^error |RuntimeError/.test(s)))
        throw Error('Timed out or failed waiting for ' + test);
      await wait(100);
    }
  }
  async function evaluate(expression) {
    const {result,exceptionDetails} = await send('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});
    if (exceptionDetails) throw Error(exceptionDetails.exception?.description || exceptionDetails.text);
    return result.value;
  }
  async function shot(name) {
    const {data} = await send('Page.captureScreenshot',{format:'png'});
    await writeFile(evidence+'/screens/' + name + '.png', Buffer.from(data,'base64'));
  }
  async function resize(width,height) {
    await send('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:1,mobile:false});
  }
  try {
    record((await send('Browser.getVersion')).product + ' ' + url);
    const {targetId} = (await send('Target.getTargets')).targetInfos.find(t => t.type === 'page');
    sessionId = (await send('Target.attachToTarget',{targetId,flatten:true})).sessionId;
    for (const domain of ['Runtime','Log','Page','Network']) await send(domain + '.enable');
    await send('Network.setCacheDisabled',{cacheDisabled:true});
    await resize(1440,900);
    await send('Page.navigate',{url});
    await run({send, until, evaluate, shot, resize, log, record, requests, url});
  } catch(e) {
    record(String(e.stack || e));
    process.exitCode = 1;
    if (sessionId) await shot(label + '-error').catch(()=>{});
  } finally {
    await writeFile(evidence+'/logs/' + label + '.log', log.join('\n')+'\n');
    await writeFile(evidence+'/logs/' + label + '-resources.json', JSON.stringify(requests,null,2));
    sessionId = undefined;
    send('Browser.close').catch(()=>{});
    setTimeout(()=>browser.kill(),2000).unref();
    server.close();
    clearTimeout(timeout);
  }
}
