"""Builds every app icon from the trio's portraits: python tool/make_icons.py [preview.png]"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
N = 1024
TOP, BOTTOM = (124, 92, 178), (244, 178, 110)


def background(size=N):
    strip = Image.new('RGB', (1, size))
    for y in range(size):
        t = y / (size - 1)
        strip.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(TOP, BOTTOM)))
    img = strip.resize((size, size)).convert('RGBA')
    rays = Image.new('RGBA', (size * 2, size * 2), (0, 0, 0, 0))
    pen = ImageDraw.Draw(rays)
    for i in range(12):
        pen.pieslice((-size, -size, size * 3, size * 3), i * 30, i * 30 + 13, fill=(255, 246, 224, 40))
    img.alpha_composite(rays.resize((size, size), Image.LANCZOS))
    return img


def portrait(name, height):
    img = Image.open(ROOT / f'assets/images/{name}_base.webp').convert('RGBA')
    img = img.crop(img.getbbox())
    return img.resize((round(img.width * height / img.height), height), Image.LANCZOS)


def trio(scale=1.0, size=N):
    """Hapus jumps in front, the others look over the shoulders."""
    layer = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    k = size * scale
    for name, h, cx, bottom, turn in [('pustaka', .44, .23, .54, 9), ('raut', .44, -.25, .65, 7), ('hapus', .62, .02, .93, -6)]:
        img = portrait(name, round(h * k)).rotate(turn, expand=True, resample=Image.BICUBIC)
        x = round(size / 2 + cx * k - img.width / 2)
        y = round(size / 2 + (bottom - .5) * k - img.height)
        shadow = Image.new('RGBA', layer.size, (0, 0, 0, 0))
        shadow.paste((58, 36, 24, 110), (x, y + round(k * .02)), img.getchannel('A'))
        layer.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(k * .012)))
        layer.alpha_composite(img, (x, y))
    return layer


def rounded(img, radius):
    mask = Image.new('L', (N * 2, N * 2), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, N * 2 - 1, N * 2 - 1), radius * 2, fill=255)
    out = img.copy()
    out.putalpha(mask.resize((N, N), Image.LANCZOS))
    return out


def save(img, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path)


def main():
    square = background()
    square.alpha_composite(trio(.98))
    soft = rounded(square, 210)
    foreground = trio(.58)  # launchers may crop an adaptive icon to its middle
    if len(sys.argv) > 1:
        sheet = Image.new('RGB', (N * 2, N), (230, 230, 230))
        sheet.paste(soft, (0, 0), soft)
        sheet.paste(square.convert('RGB').resize((N, N)), (N, 0))
        circle = background()
        circle.alpha_composite(foreground)
        mask = Image.new('L', (N, N), 0)
        ImageDraw.Draw(mask).ellipse((170, 170, 854, 854), fill=255)
        sheet.paste((230, 230, 230), (N, 0, N * 2, N))
        sheet.paste(circle.convert('RGB'), (N, 0), mask)
        sheet.resize((1024, 512)).save(sys.argv[1])
        return

    res = ROOT / 'android/app/src/main/res'
    for name, dp in [('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)]:
        save(soft, res / f'mipmap-{name}/ic_launcher.png', round(48 * dp))
        save(foreground, res / f'mipmap-{name}/ic_launcher_foreground.png', round(108 * dp))
        save(background(), res / f'mipmap-{name}/ic_launcher_background.png', round(108 * dp))
    (res / 'mipmap-anydpi-v26').mkdir(exist_ok=True)
    (res / 'mipmap-anydpi-v26/ic_launcher.xml').write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '</adaptive-icon>\n', encoding='utf-8')

    # The other platforms keep the sizes of the files already there.
    for folder, art in [('ios/Runner/Assets.xcassets/AppIcon.appiconset', square.convert('RGB')), ('macos/Runner/Assets.xcassets/AppIcon.appiconset', soft), ('web/icons', square), ('web', soft)]:
        for file in (ROOT / folder).glob('*.png'):
            with Image.open(file) as old:
                size = old.width
            save(art, file, size)
    soft.save(ROOT / 'windows/runner/resources/app_icon.ico', sizes=[(s, s) for s in (16, 32, 48, 64, 128, 256)])


if __name__ == '__main__':
    main()
