"""채령이 만든 큰 그림(asset 폴더)을 게임 크기로 잘라 assets/art/ 에 넣어요.

쓰는 법: python tools/cut_art.py "C:/Users/Ricochet/Desktop/asset"
필요한 것: pip install pillow numpy scipy
"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

SRC = sys.argv[1] if len(sys.argv) > 1 else "asset"
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "art")

F = {
	"boy": "픽셀 RPG 소년 모험가 스프라이트 시트.png",
	"girl": "크림색 타일 백팩을 멘 소녀 픽셀 스프라이트 시트.png",
	"mom": "따뜻한 엄마 요리사 픽셀 스프라이트 시트.png",
	"moa": "은빛 연구자의 픽셀 초상과 스프라이트 시트.png",
	"yeoul": "청옥 파도술사 픽셀 스프라이트 시트.png",
	"boy_face": "픽셀 아트 소년과 큐브 백팩.png",
	"girl_face": "별무늬 후드와 아이보리 리본 소녀.png",
	"tiles": "32비트 자연 테마 타일셋 스프라이트 시트.png",
	"house": "아늑한 픽셀 아트 시골집.png",
	"lab": "픽셀 아트 과학 연구 관측소.png",
	"shop": "아늑한 판타지 마을 잡화점.png",
	"shrine": "별빛이 감도는 강변 신사.png",
	"well": "이끼 낀 신비로운 샘물 우물.png",
	"sign": "따뜻한 랜턴이 있는 픽셀 나무 이정표.png",
	"gate": "소박한 마을 입구 아치문.png",
	"pad": "16비트 픽셀 아트 위쪽 버튼 세트.png",
	"ab": "픽셀 아트 A·B 게임 버튼 세트.png",
	"menu": "픽셀 아트 배낭·책·저장 버튼 UI.png",
	"slot": "나뭇잎과 별 장식의 픽셀 프레임.png",
	"dialog": "크림색 픽셀 아트 대화창 테두리.png",
	"panel": "별빛 아이비 장식의 판타지 UI 프레임.png",
	"hinge": "픽셀 아트 보라색 금속 힌지바.png",
	"battle_bg": "16비트 RPG 초원 전투 배경.png",
	"num": "픽셀 아트 2048 타일 세트.png",
	"gauge": "반짝이는 픽셀 에너지 게이지 바.png",
	"alert": "16비트 픽셀 경고 말풍선 icon.png",
}


def load(key):
	return Image.open(os.path.join(SRC, F[key])).convert("RGBA")


def save(im, *path):
	p = os.path.join(OUT, *path)
	os.makedirs(os.path.dirname(p), exist_ok=True)
	im.save(p)
	print("  ", os.path.relpath(p, os.path.join(OUT, "..", "..")), im.size)


def crisp(im):
	"""반투명 가장자리를 없애서 도트처럼 또렷하게"""
	a = np.array(im)
	a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)
	return Image.fromarray(a)


def shrink(im, w, h):
	return crisp(im.resize((w, h), Image.LANCZOS))


def solid_box(im):
	a = (np.array(im)[:, :, 3] > 100).astype(np.uint8) * 255
	return Image.fromarray(a).getbbox()


def fit(im, w=None, h=None):
	im = im.crop(solid_box(im))
	if w and h:
		s = min(w / im.width, h / im.height)
	elif w:
		s = w / im.width
	else:
		s = h / im.height
	return shrink(im, max(1, round(im.width * s)), max(1, round(im.height * s)))


def blobs(im, min_area=4000, grow=6):
	a = np.array(im)[:, :, 3] > 100
	lab, n = ndimage.label(ndimage.binary_dilation(a, iterations=grow))
	out = []
	for s in ndimage.find_objects(lab):
		x0, y0, x1, y1 = s[1].start, s[0].start, s[1].stop, s[0].stop
		if (x1 - x0) * (y1 - y0) >= min_area:
			out.append((x0, y0, x1, y1))
	return out


def rows_of(boxes):
	boxes = sorted(boxes, key=lambda b: (b[1] + b[3]) / 2)
	rows, cur = [], []
	for b in boxes:
		if cur and (b[1] + b[3]) / 2 - (cur[-1][1] + cur[-1][3]) / 2 > 80:
			rows.append(sorted(cur))
			cur = []
		cur.append(b)
	rows.append(sorted(cur))
	return rows


CW, CH, BODY = 40, 48, 44   # 사람 한 칸 40x48, 키 44


def char_sheet(key):
	im = load(key)
	boxes = blobs(im)
	big = max(boxes, key=lambda b: (b[2] - b[0]) * (b[3] - b[1]))
	face = None
	if (big[3] - big[1]) > 500:   # 왼쪽 큰 그림 = 얼굴 그림
		boxes.remove(big)
		face = im.crop(big)
	rows = rows_of(boxes)
	tallest = max(b[3] - b[1] for b in boxes)
	s = BODY / tallest
	cols = max(len(r) for r in rows)
	sheet = Image.new("RGBA", (CW * cols, CH * 4))
	for ry, r in enumerate(rows[:4]):
		for cx, b in enumerate(r):
			fr = im.crop(b)
			fr = shrink(fr, max(1, round(fr.width * s)), max(1, round(fr.height * s)))
			if fr.width > CW:
				fr = fr.crop(((fr.width - CW) // 2, 0, (fr.width - CW) // 2 + CW, fr.height))
			sheet.alpha_composite(fr, (cx * CW + (CW - fr.width) // 2, ry * CH + CH - 2 - fr.height))
	save(sheet, "chars", key + ".png")
	if face is not None:
		save(fit(face, 96, 96), "faces", key + ".png")


def tiles():
	im = load("tiles")
	cw, ch = im.width / 8, im.height / 7
	sheet = Image.new("RGBA", (32 * 8, 32 * 7))
	for ty in range(7):
		for tx in range(8):
			c = im.crop((round(tx * cw) + 5, round(ty * ch) + 5, round((tx + 1) * cw) - 5, round((ty + 1) * ch) - 5))
			c = c.resize((32, 32), Image.LANCZOS)
			a = np.array(c)
			a[:, :, 3] = 255
			sheet.alpha_composite(Image.fromarray(a), (tx * 32, ty * 32))
	save(sheet, "tiles", "town.png")


def battle_bg():
	im = load("battle_bg").convert("RGBA")
	s = 320 / im.height
	big = im.resize((round(im.width * s), 320), Image.LANCZOS)
	# 가운데 풀밭을 배경으로, 양쪽 흙 무대는 오려서 몬스터 자리로 옮겨요
	bg = big.crop((160, 0, 520, 320))   # 왼쪽 아래 흙 무대가 내 몬스터 자리에 와요
	def plate(cx, cy, rx, ry):
		box = (cx - rx - 8, cy - ry - 8, cx + rx + 8, cy + ry + 8)
		c = big.crop(box)
		yy, xx = np.mgrid[0:c.height, 0:c.width]
		d = ((xx - c.width / 2) / (rx + 6)) ** 2 + ((yy - c.height / 2) / (ry + 6)) ** 2
		m = np.clip((1.15 - d) / 0.3, 0, 1) * 255
		a = np.array(c)
		a[:, :, 3] = m.astype(np.uint8)
		return Image.fromarray(a)
	far = plate(747, 186, 136, 24)   # 오른쪽 위 흙 무대는 오려서 상대 자리로
	far = far.resize((far.width * 4 // 5, far.height * 4 // 5), Image.LANCZOS)
	bg.alpha_composite(far, (262 - far.width // 2, 158 - far.height // 2))
	save(bg.convert("RGB").convert("RGBA"), "battle", "bg.png")


def numbers():
	im = load("num")
	bs = blobs(im, 20000, 4)
	# 1536 칸은 쓰지 않아요 (2048 판에 없는 수)
	vals = [2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 1536, 2048]
	rows = rows_of([b for b in bs if b[3] - b[1] < 400])
	flat = [b for r in rows for b in r]
	# 오른쪽 위 64 와 아래 2048 이 붙어 잡힌 칸은 반으로 나눠요
	tall = [b for b in bs if b[3] - b[1] >= 400]
	for b in tall:
		mid = (b[1] + b[3]) // 2
		flat.append((b[0], b[1], b[2], mid - 8))
		flat.append((b[0], mid + 8, b[2], b[3]))
	flat = sorted(flat, key=lambda b: ((b[1] + b[3]) / 2 > 345, b[0]))
	for v, b in zip(vals, flat):
		if v == 1536:
			continue
		save(fit(im.crop(b), 48, 48), "battle", "tiles", "%d.png" % v)


def ui():
	pad = blobs(load("pad"))
	im = load("pad")
	for name, b in zip(["up", "up_down"], sorted(pad)):
		save(fit(im.crop(b), 52, 52), "ui", "pad_" + name + ".png")
	im = load("ab")
	for name, b in zip(["a", "a_down", "b", "b_down"], sorted(blobs(im))):
		save(fit(im.crop(b), 52, 52), "ui", "btn_" + name + ".png")
	im = load("menu")
	for name, b in zip(["bag", "dex", "save"], sorted(blobs(im))):
		save(fit(im.crop(b), 100, 34), "ui", "menu_" + name + ".png")
	save(fit(load("slot"), None, 64), "ui", "slot.png")
	save(fit(load("dialog"), 344, None), "ui", "dialog.png")
	save(fit(load("panel"), 352, None), "ui", "panel.png")
	save(fit(load("hinge"), None, 12), "ui", "hinge.png")
	save(fit(load("gauge").crop((0, 0, load("gauge").width, 360)), 200, None), "battle", "gauge_empty.png")
	g = load("gauge")
	save(fit(g.crop((0, 360, g.width, g.height)), 200, None), "battle", "gauge_full.png")
	save(fit(load("alert"), 28, 28), "battle", "alert.png")


def places():
	save(fit(load("house"), 140, None), "town", "house.png")
	save(fit(load("shop"), 140, None), "town", "shop.png")
	save(fit(load("lab"), 150, None), "town", "lab.png")
	save(fit(load("shrine"), 140, None), "town", "shrine.png")
	save(fit(load("well"), 48, None), "town", "well.png")
	save(fit(load("sign"), None, 40), "town", "sign.png")
	save(fit(load("gate"), 100, None), "town", "gate.png")


if __name__ == "__main__":
	for k in ["boy", "girl", "mom", "moa", "yeoul"]:
		char_sheet(k)
	save(fit(load("boy_face"), 128, 128), "faces", "boy.png")
	save(fit(load("girl_face"), 128, 128), "faces", "girl.png")
	tiles()
	battle_bg()
	numbers()
	ui()
	places()
