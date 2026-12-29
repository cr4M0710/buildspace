/* Kurz-Check für Werkstätten mit #topics, #lvls und Üben-Ansicht: je Thema eine Aufgabe, danach 4 Smileys.
   Steuert die vorhandene Üben-Ansicht; bauen.py fügt die Datei ein (seite(…, kurzcheck=True)). Symbole: #i-laugh #i-smile #i-meh #i-frown #i-list-checks #i-play #i-rotate-ccw #i-lightbulb #i-pencil-line */
(function(){
"use strict";
const $=s=>document.querySelector(s),$$=s=>[...document.querySelectorAll(s)],R=document.documentElement;
const ic=(n,k)=>`<svg class="ic${k?' '+k:''}" aria-hidden="true"><use href="#i-${n}"/></svg>`;
const SM=[['laugh','leicht'],['smile','ging gut'],['meh','schwierig'],['frown','zu schwer']],LV=['Basis','Profi','Experte'];
const main=$('#main'),unter=$('#unter');if(!main||!unter)return;
let wahl=null,alle=[],an=false,ich=false,l=0,i=0,log=[],nr=[],namen=[],bilder=[],wache=null;
const vor=document.createElement('div'),nach=document.createElement('div');vor.id='kcVor';nach.id='kcNach';vor.hidden=nach.hidden=true;main.before(vor);main.after(nach);
const knopf=document.createElement('button');knopf.type='button';knopf.className='btn kcKnopf';knopf.innerHTML=ic('list-checks')+'Kurz-Check';knopf.onclick=setup;$('#titel').after(knopf);
const zeig=()=>{const b=$('#nav [aria-current]');knopf.hidden=!(b&&b.dataset.mode==='ueben')||an};
new MutationObserver(zeig).observe($('#nav'),{subtree:true,attributes:true,attributeFilter:['aria-current']});zeig();
const klick=s=>{const b=typeof s==='string'?$(s):s;ich=true;try{b&&b.click()}finally{ich=false}};
function ende0(){an=false;if(wache){wache.disconnect();wache=null}R.classList.remove('kc-an','kc-fertig','kc-weg');vor.hidden=nach.hidden=true;main.inert=false;$('#titel').textContent=$('#nav [aria-current]')&&$('#nav [aria-current]').dataset.mode==='ueben'?'Üben':$('#titel').textContent;zeig()}
/* Wer woanders hintippt, verlässt den Kurz-Check */
document.addEventListener('click',e=>{if(an&&!ich&&e.target.closest('#nav button,#marke,[data-geh],[data-thema]'))ende0()},true);
document.addEventListener('click',e=>{if(e.target.closest('[data-kc]'))setup()});
function setup(){
  klick('#nav [data-mode=ueben]');const chips=$$('#topics .chip');if(!wahl)wahl=chips.map(c=>!c.querySelector('.kurs'));alle=chips.map(c=>{const k=c.cloneNode(true);k.querySelectorAll('svg,.kurs').forEach(s=>s.remove());return k.textContent.trim()});bilder=chips.map(c=>{const s=c.querySelector('svg');return s?s.outerHTML:''});
  an=true;R.classList.add('kc-an','kc-weg');R.classList.remove('kc-fertig');zeig();$('#titel').textContent='Kurz-Check';nach.hidden=true;vor.hidden=false;
  vor.innerHTML=`<div class="karte setup"><div><h2>Was kannst du schon?</h2><p style="margin-top:8px">Du bekommst zu jedem Thema eine Aufgabe. Danach schätzt du ein, wie leicht sie für dich war. Am Ende siehst du, was du schon kannst und was du noch üben solltest.</p></div><div class="gruppe"><h4>Themen</h4><div class="chips" id="kcT">${alle.map((n,k)=>`<button type="button" class="chip ${wahl[k]?'on':''}" data-v="${k}" aria-pressed="${wahl[k]}">${n}</button>`).join('')}</div></div><div class="gruppe"><h4>Stufe</h4><div class="seg voll" id="kcL" role="group">${LV.map((n,k)=>`<button type="button" data-v="${k}" aria-pressed="${k===l}">${n}</button>`).join('')}</div></div><div class="btns" style="margin:0"><button type="button" class="btn prim gross" id="kcGo">${ic('play')}Kurz-Check starten</button><button type="button" class="btn" id="kcZ">Zurück zum Üben</button></div></div>`;
  $('#kcL').onclick=e=>{const b=e.target.closest('button');if(!b)return;l=+b.dataset.v;$$('#kcL button').forEach(x=>x.setAttribute('aria-pressed',String(x===b)))};
  $('#kcT').onclick=e=>{const b=e.target.closest('.chip');if(!b)return;const k=+b.dataset.v;if(wahl[k]&&wahl.filter(Boolean).length<2)return;wahl[k]=!wahl[k];b.classList.toggle('on',wahl[k]);b.setAttribute('aria-pressed',String(wahl[k]))};
  $('#kcZ').onclick=()=>{ende0();klick('#nav [data-mode=ueben]')};$('#kcGo').onclick=()=>{nr=alle.map((_,k)=>k).filter(k=>wahl[k]);namen=nr.map(k=>alle[k]);i=0;log=[];frage()};window.scrollTo({top:0});
}
function frage(){
  R.classList.remove('kc-weg','kc-fertig');main.inert=false;nach.hidden=true;
  klick($$('#topics .chip')[nr[i]]);klick(`#lvls [data-l="${l}"]`);{const c=main.querySelector('#chk');if(c)c.dataset.knopf='kein'}$('#titel').textContent='Kurz-Check';
  vor.innerHTML=`<div class="qtop"><b>Aufgabe ${i+1} von ${namen.length}</b><span class="pill">${namen[i]}</span><button type="button" class="btn" id="kcAus">Beenden</button></div><div class="bar"><i style="width:${i/namen.length*100}%"></i></div>`;
  $('#kcAus').onclick=()=>{ende0();klick('#nav [data-mode=ueben]')};window.scrollTo({top:0});
  if(wache)wache.disconnect();wache=new MutationObserver(pruef);wache.observe(main,{subtree:true,childList:true,attributes:true,attributeFilter:['class']});
}
function pruef(){
  const f=[...main.querySelectorAll('.fb.show')].find(x=>x.classList.contains('ok')||x.classList.contains('no'));if(!f)return;
  wache.disconnect();wache=null;const ok=f.classList.contains('ok');log.push({i,ok});
  if(!ok)f.textContent='Noch nicht richtig. Das übst du nachher noch einmal in Ruhe.';
  if(document.activeElement)document.activeElement.blur();main.inert=true;R.classList.add('kc-fertig');nach.hidden=false;
  nach.innerHTML=`<div class="karte einsch"><h3>Wie war die Aufgabe für dich?</h3><div class="smileys">${SM.map((s,k)=>`<button type="button" data-s="${k}">${ic(s[0],'sm'+k)}${s[1]}</button>`).join('')}</div></div>`;
  nach.querySelector('.smileys').onclick=e=>{const b=e.target.closest('[data-s]');if(!b)return;log[i].s=+b.dataset.s;i++;i<namen.length?frage():fertig()};
  nach.scrollIntoView({block:'nearest'});
}
function fertig(){
  R.classList.add('kc-weg');R.classList.remove('kc-fertig');main.inert=false;nach.hidden=true;
  const gut=log.filter(x=>x.ok&&x.s<2),fest=log.filter(x=>x.ok&&x.s>1),noch=log.filter(x=>!x.ok);
  const liste=(h,t,a,k)=>a.length?`<section class="karte kliste"><h3>${h}</h3><p class="leise">${t}</p>${a.map(x=>`<div class="kz">${bilder[nr[x.i]]}<b>${namen[x.i]}</b><span class="km">${ic(SM[x.s][0],'sm'+x.s)}${SM[x.s][1]}</span>${k?`<button type="button" class="btn" data-kz="bsp" data-i="${x.i}">${ic('lightbulb')}Verstehen</button><button type="button" class="btn" data-kz="ueben" data-i="${x.i}">${ic('pencil-line')}Üben</button>`:''}</div>`).join('')}</section>`:'';
  vor.innerHTML=`<div class="karte" style="margin-bottom:20px"><h2>${gut.length+fest.length} von ${log.length} Aufgaben richtig</h2><p style="margin-top:6px">Stufe ${LV[l]}. ${noch.length?'Fang mit dem ersten Thema unter „Das übst du noch“ an.':fest.length?'Alles richtig. Wiederhole noch, was dir schwergefallen ist.':l===2?'Alles richtig und sicher. Stark!':'Alles richtig und sicher. Probiere jetzt die nächste Stufe.'}</p><div class="btns"><button type="button" class="btn prim" id="kcNoch">${ic('rotate-ccw')}Neuer Kurz-Check</button></div></div><div class="klisten">${liste('Das übst du noch','Sieh dir zuerst ein Beispiel an.',noch,1)}${liste('Das festigst du noch','Richtig gelöst, aber es war nicht leicht.',fest,1)}${liste('Das kannst du schon','Richtig gelöst und sicher.',gut,0)}</div>`;
  $('#kcNoch').onclick=setup;vor.querySelectorAll('[data-kz]').forEach(b=>b.onclick=()=>{ende0();klick(`#nav [data-mode=${b.dataset.kz}]`);klick($$('#topics .chip')[nr[+b.dataset.i]]);window.scrollTo({top:0})});window.scrollTo({top:0});
}
if(location.hash==='#check')setup();
})();
