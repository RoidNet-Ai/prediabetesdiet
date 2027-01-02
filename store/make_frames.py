#!/usr/bin/env python3
"""Compose the store frames from the app's own captures.

The captures in store/frames are the app's widgets drawn at 1080x1920 by
test/store_shots_*_test.dart. This script adds the headline band and writes the
sets the two stores take: eight phone frames per language for Google Play, ten
per language for the App Store at 1290x2796.

Nothing here draws an app screen: a frame is a real capture plus type.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FRAMES = os.path.join(ROOT, 'store', 'frames')
OUT = os.path.join(ROOT, 'store', 'screenshots')

PAPER = (245, 247, 241)
INK = (20, 33, 26)
PRIMARY = (31, 107, 79)
ACCENT = (191, 99, 24)

FONT = {
    'en': os.path.join(ROOT, 'assets', 'fonts', 'noto', 'NotoSans-Bold.ttf'),
    'ar': os.path.join(ROOT, 'assets', 'fonts', 'almarai', 'Almarai-Bold.ttf'),
}

HEADLINES = {
    'en': {
        '01_today': 'Your day in one screen',
        '02_plate': 'Balanced, without counting',
        '02b_plate_empty': 'Tap the foods in front of you',
        '03_plan': 'Breakfast, lunch, dinner: picked',
        '03b_plan_shopping': 'The shopping list builds itself',
        '04_index': 'Know the index before you eat',
        '04b_index_list': '80 foods, with the source named',
        '05_log': 'A log you can edit and delete',
        '06_guide': '13 sections, each with its source',
        '07_settings': 'Your reminder, your language',
    },
    'ar': {
        '01_today': 'يومك في شاشة واحدة',
        '02_plate': 'متوازن بلا حساب',
        '02b_plate_empty': 'اضغط الأطعمة التي أمامك',
        '03_plan': 'فطور وغداء وعشاء جاهزة',
        '03b_plan_shopping': 'قائمة التسوق تُبنى وحدها',
        '04_index': 'اعرف المؤشر قبل أن تأكل',
        '04b_index_list': '80 طعامًا مع ذكر المصدر',
        '05_log': 'سجل تعدّله وتحذفه',
        '06_guide': '13 قسمًا وكل قسم بمصدره',
        '07_settings': 'تذكيرك ولغتك',
    },
}

PLAY = ['01_today', '02_plate', '03_plan', '03b_plan_shopping', '04_index', '05_log', '06_guide', '07_settings']
APPLE = ['01_today', '02_plate', '02b_plate_empty', '03_plan', '03b_plan_shopping',
         '04_index', '04b_index_list', '05_log', '06_guide', '07_settings']


def compose(screen, lang, size, band):
    src = Image.open(os.path.join(FRAMES, f'{screen}_{lang}.png')).convert('RGB')
    width, height = size
    canvas = Image.new('RGB', size, PAPER)
    draw = ImageDraw.Draw(canvas)

    # The headline, wrapped to the width it has. The band is sized to the text
    # rather than the text squeezed into a fixed band.
    size_px = int(width * 0.058)
    font = ImageFont.truetype(FONT[lang], size_px)
    text = HEADLINES[lang][screen]
    words = text.split()
    lines, line = [], ''
    for word in words:
        candidate = f'{line} {word}'.strip()
        if draw.textlength(candidate, font=font) <= width - 120:
            line = candidate
        else:
            lines.append(line)
            line = word
    if line:
        lines.append(line)

    y = int(band * 0.16)
    for line in lines:
        w = draw.textlength(line, font=font)
        x = (width - w) / 2
        draw.text((x, y), line, font=font, fill=INK)
        y += int(size_px * 1.28)
    # A short rule in the app's accent under the headline.
    draw.rectangle([width / 2 - 46, y + 6, width / 2 + 46, y + 14], fill=ACCENT)

    # The capture, scaled to the canvas width and cropped at the bottom so the
    # frame is exactly the store's size. The top of a screen is the part that
    # identifies it, so the crop comes off the bottom.
    scale = width / src.width
    shot = src.resize((width, int(src.height * scale)), Image.LANCZOS)
    top = band
    available = height - top
    shot = shot.crop((0, 0, width, min(shot.height, available)))
    canvas.paste(shot, (0, top))
    return canvas


def main():
    for lang in ('en', 'ar'):
        play_dir = os.path.join(OUT, 'play', lang)
        apple_dir = os.path.join(OUT, 'apple', lang)
        os.makedirs(play_dir, exist_ok=True)
        os.makedirs(apple_dir, exist_ok=True)
        for index, screen in enumerate(PLAY, start=1):
            frame = compose(screen, lang, (1080, 1920), 250)
            frame.save(os.path.join(play_dir, f'{index:02d}.png'))
        for index, screen in enumerate(APPLE, start=1):
            frame = compose(screen, lang, (1290, 2796), 330)
            frame.save(os.path.join(apple_dir, f'{index:02d}.png'))
        print(f'{lang}: {len(PLAY)} Play frames, {len(APPLE)} App Store frames')


if __name__ == '__main__':
    main()
