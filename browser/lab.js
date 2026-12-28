'use strict';
(() => {
  const $ = id => document.getElementById(id);
  const all = selector => Array.from(document.querySelectorAll(selector));
  const icons = {
    info:'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M12 11v6M12 7v.2',
    external:'M5 19 19 5M6 5h13v13',
    globe:'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M2 12h20M12 2c-6 6-6 14 0 20 6-6 6-14 0-20Z',
    search:'M17 10a7 7 0 1 1-14 0 7 7 0 0 1 14 0M15 15l6 6',
    book:'M12 6C8 3 5 4 2 4v15c4-1 7-1 10 1 3-2 6-2 10-1V4c-3 0-6-1-10 2v14',
    code:'m7 6-6 6 6 6M17 6l6 6-6 6M14 3l-4 18',
    layers:'m12 2 10 5-10 5L2 7zM2 12l10 5 10-5M2 17l10 5 10-5',
    download:'M12 3v12m-5-5 5 5 5-5M3 15v4a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-4',
    reset:'M3 11a9 9 0 1 1 2 7M3 4v7h7',
    dice:'M5 3h14q2 0 2 2v14q0 2-2 2H5q-2 0-2-2V5q0-2 2-2M8 8h.2v.2H8zM16 8h.2v.2H16zM12 12h.2v.2H12zM8 16h.2v.2H8zM16 16h.2v.2H16z',
    play:'M5 4Q5 2 7 3l13 8q2 1 0 2L7 21q-2 1-2-1Z',
    chevron:'m6 9 6 6 6-6',
    back:'M20 12H4m7-7-7 7 7 7',
    sphere:'M22 12a10 10 0 1 1-20 0 10 10 0 0 1 20 0M9 3c-2 10 3 15 11 15M4 18c0-6 6-11 16-10',
    cube:'m12 2 9 5v10l-9 5-9-5V7zM3 7l9 5 9-5M12 12v10',
    wireframe:'M3 5h18v14H3zM3 5l9 14 9-14M3 19l9-14 9 14M12 5v14',
    cylinder:'M4 6a8 3.5 0 1 0 16 0 8 3.5 0 1 0-16 0v12a8 3.5 0 1 0 16 0V6',
    wall:'M2 4h20v16H2zM2 9h20M2 15h20M7 4v5m10-5v5m-5 0v6m-5 0v5m10-5v5',
    rock:'m2 15 4-9 9-3 6 7 1 7-9 4-8-2zM6 6l5 6 10-2M11 12l2 9m2-18-4 9',
    trunk:'M7 4q4-3 8 0v6l4-4 2 2-6 7 3 6-7-2-8 2 4-7zM7 4q4 3 8 0m-4 6v6',
    plane:'m1 12 11-7 11 7-11 7zM7 9l10 6M7 15l10-6',
    hills:'m2 18 7-13 5 8 3-5 5 10zM6 12l3-2 3 2',
    size:'M3 9V3h6m6 18h6v-6M3 3l18 18M3 14v7h7M14 3h7v7',
    orbit:'M18 8c3 1 5 3 5 5 0 3-5 5-11 5S1 16 1 13c0-2 2-4 5-5m3 7 3 3-3 3M12 3a5 5 0 1 0 .01 10A5 5 0 0 0 12 3',
    focus:'M3 9V5q0-2 2-2h4m6 0h4q2 0 2 2v4m0 6v4q0 2-2 2h-4m-6 0H5q-2 0-2-2v-4M12 8a4 4 0 1 0 .01 8A4 4 0 0 0 12 8',
    expand:'M3 9V3h6m6 0h6v6M3 15v6h6m6 0h6v-6',
    collapse:'M3 9h6V3m6 0v6h6M3 15h6v6m6 0v-6h6',
    mouse:'M12 2a7 7 0 0 0-7 7v6a7 7 0 0 0 14 0V9a7 7 0 0 0-7-7Zm0 4v4',
    sun:'M12 7a5 5 0 1 0 .01 10A5 5 0 0 0 12 7M12 1v2m0 18v2M1 12h2m18 0h2M4 4l1.6 1.6m12.8 12.8L20 20M4 20l1.6-1.6M18.4 5.6 20 4',
    tiles:'M3 3h7v7H3ZM14 3h7v7h-7ZM3 14h7v7H3Zm11 0h7v7h-7Z',
    clock:'M12 2a10 10 0 1 0 .01 20A10 10 0 0 0 12 2M12 6v6l4 2',
    close:'m5 5 14 14M19 5 5 19'
  };
  const svg = name => '<svg aria-hidden="true" viewBox="0 0 24 24"><path d="'+icons[name]+'"/></svg>';
  for (const el of all('[data-icon]')) el.innerHTML = svg(el.dataset.icon);

  const channels = ['Albedo','Normal','Roughness','Height'];
  const code = $('code');
  let send, catalog = [], recipes, selected, size = 512, models = [], channel = -1;
  let busy = false, baked = '', launch = '', lastBake;
  const drafts = new Map();
  let locales = JSON.parse($('locales').textContent);
  const picker = $('language');
  for (const [tag,locale] of Object.entries(locales)) {
    const option = new Option(locale.name,tag);
    option.lang = tag;
    option.style.fontFamily = JSON.stringify(locale.font)+',system-ui,sans-serif';
    picker.add(option);
  }
  let lang = 'en';
  try {
    const saved = localStorage.getItem('mapsynth.language')?.trim().toLowerCase();
    lang = Object.keys(locales).find(tag=>tag.toLowerCase() === saved) || 'en';
  } catch {}
  const t = key => locales[lang].strings?.[key] || key;
  const format = (key,values) => t(key).replace(/\{(\w+)\}/g,(_,field)=>values[field]);
  const mark = (selector, index) => all(selector).forEach((b,i) => b.setAttribute('aria-pressed',i === index));
  const signature = () => JSON.stringify([code.value, $('seed').value, size]);
  const label = (el,text) => {
    el.title = text;
    el.setAttribute('aria-label',text);
  };
  const element = (tag,text='') => {
    const el = document.createElement(tag);
    el.textContent = text;
    return el;
  };
  // Remember only the static shell. Never translate editor text or replace interactive nodes.
  const shell = [];
  for (const el of all('header *, main *, footer *, dialog *')) {
    for (const attr of ['title','aria-label','placeholder']) {
      const key = el.getAttribute(attr);
      if (key) shell.push(() => el.setAttribute(attr,t(key)));
    }
    for (const node of el.childNodes) {
      if (node.nodeType !== Node.TEXT_NODE || !node.textContent.trim()) continue;
      const raw = node.textContent, key = raw.trim();
      shell.push(() => { node.textContent = raw.replace(key,()=>t(key)); });
    }
  }
  let statusKey = 'Starting engine', issue, progressKey, bootFailure;
  const state = (key,kind='') => {
    statusKey = key;
    $('state').textContent = t(key) + (busy ? '…' : '');
    $('state').className = kind;
  };
  function renderGuide() {
    const article = document.querySelector('#docs article');
    article.replaceChildren();
    for (const [key,text] of locales[lang].guide || []) {
      if (key === 'code') { article.append(element('pre',text)); continue; }
      if (key === '#') { article.append(element('h3',text)); continue; }
      const body = element(key ? 'dd' : 'p');
      text.split('`').forEach((part,i)=>body.append(i%2 ? element('code',part) : part));
      if (key) {
        const dl = element('dl');
        dl.append(element('dt',key),body);
        article.append(dl);
      } else article.append(body);
    }
  }
  function captions() {
    $('channel').textContent = t(channels[channel] || '');
    document.querySelector('.hint span').textContent = t(channel === -1 ? 'Drag to orbit · Scroll to zoom' : 'Drag to pan');
    label($('expand'),t($('viewer').classList.contains('large') ? 'Exit expanded view (Esc)' : 'Expand preview'));
    if (selected) {
      const button = $('preset');
      button.querySelector('span').textContent = selected.names[lang];
      const img = button.querySelector('img');
      img.hidden = !selected.preview;
      img.src = 'data:image/jpeg;base64,'+selected.preview;
      button.title = t('Browse recipes')+' · '+selected.names[lang];
    }
    if (lastBake) {
      const {id,seed,compute,elapsed} = lastBake;
      $('time').title = format('{compute} compute · {elapsed} including frame waits',
        {compute:ms(compute),elapsed:ms(elapsed)});
      $('export').title = t('Last bake')+' · '+recipes.get(id).names[lang]+' · '+t('Seed')+' '+seed;
    }
  }
  function language() {
    document.documentElement.lang = lang;
    document.title = t('MapSynth Lab · Material editor');
    shell.forEach(update=>update());
    models.forEach(([name], i) => $('models').options[i].text = t(name));
    if (models.length) modelControls();
    picker.value = lang;
    document.documentElement.style.setProperty('--family',JSON.stringify(locales[lang].font));
    channels.forEach((key,i)=>{
      const name = t(key), card = all('.card')[i];
      card.querySelector('span').textContent = all('#files span')[i].textContent = name;
      card.firstChild.title = format('Inspect {name}',{name});
      label(card.lastChild,format('Download {name}',{name}));
    });
    $('run').querySelector('span').textContent = t(busy ? 'Generating…' : 'Regenerate');
    state(statusKey,$('state').className);
    if (progressKey) $('boot').querySelector('span').textContent = t(progressKey)+'…';
    if (bootFailure) $('boot').querySelector('span').textContent =
      t('Could not start Godot. Check that WebGL 2 and WebAssembly are enabled.');
    if (issue) $('issue').textContent = issue.translations?.[lang] || t(issue.message);
    if ($('library').open) browse();
    renderGuide();
    renderCredits();
    captions();
    sync();
  }
  picker.onchange = () => {
    lang = picker.value;
    try { localStorage.setItem('mapsynth.language',lang); } catch {}
    language();
  };
  function lock(value) {
    busy = value;
    for (const button of all('#sizes button,#shuffle,#preset,#run,#seed')) button.disabled = value;
    // Avoid encoding the previous bake while staging another full set of maps.
    for (const button of all('#export,[data-export]')) button.disabled = value || !lastBake;
    code.readOnly = value;
    $('revert').disabled = value || code.value === selected.source;
    $('run').querySelector('span').textContent = t(value ? 'Generating…' : 'Regenerate');
  }
  function dirty() {
    if (!send || busy) return;
    $('revert').disabled = code.value === selected.source;
    $('issue').hidden = true;
    if (baked === signature()) state('Ready','ready');
    else state('Changes pending');
  }
  function error(message,translations,key='Recipe error') {
    issue = {message,translations};
    $('issue').textContent = translations?.[lang] || t(message);
    $('issue').hidden = false;
    state(key,'error');
  }
  function run() {
    if (!send || busy) return;
    if (!/^\d{1,9}$/.test($('seed').value)) {
      error('Enter a seed from 0 to 999999999.');
      $('seed').focus();
      return;
    }
    $('issue').hidden = true;
    $('veil').hidden = false;
    launch = signature();
    state('Checking recipe');
    lock(true);
    send('run', code.value, Number($('seed').value), size);
  }
  function remember() {
    if (selected) drafts.set(selected.id, {value:code.value, start:code.selectionStart, end:code.selectionEnd,
      top:code.scrollTop, left:code.scrollLeft});
  }
  function load(item) {
    selected = item;
    const draft = drafts.get(item.id);
    code.value = draft?.value ?? item.source;
    code.setSelectionRange(draft?.start ?? 0,draft?.end ?? 0);
    code.scrollTop = draft?.top ?? 0;
    code.scrollLeft = draft?.left ?? 0;
    highlight();
    captions();
    dirty();
    run();
  }
  let category, group;
  function browse() {
    const tree = $('categories'), grid = $('gallery');
    tree.replaceChildren();
    grid.replaceChildren();
    const query = $('search').value.trim().toLowerCase();
    let count = 0;
    function filter(parent,child,title) {
      const b = element('button',title);
      const active = !query && category === parent && group === child;
      b.setAttribute('aria-pressed',active);
      b.onclick = () => {
        $('search').value = '';
        category = active && !child ? null : parent;
        group = child;
        browse();
        tree.querySelector('[aria-pressed=true]').focus();
      };
      return b;
    }
    tree.append(filter(null,null,t('All recipes')));
    for (const cat of catalog) {
      const section = element('div');
      const toggle = filter(cat,null,cat.names[lang]);
      const open = cat === category && !query;
      toggle.setAttribute('aria-expanded',open);
      section.append(toggle);
      tree.append(section);
      if (!query && category && !open) continue;
      for (const sub of cat.groups) {
        if (open) section.append(filter(cat,sub,sub.names[lang]));
        if (!query && group && group !== sub) continue;
        const matches = sub.items.filter(item => item.terms.includes(query));
        if (!matches.length) continue;
        grid.append(element('h3',(open ? '' : cat.names[lang]+'  /  ')+sub.names[lang]));
        const row = element('div');
        for (const item of matches) {
          const card = element('button');
          card.dataset.recipe = item.id;
          card.setAttribute('aria-current',item===selected);
          const img = element('img');
          img.alt = '';
          img.src = 'data:image/jpeg;base64,'+item.preview;
          card.append(img,element('span',item.names[lang]));
          const draft = drafts.get(item.id);
          if (draft && draft.value !== item.source) card.append(element('small',t('Edited')));
          card.onclick = () => { $('library').close(); load(item); };
          row.append(card);
          count++;
        }
        grid.append(row);
      }
    }
    $('count').textContent = count+' / '+recipes.size;
    if (!count) grid.append(element('p',t('No recipes found')));
    grid.scrollTop = 0;
  }
  $('preset').onclick = () => {
    remember();
    category = catalog.find(c=>c.groups.some(g=>g.items.includes(selected)));
    group = null;
    $('search').value = '';
    browse();
    $('library').showModal();
    $('gallery').querySelector('[aria-current=true]')?.scrollIntoView({block:'nearest'});
  };
  $('search').oninput = browse;
  $('dismiss').onclick = () => $('library').close();
  $('library').onclick = e => { if (e.target === $('library')) $('library').close(); };
  function sync() {
    $('syntax').scrollTop = $('numbers').scrollTop = code.scrollTop;
    $('syntax').scrollLeft = code.scrollLeft;
    caret();
  }
  function caret() {
    const lines = code.value.slice(0,code.selectionStart).split('\n');
    const col = lines.at(-1).length + 1;
    $('cursor').textContent = format('Ln {line}, Col {column}',{line:lines.length,column:col});
    const style = getComputedStyle(code);
    $('active').style.top = (parseFloat(style.paddingTop) + (lines.length-1)*parseFloat(style.lineHeight) - code.scrollTop) + 'px';
    $('numbers').querySelector('.current')?.classList.remove('current');
    $('numbers').children[lines.length-1]?.classList.add('current');
  }
  const keywords = new Set('and break do else elseif end false for function goto if in local nil not or repeat return then true until while'.split(' '));
  const lex = /--[^\n]*|"(?:[^"\\\n]|\\.)*"?|'(?:[^'\\\n]|\\.)*'?|\b[A-Za-z_]\w*|\b(?:0[xX][\da-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?)|[^\w\s]/g;
  function highlight() {
    const text = code.value;
    const fragment = document.createDocumentFragment();
    let start = 0;
    for (const hit of text.matchAll(lex)) {
      const word = hit[0], i = hit.index;
      fragment.append(text.slice(start,i));
      start = i + word.length;
      let kind = word.startsWith('--') ? 'comment' : /^['"]/.test(word) ? 'string' :
        keywords.has(word) ? 'keyword' : word === 'mapsynth' ? 'api' : /^\d/.test(word) ? 'number' :
        /^[^\w]/.test(word) ? 'symbol' : text[start] === '(' || /[.:]/.test(text[i-1]) ? 'method' : '';
      if (kind) {
        const token = document.createElement('span');
        token.className = kind;
        token.textContent = word;
        fragment.append(token);
      } else fragment.append(word);
    }
    fragment.append(text.slice(start) + '\n');
    $('syntax').replaceChildren(fragment);
    const numbers = text.split('\n').map((_,i) => {
      const el = document.createElement('div');
      el.textContent = i+1;
      return el;
    });
    $('numbers').replaceChildren(...numbers);
    sync();
  }
  code.addEventListener('input', () => {highlight();dirty();});
  code.addEventListener('scroll', sync);
  code.addEventListener('selectionchange',caret);
  // The textarea's scrollbars can reduce the viewport in either direction.
  new ResizeObserver(() => {
    const width = code.clientWidth, height = code.clientHeight;
    $('syntax').style.width = width+'px';
    $('syntax').style.height = $('numbers').style.height = height+'px';
    sync();
  }).observe(code);
  // Keep comments on the textarea's metrics until both matching faces are ready.
  Promise.allSettled(['normal','italic'].map(style => document.fonts.load(style+' 16px "JetBrains Mono"')))
    .then(faces => {
      if (faces.every(face => face.value?.length)) $('syntax').classList.add('has-italic');
      sync();
    });
  // Godot cancels canvas keydowns. Leave Tab and Shift+Tab to the browser.
  $('canvas').addEventListener('keydown', e => {
    if (e.key === 'Tab' && !e.isComposing && !e.altKey && !e.ctrlKey && !e.metaKey)
      e.stopImmediatePropagation();
  }, {capture:true});
  code.addEventListener('keydown', e => {
    if (e.isComposing || code.readOnly || e.ctrlKey || e.metaKey || e.altKey) return;
    if (e.key !== 'Tab' && e.key !== 'Enter') return;
    if (e.key === 'Tab' && e.shiftKey) return;
    const line = code.value.slice(0,code.selectionStart).split('\n').at(-1);
    const insert = e.key === 'Tab' ? '    ' : '\n' + line.match(/^\s*/)[0] + (/[{(]\s*$/.test(line) ? '    ' : '');
    e.preventDefault();
    document.execCommand('insertText',false,insert);
  });
  document.addEventListener('keydown',e=>{
    if (e.isComposing || document.querySelector('dialog[open]')) return;
    if ((e.ctrlKey || e.metaKey) && e.key === 'Enter') {
      e.preventDefault();
      if (!e.repeat) run();
    }
    if (e.key === 'Escape') {
      menu(false);
      if (!$('dimensions').hidden) { sizing(false); $('sizing').focus(); return; }
      if ($('height-button').ariaExpanded === 'true') { heightPanel(false); $('height-button').focus(); return; }
      if ($('lighting').getAttribute('aria-expanded') === 'true') { lighting(false); return; }
      if ($('viewer').classList.contains('large')) $('expand').click();
    }
  });
  $('run').onclick = run;
  $('seed').oninput = dirty;
  $('shuffle').onclick = () => {
    $('seed').value = crypto.getRandomValues(new Uint32Array(1))[0] % 1000000000;
    dirty();
  };
  $('revert').onclick = () => { drafts.delete(selected.id); load(selected); };
  all('#sizes button').forEach((b,i)=>b.onclick = () => {
    mark('#sizes button',i);
    size = Number(b.textContent);
    dirty();
  });

  function view(index) {
    channel = index;
    const flat = index !== -1;
    lighting(false);
    sizing(false);
    heightPanel(false);
    for (const id of ['model-tools','spin','wireframe','sun','lighting','parallax','height-tools']) $(id).hidden = flat;
    $('back').hidden = $('channel').hidden = !flat;
    captions();
    mark('.map',index);
    send('channel',index);
  }
  const proportions = new Map();
  function modelControls() {
    const i = $('models').selectedIndex;
    const axis = t(models[i][1]);
    $('model-icon').innerHTML = svg(['sphere','cube','cylinder','wall','rock','trunk','plane','hills'][i]);
    const input = $('proportion');
    input.parentElement.hidden = !axis;
    input.previousElementSibling.textContent = axis;
    input.setAttribute('aria-label',axis);
    input.value = proportions.get(i) ?? 100;
    readout(input);
  }
  $('models').onchange = () => {
    modelControls();
    send('shape',$('models').selectedIndex);
  };
  function sizing(open) {
    $('sizing').setAttribute('aria-expanded',open);
    $('dimensions').hidden = !open;
  }
  $('sizing').onclick = () => sizing($('dimensions').hidden);
  function readout(input) {
    const value = input === $('object-size') ? input.valueAsNumber.toFixed(1) : input.value+'%';
    input.nextElementSibling.value = value;
    input.setAttribute('aria-valuetext',value);
    input.style.setProperty('--fill',100*(input.value-input.min)/(input.max-input.min)+'%');
    if (input === $('object-size')) $('sizing').querySelector('b').textContent = value;
    if (input === $('parallax-height')) $('height-button').querySelector('b').textContent = value;
  }
  for (const id of ['object-size','proportion','parallax-height']) {
    const input = $(id);
    readout(input);
    input.oninput = () => {
      if (id === 'proportion') proportions.set($('models').selectedIndex, input.value);
      readout(input);
      send(id.replace('-','_'),input.valueAsNumber / (id === 'object-size' ? 1 : 100));
    };
  }
  function resetInput(input) {
    input.value = input.defaultValue;
    input.oninput();
  }
  $('reset-size').onclick = () => all('#dimensions label:not([hidden]) input').forEach(resetInput);
  $('reset-height').onclick = () => resetInput($('parallax-height'));
  function heightPanel(open) {
    $('height-button').setAttribute('aria-expanded',open);
  }
  $('height-button').onclick = () => heightPanel($('height-button').ariaExpanded !== 'true');
  $('back').onclick = () => view(-1);
  for (const id of ['spin','wireframe','parallax']) {
    $(id).onclick = () => {
      const enabled = $(id).getAttribute('aria-pressed') !== 'true';
      $(id).setAttribute('aria-pressed',enabled);
      send(id,enabled);
    };
  }
  $('reset').onclick = () => send('reset');
  function lighting(open) {
    $('lighting').setAttribute('aria-expanded',open);
    $('sun').classList.toggle('open',open);
  }
  $('lighting').onclick = () => lighting(!$('sun').classList.contains('open'));
  // On a phone the size row changes the layout. Finish the outside click
  // before closing it, so the control under the pointer does not move away.
  function closePanels(e) {
    if (!e.target.closest('#sun,#lighting')) lighting(false);
    if (!e.target.closest('#height-tools')) heightPanel(false);
    if (!e.target.closest('#dimensions,#sizing')) sizing(false);
  }
  document.addEventListener('click',closePanels);
  document.addEventListener('keyup',e=>{ if (e.key === 'Tab') closePanels(e); });
  for (const id of ['light','energy','color']) {
    const input = $(id);
    input.oninput = () => {
      if (id === 'color') {
        $('lighting').style.setProperty('--lamp',input.value);
        send('color',input.value);
      } else {
        const value = Number(input.value);
        input.style.setProperty('--fill',100*(value-input.min)/(input.max-input.min)+'%');
        input.nextElementSibling.value = id === 'light' ? value+'°' : value.toFixed(2);
        send(id,value);
      }
    };
  }
  $('relight').onclick = () => ['light','energy','color'].map($).forEach(resetInput);
  $('tiles').onchange = () => send('tiles', Number($('tiles').value));
  $('expand').onclick = () => {
    const large = $('viewer').classList.toggle('large');
    $('expand').querySelector('i').innerHTML = svg(large ? 'collapse':'expand');
    captions();
  };
  channels.forEach((name, i) => {
    const card = document.createElement('div');
    card.className = 'card';
    card.innerHTML = '<button disabled class="map" title="Inspect '+ name +'"><img alt=""><span>'+name+'</span></button>' +
      '<button disabled class="quiet square" data-export="'+i+'" title="Download '+ name +'" aria-label="Download '+name+'"><i>'+svg('download')+'</i></button>';
    card.firstChild.onclick = () => view(channel === i ? -1 : i);
    $('maps').append(card);
    const file = document.createElement('button');
    file.dataset.export = i;
    file.innerHTML = '<i>'+svg('download')+'</i><span>'+name+'</span><em>PNG</em>';
    $('files').append(file);
  });
  const menu = open => {
    $('downloads').hidden = !open;
    $('export').setAttribute('aria-expanded',open);
  };
  $('export').onclick = () => menu($('downloads').hidden);
  document.addEventListener('click', e => { if (!e.target.closest('.anchor')) menu(false); });
  all('[data-export]').forEach(b => b.onclick = () => { menu(false); send('export',Number(b.dataset.export)); });
  const credits = $('credits'), list = $('credit-list'), doc = $('notice-select');
  let components = [], component = 0;
  function renderCredits() {
    list.replaceChildren();
    components.forEach((entry,index)=>{
      const button = element('button');
      button.append(element('strong',entry.name),element('small',entry.license),element('span',t(entry.summary)));
      button.onclick = () => detail(index);
      list.append(button);
    });
    if (credits.open && !$('credit-detail').hidden) detail(component,doc.selectedIndex);
  }
  function detail(index,selectedDoc=0) {
    component = index;
    const entry = components[index];
    $('credit-index').hidden = true;
    $('credit-detail').hidden = false;
    $('credit-name').textContent = entry.name;
    $('credit-summary').textContent = t(entry.summary);
    const links = $('credit-links');
    links.replaceChildren();
    for (const [key,url] of Object.entries(entry.links)) {
      const a = element('a',t(key));
      a.href = url;
      a.target = '_blank';
      a.rel = 'noopener noreferrer';
      a.insertAdjacentHTML('beforeend','<i>'+svg('external')+'</i>');
      links.append(a);
    }
    doc.replaceChildren(...Object.keys(entry.documents).map(key=>new Option(t(key))));
    doc.selectedIndex = selectedDoc;
    $('notice-picker').hidden = doc.length === 1;
    doc.onchange();
    $('credit-detail').scrollTop = 0;
    $('credit-back').focus();
  }
  doc.onchange = () => send('notice',component,doc.selectedIndex);
  $('credit-back').onclick = () => {
    $('credit-detail').hidden = true;
    $('credit-index').hidden = false;
    list.children[component].focus();
  };
  $('credits-button').onclick = () => {
    $('credit-detail').hidden = true;
    $('credit-index').hidden = false;
    credits.showModal();
    $('credit-index').scrollTop = 0;
    list.firstElementChild.focus();
  };
  $('credits-close').onclick = () => credits.close();
  credits.onclick = e => { if (e.target === credits) credits.close(); };
  $('guide').onclick = () => $('docs').showModal();
  $('close').onclick = () => $('docs').close();
  $('docs').onclick = e => { if (e.target === $('docs')) $('docs').close(); };
  const resize = () => {
    if ($('height-button').ariaExpanded === 'true' && !$('height-button').offsetWidth) heightPanel(false);
    const canvas = $('canvas');
    const scale = Math.min(2,window.devicePixelRatio || 1);
    const w = Math.round(canvas.clientWidth * scale), h = Math.round(canvas.clientHeight * scale);
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w;
      canvas.height = h;
    }
    sync();
  };
  new ResizeObserver(resize).observe($('viewer'));
  window.addEventListener('resize',resize);
  resize();
  const ms = val => val < 1000 ? Math.round(val) + ' ms' : (val/1000).toFixed(2) + ' s';
  language();
  window.mapLab = {
    notice(text) {
      $('notice').textContent = text;
      $('notice').scrollTop = 0;
    },
    mount(callback, data, labels, shapes, attribution) {
      const info = JSON.parse(attribution);
      components = info.components;
      $('github').href = info.github;
      $('godot').href = info.godot;
      $('credits-button').disabled = false;
      send = callback;
      catalog = JSON.parse(data);
      recipes = new Map(catalog.flatMap(c => c.groups.flatMap(g => g.items.map(item => [item.id,item]))));
      locales = JSON.parse(labels);
      models = JSON.parse(shapes);
      for (const [name] of models) $('models').add(new Option(name));
      language();
      $('guide').disabled = false;
      code.disabled = false;
      // Finish Godot's _ready before invoking its callback.
      requestAnimationFrame(() => {
        resize();
        $('tiles').value = '2';
        send('tiles', 2);
        load(catalog[0].groups[0].items[0]);
      });
    },
    progress(label,percent) {
      progressKey = label[0].toUpperCase()+label.slice(1);
      state(progressKey);
      $('boot').querySelector('span').textContent = t(progressKey)+'…';
      document.querySelector('progress').value = percent;
    },
    rejected(message,translations) {
      $('veil').hidden = true;
      lock(false);
      error(message,JSON.parse(translations));
    },
    thumbnail(i, data) {
      all('.map img')[i].src = 'data:image/jpeg;base64,' + data;
    },
    finished(id, seed, resolution, compute, elapsed) {
      baked = launch;
      $('resolution').textContent = resolution+' × '+resolution+' px';
      $('time').innerHTML = '<i>'+svg('clock')+'</i>' + ms(elapsed);
      lastBake = {id,seed,compute,elapsed};
      captions();
      $('time').hidden = false;
      $('veil').hidden = true;
      $('veil').classList.add('loaded');
      all('#maps button').forEach(b=>b.disabled=false);
      lock(false);
      state('Ready','ready');
    },
    exportError(message) {
      error(message,null,'Export error');
    },
    fail(message) {
      bootFailure = message;
      document.querySelector('progress').hidden = true;
      state('Engine unavailable','error');
      language();
    }
  };
})();
