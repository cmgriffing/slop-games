import json,uuid
from pathlib import Path
p=Path('outputs/gotta-prompt-them-all')
s={'city':'12f07015-0a42-504a-8d39-3f689e13ad3a','battle':'e33bc639-0a8d-5680-84f9-6add7c468c27','title':'989c6f7c-175d-5b66-9b5c-73a6fca53ce5'}
a={'city':'174c8a9d-03ca-5da0-ada0-0d1c0ea99bb1','title':'bace1940-2598-5d84-a721-952022405c44','battle':'3d4ed6cf-4d12-5f10-8563-ce74c64e3354'}
pals=['652673ed-db87-5e16-8a77-cd666d5ec58d','48156dd3-99cc-58f8-90fb-fda7fb73f2ff','c29c682c-de0f-534a-b9c7-d5631c62baaa','d616539d-9b1b-5e26-b9e4-679880237b54']
def e(c,args={},children=None):
 r={'id':str(uuid.uuid4()),'command':c,'args':args}
 if children:r['children']=children
 return r
def save(f,v):f.write_text(json.dumps(v,indent=2)+'\n')
for f in p.glob('project/scenes/*/scene.gbsres'):
 v=json.loads(f.read_text());k=next(k for k,i in s.items() if i==v['id']);v['backgroundId']=a[k];v['paletteIds']=pals;v['spritePaletteIds']=[pals[1]]
 if k=='title':v['script']=[e('EVENT_GROUP',children={'true':[e('EVENT_ACTOR_HIDE',{'actorId':'player'}),e('EVENT_TEXT_SET_ANIMATION_SPEED',{'speed':0,'speedIn':0,'speedOut':0}),e('EVENT_MENU',{'variable':'1','items':2,'option1':'NEW GAME','option2':'CONTINUE','layout':'dialogue','cancelOnB':False}),e('EVENT_SWITCH_SCENE',{'sceneId':s['city'],'x':{'type':'number','value':9},'y':{'type':'number','value':9},'direction':'up','fadeSpeed':1})]})]
 save(f,v)
f=p/'project/settings.gbsres';v=json.loads(f.read_text());v.update(startSceneId=s['title'],startX=9,startY=9);v['defaultPlayerSprites']['TOPDOWN']='96292ce9-5a2c-5123-b098-354d514b02bb';save(f,v)
print('Native scene bindings and title ready.')
