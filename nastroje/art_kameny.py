"""Kameny vybrané z návrhů: tři nové balvany na bojiště a ležící balvan trebuchetu (B bez oblázků)."""
import pathlib
LINE='#2b1d12'
def grad(i,a,b,c): return f'<radialGradient id="{i}" cx="0.36" cy="0.28" r="0.85"><stop offset="0" stop-color="{a}"/><stop offset="0.55" stop-color="{b}"/><stop offset="1" stop-color="{c}"/></radialGradient>'
def crack(main,branch):
    s=''
    for pts,w in [(main,1.9),(branch[0],1.2),(branch[1],1.2)]:
        p='M'+' L'.join(f'{x} {y}' for x,y in pts)
        s+=f'<path d="{p}" fill="none" stroke="#e8e8e2" stroke-width="{w*0.5}" opacity="0.55" transform="translate(0.9 0.5)"/>'
        # zužující se prasklina
        for i in range(len(pts)-1):
            s+=f'<path d="M{pts[i][0]} {pts[i][1]} L{pts[i+1][0]} {pts[i+1][1]}" fill="none" stroke="#2a2420" stroke-width="{w*(1-0.28*i)}"/>'
    return s
CR=([(32,24),(28,31),(34,38),(30,47)],[[(34,38),(41,41),(45,46)],[(28,31),(22,34),(19,40)]])
def A(cr):
    o='M9 50 Q8 38 15 29 Q20 20 31 18 Q40 14 48 23 Q56 31 56 44 Q57 51 46 53 L19 54 Q10 54 9 50 Z'
    return (grad('g','#d0d1ca','#9fa19a','#62635f'),o,
      '<path d="M17 30 Q22 21 33 19 L41 24 L30 31 Z" fill="#c9cbc3" opacity="0.9"/><path d="M41 24 Q53 32 54 45 Q54 50 46 51.5 L38 41 L42 33 Z" fill="#6f706b"/><path d="M11 49 Q22 46 38 41 L46 51.5 L20 52.5 Z" fill="#7f807a" opacity="0.6"/>'
      '<path d="M14 33 Q15 25 23 23 Q28 19 33 22 Q34 26 29 26 Q28 30 23 29 Q21 34 17 32 Q15 35 14 33 Z" fill="#6d8f3a"/><path d="M17 29 Q22 23 30 22" fill="none" stroke="#9cbc55" stroke-width="1.6"/>',
      '<g fill="#5e8f3c" stroke="#2f4a1e" stroke-width="0.6"><path d="M8 56 L9 47 L12 53 L14 49 L15 56 Z"/><path d="M47 57 L50 49 L52 54 L56 50 L55 57 Z"/></g>')
def B(cr):
    o='M11 49 L13 33 L24 21 L40 18 L50 28 L52 45 L40 52 L20 52 Z'
    return (grad('g','#c9c6bb','#9b978b','#605c54'),o,
      '<path d="M13 33 L24 21 L40 18 L36 28 L22 31 Z" fill="#c4c1b5"/><path d="M36 28 L40 18 L50 28 L52 45 L40 52 L38 38 Z" fill="#6e6a61"/><path d="M22 31 L36 28 L38 38 L28 43 Z" fill="#aaa699" opacity="0.7"/><path d="M20 52 L28 43 L38 38 L40 52 Z" fill="#807c72"/>',
      f'<g stroke="{LINE}" stroke-width="1.2" stroke-linejoin="round"><path d="M46 52 L49 44 L56 43 L61 49 L58 55 L49 55 Z" fill="#8d897e"/><path d="M49 45 L56 44 L53 49 Z" fill="#b5b1a5" stroke="none"/><path d="M5 55 L7 50 L13 49 L16 53 L12 57 Z" fill="#9b978b"/></g>')
def C(cr):
    o='M9 48 Q9 34 19 25 Q27 17 39 19 Q52 22 55 37 Q58 50 46 53 L18 54 Q10 54 9 48 Z'
    return (grad('g','#b4bab8','#7e8583','#474d4d'),o,
      '<path d="M9 42 Q14 27 28 20 Q41 16 49 26 Q44 28 40 25 Q38 30 32 27 Q29 33 24 30 Q20 37 16 35 Q14 42 9 42 Z" fill="#5f8a35"/><path d="M14 34 Q20 25 30 22 M34 21 Q40 20 45 24" fill="none" stroke="#98bd52" stroke-width="1.8"/><path d="M44 30 Q55 38 53 48 Q50 52 44 52 Q48 42 44 30 Z" fill="#444a4a" opacity="0.6"/><g fill="#c6cbc8" opacity="0.5"><circle cx="21" cy="43" r="1.3"/><circle cx="25" cy="47" r="0.8"/><circle cx="39" cy="33" r="1"/></g>','')
def now(cr):
    o='M8 52 L11.84 33.3 L23.36 20.72 L37.76 18 L51.2 28.2 L56 46.9 L41.6 53.36 L20 53.36 Z'
    return (grad('g','#b7b8b3','#9b9c96','#70706c'),o,'<path d="M17.6 29.3 L37.76 19.2 L42.56 27.9 L32 34.27 Z" fill="#b1b2ad"/><path d="M42.56 27.9 L54.5 46.29 L39.68 51.86 L32 34.27 Z" fill="#767772"/><path d="M31 26.9 Q29 31 20 29.9 Q14 27 20 24 Q28 22 31 26.9 Z" fill="#6d8f3a"/>','')
def svg(fn,cracked):
    d,o,inner,extra=fn(cracked)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 64 64"><defs>{d}<clipPath id="c"><path d="{o}"/></clipPath></defs><ellipse cx="33" cy="54" rx="27" ry="6" fill="#000" opacity="0.28"/><path d="{o}" fill="url(#g)"/><g clip-path="url(#c)">{inner}{crack(*CR) if cracked else ""}</g><path d="{o}" fill="none" stroke="{LINE}" stroke-width="1.5" stroke-linejoin="round"/><g stroke-linecap="round">{extra}</g></svg>'

OUT = pathlib.Path(__file__).resolve().parent.parent / 'kresby'
for name, fn in (('kamen_a', A), ('kamen_b', B), ('kamen_c', C), ('kamen_lezici', lambda c: B(c)[:3] + ('',))):
    (OUT / f'{name}.svg').write_text(svg(fn, False))
