"""Author the RPG as ordinary, editable GB Studio resources."""
import json,uuid,itertools,ast,re
from pathlib import Path
P=Path(__file__).resolve().parent.parent; NS=uuid.UUID('0247fa55-dd49-4458-9b9b-608270070fbb'); seq=itertools.count()
SC={'city':'12f07015-0a42-504a-8d39-3f689e13ad3a','battle':'e33bc639-0a8d-5680-84f9-6add7c468c27','title':'989c6f7c-175d-5b66-9b5c-73a6fca53ce5'}
V={n:str(i) for i,n in enumerate('cash menu init encounter model skill tier craft wave muse echo prism code_done image_done audio_done corp_done rival_done spec orchestration search design_system documentation progress goal rival_progress rival_budget tokens cost covered overflow spent rate family tps coding knowledge tools design image audio video consistency ability gain rng temperament difficulty perf available turns reward phase temp weights rival_spent code_w knowledge_w tools_w design_w image_w audio_w video_w image_in image_out audio_in audio_out video_in video_out req_image_in req_image_out req_audio_in req_audio_out req_video_in req_video_out badges confirm'.split())}
def uid(s):return str(uuid.uuid5(NS,s))
def e(cmd,args=None,children=None):
 d={'id':uid('event-'+str(next(seq))),'command':cmd,'args':args or {}}
 if children:d['children']=children
 return d
def flatten(x):
 out=[]
 for a in x:
  if isinstance(a,list):out+=flatten(a)
  elif a is not None:out.append(a)
 return out
def group(*x):return e('EVENT_GROUP',children={'true':flatten(x)})
def sv(n):return '$'+V[n]+'$'
def disp(n):return '$'+V[n].zfill(3)+'$'
def value(exp):
 # Typed native references preserve global variable 0; the CLI's string-expression
 # conversion strips its only digit and silently resolves a different variable.
 root=ast.parse(re.sub(r'\$(\d+)\$',r'var_\1',str(exp)).replace('&&',' and ').replace('||',' or '),mode='eval').body
 ops={ast.Add:'add',ast.Sub:'sub',ast.Mult:'mul',ast.Div:'div',ast.Mod:'mod',ast.Eq:'eq',ast.NotEq:'ne',ast.Lt:'lt',ast.LtE:'lte',ast.Gt:'gt',ast.GtE:'gte',ast.And:'and',ast.Or:'or'}
 def node(n):
  if isinstance(n,ast.Constant):return {'type':'number','value':int(n.value)}
  if isinstance(n,ast.Name):return {'type':'variable','value':n.id.removeprefix('var_')}
  if isinstance(n,ast.BinOp):return {'type':ops[type(n.op)],'valueA':node(n.left),'valueB':node(n.right)}
  if isinstance(n,ast.Compare):
   assert len(n.ops)==1
   return {'type':ops[type(n.ops[0])],'valueA':node(n.left),'valueB':node(n.comparators[0])}
  if isinstance(n,ast.BoolOp):
   out=node(n.values[0])
   for v in n.values[1:]:out={'type':ops[type(n.op)],'valueA':out,'valueB':node(v)}
   return out
  if isinstance(n,ast.UnaryOp):return {'type':'neg' if isinstance(n.op,ast.USub) else 'not','value':node(n.operand)}
  raise ValueError(ast.dump(n))
 return node(root)
def calc(n,exp):return e('EVENT_SET_VALUE',{'variable':V[n],'value':value(exp)})
def setv(n,v):return calc(n,v)
def cond(exp,yes,no=None):return e('EVENT_IF',{'condition':value(exp),'__collapseElse':False}, {'true':flatten([yes]),'false':flatten([no])})
def iff(n,op,v,yes,no=None):return cond(sv(n)+op+str(v),yes,no)
def text(*pages):return e('EVENT_TEXT',{'text':list(pages) if len(pages)>1 else pages[0],'speedIn':-3,'speedOut':-3,'textHeight':3,'minHeight':4,'maxHeight':5})
def draw(x,y,t):return None # Dynamic font tiles are shared with menus; keep the arena artwork intact.
def menu(options,var='menu',layout='menu'):
 return e('EVENT_MENU',{'variable':V[var],'items':len(options),'layout':layout,'cancelOnB':False,**{'option'+str(i+1):a for i,a in enumerate(options)}})
def label(n):return e('EVENT_DEFINE_LABEL',{'label':n})
def go(n):return e('EVENT_GOTO_LABEL',{'label':n})
def stop():return e('EVENT_STOP')
def transition(k,x=9,y=9):return e('EVENT_SWITCH_SCENE',{'sceneId':SC[k],'x':{'type':'number','value':x},'y':{'type':'number','value':y},'direction':'up','fadeSpeed':1})
def save(f,v):f.parent.mkdir(parents=True,exist_ok=True);f.write_text(json.dumps(v,indent=2)+'\n')
def rle(a):
 out=''
 for k,g in itertools.groupby(a):
  n=len(list(g));out+=f'{k:02x}'+('!' if n==1 else f'{n:x}+')
 return out
# Build from inspected native scenes; retain resource identities and unknown metadata.
scenes={}
paths={}
for f in P.glob('project/scenes/*/scene.gbsres'):
 d=json.loads(f.read_text());k=next(k for k,v in SC.items() if v==d['id']);scenes[k]=d;paths[k]=f
# Native palette grids; each cell deliberately selects one of four assigned palettes.
for name in SC:
 f=P/f'assets/backgrounds/{name if name!="city" else "city"}.png.gbsres';d=json.loads(f.read_text());grid=[0]*360
 regions={'city':[(2,2,4,4,1),(8,2,4,4,3),(14,2,4,4,2),(2,11,4,4,2),(8,11,4,4,3),(14,11,4,4,1)],'title':[(0,2,20,9,3),(1,12,8,4,2),(10,12,9,4,1)],'battle':[(13,3,6,6,1),(0,8,9,6,2)]}[name]
 for x,y,w,h,slot in regions:
  for yy in range(y,y+h):
   for xx in range(x,x+w):grid[yy*20+xx]=slot
 d['tileColors']=rle(grid);save(f,d)
# All stats are integer tenths, allowing the requested 0.1 granularity.
MODELS=[
 dict(name='BYTE',family='CRAFT',rate=1,tps=40,coding=65,knowledge=45,tools=65,design=35,image=0,audio=0,video=0,consistency=80,cap=[0,0,0,0,0,0]),
 dict(name='MUSE',family='CRAFT',rate=3,tps=30,coding=35,knowledge=60,tools=55,design=95,image=90,audio=0,video=0,consistency=75,cap=[1,1,0,0,0,0]),
 dict(name='ECHO',family='WAVE',rate=2,tps=50,coding=40,knowledge=70,tools=60,design=40,image=40,audio=90,video=40,consistency=85,cap=[1,0,1,1,1,0]),
 dict(name='PRISM',family='WAVE',rate=5,tps=25,coding=85,knowledge=85,tools=90,design=85,image=85,audio=80,video=90,consistency=90,cap=[1,1,1,1,1,1])]
TASKS=[
 dict(id=1,name='SMALL DASHBOARD',goal=130,difficulty=3,temperament=10,reward=90,w=[70,20,40,40,0,0,0],req=[0,0,0,0,0,0],intro=['FREELANCE CLIENT','Build a dashboard.\nNeeds code + design.\nReward: 90 credits.']),
 dict(id=2,name='MENU IMAGES',goal=130,difficulty=3,temperament=11,reward=120,w=[0,20,20,50,80,0,0],req=[0,1,0,0,0,0],intro=['RESTAURANT OWNER','Generate menu art.\nIMAGE OUTPUT needed.\nReward: 120 credits.']),
 dict(id=3,name='PODCAST EDIT',goal=140,difficulty=3,temperament=9,reward=140,w=[0,30,30,0,0,90,0],req=[0,0,1,1,0,0],intro=['PROJECT MANAGER','Clean a podcast.\nAUDIO IN + OUT.\nReward: 140 credits.']),
 dict(id=4,name='REVIEW FOOTAGE',goal=110,difficulty=3,temperament=10,reward=260,w=[0,40,30,0,20,0,80],req=[0,0,0,0,1,0],intro=['LAUNCH CO / TASK 1','Review our footage.\nVIDEO INPUT needed.\nThen make a trailer.']),
 dict(id=6,name='LAUNCH TRAILER',goal=150,difficulty=4,temperament=11,reward=260,w=[0,20,30,60,0,20,90],req=[0,0,0,1,0,1],intro=['LAUNCH CO / TASK 2','Make the trailer.\nVIDEO + AUDIO OUT.\nQuota carries over.']),
 dict(id=5,name='HACKATHON BUILD',goal=180,difficulty=4,temperament=10,reward=300,w=[90,40,60,30,0,0,0],req=[0,0,0,0,0,0],intro=['RIVAL DEV: MORGAN','Race to ship an app.\nTheir model is fast.\nTheir budget is 90.'])]
(P/'design').mkdir(exist_ok=True);save(P/'design/models.json',MODELS);save(P/'design/tasks.json',TASKS)
# Title: explicit new game or native cartridge save continuation.
speed=e('EVENT_TEXT_SET_ANIMATION_SPEED',{'speed':0,'speedIn':-3,'speedOut':-3,'allowFastForward':True})
new=[setv(n,0) for n in V if n not in ('menu','confirm')]+[setv('cash',180),setv('init',1),transition('city')]
scenes['title']['script']=[group(e('EVENT_ACTOR_HIDE',{'actorId':'player'}),speed,label('TITLE'),menu(['NEW GAME','CONTINUE'],layout='dialogue'),iff('menu','==',2,e('EVENT_IF_SAVED_DATA',{'saveSlot':0},{'true':[e('EVENT_LOAD_DATA',{'saveSlot':0})],'false':[text('No saved game yet.\nUse START in town\nto save your run.'),go('TITLE')]})),new)]
# Start kit, available only during city exploration.
def modelcard(m):
 def fmt(n):return f"{m[n]/10:.1f}"
 caps=['NO MEDIA I/O','IMAGE IN + OUT','AUDIO I/O, IMG IN\nVIDEO INPUT ONLY','ALL MEDIA IN + OUT'][MODELS.index(m)]
 return text(m['name']+' / '+m['family']+'\n'+str(m['tps'])+' TPS / '+str(m['rate'])+' per 100T\nCONSISTENCY '+fmt('consistency'), 'CODE '+fmt('coding')+' KNOW '+fmt('knowledge')+'\nTOOL '+fmt('tools')+' DESIGN '+fmt('design'), 'IMAGE '+fmt('image')+' AUDIO '+fmt('audio')+'\nVIDEO '+fmt('video')+'\n'+caps)
roster=[text('MODELDEX / PARTY'),modelcard(MODELS[0])]+[iff(flag,'==',1,modelcard(m)) for flag,m in zip(['muse','echo','prism'],MODELS[1:])]

helptext=text('D-PAD: move\nA: talk / confirm\nSTART: kit + save','North: 3 clients.\nSouth: Models,\nSupply, Launch Co.','First: CODE client.\nThen recruit MUSE\nfrom MODELS lab.','ECHO handles audio.\nPRISM handles video.\nBuy them at MODELS.','Bills use fictional\ngame credits and\n100-token blocks.')
kit=[menu(['MODELDEX','WALLET','GUIDE','SAVE','CLOSE']),iff('menu','==',1,roster),iff('menu','==',2,text('CREDITS: '+disp('cash')+'\nSUB TIER: '+disp('tier')+'\nBADGES: '+disp('badges'))),iff('menu','==',3,helptext),iff('menu','==',4,e('EVENT_SAVE_DATA',{'saveSlot':0},{'true':[text('Saved your run.')],'load':[text('Welcome back!')]}))]
scenes['city']['script']=[group(e('EVENT_ACTOR_SHOW',{'actorId':'player'}),speed,e('EVENT_SET_INPUT_SCRIPT',{'input':['start'],'override':True},{'true':kit}),iff('init','==',1,[text('SOMA / PROMPT CITY','You are a freelance\nsoftware engineer.\nYour budget: 180.','BYTE joined you!\nMeet the CODE client\non the north side.','Recruit models.\nEarn 3 client marks.\nBeat Launch Co.','Then challenge the\nrival dev in the\nsoutheast plaza.'),setv('init',2)]))]
# Explicit map collision: perimeter, building facades, and trees.
grid=[0]*360
for y in range(18):
 for x in range(20):
  if y<=1 or y>=17 or x in (0,19):grid[y*20+x]=15
for x,y,w,h in [(2,2,4,4),(8,2,4,4),(14,2,4,4),(2,11,4,3),(8,11,4,3),(14,11,4,3),(18,3,1,3),(18,13,1,2)]:
 for yy in range(y,y+h):
  for xx in range(x,x+w):grid[yy*20+xx]=15
scenes['city']['collisions']=rle(grid)
# NPC native actor resources.
actors=[]
def actor(key,name,x,y,script,mentor=False):
 d={'_resourceType':'actor','id':uid('actor-'+key),'_index':len(actors),'name':name,'symbol':'actor_'+key,'x':x,'y':y,'coordinateType':'tiles','direction':'down','spriteSheetId':'36a842f6-4a2e-5f67-b576-903f841f3bd6' if mentor else 'a5cde93f-da2d-5bde-8b83-0473e7b3a4fb','paletteId':'','frame':0,'moveSpeed':1,'animSpeed':15,'isPinned':False,'persistent':False,'collisionGroup':'','script':[group(script)],'startScript':[],'updateScript':[],'hit1Script':[],'hit2Script':[],'hit3Script':[]}
 save(P/f'project/scenes/start/actors/{key}.gbsres',d);actors.append(d)
def start_contract(n,flag,description,require=None):
 return flatten([text(description),require,iff(flag,'==',1,text('Contract delivered.\nRepeat work pays\nthe same reward.')),menu(['TAKE JOB','LATER']),iff('menu','==',1,[setv('encounter',n),transition('battle')])])
actor('code_client','Freelance Client',3,6,start_contract(1,'code_done','Build a dashboard?\nCODE + DESIGN.\nReward: 90 credits.'))
actor('menu_client','Restaurant Owner',9,6,start_contract(2,'image_done','Need new menu art.\nIMAGE OUTPUT.\nReward: 120 credits.',cond(sv('muse')+'==0 && '+sv('prism')+'==0',[text('You need an IMAGE\nOUTPUT model. Recruit\nMUSE at MODELS.'),stop()])))
actor('audio_pm','Project Manager',15,6,start_contract(3,'audio_done','Clean our podcast.\nAUDIO IN + OUT.\nReward: 140 credits.',cond(sv('echo')+'==0 && '+sv('prism')+'==0',[text('You need AUDIO\nINPUT and OUTPUT.\nTry ECHO at MODELS.'),stop()])))
# Purchases are permanent and only debit when both unlocked and affordable.
def buy(flag,price,success,need=None):
 return flatten([need,iff(flag,'==',1,[text('You already own it.'),stop()]),iff('cash','<',price,[text('Not enough credits.\nTake a client job!'),stop()]),calc('cash',sv('cash')+'-'+str(price)),setv(flag,1),text(success)])
lab=[text('MODEL LAB\nFind your next\nparty member.'),menu(['MUSE FREE','ECHO 60','PRISM 120','MODELDEX','LEAVE']),iff('menu','==',1,buy('muse',0,'MUSE joined you!\nImage input/output\nand excellent design.',iff('code_done','==',0,[text('Finish the CODE\nclient first. MUSE\nwill join for free.'),stop()]))),iff('menu','==',2,buy('echo',60,'ECHO joined you!\nAudio in/out and\nvideo input.')),iff('menu','==',3,buy('prism',120,'PRISM joined you!\nAll media in/out.\nPremium API rate.',cond(sv('code_done')+'+'+sv('image_done')+'+'+sv('audio_done')+'<3',[text('PRISM needs all\n3 client marks\nbefore joining.'),stop()]))),iff('menu','==',4,roster)]
actor('model_lab','Model Recruiter',3,14,lab,True)
def tierbuy(tier,price):
 return [iff('tier','>=',tier,[text('You own that tier\nor a better one.'),stop()]),setv('temp',price),iff('tier','==',1,setv('temp',90)) if tier==2 else None,cond(sv('cash')+'<'+sv('temp'),[text('Not enough credits.'),stop()]),calc('cash',sv('cash')+'-'+sv('temp')),setv('tier',tier),text('Subscription ready!\nQuota resets for\neach new encounter.','Craft and Wave each\nget '+('400' if tier==1 else '900')+' tokens.\nOverflow uses API.')]
shop=[text('SUPPLY / CREDITS\nBalance: '+disp('cash'),'Permanent skills.\nT1: 400T per family\nT2: 900T per family.'),menu(['T1 60','T2 150','SPEC 20','SWARM 40','SEARCH 25','DESIGN 30','DOCS 20','LEAVE']),iff('menu','==',1,tierbuy(1,60)),iff('menu','==',2,tierbuy(2,150)),iff('menu','==',3,buy('spec',20,'SPEC skill learned.\nMore tokens, better\nconsistency.')),iff('menu','==',4,buy('orchestration',40,'SUBAGENTS learned.\nMore cost and speed,\nless consistency.')),iff('menu','==',5,buy('search',25,'WEB SEARCH learned.\nMore tokens, better\nknowledge.')),iff('menu','==',6,buy('design_system',30,'DESIGN SYSTEM ready.\nMore tokens, better\ndesign.')),iff('menu','==',7,buy('documentation',20,'DOCS learned.\nMore tokens, better\ncode + consistency.'))]
actor('supply','Subscription and Skill Shop',9,14,shop,True)
company=[text('LAUNCH CO\nTwo tasks. One quota.\nReward: 260 credits.'),cond(sv('code_done')+'+'+sv('image_done')+'+'+sv('audio_done')+'<3',[text('Entry needs all\n3 client marks.\nVisit the north row.'),stop()]),iff('prism','==',0,[text('Second task needs\nVIDEO + AUDIO OUTPUT.\nRecruit PRISM first.'),stop()]),menu(['ENTER','LATER']),iff('menu','==',1,[setv('encounter',4),transition('battle')])]
actor('launch_co','Launch Co Gatekeeper',15,14,company)
mentor=[text('Hi, fellow dev!\nEach prompt turn\nis four seconds.','Tasks keep progress.\nUse strong matching\nstats to ship faster.','Skills use Tool\nCalling to improve\ntheir bonus.','Subscription quotas\nare shared by each\nprovider family.','Over quota? You see\nthe exact API bill\nbefore confirming.'),iff('cash','<',20,[text('Emergency bug fix!\nYou earn 30 credits\nto get back to work.'),calc('cash',sv('cash')+'+30')])]
actor('mentor','Senior Engineer',3,16,mentor,True)
rival=[iff('rival_done','==',1,[text('HACKATHON CHAMPION!\nYou shipped faster\nand kept costs down.'),stop()]),text('MORGAN / RIVAL DEV\nI have a powerful\nmodel and 90 credits.'),iff('corp_done','==',0,[text('Earn the LAUNCH CO\nbadge first. Then\nwe can race to ship.'),stop()]),menu(['BATTLE','LATER']),iff('menu','==',1,[setv('encounter',5),transition('battle')])]
actor('rival_dev','Morgan Rival Developer',15,16,rival)
# Contract scene: one native event script, no custom engine or external runtime.
capnames=['image_in','image_out','audio_in','audio_out','video_in','video_out'];reqnames=['req_'+n for n in capnames];wnames=['code_w','knowledge_w','tools_w','design_w','image_w','audio_w','video_w'];snames=['coding','knowledge','tools','design','image','audio','video']
def task_events(t):
 return flatten([[setv(n,v) for n,v in [('goal',t['goal']),('difficulty',t['difficulty']),('temperament',t['temperament']),('reward',t['reward'])]], [setv(n,v) for n,v in zip(wnames,t['w'])],[setv(n,v) for n,v in zip(reqnames,t['req'])],setv('weights',sum(t['w'])),draw(1,3,t['name'].ljust(18)),text(*t['intro'])])
b=[e('EVENT_ACTOR_HIDE',{'actorId':'player'}),e('EVENT_REMOVE_INPUT_SCRIPT',{'input':['start']}),speed,setv('progress',0),setv('spent',0),setv('turns',0),setv('phase',0),setv('rival_progress',0),setv('rival_budget',90),setv('rival_spent',0),setv('craft',0),setv('wave',0),iff('tier','==',1,[setv('craft',400),setv('wave',400)]),iff('tier','==',2,[setv('craft',900),setv('wave',900)]),label('CONFIG')]
for t in TASKS:
 exp=(sv('encounter')+'==4 && '+sv('phase')+'==1') if t['id']==6 else sv('encounter')+'=='+str(t['id'])
 if t['id']==4:exp+=' && '+sv('phase')+'==0'
 b+=[cond(exp,task_events(t))]
b += [label('TURN'),cond(sv('cash')+'<=0 && '+sv('craft')+'<=0 && '+sv('wave')+'<=0',[text('BUDGET EXHAUSTED!\nYour freelance run\nhas ended.'),transition('title')]),text('WORK '+disp('progress')+'/'+disp('goal')+'\nCREDITS '+disp('cash')+'\nPROMPT TURN '+disp('turns')),draw(1,5,'WORK '+disp('progress')+'/'+disp('goal')+'     '),draw(1,7,'CREDITS '+disp('cash')+'     '),iff('encounter','==',5,[draw(1,9,'RIVAL '+disp('rival_progress')+'/'+disp('goal')+'    '),draw(10,10,'BUDGET '+disp('rival_budget')+'  ')]),menu(['PROMPT','TASK INFO','RETREAT']),iff('menu','==',2,[text('WORK: '+disp('progress')+'/'+disp('goal')+'\nTOKENS SPENT: '+disp('spent')+'\nTURNS: '+disp('turns')),text('DIFFICULTY: '+disp('difficulty')+'\nTEMPERAMENT: '+disp('temperament')+'\nReward: '+disp('reward')),text('CODE '+disp('code_w')+' KNOW '+disp('knowledge_w')+'\nTOOL '+disp('tools_w')+' DESIGN '+disp('design_w')),text('IMAGE '+disp('image_w')+' AUDIO '+disp('audio_w')+'\nVIDEO '+disp('video_w')+'\nWeights in tenths.'),text('REQUIRED I/O FLAGS\nIMAGE '+disp('req_image_in')+'/'+disp('req_image_out')+'\nAUDIO '+disp('req_audio_in')+'/'+disp('req_audio_out')),text('VIDEO I/O '+disp('req_video_in')+'/'+disp('req_video_out')+'\n1 = required\n0 = optional'),go('TURN')]),iff('menu','==',3,[menu(['RETREAT','STAY']),iff('menu','==',1,[text('You left the job.\nSpent credits stay\nspent. No reward.'),transition('city')]),go('TURN')]),label('MODEL'),menu(['BYTE','MUSE','ECHO','PRISM','BACK','STATS'],var='model'),iff('model','==',5,go('TURN')),iff('model','==',6,[roster,go('MODEL')])]
for i,m in enumerate(MODELS,1):
 stats=[setv(n,m[n]) for n in ['tps','coding','knowledge','tools','design','image','audio','video','consistency','rate']]+[setv('family',1 if m['family']=='CRAFT' else 2)]+[setv(n,v) for n,v in zip(capnames,m['cap'])]
 if i>1:stats=[iff(['','muse','echo','prism'][i-1],'==',0,[text('That model has not\njoined your party.\nVisit MODELS in town.'),go('MODEL')])]+stats
 stats+=[draw(10,11,m['name'].ljust(8))]
 b+=[iff('model','==',i,stats)]
unsupported=' || '.join('('+sv(r)+'>'+sv(c)+')' for r,c in zip(reqnames,capnames))
b+=[cond(unsupported,[text('UNSUPPORTED MEDIA!\nPick a model with\nthe needed IN / OUT.'),go('MODEL')]),menu(['NONE','SPEC','SUBAGENTS','SEARCH','DESIGN','DOCS','BACK'],var='skill'),iff('skill','==',7,go('MODEL')),calc('perf',sv('tps')+'*4'),calc('tokens',sv('perf'))]
for n,flag in [(2,'spec'),(3,'orchestration'),(4,'search'),(5,'design_system'),(6,'documentation')]:
 b+=[iff('skill','==',n,iff(flag,'==',0,[text('Buy this reusable\nskill from SUPPLY\nbefore using it.'),go('MODEL')]))]
b+=[iff('skill','==',2,[calc('tokens',sv('tokens')+'*125/100'),calc('consistency',sv('consistency')+'+'+sv('tools')+'/4')]),iff('skill','==',3,[calc('tokens','('+sv('tokens')+'/4)*7'),calc('perf',sv('perf')+'*140/100'),calc('consistency',sv('consistency')+'-40+'+sv('tools')+'/3')]),iff('skill','==',4,[calc('tokens',sv('tokens')+'*120/100'),calc('knowledge',sv('knowledge')+'+('+sv('knowledge')+'*'+sv('tools')+'/200)')]),iff('skill','==',5,[calc('tokens',sv('tokens')+'*125/100'),calc('design',sv('design')+'+('+sv('design')+'*'+sv('tools')+'/200)')]),iff('skill','==',6,[calc('tokens',sv('tokens')+'*115/100'),calc('coding',sv('coding')+'+('+sv('coding')+'*'+sv('tools')+'/400)'),calc('consistency',sv('consistency')+'+'+sv('tools')+'/6')]),cond(sv('skill')+'>1 && '+sv('tools')+'<60',calc('tokens','('+sv('tokens')+'/10)*11'))]
for n in snames+['consistency']:b+=[iff(n,'>',100,setv(n,100))]
b+=[setv('available',0),iff('family','==',1,calc('available',sv('craft'))),iff('family','==',2,calc('available',sv('wave'))),calc('covered',sv('tokens')),cond(sv('covered')+'>'+sv('available'),calc('covered',sv('available'))),calc('overflow',sv('tokens')+'-'+sv('covered')),calc('cost','(('+sv('overflow')+'+99)/100)*'+sv('rate')),iff('family','==',1,text('CRAFT QUOTE\nTOKENS: '+disp('tokens')+'\nCOVERED: '+disp('covered')),text('WAVE QUOTE\nTOKENS: '+disp('tokens')+'\nCOVERED: '+disp('covered'))),cond(sv('overflow')+'>0 && '+sv('tier')+'>0',text('!!! API OVERAGE !!!\nAPI TOKENS: '+disp('overflow')+'\nAPI BILL: '+disp('cost')),text('API BILL: '+disp('cost')+'\nBALANCE: '+disp('cash')+'\nNo charge until YES.')),cond(sv('cash')+'<'+sv('cost'),[text('Cannot afford this.\nChoose a cheaper or\ncovered model.'),go('TURN')]),menu(['DEPLOY','CHANGE','RETREAT'],var='confirm'),iff('confirm','==',2,go('TURN')),iff('confirm','==',3,transition('city')),calc('cash',sv('cash')+'-'+sv('cost')),calc('spent',sv('spent')+'+'+sv('cost')),iff('family','==',1,calc('craft',sv('craft')+'-'+sv('covered'))),iff('family','==',2,calc('wave',sv('wave')+'-'+sv('covered'))),calc('turns',sv('turns')+'+1')]
# Use staged integer operations to remain within Game Boy's signed 16-bit range.
b+=[setv('ability',0)]
for stat,weight in zip(snames,wnames):b+=[calc('ability',sv('ability')+'+('+sv(stat)+'*'+sv(weight)+'/10)')]
b+=[calc('ability',sv('ability')+'*10/'+sv('weights')),calc('gain','(('+sv('ability')+'/5)*('+sv('perf')+'/10))/'+sv('difficulty')),e('EVENT_VARIABLE_MATH',{'vectorX':V['rng'],'operation':'set','other':'rnd','minValue':0,'maxValue':20}),calc('rng',sv('rng')+'+50+'+sv('consistency')+'/2'),calc('gain',sv('gain')+'*'+sv('rng')+'/100'),calc('gain',sv('gain')+'*10/'+sv('temperament')),iff('gain','<',1,setv('gain',1)),calc('progress',sv('progress')+'+'+sv('gain')),cond(sv('progress')+'>'+sv('goal'),calc('progress',sv('goal'))),iff('encounter','==',5,iff('rival_budget','>=',30,[calc('rival_budget',sv('rival_budget')+'-30'),calc('rival_spent',sv('rival_spent')+'+30'),e('EVENT_VARIABLE_MATH',{'vectorX':V['temp'],'operation':'set','other':'rnd','minValue':50,'maxValue':70}),calc('rival_progress',sv('rival_progress')+'+'+sv('temp')),cond(sv('rival_progress')+'>'+sv('goal'),calc('rival_progress',sv('goal')))])),text('PROMPT EXECUTED!\nWORK +'+disp('gain')+'\nTOTAL '+disp('progress')+'/'+disp('goal')),iff('encounter','==',5,[text('RIVAL WORK: '+disp('rival_progress')+'\nRIVAL CASH: '+disp('rival_budget')+'\nYOUR SPEND: '+disp('spent')),iff('rival_budget','==',0,text('Rival hit the cap!\nTheir API budget\nis now exhausted.'))]),cond(sv('progress')+'>='+sv('goal'),go('TASK_DONE')),cond(sv('encounter')+'==5 && '+sv('rival_progress')+'>='+sv('goal'),go('LOSE')),go('TURN'),label('TASK_DONE'),cond(sv('encounter')+'==4 && '+sv('phase')+'==0',[text('Footage reviewed!\nOne more task. Your\nremaining quota stays.'),setv('phase',1),setv('progress',0),go('CONFIG')]),cond(sv('encounter')+'==5 && '+sv('rival_progress')+'>='+sv('goal')+' && '+sv('spent')+'>'+sv('rival_spent'),go('LOSE'))]
for encounter,flag in [(1,'code_done'),(2,'image_done'),(3,'audio_done'),(4,'corp_done'),(5,'rival_done')]:b+=[iff('encounter','==',encounter,[iff(flag,'==',0,calc('badges',sv('badges')+'+1')),setv(flag,1)])]
b+=[calc('cash',sv('cash')+'+'+sv('reward')),iff('cash','>',30000,setv('cash',30000)),text('CONTRACT COMPLETE!\nPAYMENT: '+disp('reward')+'\nBALANCE: '+disp('cash')),iff('encounter','==',1,text('First client mark!\nMUSE is waiting at\nthe MODELS lab.')),iff('encounter','==',4,text('LAUNCH CO BADGE!\nMorgan awaits in\nthe southeast plaza.')),iff('encounter','==',5,text('HACKATHON CHAMPION!\nYou collected models\nand shipped the app!','GOTTA PROMPT\nTHEM ALL\nThanks for playing!')),transition('city'),label('LOSE'),text('RIVAL SHIPPED FIRST!\nNo payment. Your\nspent credits remain.','Try a faster model\nor SUBAGENTS skill.\nA cheaper tie wins.'),transition('city')]
scenes['battle']['script']=[group(b)];scenes['battle']['collisions']=rle([15]*360);scenes['title']['collisions']=rle([15]*360)
# Keep all preexisting scene fields; replace only this game's newly authored scripts.
def distinct_ids(events,owner):
 for ev in events:
  ev['id']=uid(owner+'/'+ev['id'])
  for key,child in ev.get('children',{}).items():distinct_ids(child,owner+'/'+ev['id']+'/'+key)
for f in (P/'project/scenes').glob('*/actors/*.gbsres'):
 d=json.loads(f.read_text());distinct_ids(d['script'],d['id']);save(f,d)
for k,d in scenes.items():
 d['script']=[a for a in d['script'] if a is not None];distinct_ids(d['script'],d['id']);save(paths[k],d)
f=P/'project/variables.gbsres';d=json.loads(f.read_text());d['variables']=[{'id':i,'name':n.replace('_',' ').title(),'symbol':'var_'+n} for n,i in V.items()];save(f,d)
f=P/'project/settings.gbsres';d=json.loads(f.read_text());d.update(startSceneId=SC['title'],startX=9,startY=9,compilerPreset=50000);save(f,d)
save(P/'design/variables.json',V)
print('Authored 3 scenes,',len(actors),'NPCs,',len(V),'variables,',next(seq),'native events.')
