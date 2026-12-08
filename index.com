<!doctype html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,viewport-fit=cover"></head><body>
<title>Pizarra de voz</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Atkinson+Hyperlegible:wght@400;700&display=swap">
<style>
/* Pizarra a pantalla completa; barra de 3 botones abajo, al alcance del pulgar */
:root{color-scheme:dark;--bg:#000;--fg:#f4f4f5;--dim:#8b8b93;--panel:#17171a;--btn:#26262b;--rec:#ff453a;--ink:#16161a;
--font:'Atkinson Hyperlegible',system-ui,sans-serif}
[hidden]{display:none!important}
html,body{height:100%;margin:0;overflow:hidden;overscroll-behavior:none}
body{background:var(--bg);color:var(--fg);font-family:var(--font);padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));box-sizing:border-box}
*{box-sizing:border-box;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;-webkit-tap-highlight-color:transparent}
button{font-family:var(--font);color:var(--fg);border:0;cursor:pointer;touch-action:manipulation}
button:focus-visible,.note:focus-visible{outline:3px solid #fff;outline-offset:3px}
#board{position:fixed;inset:0;touch-action:none;overflow:hidden}
#world{position:absolute;left:0;top:0}
.note{position:absolute;width:var(--s);height:var(--s);padding:12px;background:var(--c);color:var(--ink);border-radius:3px 3px 18px 3px;box-shadow:0 8px 18px rgba(255,255,255,.08);display:flex;align-items:center;justify-content:center;text-align:center;touch-action:none;cursor:grab;transition:transform .15s}
.note span{display:-webkit-box;-webkit-box-orient:vertical;overflow:hidden;line-height:1.25;font-weight:700;overflow-wrap:anywhere}
.note.drag{transform:scale(1.07) rotate(-2deg);box-shadow:0 18px 34px rgba(255,255,255,.18);cursor:grabbing}
#empty{position:fixed;left:24px;right:24px;top:38%;text-align:center;color:var(--dim);font-size:20px;line-height:1.5;pointer-events:none}
#bar{position:fixed;left:0;right:0;bottom:0;padding:0 24px calc(18px + env(safe-area-inset-bottom,0px));display:flex;align-items:flex-end;justify-content:space-between;max-width:440px;margin:auto;pointer-events:none;z-index:2}
#bar button{pointer-events:auto}
.side{width:68px;height:68px;border-radius:50%;background:var(--btn);font-size:13px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:3px}
.side svg{width:24px;height:24px}
#rec{width:96px;height:96px;border-radius:50%;background:var(--rec);box-shadow:0 0 0 6px #000,0 0 0 9px var(--rec);display:grid;place-items:center;margin-bottom:6px}
#rec svg{width:44px;height:44px}
.layer{position:fixed;inset:0;z-index:5;background:rgba(0,0,0,.78);display:flex;flex-direction:column;justify-content:flex-end;align-items:center}
.sheet{width:100%;max-width:480px;max-height:92%;overflow-y:auto;background:var(--panel);border-radius:24px 24px 0 0;padding:16px 16px calc(20px + env(safe-area-inset-bottom,0px));display:flex;flex-direction:column;gap:10px}
.full{background:var(--c);color:var(--ink);padding:14px;border-radius:6px;font-size:19px;line-height:1.35;font-weight:700;max-height:30vh;overflow-y:auto;flex:none;overflow-wrap:anywhere;touch-action:pan-y}
.opt{min-height:60px;flex:none;border-radius:16px;background:var(--btn);font-size:19px;font-weight:700;padding:10px}
.opt.danger{color:#ff7a72}
.opt.quiet{background:transparent;color:var(--dim)}
.colors{display:grid;grid-template-columns:repeat(4,1fr);gap:12px}
.sw{aspect-ratio:1;border-radius:14px;background:var(--c);color:var(--ink);font-size:13px;font-weight:700;padding:2px}
.sw[aria-pressed="true"]{box-shadow:0 0 0 3px var(--panel),0 0 0 6px #fff}
#live{justify-content:center;gap:20px;padding:24px 20px}
#livecard{width:min(300px,100%);aspect-ratio:1;background:var(--c);color:var(--ink);border-radius:4px 4px 26px 4px;padding:18px;overflow-y:auto;display:flex;flex-direction:column;touch-action:pan-y}
#livetext{margin:auto;text-align:center;font-size:22px;line-height:1.3;font-weight:700;overflow-wrap:anywhere}
#livestate{font-size:18px}
#stop{width:min(300px,100%);min-height:76px;border-radius:38px;background:var(--rec);font-size:22px;font-weight:700}
#cancel{width:min(300px,100%)}
#toast{position:fixed;left:16px;right:16px;top:calc(14px + env(safe-area-inset-top,0px));margin:auto;max-width:440px;z-index:8;background:#2c2c32;border-radius:16px;padding:12px 14px;display:flex;align-items:center;gap:12px;font-size:16px;line-height:1.35}
#toast p{margin:0;flex:1;min-width:0}
#toast button{min-height:48px;padding:0 16px;border-radius:12px;background:#fff;color:#000;font-weight:700;font-size:16px}
#bar #kb{position:absolute;right:24px;bottom:calc(100% + 14px)}
#zoom{position:absolute;left:30px;bottom:calc(100% + 14px);display:flex;flex-direction:column;gap:8px}
#zoom button{width:56px;height:56px;border-radius:50%;background:var(--btn);font-size:28px;line-height:1;display:grid;place-items:center}
#zoom #fit{font-size:13px;font-weight:700;line-height:1.1}
#world{transform-origin:0 0}
#editor{justify-content:flex-start;padding:calc(12px + env(safe-area-inset-top,0px)) 16px 12px;gap:10px;overflow-y:auto}
#input{width:100%;max-width:448px;height:30vh;min-height:110px;flex:0 1 auto;resize:none;border:0;border-radius:6px;padding:14px;background:var(--c);color:var(--ink);font:700 20px/1.35 var(--font);-webkit-user-select:text;user-select:text;-webkit-touch-callout:default}
#input::placeholder{color:rgba(22,22,26,.6)}
.row{width:100%;max-width:448px;display:flex;gap:10px;flex:none}
.row>*{flex:1;min-width:0}
.opt.main{background:#fff;color:#000}
.opt:disabled{opacity:.35}
.label{display:grid;place-items:center;font-size:16px;color:var(--dim);text-align:center}
@media (prefers-reduced-motion:reduce){.note{transition:none}}
</style>

<main id="board" aria-label="Pizarra de notas"><div id="world"></div></main>
<div id="empty">Toca el botón rojo<br>y di tu primera nota</div>
<nav id="bar">
  <div id="zoom"><button id="zin" aria-label="Acercar">+</button><button id="fit">Ver<br>todo</button><button id="zout" aria-label="Alejar">−</button></div>
  <button class="side" id="kb"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><rect x="2" y="6" width="20" height="12" rx="2"/><path d="M6 10h.01M10 10h.01M14 10h.01M18 10h.01M7 14h10"/></svg>Escribir</button>
  <button class="side" id="exp"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M12 15V3M7 8l5-5 5 5M4 15v5h16v-5"/></svg>Exportar</button>
  <button id="rec" aria-label="Grabar nota de voz"><svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"><rect x="9" y="3" width="6" height="11" rx="3" fill="#fff"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/></svg></button>
  <button class="side" id="imp"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v12M7 10l5 5 5-5M4 15v5h16v-5"/></svg>Importar</button>
</nav>
<input type="file" id="file" accept=".json,application/json" hidden>
<div class="layer" id="menu" hidden><div class="sheet" id="sheet" role="dialog" aria-modal="true"></div></div>
<div class="layer" id="live" hidden role="dialog" aria-modal="true" aria-label="Grabando">
  <div id="livestate" aria-live="polite"></div>
  <div id="livecard"><div id="livetext"></div></div>
  <button id="stop">Terminar nota</button>
  <button class="opt quiet" id="cancel">Cancelar</button>
</div>
<div class="layer" id="editor" hidden role="dialog" aria-modal="true" aria-label="Escribir nota">
  <textarea id="input" maxlength="4000" placeholder="Escribe tu nota" aria-label="Texto de la nota"></textarea>
  <div class="row"><button class="opt" id="edcancel">Cancelar</button><button class="opt main" id="edsave">Guardar</button></div>
</div>
<div id="toast" hidden role="status"><p></p><button hidden></button></div>

<script>
(()=>{
const $=id=>document.getElementById(id);
const COLORS=[['#ffe45c','Amarillo'],['#ffab4a','Naranja'],['#ff8fb8','Rosa'],['#ff7468','Rojo'],['#c6a4ff','Morado'],['#72cbff','Azul'],['#8be86f','Verde']];
const MIN=-2,MAX=5; /* pasos de tamaño de letra */
const KEY='pizarra-voz-v1';
const inClaude=!!(window.claude&&window.claude.use);
let notes=[],updatedAt=0,pan={x:0,y:0},zoom=1;

/* ---------- datos ---------- */
const uid=()=>Date.now().toString(36)+Math.random().toString(36).slice(2,7);
function clean(list){
  if(!Array.isArray(list))return null;
  const seen=new Set();
  return list.filter(n=>n&&typeof n.text==='string'&&n.text.trim()).map(n=>{
    let id=typeof n.id==='string'&&n.id&&!seen.has(n.id)?n.id:uid();seen.add(id);
    const num=v=>Number.isFinite(v)?Math.max(-1e6,Math.min(1e6,v)):20;
    return {id,text:n.text.trim().slice(0,4000),step:Number.isInteger(n.step)?Math.max(MIN,Math.min(MAX,n.step)):0,color:COLORS.some(c=>c[0]===n.color)?n.color:COLORS[0][0],x:num(n.x),y:num(n.y)};
  });
}
try{const d=JSON.parse(localStorage.getItem(KEY));if(d){notes=clean(d.notes)||[];updatedAt=d.updatedAt||0}}catch(e){}
let cloud=null,cloudReady=false,dirty=false,writing=false,timer,localWarned=false;
const snapshot=()=>({notes:notes.map(n=>({...n})),updatedAt});
function saveLocal(){
  try{localStorage.setItem(KEY,JSON.stringify(snapshot()))}
  catch(e){if(!cloud&&!localWarned){localWarned=true;toast('Este navegador no guarda la pizarra. Exporta una copia antes de salir.')}}
}
function save(){updatedAt=Date.now();dirty=true;saveLocal();clearTimeout(timer);timer=setTimeout(flush,600)}
async function flush(){
  if(!cloud||!cloudReady||writing||!dirty)return;
  writing=true;dirty=false;let ok=true;
  try{await cloud.set(snapshot())}catch(e){ok=false;toast('No se pudo guardar en la nube. Exporta una copia por seguridad.')}
  writing=false;if(ok&&dirty)flush();
}
async function initCloud(){
  if(!inClaude)return;
  try{
    const [db,user]=await Promise.all([claude.use('db'),claude.use('user')]);
    const id=user&&await user.id(); if(!db||!id)return;
    cloud=db.doc('data/users/'+id+'/board');
    const s=await cloud.get();
    if(s.exists){
      const d=s.data(),remote=clean(d.notes)||[];
      if(dirty){const ids=new Set(notes.map(n=>n.id));notes=notes.concat(remote.filter(n=>!ids.has(n.id)));render();cloudReady=true;save();return}
      if((d.updatedAt||0)>updatedAt){notes=remote;updatedAt=d.updatedAt;saveLocal();render();if(!hadView)fitAll()}
      else if(updatedAt>(d.updatedAt||0))dirty=true;
    }else if(notes.length)dirty=true;
    cloudReady=true;flush();
  }catch(e){cloud=null}
}

/* ---------- avisos ---------- */
let toastT;
function toast(msg,label,action,ms){
  const t=$('toast'),b=t.querySelector('button');
  t.querySelector('p').textContent=msg;
  b.hidden=!label;b.textContent=label||'';b.onclick=()=>{t.hidden=true;action&&action()};
  t.hidden=false;clearTimeout(toastT);toastT=setTimeout(()=>t.hidden=true,ms||6000);
}

/* ---------- dibujo ---------- */
const baseFont=t=>t.length<=20?24:t.length<=45?19:t.length<=150?17:15;
const fontFor=n=>baseFont(n.text)+(n.step||0)*3-(n.step<0&&baseFont(n.text)<18?n.step:0); /* mínimo 11px */
/* el post-it crece con la letra, sin salirse de la pantalla */
const noteSize=n=>Math.round(Math.min(sizeFor(n.text)*Math.max(1,fontFor(n)/baseFont(n.text)),innerWidth-32));
const sizeFor=t=>t.length<=45?144:t.length<=80?180:t.length<=150?210:240;
function render(){
  const w=$('world');w.textContent='';
  for(const n of notes){
    const el=document.createElement('div'),s=noteSize(n);
    el.className='note';el.dataset.id=n.id;el.tabIndex=0;el.setAttribute('role','button');
    el.style.cssText=`--s:${s}px;--c:${n.color};left:${n.x}px;top:${n.y}px`;
    const sp=document.createElement('span');sp.textContent=n.text;
    const fs=fontFor(n);
    sp.style.fontSize=fs+'px';sp.style.webkitLineClamp=Math.floor((s-24)/(fs*1.25));
    el.appendChild(sp);
    el.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();openMenu(n.id)}};
    w.appendChild(el);
  }
  $('empty').hidden=notes.length>0;
  applyView();
}
/* ---------- cámara: pizarra infinita ---------- */
const VIEW='pizarra-voz-vista',ZMIN=.15,ZMAX=3;
let hadView=false,viewT;
try{const v=JSON.parse(localStorage.getItem(VIEW));if(v&&[v.x,v.y,v.z].every(Number.isFinite)&&v.z>0){pan={x:v.x,y:v.y};zoom=v.z;hadView=true}}catch(e){}
function applyView(){
  $('world').style.transform=`translate(${pan.x}px,${pan.y}px) scale(${zoom})`;
  clearTimeout(viewT);viewT=setTimeout(()=>{try{localStorage.setItem(VIEW,JSON.stringify({x:pan.x,y:pan.y,z:zoom}))}catch(e){}},300);
}
/* acerca o aleja sin mover el punto (cx,cy) de la pantalla */
function zoomAt(z,cx,cy){
  z=Math.max(Math.min(ZMIN,zoom),Math.min(ZMAX,z));
  pan={x:cx-(cx-pan.x)*z/zoom,y:cy-(cy-pan.y)*z/zoom};zoom=z;applyView();
}
function fitAll(){
  if(!notes.length){zoom=1;pan={x:0,y:0};applyView();return}
  const x0=Math.min(...notes.map(n=>n.x)),y0=Math.min(...notes.map(n=>n.y));
  const w=Math.max(...notes.map(n=>n.x+noteSize(n)))-x0,h=Math.max(...notes.map(n=>n.y+noteSize(n)))-y0;
  const W=innerWidth-32,H=Math.max(120,innerHeight-350); /* deja libres los botones de abajo */
  zoom=Math.min(1,W/w,H/h);
  pan={x:16+(W-w*zoom)/2-x0*zoom,y:24+(H-h*zoom)/2-y0*zoom};applyView();
}
$('zin').onclick=()=>zoomAt(zoom*1.35,innerWidth/2,innerHeight/2);
$('zout').onclick=()=>zoomAt(zoom/1.35,innerWidth/2,innerHeight/2);
$('fit').onclick=fitAll;

/* ---------- gestos: un dedo toca, mueve nota o pizarra; dos dedos amplían ---------- */
let g=null,pinch=null;
const fingers=new Map();
const board=$('board');
const span=()=>{const [a,b]=[...fingers.values()];return {d:Math.hypot(a.x-b.x,a.y-b.y)||1,x:(a.x+b.x)/2,y:(a.y+b.y)/2}};
function dropNote(){
  const {el,n,moved}=g;
  if(n&&moved){el.classList.remove('drag');notes.splice(notes.indexOf(n),1);notes.push(n);save()}
  g=null;
}
board.addEventListener('pointerdown',e=>{
  if(e.button>0)return;
  if(e.isPrimary){fingers.clear();pinch=null;g=null}
  fingers.set(e.pointerId,{x:e.clientX,y:e.clientY});
  try{board.setPointerCapture(e.pointerId)}catch(_){}
  if(fingers.size===2){if(g)dropNote();pinch=span();return}
  if(fingers.size>2||pinch)return;
  const el=e.target.closest('.note'),n=el&&notes.find(v=>v.id===el.dataset.id);
  g={id:e.pointerId,el,n,sx:e.clientX,sy:e.clientY,ox:n?n.x:pan.x,oy:n?n.y:pan.y,moved:false};
});
board.addEventListener('pointermove',e=>{
  if(!fingers.has(e.pointerId))return;
  fingers.set(e.pointerId,{x:e.clientX,y:e.clientY});
  if(pinch){
    if(fingers.size<2)return;
    const p=span();pan.x+=p.x-pinch.x;pan.y+=p.y-pinch.y;zoomAt(zoom*p.d/pinch.d,p.x,p.y);pinch=p;return;
  }
  if(!g||e.pointerId!==g.id)return;
  const dx=e.clientX-g.sx,dy=e.clientY-g.sy;
  if(!g.moved&&Math.hypot(dx,dy)<9)return;
  if(!g.moved){g.moved=true;if(g.el){g.el.classList.add('drag');$('world').appendChild(g.el)}}
  if(g.n){
    g.n.x=Math.round(g.ox+dx/zoom);g.n.y=Math.round(g.oy+dy/zoom);
    g.el.style.left=g.n.x+'px';g.el.style.top=g.n.y+'px';
  }else{pan={x:g.ox+dx,y:g.oy+dy};applyView()}
});
function end(e){
  if(!fingers.delete(e.pointerId))return;
  if(pinch){if(!fingers.size)pinch=null;else if(fingers.size>1)pinch=span();return}
  if(!g||e.pointerId!==g.id)return;
  const {n,moved}=g;dropNote();
  /* el retraso evita que el mismo toque pulse un botón del menú recién abierto */
  if(n&&!moved&&e.type==='pointerup')setTimeout(()=>openMenu(n.id),60);
}
board.addEventListener('pointerup',end);board.addEventListener('pointercancel',end);
/* en ordenador, la rueda del ratón también acerca y aleja */
board.addEventListener('wheel',e=>{e.preventDefault();zoomAt(zoom*Math.exp(-e.deltaY*.0015),e.clientX,e.clientY)},{passive:false});

/* ---------- menú de la nota ---------- */
function btn(text,cls,fn){const b=document.createElement('button');b.className=cls;b.textContent=text;b.onclick=fn;return b}
function showSheet(...kids){$('sheet').replaceChildren(...kids);$('menu').hidden=false}
const closeMenu=()=>$('menu').hidden=true;
$('menu').addEventListener('click',e=>{if(e.target===$('menu'))closeMenu()});
function preview(n){const d=document.createElement('div');d.className='full';d.style.setProperty('--c',n.color);d.textContent=n.text;d.style.fontSize=fontFor(n)+'px';return d}
function openMenu(id){
  const n=notes.find(v=>v.id===id);if(!n)return;
  const view=preview(n),row=document.createElement('div'),label=document.createElement('div');
  row.className='row';label.className='label';label.textContent='Tamaño de letra';
  const less=btn('A−','opt',()=>resize(-1)),more=btn('A+','opt',()=>resize(1));
  less.setAttribute('aria-label','Disminuir tamaño de letra');more.setAttribute('aria-label','Aumentar tamaño de letra');
  const sync=()=>{less.disabled=(n.step||0)<=MIN;more.disabled=(n.step||0)>=MAX;view.style.fontSize=fontFor(n)+'px'};
  function resize(d){n.step=Math.max(MIN,Math.min(MAX,(n.step||0)+d));sync();render();save()}
  row.append(less,label,more);sync();
  showSheet(view,row,
    btn('Editar con teclado','opt',()=>{closeMenu();openEditor(n.id)}),
    btn('Borrar y grabar nueva nota','opt',()=>{closeMenu();startRec(n.id)}),
    btn('Cambiar de color','opt',()=>colorMenu(n)),
    btn('Borrar','opt danger',()=>remove(n)),
    btn('Cerrar','opt quiet',closeMenu));
}
function colorMenu(n){
  const grid=document.createElement('div');grid.className='colors';
  for(const [hex,name] of COLORS){
    const b=btn(name,'sw',()=>{n.color=hex;closeMenu();render();save()});
    b.style.setProperty('--c',hex);b.setAttribute('aria-pressed',n.color===hex);grid.appendChild(b);
  }
  showSheet(preview(n),grid,btn('Volver','opt quiet',()=>openMenu(n.id)));
}
function remove(n){
  const i=notes.indexOf(n);notes.splice(i,1);closeMenu();render();save();
  toast('Nota borrada','Deshacer',()=>{notes.splice(i,0,n);render();save()});
}

/* ---------- teclado ---------- */
let editing=null;
function openEditor(id){
  const n=notes.find(v=>v.id===id);
  editing={id:n?n.id:null,height:innerHeight};
  const i=$('input');i.value=n?n.text:'';i.style.setProperty('--c',n?n.color:COLORS[0][0]);
  $('editor').hidden=false;
  i.focus();i.setSelectionRange(i.value.length,i.value.length); /* dentro del toque, para que se abra el teclado */
}
function closeEditor(){$('input').blur();$('editor').hidden=true;editing=null}
$('kb').onclick=()=>openEditor(null);
$('edcancel').onclick=()=>{closeEditor();render()};
$('edsave').onclick=()=>{
  const text=$('input').value.trim(),{id,height}=editing;
  if(!text){toast('La nota está vacía. Escribe algo o toca Cancelar.');return}
  const old=notes.find(n=>n.id===id);
  closeEditor();
  if(old)old.text=text;
  else notes.push({id:uid(),text,step:0,color:COLORS[0][0],...freeSpot(noteSize({text}),height)});
  render();save();
};

/* ---------- voz ---------- */
let dict=null,engine=null,rec=null; /* rec = grabación en curso */
const SR=window.SpeechRecognition||window.webkitSpeechRecognition;
const dictReady=(async()=>{
  if(inClaude){
    try{dict=await claude.use('dictation')}catch(e){}
    if(dict){
      engine='claude';
      dict.onPartial(({text})=>{if(rec){rec.partial=text;paint()}});
      dict.onFinal(({text})=>{if(rec){rec.final+=text;rec.partial='';paint()}});
      dict.onState(({state,reason})=>{
        if(!rec)return;
        if(state==='listening'){rec.heard=true;$('livestate').textContent='Te escucho. Habla ahora.'}
        if(state==='idle'&&!rec.stopping&&rec.heard)finish(reason);
      });
    }
  }else if(SR)engine='browser';
  return engine;
})();
let engineKnown=false;dictReady.then(()=>engineKnown=true);
const NOVOICE='Aquí no se puede transcribir la voz. Abre la pizarra en Chrome (Android u ordenador). En iPhone usa el archivo aparte en Safari. También puedes tocar Escribir.';
function paint(){
  $('livetext').textContent=(rec.final+(rec.partial?' '+rec.partial:'')).trim()||'…';
  const c=$('livecard');c.scrollTop=c.scrollHeight;
}
function startRec(replaceId){
  if(rec)return;
  if(!engine){toast(engineKnown?NOVOICE:'Preparando el micrófono. Vuelve a tocar en un momento.',null,null,9000);return}
  const old=notes.find(n=>n.id===replaceId);
  const r=rec={replaceId,final:'',partial:'',heard:false,stopping:false,color:old?old.color:COLORS[0][0]};
  $('livecard').style.setProperty('--c',r.color);$('livestate').textContent='Abriendo el micrófono…';$('live').hidden=false;paint();
  if(engine==='claude'){
    /* start() debe llamarse directamente desde el toque */
    dict.start().then(()=>{if(rec===r){r.heard=true;$('livestate').textContent='Te escucho. Habla ahora.'}})
      .catch(e=>{if(rec===r&&!r.stopping)fail(e&&e.code)});
  }else startBrowser(r);
}
function startBrowser(r){
  const s=new SR();r.sr=s;r.base=r.final;
  s.lang='es-ES';s.interimResults=true;s.continuous=false;
  s.onstart=()=>{if(rec===r)$('livestate').textContent='Te escucho. Habla ahora.'};
  s.onresult=e=>{
    if(rec!==r)return;let f='',p='';
    for(const x of e.results){if(x.isFinal)f+=x[0].transcript;else p+=x[0].transcript}
    r.final=(r.base+' '+f).trim();r.partial=p;paint();
  };
  s.onerror=e=>{if(e.error!=='no-speech'&&e.error!=='aborted')r.error=e.error};
  s.onend=()=>{
    if(rec!==r)return;
    if(r.partial){r.final=(r.final+' '+r.partial).trim();r.partial=''}
    if(r.stopping)r.done&&r.done();
    else if(r.error)(r.final?finish():fail(r.error));
    else startBrowser(r); /* sigue escuchando tras una pausa */
  };
  try{s.start()}catch(e){fail('start')}
}
function closeLive(){rec=null;$('live').hidden=true;$('stop').disabled=false}
function fail(code){
  closeLive();
  toast(['not_granted','not-allowed','service-not-allowed'].includes(code)?'No hay permiso para el micrófono o el dictado. Actívalo en los ajustes del navegador.':
    code==='unavailable'?NOVOICE:'No se pudo grabar. Comprueba la conexión y vuelve a tocar el botón rojo.',null,null,9000);
}
async function finish(){
  const r=rec;if(!r)return;
  r.stopping=true;
  const text=(r.final+(r.partial?' '+r.partial:'')).trim();
  closeLive();
  if(!text){toast('No he oído nada.'+(r.replaceId?' La nota anterior sigue igual.':' Vuelve a intentarlo.'));return}
  const old=notes.find(n=>n.id===r.replaceId);
  if(old){
    const before=old.text;old.text=text;render();save();
    toast('Nota reemplazada','Deshacer',()=>{old.text=before;render();save()});
  }else{notes.push({id:uid(),text,color:r.color,...freeSpot(noteSize({text}))});render();save()}
}
async function stopRec(){
  const r=rec;if(!r||r.stopping)return;
  r.stopping=true;$('stop').disabled=true;$('livestate').textContent='Transcribiendo…';
  const wait=new Promise(res=>{
    setTimeout(res,4000);
    if(engine==='claude')dict.stop().then(res,res);
    else{r.done=res;try{r.sr.stop()}catch(e){res()}}
  });
  await wait;if(rec===r)finish();
}
function cancelRec(){
  const r=rec;if(!r)return;r.stopping=true;closeLive();
  if(engine==='claude')dict.stop().catch(()=>{});else try{r.sr.abort()}catch(e){}
}
document.addEventListener('visibilitychange',()=>{if(document.hidden&&rec&&engine==='browser')stopRec()});
/* busca el primer hueco libre en la parte visible */
function freeSpot(s,height){
  const W=innerWidth/zoom,H=((height||innerHeight)-140)/zoom,k=1/zoom,ox=-pan.x/zoom,oy=-pan.y/zoom;
  let best=null,score=Infinity;
  for(let y=24*k;y<=Math.max(24*k,H-s);y+=20*k)for(let x=16*k;x<=Math.max(16*k,W-s-16*k);x+=12*k){
    const wx=ox+x,wy=oy+y;let o=0;
    for(const n of notes){const t=noteSize(n);o+=Math.max(0,Math.min(wx+s,n.x+t)-Math.max(wx,n.x))*Math.max(0,Math.min(wy+s,n.y+t)-Math.max(wy,n.y))}
    if(o<score){score=o;best={x:Math.round(wx),y:Math.round(wy)}}
    if(!o)return best;
  }
  return best;
}
$('rec').onclick=()=>startRec(null);
$('stop').onclick=stopRec;
$('cancel').onclick=cancelRec;

/* ---------- exportar / importar ---------- */
let downloads=null;
if(inClaude)claude.use('downloads').then(d=>downloads=d,()=>{});
$('exp').onclick=async()=>{
  if(!notes.length){toast('La pizarra está vacía. Graba una nota antes de exportar.');return}
  const d=new Date(),p=v=>String(v).padStart(2,'0');
  const filename=`pizarra-${d.getFullYear()}-${p(d.getMonth()+1)}-${p(d.getDate())}.json`;
  const data=JSON.stringify({app:'pizarra-voz',version:1,exportedAt:d.toISOString(),notes},null,2);
  try{
    if(inClaude){
      if(!downloads){toast('Esta vista no permite guardar archivos. Abre la pizarra en el navegador.');return}
      await downloads.save({filename,data});
    }else{
      const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([data],{type:'application/json'}));
      a.download=filename;document.body.appendChild(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(a.href),30000);
    }
    toast('Pizarra exportada');
  }catch(e){if(!e||e.code!=='declined')toast('No se pudo exportar. Inténtalo de nuevo.')}
};
$('imp').onclick=()=>$('file').click();
$('file').onchange=async e=>{
  const f=e.target.files[0];e.target.value='';if(!f)return;
  let list=null;
  try{const j=JSON.parse(await f.text());list=clean(Array.isArray(j)?j:j.notes)}catch(_){}
  if(!list||!list.length){toast('Ese archivo no contiene notas de la pizarra. Elige un JSON exportado desde aquí.');return}
  const apply=next=>{notes=next;closeMenu();render();fitAll();save();toast('Pizarra importada')};
  if(!notes.length){apply(list);return}
  const h=document.createElement('div');h.style.cssText='font-size:19px;text-align:center;padding:6px';
  h.textContent=`El archivo tiene ${list.length} ${list.length===1?'nota':'notas'}. ¿Qué hago?`;
  showSheet(h,
    btn('Añadir a mi pizarra','opt',()=>{const ids=new Set(notes.map(n=>n.id));apply(notes.concat(list.map(n=>ids.has(n.id)?{...n,id:uid(),x:n.x+24,y:n.y+24}:n)))}),
    btn('Sustituir mi pizarra','opt danger',()=>apply(list)),
    btn('Cancelar','opt quiet',closeMenu));
};
document.addEventListener('contextmenu',e=>{if(e.target.id!=='input')e.preventDefault()});
addEventListener('resize',()=>{if(!g&&!editing)render()});
render();if(!hadView&&notes.length)fitAll();initCloud();
})();
</script>
</body></html>
