p='work/build_game.py'
s=open(p).read()
labels={'ACCEPT JOB':'TAKE JOB','RECRUIT MUSE':'MUSE FREE','SUB T1 - 60':'T1 60','SUB T2 - 150':'T2 150','SUBAGENTS - 40':'SWARM 40','SPEC - 20':'SPEC 20','SEARCH - 25':'SEARCH 25','DESIGN - 30':'DESIGN 30','DOCS - 20':'DOCS 20','ENTER COMPANY':'ENTER','CHALLENGE RIVAL':'BATTLE','NO SKILL':'NONE','DESIGN SYSTEM\'':'DESIGN\'','WEB SEARCH\'':'SEARCH\'','DOCUMENTATION\'':'DOCS\'','DEPLOY - YES':'DEPLOY','CHANGE TURN':'CHANGE','KEEP WORKING':'STAY'}
for a,b in labels.items():s=s.replace(a,b)
s=s.replace("roster=[text('MODELDEX / PARTY'", "roster=[text('MODELDEX / PARTY'")
start=s.index('roster=[text(');end=s.index('\nhelptext=',start)
s=s[:start]+'''def modelcard(m):
 def fmt(n):return f"{m[n]/10:.1f}"
 caps=['NO MEDIA I/O','IMAGE IN + OUT','AUDIO I/O, IMG IN\\nVIDEO INPUT ONLY','ALL MEDIA IN + OUT'][MODELS.index(m)]
 return text(m['name']+' / '+m['family']+'\\n'+str(m['tps'])+' TPS / '+str(m['rate'])+' per 100T\\nCONSISTENCY '+fmt('consistency'), 'CODE '+fmt('coding')+' KNOW '+fmt('knowledge')+'\\nTOOL '+fmt('tools')+' DESIGN '+fmt('design'), 'IMAGE '+fmt('image')+' AUDIO '+fmt('audio')+'\\nVIDEO '+fmt('video')+'\\n'+caps)
roster=[text('MODELDEX / PARTY'),modelcard(MODELS[0])]+[iff(flag,'==',1,modelcard(m)) for flag,m in zip(['muse','echo','prism'],MODELS[1:])]
'''+s[end:]
s=s.replace("label('TURN'),draw", "label('TURN'),text('WORK '+disp('progress')+'/'+disp('goal')+'\\nCREDITS '+disp('cash')+'\\nPROMPT TURN '+disp('turns')),draw")
s=s.replace("menu(['BYTE','MUSE','ECHO','PRISM','BACK'],var='model'),iff('model','==',5,go('TURN'))", "menu(['BYTE','MUSE','ECHO','PRISM','BACK','STATS'],var='model'),iff('model','==',5,go('TURN')),iff('model','==',6,[roster,go('MODEL')])")
# Show exact task weights and direction requirements on request.
needle="text('DIFFICULTY: '+disp('difficulty')+'\\nTEMPERAMENT: '+disp('temperament')+'\\nReward: '+disp('reward')),go('TURN')"
replacement="text('DIFFICULTY: '+disp('difficulty')+'\\nTEMPERAMENT: '+disp('temperament')+'\\nReward: '+disp('reward')),text('CODE '+disp('code_w')+' KNOW '+disp('knowledge_w')+'\\nTOOL '+disp('tools_w')+' DESIGN '+disp('design_w')),text('IMAGE '+disp('image_w')+' AUDIO '+disp('audio_w')+'\\nVIDEO '+disp('video_w')+'\\nWeights in tenths.'),text('REQUIRED I/O FLAGS\\nIMAGE '+disp('req_image_in')+'/'+disp('req_image_out')+'\\nAUDIO '+disp('req_audio_in')+'/'+disp('req_audio_out')),text('VIDEO I/O '+disp('req_video_in')+'/'+disp('req_video_out')+'\\n1 = required\\n0 = optional'),go('TURN')"
assert needle in s;s=s.replace(needle,replacement)
# Random rival throughput permits an expensive fast model to miss the finish before its budget expires.
s=s.replace("calc('rival_progress',sv('rival_progress')+'+65')", "e('EVENT_VARIABLE_MATH',{'vectorX':V['temp'],'operation':'set','other':'rnd','minValue':50,'maxValue':70}),calc('rival_progress',sv('rival_progress')+'+'+sv('temp'))")
# A run ends only when there is neither currency nor subscription coverage.
s=s.replace("label('TURN'),text", "label('TURN'),cond("+"sv('cash')+'<=0 && '+sv('craft')+'<=0 && '+sv('wave')+'<=0'"+",[text('BUDGET EXHAUSTED!\\nYour freelance run\\nhas ended.'),transition('title')]),text")
s=s.replace("calc('cash',sv('cash')+'+'+sv('reward')),text", "calc('cash',sv('cash')+'+'+sv('reward')),iff('cash','>',30000,setv('cash',30000)),text")
# Assert menu widths and avoid no-op placeholders reaching native resources.
s=s.replace("for k,d in scenes.items():save(paths[k],d)","for k,d in scenes.items():\n d['script']=[a for a in d['script'] if a is not None];save(paths[k],d)")
open(p,'w').write(s)
print('Patched menu labels, HUD, model stats, task cards, and end conditions.')
