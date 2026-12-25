from pathlib import Path
from pyboy import PyBoy
import json, shutil, re, sys, io, itertools
from collections import deque
from PIL import Image,ImageDraw
import tempfile
R=Path(__file__).resolve().parents[1]
run=tempfile.TemporaryDirectory()
work=Path(run.name)
src=R/'build/GottaPrompt.gbc'; temp=work/'tour.gbc'
shutil.copyfile(src,temp)
gb=PyBoy(str(temp),window='null',sound_emulated=False)
gb.set_emulation_speed(0)
def wait(n):gb.tick(n,False);gb.tick(1,True)
def key(k='a',n=16,hold=2):
 gb.button_press(k);gb.tick(hold,False);gb.button_release(k);wait(n-1)
def txt(y):
 return ''.join(chr(gb.memory[0x9800+32*y+j]) for j in range(20)).strip()
def screen():return '\n'.join(txt(i) for i in range(18))
def snap(n):
 gb.screen.image.convert('RGB').save(work/(n+'.png'))
def cash():
 return int(txt(0).split('$')[-1])
def seq(s):
 for k in s:key({'v':'down','^':'up','>':'right','<':'left','s':'start'}.get(k,k),56 if k=='s' else 17)
world=['mission','soma','beach','park','japan','pier']
maps={}
for area in world:
 base=R/'project/scenes'/area
 c=json.loads((base/'scene.gbsres').read_text())['collisions']
 tiles=[]
 for a,b in re.findall(r'([0-9a-f]{2})(!|[0-9a-f]+\+)',c):tiles+=[int(a,16)]*(1 if b=='!' else int(b[:-1],16))
 assert len(tiles)==360
 actors={};triggers={};walls=set()
 for f in (base/'actors').glob('*.gbsres'):
  data=json.loads(f.read_text());x,y=data['x'],data['y'];actors[data['name']]=(x,y);walls.update([(x,y),(x+1,y)])
 for f in (base/'triggers').glob('*.gbsres'):
  t=json.loads(f.read_text());triggers[t['name']]={(x,y) for y in range(t['y'],t['y']+t['height']) for x in range(t['x'],t['x']+t['width'])}
 maps[area]=tiles,actors,triggers,walls
directions={'left':(-1,0),'right':(1,0),'up':(0,-1),'down':(0,1)}
def path(area,pos,goal):
 tiles,actors,trig,walls=maps[area]
 queue=deque([(pos,[])]);seen={pos}
 while queue:
  (x,y),keys=queue.popleft()
  for k,(dx,dy) in directions.items():
   u=x+dx;v=y+dy
   if not (0<=u<19 and 0<=v<18):continue
   if goal in actors:
    a,b=actors[goal]
    if b==v and abs(a-u)<=1:return (x,y),keys,k
   if (u,v) in seen or tiles[v*20+u] or tiles[v*20+u+1] or (u,v) in walls or (u+1,v) in walls:continue
   seen.add((u,v))
   hit=next((j for j,cells in trig.items() if (u,v) in cells or (u+1,v) in cells),None)
   if hit==goal:return (u,v),keys+[k],None
   if not hit:queue.append(((u,v),keys+[k]))
 raise ValueError((area,pos,goal))
for area,(tiles,actors,trig,walls) in maps.items():
 p=(9,9)
 for n in list(actors)+list(trig):path(area,p,n)
print('All NPCs and exits reachable from district centers',flush=True)
area='mission';pos=(9,8)
def go(name):
 global area,pos
 pos,moves,face=path(area,pos,name)
 for k,g in itertools.groupby(moves):
  n=len(list(g));key(k,10,n*8-3)
 if face:
  key(face,10);snap('in_'+name);key('a',65)
  print(name,txt(0),txt(9),flush=True)
  return
 wait(60)
 dest={'N':(3,(9,15)),'S':(-3,(9,2)),'W':(-1,(16,9)),'E':(1,(2,9))}[name]
 area=world[world.index(area)+dest[0]];pos=dest[1];snap('arrive_'+area)
def play(name,model='NANO',effort='MEDIUM',skill=False):
 go(name)
 assert 'A TAKE' in txt(17),screen()
 key()
 for turn in range(35):
  if 'SHIPPED' in txt(0):
   print('  won',turn,'calls',cash(),flush=True);snap('won_'+name);balance=cash();key('a',60);return balance
  assert 'A PICK' in txt(17),screen()
  for j in range(4):
   if any(('>' in txt(y) and model in txt(y)) for y in range(9,13)):break
   key('down')
  else:raise Exception(screen())
  key()
  for j in range(5):
   if any((txt(y).startswith(effort) and active(y)) for y in range(9,14)):break
   key('down')
  else:raise Exception(screen())
  if 'OVER API' in txt(16):snap('over')
  if 'SKILLS' in txt(17):
   key()
   if skill:key('right')
   snap('skill')
  snap('effort_'+name)
  key('a',182)
 raise Exception(screen())
def active(y):
 # Read the selected row's background color from the visible framebuffer.
 return gb.screen.image.getpixel((0,y*8))==gb.screen.image.getpixel((0,0))
def plan(g=0,pro=False):
 seq('svva'+'>'*g+('v' if pro else '')+'a');print('plan',txt(4),txt(0),flush=True);seq('b');key('b',60)
def equip(i):
 seq('sa'+'>'*i+'a');print('model',txt(3),txt(15),txt(0),flush=True);seq('b');key('b',60)
try:
 wait(150);key('start',170);key('a',140);key('a',140);key('a',50)
 cashnow=play('Luz')
 while cashnow<70:cashnow=play('Luz')
 plan()
 for _ in range(5):cashnow=play('Luz')
 equip(1)
 cashnow=play('Nico','MINI')
 go('N');cashnow=play('Ivy','MINI')
 while cashnow<155:cashnow=play('Ivy','MINI')
 go('Omar');assert 'TEAM NEEDS' in txt(9);snap('gate');key('a',60)
 equip(2);plan(1,True)
 cashnow=play('Omar','FLASH','STANDARD')
 go('S');go('E');cashnow=play('Jin','MINI');cashnow=play('Rae','MINI')
 equip(4);plan(0,True)
 go('N');cashnow=play('Sol','AUDIO','STANDARD');cashnow=play('Bea','AUDIO','STANDARD')
 while cashnow<370:cashnow=play('Sol','AUDIO','STANDARD')
 equip(0);equip(6)
 go('E');cashnow=play('Kit','OMNI','HIGH');cashnow=play('Uma','OMNI','HIGH')
 equip(1);equip(7);seq('svaab');key('b',60)
 go('S');cashnow=play('Dex','5.2','XHIGH',True);cashnow=play('Ada','5.2','XHIGH',True)
 assert (work/'over.png').exists()
 print('CHAMPION!',cashnow)
finally:
 snap('last');gb.stop(save=False)
