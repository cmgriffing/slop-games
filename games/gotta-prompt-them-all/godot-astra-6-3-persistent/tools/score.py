"""Render the original score with Python, NumPy and FFmpeg. Runtime needs only the Oggs."""
import math
import subprocess
import sys
from pathlib import Path

import numpy as np

RATE = 32000
TAU = math.tau
OUT = Path(__file__).resolve().parents[1] / "assets/audio"
# Chord roots use semitones relative to the key centre, melodies use eighth notes.
# Four pairs of phrases form a statement, reply, instrumental bridge and reprise.
VOICINGS = {
    "maj": (0, 4, 7, 11, 14), "min": (0, 3, 7, 10, 14),
    "dom": (0, 4, 7, 10, 14), "six": (0, 4, 7, 9, 14),
    "sus": (0, 5, 7, 10, 14), "alt": (0, 4, 7, 10, 13),
    "dim": (0, 3, 6, 10, 13), "add": (0, 4, 7, 12, 14)
}
SCORES = {
    "home": (94, 62, .12, "bell", [
        (5,"maj"),(4,"min"),(2,"min"),(7,"dom"),(0,"six"),(9,"min"),(2,"min"),(7,"sus")], [
        ". 7 9 - 12 16 - 14", "11 - - 7 4 - 2 4", "5 9 - 12 - 9 7 -", "2 - 4 5 7 - - .",
        "4 7 9 - 11 14 - 12", "9 - 4 . 7 - 9 11", "12 14 - 9 - 5 7 9", "7 - - 2 4 5 7 ."]),
    "hill": (109, 60, .17, "reed", [
        (0,"maj"),(9,"min"),(2,"min"),(7,"dom"),(4,"min"),(9,"dom"),(2,"min"),(7,"sus")], [
        "12 . 9 7 4 - . 7", "9 11 12 . 16 14 12 -", ". 9 12 - 14 12 7 5", "7 - 2 . 5 . 7 9",
        "11 - 7 4 . 11 14 16", "13 9 - . 9 13 16 19", "17 - 14 12 . 9 7 5", "7 - . 14 12 9 7 ."]),
    "market": (117, 65, .07, "pluck", [
        (2,"min"),(5,"six"),(0,"maj"),(7,"sus"),(9,"min"),(4,"min"),(5,"maj"),(7,"dom")], [
        "9 12 . 14 9 - 5 7", "9 . 5 7 12 9 5 -", "4 7 . 9 12 14 12 9", "7 - . . 2 7 9 7",
        "4 9 12 - 16 12 . 9", "11 7 4 2 . 4 7 9", "12 - 9 12 16 . 14 12", "14 7 - 9 7 . 2 ."]),
    "park": (74, 61, .05, "flute", [
        (5,"maj"),(7,"six"),(4,"min"),(9,"min"),(5,"maj"),(4,"min"),(2,"min"),(0,"add")], [
        "12 - - . 7 9 12 16", "14 - - - 11 - 7 .", ". 4 7 - 11 9 7 -", "4 - . 2 4 - - .",
        "5 - 9 12 16 - 17 -", "14 - . 11 7 - 9 11", "9 - 5 4 2 - - 7", "4 - - . 2 4 7 -"]),
    "bay": (88, 63, .14, "flute", [
        (0,"six"),(4,"alt"),(9,"min"),(7,"sus"),(5,"maj"),(2,"min"),(7,"dom"),(0,"maj")], [
        "7 - 9 11 12 - - .", "8 11 . 14 16 14 - 11", "12 . 11 9 4 - 7 9", "7 - . . 2 - 4 7",
        "9 - 5 . 9 12 16 19", "17 14 9 - . 12 9 .", "7 . 5 4 2 - 5 7", "4 - - . 7 9 7 ."]),
    "night": (112, 58, .0, "bell", [
        (9,"min"),(4,"min"),(5,"maj"),(2,"min"),(9,"min"),(7,"six"),(5,"maj"),(4,"alt")], [
        ". 9 12 16 - 14 12 -", ". 7 11 14 - - 7 .", "5 9 12 16 . 14 - 12", "9 . . 7 5 4 2 .",
        "9 - . 16 12 - 14 16", "19 - 14 . 11 7 . 11", "12 - 9 7 . 4 5 7", "8 11 . 14 8 - 4 ."]),
    "duel": (136, 62, .04, "lead", [
        (9,"min"),(5,"maj"),(2,"min"),(7,"dom"),(9,"min"),(4,"min"),(5,"maj"),(4,"alt")], [
        "9 . 9 12 16 14 12 9", "5 - 7 9 . 4 7 9", "14 . 14 17 16 14 12 .", "11 7 . 5 7 9 11 14",
        "16 19 16 12 9 12 14 16", "11 - 7 . 11 14 . 16", "17 16 12 9 12 14 16 19", "20 - 16 14 11 8 4 ."]),
    "race": (158, 60, .0, "lead", [
        (2,"min"),(2,"min"),(9,"min"),(7,"six"),(5,"maj"),(7,"dom"),(9,"min"),(9,"alt")], [
        "14 . 9 12 14 17 - 16", "14 12 9 . 14 12 9 .", "9 12 16 19 . 16 12 9", "11 12 11 9 7 2 . 7",
        "9 12 17 . 16 12 9 .", "14 11 7 11 14 17 19 17", "16 . 12 9 7 9 12 16", "13 16 19 22 19 16 13 9"]),
    # The council melody jumps up a fourth each time a new line comes online.
    "council": (145, 59, .068, "brass", [
        (2,"min"),(7,"dom"),(4,"min"),(9,"min"),(5,"six"),(4,"dom"),(9,"min"),(9,"dom")], [
        "9 14 - 14 . 17 16 14", "11 . 14 17 19 - 14 11", "7 12 - 12 . 14 12 11", "9 - 4 7 9 . 11 12",
        "12 17 - 17 . 21 19 17", "16 - 16 11 8 11 14 16", "21 16 14 12 9 16 12 9", "13 . 16 19 21 - . 9"]),
    "sprint": (124, 62, .17, "reed", [
        (5,"maj"),(7,"six"),(4,"min"),(9,"min"),(2,"min"),(7,"dom"),(0,"six"),(0,"dom")], [
        ". 9 12 - 9 . 16 17", "14 - 11 . 7 9 11 14", ". 11 14 - 11 . 16 19", "21 . 19 16 - 12 9 .",
        "5 9 14 17 - 16 14 12", "11 14 11 9 7 . 5 7", ". 12 16 - 19 16 14 12", "15 16 10 - 7 . 4 5"]),
    "overtime": (118, 58, 0, "sine", [
        (9,"min"),(5,"maj"),(2,"min"),(7,"sus"),(9,"min"),(5,"six"),(11,"dim"),(4,"alt")], [
        "9 - . 12 16 - 14 12", ". 9 12 - 7 5 . 7", "9 12 . 14 17 . 14 12", "14 - 12 7 . 5 4 7",
        "9 - . 12 16 19 . 21", "17 16 12 - 9 . 5 9", "11 14 17 . 11 9 8 5", "4 8 11 16 14 . 8 11"]),
    "marathon": (166, 61, .023, "lead", [
        (9,"min"),(9,"min"),(5,"maj"),(7,"dom"),(4,"min"),(5,"maj"),(2,"min"),(4,"alt")], [
        "9 12 9 12 16 - 19 16", "14 12 9 . 12 14 16 19", "17 16 12 9 5 - 12 17", "19 . 14 17 14 11 7 9",
        "11 7 4 7 11 14 16 .", "12 9 5 9 12 17 19 .", "17 16 14 12 9 12 14 17", "16 14 11 8 4 . 16 11"]),
    # The title motif returns for the last relay, now over a moving bass.
    "beacon": (152, 62, 0, "brass", [
        (5,"maj"),(4,"min"),(2,"min"),(7,"dom"),(9,"min"),(7,"six"),(5,"maj"),(0,"add")], [
        "5 7 9 - 12 16 - 14", "11 7 . 7 4 7 11 14", "14 - 17 16 14 12 9 .", "7 11 14 17 16 14 11 7",
        "9 12 16 - 19 21 - 16", "14 11 7 11 14 . 9 11", "12 17 16 12 9 12 14 16", "19 16 14 12 7 - 9 12"]),
}



def synth(voice, note, duration, rng):
    release = {"pad": .69, "piano": .38, "bass": .055, "flute": .20}.get(voice, .13)
    t = np.arange(int((duration + release) * RATE)) / RATE
    noise = rng.standard_normal(t.size)
    f = 440 * 2 ** ((note - 69) / 12)
    ph = TAU * f * t
    attack = .006
    if voice == "kick":
        wave = np.sin(TAU * (46*t + 3.7*(1-np.exp(-t*38)))) * np.exp(-t*12) + .1*noise*np.exp(-t*240)
        attack = .0005
    elif voice in ["snare", "hat", "clap", "wash"]:
        high = noise - np.roll(noise, 1)
        if voice == "snare":
            wave = (.42*noise + .6*np.sin(TAU*t*181)*np.exp(-t*14)) * np.exp(-t*18)
        elif voice == "clap":
            wave = .3*high*np.exp(-t*24)*(1.0+np.cos(230*t))
        else:
            wave = .43*high*np.exp(-t*(3.6 if voice == "wash" else 43.0))
        attack = .001
    elif voice == "bass":
        wave = (.88*np.sin(ph+.2*np.exp(-26*t))+.32*np.sin(2*ph)+.16*np.sin(3*ph)*np.exp(-11*t))*np.exp(-1.65*t)
    elif voice == "bell":
        wave = np.sin(ph+.51*np.cos(ph*3.005)*np.exp(-7*t)) * np.exp(-2.43*t)
        wave += .22*np.sin(ph*2.004)*np.exp(-2.45*t)+.25*np.sin(ph*3.998)*np.exp(-7*t)
    elif voice == "flute":
        attack = .055
        vib = ph + .22*np.sin(TAU*4.71*t)*(1-np.exp(-t*6))
        wave = .79*np.sin(vib)+.11*np.sin(vib*2)+.08*np.sin(vib*3)+.013*noise
    elif voice == "piano":
        wave = np.sin(ph+.59*np.sin(ph)*np.exp(-6*t)) + .34*np.sin(ph*1.002+.05)
        wave += .19*np.sin(ph*3.005)*np.exp(-7*t)+.13*np.sin(ph*6.013)*np.exp(-12*t)
        wave *= np.exp(-2.38*t)
    elif voice == "pad":
        attack = .23
        wave = .42*np.sin(ph+.41*np.sin(ph*2))+.4*np.sin(.995*ph)+.36*np.sin(1.004*ph)+.1*np.sin(2*ph)
    elif voice == "pluck":
        wave = np.sin(ph+1.39*np.sin(2.001*ph)*np.exp(-15*t))*np.exp(-6.5*t)
        wave += .31*np.sin(ph*2)*np.exp(-7.9*t)
    elif voice == "reed":
        attack = .024
        vib = ph+.145*np.sin(31*t)
        wave = .88*np.sin(vib) + .27*np.sin(3*vib)*np.exp(-1*t) + .14*np.sin(ph*5)*np.exp(-4*t)
        wave *= (.62+.38*np.exp(-8*t))
    elif voice == "lead":
        vib = ph+.103*np.sin(36*t)
        wave = sum((np.sin(h*vib)*.58 + np.sin(h*ph*1.002)*.34)/h for h in (1,2,3,5,7))
        wave *= (.69+.31*np.exp(-7*t))
    elif voice == "brass":
        attack = .023
        vib = ph+.084*np.sin(31*t)-.37*(1-np.exp(-42*t))
        wave = np.sin(vib+.28*np.sin(vib))+.18*np.sin(1.993*vib)
        wave += (.23*np.sin(3*vib)+.085*np.sin(5*vib))*np.exp(-t*6.65)
        wave *= .71+.29*np.exp(-t*14.1)
    elif voice == "sine":
        attack = .009
        wave = np.sin(ph+.6*np.sin(ph*3.001)*np.exp(-5.2*t))+.16*np.sin(ph*1.997)
        wave += .19*np.sin(ph*.5)
        wave *= .55+.45*np.exp(-t*5.1)
    else:
        raise ValueError(voice)
    envelope = np.minimum(1,t/attack)**.74 * np.minimum(1,np.maximum(0,1-(t-duration)/release))**2
    return (envelope*wave).astype(np.float32)


def render(name):
    bpm, key, swing, solo, changes, tune = SCORES[name]
    period = 60/bpm
    samples = int(RATE*period*128)
    audio = np.zeros((2,samples),dtype=np.float32)
    send = np.zeros_like(audio)
    rng = np.random.default_rng(43+key)
    voice_cache = {}
    def add(voice, pitch, at, length, gain, pan=0, wet=.3):
        memo = (voice, pitch, length)
        if memo not in voice_cache:
            voice_cache[memo] = synth(voice,pitch,length*period,rng)
        wave = voice_cache[memo]
        beat = at + (swing if at % 1 == .5 else 0.0)
        start = int(RATE*(beat*period+rng.uniform(-.004,.004))) % samples
        position = min(samples-start,wave.size)
        gain *= rng.uniform(.916,1)
        for k, level in enumerate([math.sqrt(1-pan),math.sqrt(1+pan)]):
            value = wave*level*gain
            audio[k,start:start+position] += value[:position]
            send[k,start:start+position] += value[:position]*wet
            if position < value.size:
                audio[k,:value.size-position] += value[position:]
                send[k,:value.size-position] += value[position:]*wet

    drive = name in ("race", "duel", "council", "marathon", "beacon")
    quiet = name in ("park", "bay")
    for bar in range(32):
        i, section = bar % 8, bar // 8
        at = bar*4
        root, chord = changes[i]
        top = [key+(root+n+5)%12-5 for n in VOICINGS[chord][1:]]
        low = key-24+root
        for j, pitch in enumerate(top):
            add("pad",pitch,at,3.87,.081 if section in [0,2] else .064,(j-1.5)*.38,.5)
        for offset, span in ([(0,.76),(1.5,.41),(2.5,.32),(3,.68)] if drive else [(0,1.26),(1.5,.43),(2.5,.911)]):
            for j, pitch in enumerate(top):
                add("piano",pitch,at+offset+j*.015,span,.105 if offset==0 else .074,.38,.33)
        if name=="council":
            bass = [(0,0,.85),(1,7,.36),(1.5,12,.81),(2.5,7,.36),(3,0,.84)]
        elif name=="overtime":
            bass = [(0,0,.62),(.75,12,.43),(1.5,0,.87),(2.5,7,.49),(3.25,12,.62)]
        elif quiet:
            bass = [(0,0,1.58),(2.5,7,1.12)]
        elif drive:
            bass = [(0,0,.78),(1,12,.36),(1.5,0,.39),(2,7,.38),(2.5,0,.38),(3.5,12,.38)]
        else:
            bass = [(0,0,1.185),(1.5,7,.39),(2,12,.76),(3.5,7,.37)]
        for offset, interval, span in bass:
            add("bass",low+interval,at+offset,span,.374 if drive else .323,0,0)
        # The bridge passes the melody to an arpeggiated response.
        melody = tune[i].split()
        assert len(melody)==8
        if section!=2:
            for j, step in enumerate(melody):
                if step in [".","-"]:
                    continue
                count = 1
                while j+count<8 and melody[j+count]=="-":
                    count+=1
                note = int(step)+key
                add(solo,note,at+j*.5,count*.452,.235 if quiet else .266,-.086,.65)
                if name=="beacon" and section>0:
                    add("lead",note-12,at+j*.5,count*.431,.143,.23,.31)
                if name=="overtime":
                    add("sine",note+12,at+j*.5+.375,count*.36,.075,.52,.49)
                if section==3 and j%2==0:
                    add("bell",note+12,at+j*.5,.325,.074,.43,.65)
        if section in (1,2,3) or drive:
            pattern = [0,1,2,3,2,1,3,1] if section==2 else [0,2,1,3,1,0,2,3]
            for j,k in enumerate(pattern):
                if section!=2 and not drive and j%2==0: continue
                note = sorted(top)[k]+(12 if section==2 else 0)
                add("pluck",note,at+j*.5,.33,.195 if section==2 else .097,-.52,.72)
            if section==2:
                for j in range(2):
                    add("flute" if solo!="flute" else "reed",sorted(top)[(j+i)%4]+12,at+j*2,1.62,.192,.26,.58)
        # Four rhythm sections. Ghost hits and fills tie the loop together.
        if name=="park" and section in (0,2):
            continue
        if i==0:add("wash",0,at,1.36,.054,.27,.69)
        kicks = [0,1.5,2.5] if drive else [0,2.5]
        if name=="night":kicks = [0,1,2,3]
        if name=="marathon":kicks = [0,1,1.75,2.5,3] if i%2 else [0,.5,1.5,2.5]
        if name=="overtime":kicks = [0,.75,1.5,2.5]
        if name=="sprint":kicks = [0,1.5,2,3.5]
        if name=="beacon":kicks = [0,1,2,2.5,3] if section>=1 else [0,1.5,2]
        if name=="race":kicks = [0,.75,2.5,3.75] if i%2 else [0,1.5,2.25]
        if quiet:kicks=[0,2]
        for offset in kicks:
            add("kick",0,at+offset,.54,.41 if drive else .27,0,0)
        for offset in ([2] if name=="overtime" else [1,3]):
            add("snare",0,at+offset,.38,.245 if drive else .127,.12,.26)
            if name=="night" or section==3:add("clap",0,at+offset+.019,.29,.13,-.24,.67)
        for j in range(8):
            add("hat",0,at+j*.5,.177,.045 if j%2==0 else .073,-.31,.08)
            if drive and j in [1,4,7]:add("hat",0,at+j*.5+.25,.138,.037,.422,.07)
        if i%4==3:
            for j in range(4):
                add("snare",0,at+3.0+j*.25,.317,.047+j*.024,.42-.19*j,.31)
    # Wrapping taps make these exactly loopable, including the tail of the reverb.
    for lag, volume in [(0.043,.119),(.074,.093),(period*.75,.21),(period*1.5,.093),(period*2.25,.045)]:
        audio += np.roll(send[::-1],int(lag*RATE),axis=1)*volume
    audio = np.tanh(audio*1.042)
    audio *= .923/np.abs(audio).max()
    path=OUT/(name+".ogg")
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","f32le","-ar",str(RATE),
                    "-ac","2","-i","-","-c:a","libvorbis","-q:a","4","-metadata","title="+name,str(path)],
                   input=audio.T.astype("<f4").tobytes(),check=True)
    print(name, f"{samples/RATE:.1f} seconds", path.stat().st_size, flush=True)


if __name__ == "__main__":
    for song in sys.argv[1:] or SCORES:
        render(song)

