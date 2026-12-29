# Fotografiert und bedient das Einstellungsfenster im Browser. Aufruf: python3 test/ansicht.py <Ordner>
import sys, json, pathlib
from playwright.sync_api import sync_playwright
ziel = pathlib.Path(sys.argv[1]); ziel.mkdir(parents=True, exist_ok=True)
ui = pathlib.Path(__file__).parent.parent / "ui/index.html"
PROBE = """window.__log=[];window.padProbe=(t,d)=>{__log.push([t,JSON.parse(JSON.stringify(d))]);
 if(t==='apps')setTimeout(()=>padwerk({t:'apps',apps:[['com.apple.Safari','Safari'],['com.apple.finder','Finder'],['com.microsoft.Powerpoint','Microsoft PowerPoint'],['com.goodnotesapp.x','Goodnotes'],['com.apple.Notes','Notizen'],['com.spotify.client','Spotify'],['x.y','<b>Böse</b>']].map(([bundle,name])=>({bundle,name,icon:''}))}),20);
 if(t==='bereit')setTimeout(()=>{padwerk({t:'config',config:null});padwerk({t:'status',erlaubt:!window.__ohne,pads:1,login:false,ort:true,version:'1.0'})},10);
 if(t==='aufnahme'&&d.an)setTimeout(()=>padwerk({t:'taste',code:40,m:['cmd','shift'],name:'K'}),60);
 if(t==='waehlen')setTimeout(()=>padwerk({t:'gewaehlt',path:'/Users/m/Noten.xlsx',name:'Noten.xlsx'}),20);};"""
fehler = []
with sync_playwright() as p:
    b = p.chromium.launch(executable_path="/usr/bin/google-chrome")
    def seite(w=1240, h=792, vor=""):
        s = b.new_page(viewport={"width": w, "height": h}, device_scale_factor=2)
        s.on("pageerror", lambda e: fehler.append(str(e))); s.on("console", lambda m: m.type == "error" and fehler.append(m.text))
        s.add_init_script(vor + PROBE); s.goto(ui.as_uri()); s.wait_for_timeout(250); return s
    def cfg(s): s.wait_for_timeout(350); return s.evaluate("[...__log].reverse().find(x=>x[0]==='sichern')[1].config")
    s = seite(); foto = lambda n, s=None: (s or S).screenshot(path=str(ziel / f"{n}.png")); S = s
    foto("1-belegung")
    s.click('[data-z="right"]'); foto("2-regler")
    s.click('[data-f="custom"]'); s.click('#insp [data-z="right:a"]'); s.fill("#suche", "sperren"); s.click('[data-akt="lock"]')
    c = cfg(s); assert c["layouts"][0]["right"]["a"]["k"] == "lock"
    s.click('#insp .kopf [data-z="right"]'); s.click('[data-f="volume"]')
    s.click('.pad [data-z="top:0"]'); s.click('[data-akt="tasten"]'); s.click("#aufnahme"); s.wait_for_timeout(200)
    c = cfg(s); assert c["layouts"][0]["top"]["buttons"][0]["act"]["n"] == "⇧⌘K", c["layouts"][0]["top"]
    foto("3-kuerzel")
    s.click('[data-st="tasten:1"]'); s.click('[data-akt="link"]'); s.fill('[data-p="url"]', "buildspaceos.de/x"); c = cfg(s)
    x = c["layouts"][0]["top"]["buttons"]; assert len(x) == 4 and x[3]["act"]["url"] == "https://buildspaceos.de/x" and x[3]["act"]["n"] == "buildspaceos.de"
    s.click('.pad [data-z="middle"]'); foto("4-mitte"); s.click('[data-z="shape:kreis"]'); s.click('[data-akt="datei"]'); s.click('[data-wahl="0"]'); c = cfg(s)
    assert c["layouts"][0]["middle"]["shapes"]["kreis"]["path"].endswith("Noten.xlsx")
    s.click('#insp .kopf [data-z="middle"]'); s.click('[data-modus="raster"]'); s.click('[data-st="cols:1"]'); s.click('.pad [data-z="cell:3"]'); s.click('[data-akt="app"]'); s.click("#appWahl"); s.click('[data-b="com.spotify.client"]')
    c = cfg(s); assert c["layouts"][0]["middle"]["cells"][3]["n"] == "Spotify öffnen"; foto("5-raster")
    s.click("#appNeu"); foto("6-apps"); assert s.locator("dialog b").count() == 0; s.click('[data-b="com.microsoft.Powerpoint"]'); s.wait_for_timeout(100)
    c = cfg(s); assert c["layouts"][1]["app"]["bundle"] == "com.microsoft.Powerpoint"; foto("7-powerpoint")
    s.evaluate("padwerk({t:'finger',f:[[.95,.4]],zone:'right'})"); s.evaluate("padwerk({t:'wert',zone:'right',fuellung:.8})"); foto("8-live"); s.evaluate("padwerk({t:'finger',f:[],zone:''})")
    k = s.locator('[data-halten="belWeg"]').bounding_box(); s.mouse.move(k["x"]+20, k["y"]+15); s.mouse.down(); s.wait_for_timeout(300); s.mouse.up(); assert len(cfg(s)["layouts"]) == 2
    s.mouse.down(); s.wait_for_timeout(850); s.mouse.up(); assert len(cfg(s)["layouts"]) == 1
    s.click("#toast button"); assert len(cfg(s)["layouts"]) == 2
    s.click('#nav [data-tab="vorlagen"]'); foto("9-vorlagen"); s.click('[data-vorlage="fenster"]'); s.click('[data-ziel="standard"]'); assert cfg(s)["layouts"][0]["middle"]["cells"][0]["k"] == "winleft"
    s.click('#nav [data-tab="formen"]'); foto("10-formen"); s.click("#formNeu")
    for i in range(3):
        t = s.locator(".tafel").bounding_box(); s.mouse.move(t["x"]+100, t["y"]+60); s.mouse.down()
        for (dx, dy) in [(100, 200), (180, 60), (260, 220), (340, 70)]: s.mouse.move(t["x"]+dx, t["y"]+dy, steps=8)
        s.mouse.up()
        if i == 1: foto("11-lernen")
    s.fill("#formName", "Meine <i>Welle</i>"); s.click("#formFertig"); c = cfg(s); assert c["shapes"][0]["name"] == "Meine <i>Welle</i>" and len(c["shapes"][0]["samples"]) == 3
    s.click('#nav [data-tab="einstellungen"]'); foto("12-einstellungen"); s.click('[data-taste="fn"]'); assert cfg(s)["trigger"]["keys"] == ["rcmd", "fn"]
    exp = json.dumps({"padwerk": "alles", "config": c}); s.evaluate("t=>padwerk({t:'import',text:t})", exp); assert cfg(s)["trigger"]["keys"] == ["rcmd"]
    s.evaluate("padwerk({t:'import',text:'kaputt'})")
    s.click("#themeBtn"); foto("13-dunkel"); s.click('#nav [data-tab="einstellungen"]'); foto("14-dunkel-einst")
    S = seite(vor="window.__ohne=true;"); foto("15-start"); S = seite(980, 640); foto("16-klein")
    for v in ["unterricht", "alltag"]:
        for w in (980, 1240):
            S = seite(w, 640 if w == 980 else 792); S.click('#nav [data-tab="vorlagen"]'); S.click(f'[data-vorlage="{v}"]'); S.click('[data-ziel="standard"]')
            u = S.evaluate("[...document.querySelectorAll('.pad .z i')].filter(e=>e.scrollHeight>e.clientHeight+1||e.scrollWidth>e.clientWidth+1).map(e=>e.parentElement.dataset.z)")
            print(v, w, "Überlauf:", u)
    b.close()
print("Fehler:", fehler or "keine"); sys.exit(bool(fehler))
