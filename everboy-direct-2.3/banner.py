"""Draw and rasterise the converter's comic masthead. Needs resvg-py."""
import sys
sys.path.insert(0,'build/py')
import resvg_py
from pathlib import Path
Path("build").mkdir(exist_ok=True)
s=['''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="920" height="224" viewBox="0 0 920 224">
<defs>
<pattern id="grid" width="21" height="21" patternUnits="userSpaceOnUse" patternTransform="skewX(-12)"><path d="M0 21V0H21" fill="none" stroke="#439cf9" stroke-width="1.25" opacity=".54"/></pattern>
<pattern id="dots" width="8" height="8" patternUnits="userSpaceOnUse"><path fill="#f58f34" d="M0 2a2 2 0 1 0 0-4a2 2 0 1 0 0 4M4 6a2 2 0 1 0 0-4a2 2 0 1 0 0 4"/></pattern>
<linearGradient id="steel" x2="0" y2="1"><stop stop-color="#fff"/><stop offset=".38" stop-color="#b6eeff"/><stop offset=".46" stop-color="#89b7e8"/><stop offset=".47" stop-color="#4877b6"/><stop offset=".72" stop-color="#d3f8ff"/><stop offset="1" stop-color="#fff"/></linearGradient>
<linearGradient id="plastic" x2=".4" y2="1"><stop stop-color="#596688"/><stop offset=".5" stop-color="#29314c"/><stop offset="1" stop-color="#151832"/></linearGradient>
<linearGradient id="lcd" x2=".3" y2="1"><stop stop-color="#b9d745"/><stop offset="1" stop-color="#87bc3c"/></linearGradient>
<linearGradient id="boy" x2="0" y2="1"><stop stop-color="#fff"/><stop offset=".65" stop-color="#fff4b2"/><stop offset=".66" stop-color="#ffc331"/><stop offset="1" stop-color="#ff9234"/></linearGradient>
<path id="star" d="M0 -14L3 -3L14 0L3 3L0 14L-3 3L-14 0L-3 -3Z"/>
</defs>
<rect width="920" height="224" fill="#0b1850"/><rect width="920" height="224" fill="url(#grid)"/>
<path d="M0 0L455 102L0 28M0 132L393 107L0 183M95 224L440 132L215 224M183 0L415 99L300 0" fill="#1751c9" opacity=".78"/>
<path d="M0 45L340 96L0 56M0 205L380 112L0 223M0 103L310 108L0 112M245 224L421 135L271 224" fill="#00d9ff"/>
<path d="M920 0H487L412 64L473 57L386 145L458 136L391 224H920" fill="#ffd535"/>
<path d="M920 0H487L412 64L473 57L386 145L458 136L391 224H920" fill="url(#dots)" opacity=".68"/>
<path d="M920 18L533 111L920 76M920 127L499 128L920 184M605 224L504 136L736 224M796 0L501 113L683 0M557 0L480 112L524 0" fill="#fff092"/>
<path d="M920 190L550 133L920 224M920 0L700 60L827 0M844 224L636 156L748 224M615 0L510 91L653 0" fill="#ff7048"/>
<path d="M503 -14L409 62L467 57L382 148L459 138L377 238" fill="none" stroke="#080f28" stroke-width="24"/>
<path d="M503 -14L409 62L467 57L382 148L459 138L377 238" fill="none" stroke="#fff" stroke-width="11"/>
<g fill="white">
<path d="M25 6L190 53L0 12M17 154L167 119L0 164M75 224L262 164L115 224M901 5L737 77L868 8M899 213L712 159L913 205M920 101L753 113L920 114"/>
</g>
''']
from mk1 import hero, render_deck
render_deck()
s.append(hero())
s.append('''
<!-- Pocket console -->
<g transform="translate(719 14) rotate(13 65 96)" stroke="#10142e" stroke-width="4" stroke-linejoin="round">
<path d="M5 0H122Q135 2 135 14V163Q133 191 103 196H8Q-6 195 -6 182V12Q-6 0 5 0Z" fill="#8693bc" stroke="white" stroke-width="13"/>
<path d="M5 0H122Q135 2 135 14V163Q133 191 103 196H8Q-6 195 -6 182V12Q-6 0 5 0Z" fill="#8993b1"/>
<path d="M9 0H122Q129 0 129 9V161Q125 187 101 190H11Q2 190 2 182V9Q2 0 9 0Z" fill="#f8f2e8"/>
<path d="M4 154L127 62V163Q121 185 100 188H10Q4 188 4 182Z" fill="#d6d4e4" stroke="none"/>
<path d="M2 13H129M15 0V13M118 0V13" stroke-width="1.6" stroke="#86839c"/>
<path d="M16 20H116Q121 20 121 26V83Q121 99 105 99H16Q11 99 11 94V25Q11 20 16 20Z" fill="#484764" stroke-width="2.5"/>
<rect x="31" y="31" width="70" height="60" fill="url(#lcd)" stroke-width="3"/>
<path d="M33 33H84L33 73Z" fill="#ffffc0" opacity=".32" stroke="none"/>
<path d="M17 25H49M106 25H115" stroke="#fe587c" stroke-width="1.5"/>
<circle cx="21" cy="53" r="3" fill="#ff2d5a" stroke-width="1.5"/>
<text x="14" y="111" font-size="10" font-family="Arial" font-weight="900" font-style="italic" fill="#2c318a" stroke="none">EVERBOY</text>
<path d="M25 121H38V132H49V145H38V156H25V145H14V132H25Z" fill="#202541" stroke-width="2.7"/>
<path d="M16 134H27V123H36" fill="none" stroke="#606e87" stroke-width="1.8"/>
<path d="M90 141L110 130" stroke="#ac9cab" stroke-width="27" stroke-linecap="round"/>
<circle cx="90" cy="140" r="9.8" fill="#c40953" stroke-width="2.7"/>
<circle cx="110" cy="129" r="9.8" fill="#c40953" stroke-width="2.7"/>
<path d="M84 138Q85 134 90 134M104 127Q105 123 110 123" stroke="#ff89a1" stroke-width="2.5" fill="none"/>
<path d="M47 172l10 -5M67 172l10 -5" stroke-linecap="round" stroke="#59587b" stroke-width="5"/>
<g stroke="#787996" stroke-width="3">''')
for i in range(6):
    s.append(f'<path d="M{86+i*6} {168-i*3}l6 12"/>')
s.append('</g><g stroke="none" fill="#243e19">')
for j,row in enumerate(['0011000001100','0001100011000','0011111111100','0110011100110','1110011100111','1111111111111','1011111111101','1010011100101','0001100011000']):
    for i,b in enumerate(row):
        if b=='1':s.append(f'<rect x="{46+i*3}" y="{48+j*3}" width="3.1" height="3.1"/>')
s.append('''</g></g>
<!-- Flash and logotype -->
<path d="M210 104L298 89L242 31L367 67L362 9L433 55L491 6L515 62L664 13L620 71L716 66L652 118L709 176L566 150L591 211L462 162L368 209L377 150L229 177L287 129Z" fill="#fff" stroke="#090d26" stroke-width="6"/>
<path d="M250 107L343 97L288 57L397 87L382 42L460 85L495 31L503 85L617 44L575 100L682 77L619 117L664 151L527 133L569 180L455 151L389 184L406 130L260 162L317 119Z" fill="#23cdff"/>
<g transform="translate(282 65) skewX(-13)" font-family="Impact" font-size="99" font-weight="400" letter-spacing=".5" stroke-linejoin="round">
<g id="title"><text x="0" y="76">EVER</text><text x="187" y="76">BOY</text></g>
</g>''')
# Text extents are intentionally fixed for this display font.
s[-1]=s[-1].replace('<g id="title">','<g id="title" visibility="hidden">')
s.append('''<g transform="translate(287 60) skewX(-13) scale(1.1 1)" font-family="Impact" font-size="99" stroke-linejoin="round">
<g fill="#080c29" stroke="#080c29" stroke-width="17" transform="translate(0 6)"><text y="76">EVERBOY</text></g>
<text y="76" stroke="#080c29" stroke-width="16">EVERBOY</text>
<text y="76" stroke="white" stroke-width="7">EVERBOY</text>
<text y="76" stroke="#111635" stroke-width="3">EVERBOY</text>
<text y="76" fill="url(#steel)">EVER<tspan fill="url(#boy)">BOY</tspan></text></g>
<g transform="translate(377 145) skewX(-14)">
<path d="M-7 0H191L181 38H0Z" fill="#090f27"/>
<path d="M0 3H185L176 33H5Z" fill="#ed2056"/>
<text x="94" y="27" text-anchor="middle" font-size="26" font-family="Arial" font-weight="900" letter-spacing="5" fill="white">DIRECT</text>
<path stroke="white" stroke-width="2.5" d="M-39 11H16M-27 18H16M-17 25H16M163 11H209M163 18H200M163 25H190"/></g>
<g fill="#fff" stroke="#0b102a" stroke-width="2">
<use xlink:href="#star" transform="translate(249 34)"/>
<use xlink:href="#star" transform="translate(671 191) scale(1.1)"/>
<use xlink:href="#star" transform="translate(868 58) scale(.9)"/>
<use xlink:href="#star" transform="translate(176 195) scale(1.2)"/>
</g></svg>''')
svg=''.join(s)
Path('res/banner.png').write_bytes(resvg_py.svg_to_bytes(svg_string=svg,zoom=2))
Path('build/banner.png').write_bytes(resvg_py.svg_to_bytes(svg_string=svg,zoom=1))
