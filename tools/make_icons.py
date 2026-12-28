"""앱 표식(하루 눈금자와 '지금' 바늘)을 그려 모든 크기로 내보낸다.  python tools/make_icons.py"""
import os
from PIL import Image, ImageDraw

MINT, PINE, ORANGE = '#B4EBCF', '#0F2A20', '#E8430F'
# (가운데에서의 x, 높이) 단위: 전체 폭 1
TICKS = [(-0.24, 0.23), (-0.12, 0.13), (0.12, 0.13), (0.24, 0.23)]
TICK_W, NEEDLE_W, HEAD, BASE, TOP = 0.062, 0.062, 0.088, 0.70, 0.30


def mark(size, scale=1.25, tick=PINE, needle=ORANGE, bg=None):
    s = size * 4
    im = Image.new('RGBA', (s, s), bg or (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    X = lambda x: s / 2 + x * scale * s
    Y = lambda y: s / 2 + (y - 0.456) * scale * s

    def bar(x, top, bottom, w, c):
        d.rounded_rectangle((X(x - w / 2), Y(top), X(x + w / 2), Y(bottom)), w / 2 * scale * s, fill=c)

    for x, h in TICKS:
        bar(x, BASE - h, BASE, TICK_W, tick)
    bar(0, TOP, BASE, NEEDLE_W, needle)
    d.ellipse((X(-HEAD), Y(TOP - HEAD), X(HEAD), Y(TOP + HEAD)), fill=needle)
    return im.resize((size, size), Image.LANCZOS)


def save(im, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)


RES = 'android/app/src/main/res'
save(mark(1024, bg=MINT).convert('RGB'), 'art/icon-1024.png')
save(mark(512, bg=MINT).convert('RGB'), 'docs/icon-512.png')
for name, k in dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4).items():
    # 어댑티브 아이콘은 108dp 가운데 72dp만 보인다.
    save(mark(round(108 * k), 0.9), f'{RES}/drawable-{name}/ic_launcher_foreground.png')
    save(mark(round(108 * k), 0.9, '#000000', '#000000'), f'{RES}/drawable-{name}/ic_launcher_monochrome.png')
    save(mark(round(48 * k), bg=MINT), f'{RES}/mipmap-{name}/ic_launcher.png')
    save(mark(round(24 * k), 1.6, '#FFFFFF', '#FFFFFF'), f'{RES}/drawable-{name}/ic_notification.png')
IOS = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for f in os.listdir(IOS):
    if f.endswith('.png'):
        save(mark(Image.open(f'{IOS}/{f}').width, bg=MINT).convert('RGB'), f'{IOS}/{f}')
for f, n, k in [('web/favicon.png', 32, 1.25), ('web/icons/Icon-192.png', 192, 1.25), ('web/icons/Icon-512.png', 512, 1.25),
                ('web/icons/Icon-maskable-192.png', 192, 0.95), ('web/icons/Icon-maskable-512.png', 512, 0.95)]:
    if os.path.exists(f):
        save(mark(n, k, bg=MINT), f)
