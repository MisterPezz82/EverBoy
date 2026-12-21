"""PAL Mk1 vector art for the masthead and the moving press."""
from pathlib import Path
import resvg_py

# Oblique view, drawn in the coordinate frame of the EU hardware reference.
def hero():
    base="""<defs>
<linearGradient id="top" x2=".2" y2="1"><stop stop-color="#58607a"/><stop offset=".52" stop-color="#333a52"/><stop offset="1" stop-color="#101424"/></linearGradient>
<linearGradient id="rim" x2="1" y2=".3"><stop stop-color="#bdcde8"/><stop offset=".22" stop-color="#596681"/><stop offset=".28" stop-color="#161a29"/><stop offset=".69" stop-color="#090b17"/><stop offset=".76" stop-color="#6b748c"/><stop offset="1" stop-color="#b6c8df"/></linearGradient>
<linearGradient id="platter" x1=".3" y1="0" x2=".6" y2="1"><stop stop-color="#747f9a"/><stop offset=".24" stop-color="#464f68"/><stop offset=".64" stop-color="#252a3b"/><stop offset="1" stop-color="#090c18"/></linearGradient>
<linearGradient id="lip" x2="0" y2="1"><stop stop-color="#8391ac"/><stop offset=".2" stop-color="#454f65"/><stop offset="1" stop-color="#10121e"/></linearGradient>
<path id="unit" d="M480 358L524 305 621 215 760 247Q815 246 853 271L933 290 951 316 950 345 842 474 829 481 484 390Z"/>
<path id="padBody" d="M299 411C308 366 377 345 428 342C497 337 536 354 532 408C530 451 505 471 483 447C471 430 452 425 422 432Q389 438 383 469C378 497 355 491 335 477Q294 450 299 411Z"/>
</defs>
<g transform="translate(11 15) scale(.516 .536) translate(-480 -215)" stroke-linejoin="round" stroke-linecap="round" stroke="#060919" stroke-width="5">
<use xlink:href="#unit" fill="#080b15" stroke="white" stroke-width="21"/>
<use xlink:href="#unit" fill="#111629"/>
<path fill="#282f45" d="M482 358L841 443 840 467 484 379Z"/>
<path fill="#394159" d="M839 465L841 435 933 291 949 318 948 342Z"/>
<path fill="#191c2c" d="M841 446L948 317 934 295Z" stroke="none"/>
<path fill="none" d="M494 373L838 462 946 335" stroke-width="3"/>
<path fill="url(#top)" d="M482 351L529 300 622 216 930 292 857 374 827 440 485 358Z"/>
<path fill="#14192b" d="M484 350L526 303 631 326Q674 401 825 372L863 389 828 440Z" stroke-width="3"/>
<path fill="none" stroke="#8696af" stroke-width="4" d="M530 301L623 220 746 250M854 276L927 294"/>
<path d="M528 297L633 320 644 334Q688 394 820 365L856 372 863 388 825 381Q702 410 632 335L626 324 527 303Z" fill="#525b74" stroke-width="2"/>
<path d="M486 349L828 436 838 451 491 366Z" fill="url(#lip)" stroke-width="2"/>
<path d="M838 448L863 388 857 372 930 292 948 318Z" fill="#22283b" stroke-width="3"/>
<path d="M555 280L615 223 659 233 595 290Z" fill="#080c17" stroke-width="2"/>
"""
    for i in range(14):
        base+=f'<path d="M{614-i*4.35} {224+i*4.05}l39 9" stroke="#8a96ad" stroke-width="2"/>'
    base+="""<g transform="rotate(10 764 314)">
<ellipse cx="764" cy="324" rx="119" ry="63" fill="#0b0e1b"/>
<ellipse cx="763" cy="311" rx="118" ry="60" fill="url(#rim)" stroke-width="4"/>
<ellipse cx="763" cy="310" rx="101" ry="54" fill="url(#platter)" stroke-width="3"/>
<path d="M648 307Q673 249 762 253" stroke="#eef7ff" fill="none" stroke-width="3"/>
<path d="M690 284Q696 273 712 276L848 284Q859 285 859 294L851 299 692 295Z" fill="#040512" stroke-width="3"/>
<path d="M695 297L851 302" stroke="#a6b6cd" stroke-width="2.5"/>
<path d="M701 281L710 282M844 291L853 292" stroke="#626e88" stroke-width="5"/>
<path d="M713 308L796 312 774 367Q734 368 693 354Z" fill="#080b16" stroke="#505a71" stroke-width="2.5"/>
<path d="M699 341L781 348 774 365Q732 364 694 353Z" fill="#f8f3e4" stroke="none"/>
<path d="M705 343L751 347 734 359 695 353Z" fill="#becce1" stroke="none"/>
<circle cx="738" cy="353" r="4.5" fill="#ff1830" stroke="none"/>
<text transform="translate(746 337) rotate(3) skewX(-18)" fill="#ffda77" stroke="none" text-anchor="middle" font-family="Arial" font-size="19" font-weight="900">16-BIT</text>
</g>
<g transform="matrix(1 .23 -.66 .78 546 295)">
<path d="M0 0H91V78H0Z" fill="#1f2537" stroke-width="3"/>
<rect x="10" y="10" width="18" height="55" rx="3" fill="#030511"/>
<path d="M4 12V58" stroke="#8894a9" stroke-width="2" stroke-dasharray="2 5"/>
<path d="M8 42H30V58H8Z" fill="#627089"/><path d="M10 43H27" stroke="#f5f5ff" stroke-width="3"/>
<rect x="39" y="10" width="43" height="15" fill="#070914"/><path d="M54 6H72V28H54Z" fill="#4b5267" stroke-width="3"/>
<path d="M61 8V18" stroke="#ff3b4e" stroke-width="4"/>
<path d="M40 45H81V67H40Z" fill="#070914"/><path d="M44 49H77V62H44Z" stroke="none" fill="#e8e7db"/>
</g>
<g transform="translate(696 400) rotate(14)" fill="#f7faff" stroke="none" font-family="Arial" font-weight="900">
<text font-size="13" transform="skewX(-15)" letter-spacing="-0.55">MEGA DRIVE</text><text x="95" font-size="15" letter-spacing="-1.2">SEGA</text></g>
<path d="M748 440l32 8 -4 12 -29 -7Z" fill="#020611" stroke="#0a0e17" stroke-width="2"/>
<circle cx="540" cy="387" r="6" fill="#000" stroke="#7d849a" stroke-width="2"/>
</g>"""
    # The lead runs behind the handset and into the first port.
    return base+"""<g fill="none" stroke-linecap="round">
<path d="M130 131C123 180 240 201 229 161C220 131 117 183 82 147S36 146 61 155" stroke="#060a1c" stroke-width="7"/>
<path d="M130 131C123 180 240 201 229 161C220 131 117 183 82 147S36 146 61 155" stroke="#78839d" stroke-width="1.5"/>
<path d="M123 128L140 132 134 144 125 143Z" fill="#292f42" stroke="#07091b" stroke-width="3"/>
</g>
<g transform="translate(10 139) scale(.49) translate(-296 -336)" stroke="#070b1a" stroke-width="5" stroke-linejoin="round">
<use xlink:href="#padBody" fill="#070915" stroke="white" stroke-width="18"/>
<use xlink:href="#padBody" fill="url(#top)"/>
<path d="M307 424Q324 477 361 480Q370 482 379 453C398 417 466 404 488 437Q505 458 525 419Q512 476 482 445Q463 419 417 434Q388 440 381 469Q374 493 354 484Q316 467 307 424" fill="#080d1e" stroke="none"/>
<path d="M314 391Q341 359 432 347Q492 343 510 364" fill="none" stroke="#acbddd" stroke-width="4"/>
<g transform="translate(356 406) rotate(-15) scale(1 .91)">
<circle r="35" fill="#080b14" stroke="#6d7991" stroke-width="3"/>
<circle r="28" fill="#272f45" stroke-width="2"/>
<path d="M-9 -25H9V-9H25V9H9V25H-9V9H-25V-9H-9Z" fill="#101525" stroke-width="4"/>
<path d="M-22 -7H-7V-22H7" stroke="#b7c4d6" stroke-width="3" fill="none"/>
<circle r="4" fill="#424a5e" stroke="none"/></g>
<text transform="translate(396 391) rotate(-12)" fill="white" stroke="none" font-family="Arial" font-size="16" font-weight="900" letter-spacing="-1">SEGA</text>
<path d="M457 395L500 365" stroke-width="38" stroke="#626e86" stroke-linecap="round"/>
<path d="M444 362L456 353" stroke-width="9" stroke="#e6efff" stroke-linecap="round"/>
"""+''.join(f'<g transform="translate({459+i*21} {394-i*15}) rotate(-14)"><circle r="13" fill="#141925" stroke-width="3"/><path d="M-10 -4Q-7 -12 4 -10" stroke="#adc0d3" stroke-width="2" fill="none"/><text y="5" text-anchor="middle" fill="white" font-size="12" font-family="Arial" font-weight="bold" stroke="none">{c}</text></g>' for i,c in enumerate('ABC'))+'</g>'


# Front elevation. Local (185, 37) matches the moving cartridge axis.
def render_deck():
    art="""<svg xmlns="http://www.w3.org/2000/svg" width="348" height="112" viewBox="0 0 348 112">
<defs>
<linearGradient id="case" x2=".15" y2="1"><stop stop-color="#515f7c"/><stop offset=".65" stop-color="#2e364c"/><stop offset="1" stop-color="#101424"/></linearGradient>
<linearGradient id="plinth" x2="0" y2="1"><stop stop-color="#747e99"/><stop offset=".23" stop-color="#32394d"/><stop offset="1" stop-color="#111423"/></linearGradient>
<linearGradient id="ring"><stop stop-color="#49536a"/><stop offset=".13" stop-color="#a3b1ca"/><stop offset=".24" stop-color="#3e4b62"/><stop offset=".4" stop-color="#0a0c19"/><stop offset=".7" stop-color="#0a0c19"/><stop offset=".86" stop-color="#b6c7de"/><stop offset="1" stop-color="#4a5267"/></linearGradient>
<linearGradient id="dome" x1=".15" y1=".15" x2=".55" y2=".94"><stop stop-color="#5a6681"/><stop offset=".48" stop-color="#363e55"/><stop offset="1" stop-color="#131725"/></linearGradient>
</defs>
<g stroke-linejoin="round" stroke-linecap="round" stroke="#080b19">
<path d="M18 100V109H67V100M277 100V109H326V100" fill="#070915" stroke-width="3"/>
<path d="M5 80L28 18H137Q185 9 233 18H319L343 80V99L337 105H11L5 99Z" fill="#101221" stroke-width="5"/>
<path d="M9 85L338 85V98H9Z" fill="#20263a" stroke="none"/>
<path d="M11 96H337" stroke="#48536d" stroke-width="1.5"/>
<path d="M7 82L15 61 32 17H316L335 60 341 82Z" stroke-width="3" fill="url(#case)"/>
<path d="M10 78L33 19H308" stroke="#b1bfd7" stroke-width="1.7" fill="none"/>
<path d="M16 59L105 59Q183 84 263 59H331L340 80H9Z" fill="#131827" stroke-width="1.5"/>
<path d="M13 60L28 20 33 19 19 59Z" stroke="none" fill="#76829f"/>
<path d="M318 19L341 80H335L312 19Z" stroke="none" fill="#0e1426"/>
<path d="M9 76H338L341 83H6Z" fill="url(#plinth)" stroke-width="1.5"/>
<path d="M10 78H317" stroke="#7786a2"/>
<path d="M18 55L92 55 98 59 262 59 271 55H330L334 61H272Q189 87 100 61H89Z" fill="#46516b" stroke-width="1"/>
"""
    for i in range(11):
        x=37-i*.91;y=22+i*2.9
        art+=f'<path d="M{x} {y}h35" stroke-width="1.9"/><path d="M{x} {y+1.1}h34" stroke="#8290ae" stroke-width=".54"/>'
    art+="""<path d="M25 53H94L89 76H17Z" fill="#0c1120" stroke-width="2"/>
<path d="M26 54H92L90 56H25Z" fill="#616d85" stroke="none"/>
<path d="M36 55H46L41 74H30Z" fill="#020411" stroke="#424c60"/>
<path d="M32 64H45L43 70H30Z" fill="#79879a"/><path d="M33 65H43" stroke="white"/>
<path d="M56 55H83L82 62H55Z" fill="#01020c" stroke="#626b7c"/>
<path d="M68 53H80L78 62H66Z" fill="#687389"/><path d="M73 54L72 58" stroke="#ff304d" stroke-width="2"/>
<path d="M54 67H79L77 74H52Z" fill="#c3c8cf"/><path d="M55 68H77" stroke="white" stroke-width="2"/>
<ellipse cx="185" cy="44" rx="101" ry="28" fill="#080b14" stroke-width="3"/>
<ellipse cx="185" cy="39" rx="101" ry="28" fill="url(#ring)" stroke-width="2.3"/>
<ellipse cx="185" cy="39" rx="87" ry="24.5" fill="url(#dome)" stroke-width="1.5"/>
<path d="M86 36Q96 17 167 12M270 25Q299 42 265 53" fill="none" stroke="#c4e8ff" stroke-width="1.35"/>
<path d="M112 33Q114 27 124 27H246Q256 27 258 33L255 38H115Z" fill="#030512" stroke="#728099" stroke-width="1"/>
<path d="M121 31H249M128 36H242" stroke="#242b40" stroke-width="1.6"/>
<path d="M121 37H249" stroke="#8791a4" stroke-width="1"/>
<path d="M149 40H221L226 64Q185 70 144 64Z" fill="#0b0e16" stroke="#536075"/>
<path d="M146 58H224L226 64Q185 69 144 64Z" fill="#f5f1db" stroke="none"/>
<path d="M146 58H181L172 66 144 64Z" fill="#bbbfd2" stroke="none"/>
<circle cx="185" cy="62" r="2.5" fill="#fe1e42" stroke="#97142d"/>
<text x="185" y="55" text-anchor="middle" font-size="15" font-weight="900" font-family="Arial" font-style="italic" stroke="none" fill="#ffdc7c">16-BIT</text>
<g fill="white" font-family="Arial" font-weight="900" stroke="none">
<text x="249" y="73" font-size="8.5" font-style="italic" letter-spacing="-.35">MEGA DRIVE</text>
<text x="304" y="73" font-size="10" letter-spacing="-.7">SEGA</text></g>
<circle cx="37" cy="92" r="5" fill="#020410" stroke="#777f96" stroke-width="1.6"/>
<path d="M12 88H24M50 88H199M305 88H335" stroke="#39425a"/>
"""
    for x in (215,268):
        art+=f'<g transform="translate({x} 85)"><path d="M0 1H29L26 14H3Z" fill="#030515" stroke="#63718a" stroke-width="1.2"/>'
        for i in range(9):
            art+=f'<circle cx="{5+(i%5)*4.7+2.35*(i//5)}" cy="{5+4*(i//5)}" r=".85" fill="#e6c581" stroke="none"/>'
        art+='</g>'
    art+='</g></svg>'
    Path("res/mk1.png").write_bytes(resvg_py.svg_to_bytes(svg_string=art,zoom=4))
    Path("build/deck.png").write_bytes(resvg_py.svg_to_bytes(svg_string=art))

