from PIL import Image,ImageDraw
from pathlib import Path
P=Path(__file__).resolve().parent.parent/'assets'; (P/'backgrounds').mkdir(exist_ok=True); (P/'sprites').mkdir(exist_ok=True)
C=['#071821','#306850','#86c06c','#e0f8cf']
font={}
raw='A:010/101/111/101/101 B:110/101/110/101/110 C:011/100/100/100/011 D:110/101/101/101/110 E:111/100/110/100/111 F:111/100/110/100/100 G:011/100/101/101/011 H:101/101/111/101/101 I:111/010/010/010/111 J:001/001/001/101/010 K:101/101/110/101/101 L:100/100/100/100/111 M:101/111/111/101/101 N:101/111/111/111/101 O:010/101/101/101/010 P:110/101/110/100/100 Q:010/101/101/111/011 R:110/101/110/101/101 S:011/100/010/001/110 T:111/010/010/010/010 U:101/101/101/101/111 V:101/101/101/101/010 W:101/101/111/111/101 X:101/101/010/101/101 Y:101/101/010/010/010 Z:111/001/010/100/111 0:111/101/101/101/111 1:010/110/010/010/111 2:110/001/010/100/111 3:110/001/010/001/110 4:101/101/111/001/001 5:111/100/110/001/110 6:011/100/111/101/111 7:111/001/010/010/010 8:111/101/111/101/111 9:111/101/111/001/110 .:000/000/000/000/010 -:000/000/111/000/000 /:001/001/010/100/100'
for a in raw.split(): k,v=a.split(':');font[k]=v.split('/')
def text(d,xy,s,c=0,z=1):
 x,y=xy
 for ch in s:
  for yy,row in enumerate(font.get(ch,['000']*5)):
   for xx,v in enumerate(row):
    if v=='1':d.rectangle((x+xx*z,y+yy*z,x+(xx+1)*z-1,y+(yy+1)*z-1),fill=C[c])
  x+=4*z

def make(name,bg=3):
 im=Image.new('RGB',(160,144),C[bg]);return im,ImageDraw.Draw(im)
im,d=make('city',2)
# granite sidewalk tiles
for y in range(0,144,8):
 for x in range(0,160,8):
  d.line((x,y,x+7,y),fill=C[3]);d.point((x+6,y+6),fill=C[1])
d.rectangle((0,64,159,87),fill=C[1])
for x in range(0,160,16):d.rectangle((x+3,75,x+10,76),fill=C[3])
d.rectangle((0,0,159,15),fill=C[0]);text(d,(6,5),'SOMA / PROMPT DISTRICT',3)
def building(x,y,label):
 d.rectangle((x,y,x+31,y+31),fill=C[0]);d.rectangle((x+2,y+2,x+29,y+6),fill=C[1]);text(d,(x+4,y+1),label,3)
 d.rectangle((x+2,y+9,x+29,y+29),fill=C[3])
 for xx in (x+4,x+21):
  d.rectangle((xx,y+12,xx+7,y+18),fill=C[1]);d.line((xx+3,y+12,xx+3,y+18),fill=C[0])
 d.rectangle((x+12,y+20,x+19,y+31),fill=C[1])
for x,l in [(16,'CODE'),(64,'MENU'),(112,'SOUND')]:building(x,16,l)
for x,l in [(16,'MODELS'),(64,'SUPPLY'),(112,'CORP')]:building(x,88,l)
text(d,(4,134),'A TALK',0);text(d,(55,134),'START KIT',0);text(d,(111,134),'SF 01',0)
# trees at edges
for x,y in [(144,24),(144,104),(0,112),(0,40)]:
 d.rectangle((x+5,y+8,x+7,y+15),fill=C[0]);d.ellipse((x,y,x+14,y+11),fill=C[0]);d.ellipse((x+2,y,x+12,y+8),fill=C[1])
im.save(P/'backgrounds/city.png')
im,d=make('title',3)
d.rectangle((0,0,159,15),fill=C[0]);text(d,(20,5),'A DEVELOPER RPG',3)
# hills and skyline
for x,h in [(0,18),(10,26),(24,12),(34,34),(46,22),(114,26),(129,18),(142,36),(154,20)]:
 d.rectangle((x,87-h,x+9,90),fill=C[1])
 for yy in range(90-h+3,85,6):d.rectangle((x+3,yy,x+5,yy+1),fill=C[3])
d.rectangle((26,20,112,83),fill=C[3])
text(d,(40,25),'GOTTA',0,3);text(d,(32,45),'PROMPT',0,3);text(d,(33,65),'THEM ALL',0,2)
# four collectible silicon friends
for x,kind in [(15,0),(50,1),(85,2),(120,3)]:
 d.rectangle((x,100,x+23,121),fill=C[0]);d.rectangle((x+2,102,x+21,118),fill=C[2]);d.rectangle((x+5,106,x+7,109),fill=C[0]);d.rectangle((x+16,106,x+18,109),fill=C[0]);d.line((x+7,114,x+16,114),fill=C[0]);
 for xx in range(x+3,x+22,5):d.rectangle((xx,97,xx+1,99),fill=C[0])
text(d,(26,133),'COLLECT. PROMPT. SHIP.',0)
im.save(P/'backgrounds/title.png')
im,d=make('battle',3)
d.rectangle((0,0,159,15),fill=C[0]);text(d,(8,5),'CONTRACT / TOKEN DUEL',3)
# opponent engineer and terminal at top right
for y in (22,30,38):d.line((104,y,151,y),fill=C[2])
d.ellipse((112,26,135,48),fill=C[0]);d.rectangle((116,27,132,42),fill=C[2]);d.rectangle((118,34,122,36),fill=C[0]);d.rectangle((127,34,131,36),fill=C[0]);d.rectangle((114,46,136,63),fill=C[1]);d.rectangle((104,54,146,72),fill=C[0]);d.rectangle((107,57,143,68),fill=C[2]);text(d,(114,60),'SCOPE',0)
# player model robot, lower left
d.ellipse((4,91,68,105),fill=C[2]);d.rectangle((16,68,54,94),fill=C[0]);d.rectangle((19,71,51,88),fill=C[2]);d.rectangle((24,76,28,80),fill=C[0]);d.rectangle((42,76,46,80),fill=C[0]);d.line((28,85,42,85),fill=C[0]);d.rectangle((13,78,15,88),fill=C[1]);d.rectangle((55,78,57,88),fill=C[1]);
text(d,(8,23),'CLIENT TASK',0);text(d,(8,37),'SHIP THE WORK',1);text(d,(80,87),'YOUR MODEL',0)
im.save(P/'backgrounds/battle.png')
# Deliberately authored 16x16 character frames, no scaling
G='#65ff00';S=[G,C[0],C[2],C[3]]
def person(kind=0,face=0,walk=0):
 a=Image.new('RGB',(16,16),G);q=ImageDraw.Draw(a)
 q.rectangle((4,1,11,4),fill=C[0]);q.rectangle((3,3,12,6),fill=C[0]);q.rectangle((5,4,10,8),fill=C[3]);q.point((6,6),fill=C[0]);q.point((10,6),fill=C[0])
 if kind==1:q.rectangle((5,5,11,6),fill=C[0])
 if kind==2:q.rectangle((3,1,12,3),fill=C[2])
 q.rectangle((4,9,11,13),fill=C[0]);q.rectangle((5,9,10,12),fill=C[2]);q.rectangle((2,10,3,12),fill=C[3]);q.rectangle((12,10,13,12),fill=C[3])
 q.rectangle((4,14,6,15-walk),fill=C[0]);q.rectangle((9,14-walk,11,15),fill=C[0])
 if face==1:q.rectangle((4,3,11,7),fill=C[0])
 if face==2:q.rectangle((3,4,8,7),fill=C[0]);q.rectangle((8,5,12,8),fill=C[3]);q.point((11,6),fill=C[0])
 return a
sheet=Image.new('RGB',(96,16),G)
for f in range(6):sheet.paste(person(0,f//2,f%2),(16*f,0))
sheet.save(P/'sprites/engineer.png')
for n,k in [('client',1),('mentor',2)]:
 sheet=Image.new('RGB',(48,16),G)
 for f in range(3):sheet.paste(person(k,f),(16*f,0))
 sheet.save(P/('sprites/'+n+'.png'))
print('Created 3 native backgrounds and 3 character sheets.')
