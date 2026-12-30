"""Snímky ohně pro přesun jednotky (návrh E1): art/ohen_presun.png, 6×3 snímky po 220×260."""
import pathlib
import numpy as np
from PIL import Image

import math

def vnoise(x,y,seed):
    r=np.random.RandomState(seed).rand(64,64)
    xi=np.floor(x).astype(int); yi=np.floor(y).astype(int); fx_=x-xi; fy_=y-yi
    fx_=fx_*fx_*(3-2*fx_); fy_=fy_*fy_*(3-2*fy_)
    a=r[yi%64,xi%64]; b=r[yi%64,(xi+1)%64]; c=r[(yi+1)%64,xi%64]; d=r[(yi+1)%64,(xi+1)%64]
    return (a*(1-fx_)+b*fx_)*(1-fy_)+(c*(1-fx_)+d*fx_)*fy_
def smooth(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def field(u,t):
    """hustota plamene 0..1 v okne 110x130, pata plamene dole"""
    W,H=110*2,130*2
    yy,xx=np.mgrid[0:H,0:W]/2.0
    up=(108-yy)/88.0
    warp=(vnoise(xx/17,yy/17+t*9,1)-0.5)*26*np.clip(up,0,1)
    n=vnoise((xx+warp)/11,yy/15+t*13,2)*0.65+vnoise((xx+warp)/5.5,yy/8+t*21,3)*0.35
    grow=min(1,u/0.2)*(1-smooth(0.65,1.0,u))
    wid=34*np.clip(1-np.clip(up,0,1)*0.75,0.05,1)*(0.6+0.4*grow)
    shape=np.clip(1-((xx-55+warp)/wid)**2,0,1)*smooth(-0.22,0.05,up)*np.clip(1-up/(0.25+1.0*grow),0,1)
    return np.clip(shape*np.clip(2.6*n-0.55,0,2)*(0.45+0.75*grow),0,1)

STOPS = [(0,(120,20,5,0)),(0.12,(160,30,8,0)),(0.22,(200,45,10,190)),(0.38,(245,100,15,240)),(0.55,(255,165,35,250)),(0.78,(255,215,80,255)),(1,(255,242,180,255))]
sheet = Image.new('RGBA', (6 * 220, 3 * 260), (0, 0, 0, 0))
for i in range(18):
    v = field(i * 0.05 / 0.85, 0.5 + i * 0.05)
    rgba = np.stack([np.interp(v, [a for a, _ in STOPS], [c[k] for _, c in STOPS]) for k in range(4)], -1)
    sheet.paste(Image.fromarray(rgba.astype(np.uint8), 'RGBA'), (i % 6 * 220, i // 6 * 260))
sheet.save(pathlib.Path(__file__).resolve().parent.parent / 'art' / 'ohen_presun.png')
