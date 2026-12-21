"""Original mono effects for EverBoy Direct. Rebuild with Python and NumPy."""
from pathlib import Path
import wave
import numpy as np
rng=np.random.default_rng(81)
sr=32000
def begin(length):
    global mix
    mix=np.zeros(round(sr*length))
def part(start,dur,f0,f1,vol,kind='sin',env=3,atk=.003):
    i=round(start*sr)
    t=np.arange(min(round(dur*sr),len(mix)-i))/sr
    a=2*np.pi*np.cumsum(f0*np.exp(np.log(f1/f0)*t/dur))/sr
    if kind=='noise':
        s=rng.standard_normal(len(t))*.58
    elif kind=='rumble':
        s=np.convolve(rng.standard_normal(len(t)),np.ones(17)/6,'same')
    elif kind=='square':s=np.sign(np.sin(a))*.65
    elif kind=='tri':s=np.arcsin(np.sin(a))*.64
    elif kind=='motor':s=(np.sin(a)+.35*np.sin(a*2)+.3*np.sin(a*3)+.17*np.sin(a*7))*(.64+.34*np.sin(t*84))
    else:s=np.sin(a)
    mix[i:i+len(t)]+=vol*s*np.minimum(1,t/atk)*np.minimum(1,(dur-t)/.02)*np.exp(-env*t/dur)
def emit(name):
    with wave.open('res/'+name+'.wav','wb') as w:
        w.setparams((1,2,sr,0,'NONE',''))
        y=np.tanh(mix)*.64
        w.writeframes((32767*y).astype('<i2').tobytes())
        print(name,round(abs(y).max(),3),round(np.mean(y*y)**.5,3))
def smash(t,weight):
    part(t,.34,183,37,.89*weight,'sin',4)
    part(t,.33,120,40,.57*weight,'rumble',4)
    part(t,.12,1,1,.63*weight,'noise',5,.0006)
    for j,hz in enumerate([370,687,1120,1810]):
        part(t,.19,hz,hz*.86,.14*weight,'tri',4+j*.6)
    for i in range(9):
        delay=.026+i*.032+rng.uniform(-.009,.009)
        hz=rng.uniform(1200,3650)
        part(t+delay,.045,hz,hz*.79,.14*(1-i/11),'square',4,.0005)
        part(t+delay,.023,1,1,.24*(1-i/11),'noise',4,.0005)
begin(1.80)
part(0,.18,230,55,.46,'motor')
part(.04,.24,410,1440,.16,'tri',.35)
part(.13,.28,64,305,.25,'motor',.05)
for t in [.40,1.10]:
    part(t-.125,.125,1310,152,.21,'tri',.25)
    part(t-.12,.12,1,1,.27,'noise',0,.1)
    smash(t,1 if t>.5 else .85)
    part(t+.14,.32,89,382,.24,'motor',1.05)
    part(t+.24,.32,980,2420,.11,'tri',2.3)
part(1.29,.51,99,500,.23,'motor',.15)
part(1.44,.36,548,1600,.12,'square',.42)
emit('charge')
begin(.8)
for t in [0,.40]:
    part(t,.39,105,280,.22,'motor',.6,.06)
    part(t,.14,452,826,.12,'tri')
    part(t+.22,.15,826,452,.12,'tri')
emit('hold')
begin(1.63)
part(0,.16,1000,82,.25,'motor',.1)
part(0,.16,1,1,.31,'noise',.2,.135)
smash(.16,1.38)
part(.18,.56,160,33,.55,'rumble',3)
part(.18,.54,107,33,.67,'sin',2)
part(.37,.10,395,80,.51,'square')
part(.39,.09,1,1,.4,'noise')
for i,hz in enumerate([523.25,659.25,784,1046.5,1568,2093]):
    t=.48+i*.100
    part(t,.19 if i<5 else .53,hz,hz,.19 if i<4 else .135,'square',1.95)
    part(t,.32,hz/2,hz/2,.205,'tri',2.5)
    part(t+.085,.21,hz,hz,.055,'tri',2)
emit('fit')
begin(.87)
for i,hz in enumerate([311,233,155]):
    part(.14*i,.36,hz,hz*.72,.23,'square')
    part(.14*i,.32,hz/2,hz/3,.27,'motor')
part(.32,.4,1,1,.15,'noise')
emit('jam')
begin(.13)
part(0,.085,340,72,.23,'tri')
part(.025,.086,1244,1661,.145,'square')
emit('tick')
