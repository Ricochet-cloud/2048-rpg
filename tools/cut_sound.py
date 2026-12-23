"""채령이 만든 소리를 게임에 넣어요.
- 효과음 묶음(한 파일, 조용한 구간으로 9개 나뉨) → assets/sound/sfx_*.wav
- 배경음 3곡 → assets/sound/bgm_*.ogg (ffmpeg 필요)

쓰는 법: python tools/cut_sound.py "C:/Users/Ricochet/Desktop/asset"
"""
import os, sys, wave, subprocess
import numpy as np

SRC = sys.argv[1] if len(sys.argv) > 1 else "asset"
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sound")
PACK = "cozy_rpg_sfx_pack.wav"
ORDER = ["sfx_merge", "sfx_attack", "sfx_hit", "sfx_skill", "sfx_button", "sfx_talk", "sfx_win", "sfx_lose", "sfx_step"]
BGM = {"bgm_title": "starry_adventure_90bpm_loop.wav", "bgm_town": "sunny_village_100bpm_loop.wav", "bgm_battle": "monster_battle_150bpm_loop.wav"}


def cut_pack():
	w = wave.open(os.path.join(SRC, PACK))
	ch, sw, sr = w.getnchannels(), w.getsampwidth(), w.getframerate()
	a = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).reshape(-1, ch)
	m = np.abs(a.astype(np.int32)).max(1)
	win = sr // 100
	loud = [m[i:i + win].max() > 300 for i in range(0, len(m), win)]
	segs, s, quiet = [], None, 0
	for i, l in enumerate(loud):
		if l:
			s = i if s is None else s
			quiet = 0
		elif s is not None:
			quiet += 1
			if quiet > 40:   # 0.4초 넘게 조용하면 한 소리 끝
				segs.append((s, i - quiet + 1))
				s, quiet = None, 0
	if s is not None:
		segs.append((s, len(loud)))
	assert len(segs) == len(ORDER), "소리가 %d개로 나뉘었어요 (9개여야 해요)" % len(segs)
	for name, (b, e) in zip(ORDER, segs):
		x0 = max(0, b * win - win)
		x1 = min(len(a), e * win + win * 8)
		part = a[x0:x1].astype(np.float32)
		fade = min(len(part), win * 5)
		part[-fade:] *= np.linspace(1, 0, fade)[:, None]
		o = wave.open(os.path.join(OUT, name + ".wav"), "wb")
		o.setnchannels(ch)
		o.setsampwidth(sw)
		o.setframerate(sr)
		o.writeframes(part.astype(np.int16).tobytes())
		o.close()
		print("  %s %.2f초" % (name, (x1 - x0) / sr))


def bgm():
	for name, f in BGM.items():
		dst = os.path.join(OUT, name + ".ogg")
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", os.path.join(SRC, f), "-c:a", "libvorbis", "-q:a", "4", dst], check=True)
		print("  %s %.1fMB" % (name, os.path.getsize(dst) / 1e6))


if __name__ == "__main__":
	os.makedirs(OUT, exist_ok=True)
	cut_pack()
	bgm()
