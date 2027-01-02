import math,cairosvg
def p(r,a): return 512+r*math.cos(math.radians(a)),512+r*math.sin(math.radians(a))
bolz=''.join(f'<g transform="rotate({a} 512 512)"><circle cx="512" cy="236" r="19" fill="url(#niet)"/><circle cx="512" cy="234" r="11" fill="#fff" opacity=".35"/></g>' for a in range(0,360,45))
spe=''.join(f'<g transform="rotate({a} 512 512)"><rect x="492" y="328" width="40" height="184" rx="20" fill="url(#gold)"/><circle cx="512" cy="326" r="38" fill="url(#gold)"/><circle cx="504" cy="316" r="13" fill="#fff" opacity=".55"/></g>' for a in (0,120,240))
tic=''.join(f'<rect x="509" y="288" width="6" height="{20 if a%30==0 else 11}" rx="3" fill="#BBD0EE" opacity=".75" transform="rotate({a} 512 512)"/>' for a in range(0,360,10))
s=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024"><defs>
<linearGradient id="g" x1="0" y1="0" x2="0.4" y2="1"><stop offset="0" stop-color="#3E7BDD"/><stop offset=".55" stop-color="#2452A8"/><stop offset="1" stop-color="#142E66"/></linearGradient>
<linearGradient id="ring" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F7FAFF"/><stop offset=".5" stop-color="#C6D5EA"/><stop offset="1" stop-color="#8FA7CB"/></linearGradient>
<radialGradient id="tief" cx=".5" cy=".35" r=".7"><stop offset="0" stop-color="#2A4C86"/><stop offset="1" stop-color="#101F42"/></radialGradient>
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFD08A"/><stop offset="1" stop-color="#EE8A2C"/></linearGradient>
<linearGradient id="niet" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8CA4C8"/><stop offset="1" stop-color="#5A739B"/></linearGradient>
<filter id="s" x="-30%" y="-30%" width="160%" height="170%"><feDropShadow dx="0" dy="18" stdDeviation="20" flood-color="#06122E" flood-opacity=".5"/></filter></defs>
<rect x="100" y="100" width="824" height="824" rx="186" fill="url(#g)"/><rect x="104" y="104" width="816" height="816" rx="182" fill="none" stroke="#fff" stroke-opacity=".22" stroke-width="6"/>
<circle cx="512" cy="512" r="318" fill="url(#ring)" filter="url(#s)"/>{bolz}<circle cx="512" cy="512" r="238" fill="url(#tief)"/><circle cx="512" cy="512" r="238" fill="none" stroke="#0A1631" stroke-width="8" opacity=".6"/>{tic}
<g filter="url(#s)" transform="rotate(18 512 512)">{spe}<circle cx="512" cy="512" r="74" fill="url(#gold)"/></g><circle cx="512" cy="512" r="42" fill="#FFF3DF"/><circle cx="512" cy="503" r="13" fill="#7A3E08"/><path d="M505 508h14l6 28h-26z" fill="#7A3E08"/></svg>'''
open('symbol.svg','w').write(s); cairosvg.svg2png(bytestring=s.encode(),write_to='symbol.png',output_width=1024)
