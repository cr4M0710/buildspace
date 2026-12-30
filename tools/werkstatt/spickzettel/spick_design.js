// node spick_design.js <name> "Titel" → design/<name>/project/* (Artboards mit Inline-Stilen)
const fs=require('fs');
// Schriften aus assets/fonts/ fest einbetten (keine Verbindung zu Google, DSGVO)
const SCHRIFT=[['Fredoka',500],['Fredoka',600],['Nunito',400],['Nunito',600],['Nunito',700],['Nunito',800]].map(([f,w])=>`@font-face{font-family:'${f}';font-style:normal;font-weight:${w};src:url(data:font/woff2;base64,${fs.readFileSync(`/home/claude/buildspace/assets/fonts/${f.toLowerCase()}-latin-${w}-normal.woff2`).toString('base64')}) format('woff2')}`).join('\n');
(async()=>{const [,,n,titel]=process.argv,{S,css}=JSON.parse(fs.readFileSync(`spick/${n}.json`)),h=await require('./h').start(),p=await h.open('404.html').catch(()=>null)||await h.open('index.html');
const px=css.replace(/(-?[\d.]+)mm/g,(m,x)=>+(x*3.7795).toFixed(1)+'px').replace(/(-?[\d.]+)pt/g,(m,x)=>+(x*4/3).toFixed(1)+'px');
const R=await p.evaluate(([S,px])=>S.map(s=>{const st=document.createElement('style');st.textContent=px;document.head.append(st);const d=document.createElement('div');d.innerHTML=s;document.body.append(d);
 d.querySelectorAll('ol').forEach(o=>[...o.children].forEach((li,i)=>{const b=document.createElement('span');b.className='zahl';b.textContent=i+1;li.prepend(b)}));
 const w=new Map();for(const r of st.sheet.cssRules){if(!r.selectorText)continue;let sel=r.selectorText;if(/::before/.test(sel))sel='.zahl';if(/last-child\b/.test(sel)&&/blatt/.test(sel))continue;const im=/!important/.test(r.cssText)?1:0,sp=(sel.match(/\./g)||[]).length*10+(sel.match(/\b[a-z]\w*\b/g)||[]).length+im*100;d.querySelectorAll(sel).forEach(e=>{(w.get(e)||w.set(e,[]).get(e)).push([sp,r.style.cssText.replace(/(?<![\w-])content:[^;]+;|counter-\w+:[^;]+;|break-after:[^;]+;/g,'').replace(/ !important/g,'')])})}
 w.forEach((L,e)=>{L.sort((a,b)=>a[0]-b[0]);const alt=e.getAttribute('style')||'';e.setAttribute('style',(alt.replace(/--w:[^;]*;?/,'')+';'+L.map(x=>x[1]).join(' ')).replace(/^;/,''))});
 // doppelte Angaben zusammenfassen
 d.querySelectorAll('[style]').forEach(e=>e.setAttribute('style',e.style.cssText.replace(/"/g,"'")));d.querySelectorAll('[class]').forEach(e=>e.removeAttribute('class'));
 const x=new XMLSerializer().serializeToString(d.firstElementChild).replace(/ xmlns="http:\/\/www.w3.org\/1999\/xhtml"/g,'');d.remove();st.remove();return x}),[S,px]);await h.close();
const Z=`design/${n}/project/`;fs.mkdirSync(Z,{recursive:true});const W=1123,H=794,boards={},order=[];
R.forEach((x,i)=>{const f=i?`Seite${i+1}.dc.html`:'Main.dc.html';order.push(f);boards[f]={x:0,y:i*(H+120),w:W,h:H,title:`Seite ${i+1}`,paper:'a4'};x=x.replace(/<(line|path|circle|rect|polygon|polyline|ellipse|stop|use|div|span|i|p|g)([^>]*)\/>/g,'<$1$2></$1>').replace(/width: 1122\.\d+px/,`width: ${W}px`).replace(/height: 793\.\d+px/,`height: ${H}px`);
fs.writeFileSync(Z+f,`<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<title>${titel}, Seite ${i+1}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>
${SCHRIFT}
body{margin:0}
a{color:#2E6099}a:hover{color:#1E4472}
</style>
</helmet>
${x}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":${W},"height":${H}}}'>
class Component extends DCLogic {
renderVals() { return {}; }
}
</script>
</body>
</html>
`)});
fs.writeFileSync(Z+'canvas.json',JSON.stringify({v:3,createdOnFiles:{v:1,at:new Date().toISOString().slice(0,19)+'Z'},title:titel,launch:{view:'canvas'},pages:[],boards,order,notes:{},designSystems:[]},null,1));console.log(order.map(f=>f+' '+fs.statSync(Z+f).size))})()
