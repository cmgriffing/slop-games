from pathlib import Path
import json,shutil,zipfile,hashlib
p=Path('outputs/gotta-prompt-them-all');out=Path('outputs');(p/'tools').mkdir(exist_ok=True)
for src,name in [('work/build_game.py','author_game.py'),('work/create_art.py','author_art.py')]:
 s=Path(src).read_text()
 if name=='author_game.py':s=s.replace("P=Path('outputs/gotta-prompt-them-all')", "P=Path(__file__).resolve().parent.parent")
 else:s=s.replace("P=Path('outputs/gotta-prompt-them-all/assets')", "P=Path(__file__).resolve().parent.parent/'assets'")
 (p/'tools'/name).write_text(s)
(p/'README.txt').write_text('''GOTTA PROMPT THEM ALL - v0.1
An original Game Boy Color RPG about a freelance software engineer collecting AI models.

PLAY
Use the live preview in Codex, or load Gotta-Prompt-Them-All.gbc in a GBC emulator.
The cartridge is Color Only, 128 KB, MBC5 with battery-backed RAM.
Keyboard preview controls: arrows move; Z confirms/talks; X is B; Enter opens START.
Use on-screen handheld buttons if keyboard focus is elsewhere.
START in the city opens the Modeldex, wallet, guide and save option.

FIRST DISTRICT
Start with 180 credits and Byte. Finish the north CODE client. Recruit Muse for
free at the MODELS lab. Echo costs 60; Prism costs 120 and requires all three
client marks. Walk through the wide alleys between buildings to reach the lab,
shop and company. You can talk to NPCs from the side as well as from in front.
Three client marks and Prism unlock Launch Co's two-task company challenge.
The company badge unlocks Morgan's rival developer race in the southeast.

MODELS (fictional, game-balanced prices)
Byte  / Craft: 40 TPS; 1 credit per 100 uncovered tokens; coding and tools.
Muse  / Craft: 30 TPS; 3 credits per 100 uncovered tokens; image I/O and design.
Echo  / Wave:  50 TPS; 2 credits per 100 uncovered tokens; audio I/O,
               image input and video input. No image/video output.
Prism / Wave:  25 TPS; 5 credits per 100 uncovered tokens; all media I/O.
See the Modeldex or the battle STATS option for full numeric stats.
All non-media model stats use 1-100 internally to represent 0.1-10.0.
Media scores may be zero; input and output capabilities are separate flags.

BILLING
A prompt turn represents four seconds. Base tokens = TPS x 4.
Tier 1 costs 60 credits and covers 400 tokens per provider family per encounter.
Tier 2 costs 150 credits, or 90 to upgrade from Tier 1, and covers 900 per family.
Byte/Muse share Craft quota. Echo/Prism share Wave quota.
Quotas reset at the start of an encounter, and carry across Launch Co's tasks.
Only uncovered tokens use API billing, rounded up in 100-token blocks.
You see tokens, coverage, and the exact charge before DEPLOY. CHANGE spends
nothing. API OVERAGE is displayed prominently when a subscription runs over.
There are no real API calls, subscriptions or monetary charges.

REUSABLE SKILLS
Spec (20): +25% tokens, consistency bonus scaled by Tool Calling.
Subagents (40): +75% tokens, +40% throughput, lower consistency.
Web Search (25): +20% tokens, Knowledge bonus scaled by Tool Calling.
Design System (30): +25% tokens, Design bonus scaled by Tool Calling.
Documentation (20): +15% tokens, Coding and Consistency bonuses.
Models with Tool Calling below 6.0 incur an extra 10% skill token overhead.
Only one owned skill is selected each turn; purchased skills are unlimited.
The Documentation bonus completes the unfinished description in the brief.

TASK PROGRESS
Tasks have work goals, general difficulty, temperament and ability weights.
Matching ability is a weighted average of coding, knowledge, tools, design,
image, audio and video scores. Four-second throughput, consistency randomness,
general difficulty and temperament determine each turn's progress.
Staged integer arithmetic keeps intermediate values within signed 16-bit limits.
Current work remains until the task completes; the company then assigns its
second task. Unsupported media selections cannot consume tokens or money.
TASK INFO displays weights and separate required input/output flags.

WIN / LOSS
Each client pays credits. Repeating delivered client jobs can fund purchases.
Morgan races to 180 work with an expensive model and a 90-credit budget.
A same-turn finish is decided by lower spend. Losing pays nothing and retains
spent credits. Retreats also retain charges and discard current task work.
If a prompt turn begins with no credits and neither family has quota, the run
ends at the title. The senior engineer can offer a small emergency bug-fix
payment when your world balance is low. Winning the rival race ends this slice.

EDIT
Open project.gbsproj in GB Studio. All scenes, actors, dialogue, branches,
variables, sprites, palettes and backgrounds are native editable resources.
design/models.json and design/tasks.json record the authored balance data.
The Python tools/ scripts are optional authoring sources. author_game.py
regenerates this prototype's scripts from its model/task definitions, replacing
manual edits to the generated game resources. author_art.py uses Pillow and
regenerates its original PNG artwork. Ordinary editor use needs neither script.
Built with the installed official GB Studio CLI 4.3.2. No custom engine ejection.

VERIFICATION
A complete native PyBoy 2.7.0 playthrough recruited all four models, completed
three clients and Launch Co, lost one rival race, then won a three-turn tie using
Echo + Subagents (14 credits spent versus the rival's 90). Final balance: 769.
The exact cartridge and 24 observed checks are in playtest-report.json.
Native save confirmation was observed. Save persistence across emulator
processes, audio, browser annotation tools and physical hardware are unverified.
The browser preview is a separate official Binjgb export of the same source.

CREDITS
Original concept: cmgriffing. Original city, title, battle and character pixel art.
Baseline editable font/UI resources: ModRetro Chromatic blank-project resources.
Engine/compiler: GB Studio; browser emulator: Binjgb; native checks: PyBoy.
''')
rom=p/'build/gotta-prompt-them-all.gbc';release=out/'Gotta-Prompt-Them-All.gbc';shutil.copy2(rom,release)
report=json.loads((p/'playtest-report.json').read_text());assert hashlib.sha256(release.read_bytes()).hexdigest()==report['nativeRom']['sha256']
shots=out/'playtest-screenshots';shots.mkdir(exist_ok=True)
for i,c in enumerate(report['playtest']['checks'],1):
 for j,sample in enumerate(c.get('samples',[])):
  q=Path(sample['path']) if sample.get('path') else None
  if q and q.exists():shutil.copy2(q,shots/f'{i:02d}-{j:02d}.png')
# Keep intermediate builds and test recordings outside the reusable source ZIP.
archive=out/'Gotta-Prompt-Them-All-Source.zip'
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
 for f in sorted(p.rglob('*')):
  if f.is_file() and f.relative_to(p).parts[0] not in ('build','artifacts','save-states') and '__pycache__' not in f.parts:
   z.write(f,Path('Gotta-Prompt-Them-All')/f.relative_to(p))
with zipfile.ZipFile(archive) as z:
 assert z.testzip() is None
 assert 'Gotta-Prompt-Them-All/project.gbsproj' in z.namelist()
print('Release ROM:',release.stat().st_size,'bytes; SHA256',hashlib.sha256(release.read_bytes()).hexdigest())
print('Source ZIP:',archive.stat().st_size,'bytes; contents verified.')

if not list(shots.iterdir()):shots.rmdir()
print('Source excludes temporary builds, recordings and preview save states.')
