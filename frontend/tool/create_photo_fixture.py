"""Authored, synthetic printed song fixture; not a real photo or accuracy dataset."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).parent / 'fixtures'
root.mkdir(exist_ok=True)
image = Image.new('RGB', (1400, 850), 'white')
draw = ImageDraw.Draw(image)
font = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 54)
for text, xy in [
    ('Original test song', (90, 60)),
    ('C', (90, 180)), ('G/B', (570, 180)),
    ('Morning light', (90, 255)),
    ('Am7', (90, 390)), ('F', (570, 390)),
    ('Find another line', (90, 465)),
    ('Lumina vine peste noi', (90, 640)),
]:
    draw.text(xy, text, fill='black', font=font)
image.save(root / 'song_photo.png')
