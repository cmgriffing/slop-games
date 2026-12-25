from pathlib import Path
from pyboy import PyBoy
import tempfile,shutil
from PIL import Image
with tempfile.TemporaryDirectory() as tmp:
 p=Path(tmp)/'test.gbc'
 shutil.copy(Path(__file__).resolve().parents[1]/'build/GottaPrompt.gbc',p)
 def boot():
  global gb
  gb=PyBoy(str(p),window='null',sound_emulated=False);gb.set_emulation_speed(0);gb.tick(150,True)
 def seq(s):
  for a in s.split():
   fields=a.split(':');k={'r':'right','l':'left','u':'up','d':'down','s':'start'}.get(fields[0],fields[0])
   gb.button_press(k);gb.tick(int(fields[1]),True);gb.button_release(k);gb.tick(int(fields[2]) if len(fields)>2 else 10,True)
 def snap(n):
  gb.screen.image.convert('RGB').save(Path(tmp)/(n+'.png'))
 def row(n):
  return ''.join(chr(gb.memory[0x9800+32*n+i]) for i in range(20)).strip()
 boot();snap('Title')
 seq('s:3:165 a:3:140 a:3:140 a:3:46');snap('Mission')
 seq('r:16 a:3:55');snap('Client')
 seq('a:3:22 a:3:18 d:3 d:3 a:3:146');snap('Progress')
 seq('a:3:20 a:3:135 a:3:55 l:54 u:4:80 a:3:50 a:3:76');snap('HomeSave');gb.stop()
 boot();seq('s:3:60 a:3:140 a:3:45 s:3:55')
 print('Home restart',row(0),row(4),row(5));assert '$38' in row(0) and '1' in row(5)
 seq('a:3:22');snap('Card')
 seq('r:3:22 a:3:22');assert '$10' in row(0)
 seq('b:3:24 b:3:52 r:64 a:3:63 a:3:24 a:3:23 u:3:22');assert 'BUST' in row(16)
 seq('a:3:50');assert 'BANKRUPT' in row(0);snap('Bankrupt')
 seq('a:3:140 a:3:46 s:3:58');print('Reload',row(0),row(4),row(5));assert '$38' in row(0) and '1' in row(5)
 seq('b:3:56 d:14 r:118:65 r:103 u:14:82 a:3:60 a:3:80');snap('CafeSave');gb.stop()
 boot();seq('s:3:60 a:3:145 a:3:48 s:3:62')
 print('Cafe restart',row(2),row(0));assert row(2)=='SOMA' and '$38' in row(0)
 gb.stop()

