"""Slice generated tower art using the grids declared in the art brief."""
import argparse
import json
import re
from pathlib import Path

from PIL import Image
import numpy as np
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "gambar_baru"
BUNDLE = ROOT / "assets" / "tower"
BRIEF = (ROOT / "docs" / "PROMPT_60_GAMBAR.md").read_text(encoding="utf-8")
HEADER = re.compile(r"^### (\d+)\..+?\n\nFile: `([^`]+)`[^\n]+\n\n```text\n(.*?)\n```", re.M | re.S)
ALPHA_THRESHOLD = 16


def cuts(histogram, count):
    size = len(histogram)
    bounds = [0]
    for i in range(1, count):
        expected = round(i * size / count)
        radius = round(size / count * .26)
        bounds.append(min(range(expected - radius, expected + radius + 1),
                          key=lambda index: (sum(histogram[index-2:index+3]), abs(index-expected))))
    return [*bounds, size]


def crop_data(alpha, rows, columns):
    height = alpha.height
    width = alpha.width
    row_hist = [alpha.crop((0, y, width, y+1)).histogram()[255] for y in range(height)]
    borders = cuts(row_hist, rows)
    for row, (top, bottom) in enumerate(zip(borders, borders[1:])):
        region = alpha.crop((0, top, width, bottom))
        col_hist = [region.crop((x,0,x+1,bottom-top)).histogram()[255] for x in range(width)]
        partitions = cuts(col_hist, columns)
        for col,(left,right) in enumerate(zip(partitions,partitions[1:])):
            box = alpha.crop((left,top,right,bottom)).getbbox()
            if box is None:
                raise ValueError(f"frame {row+1}/{col+1} kosong")
            x0,y0,x1,y1=box
            if ((left and x0==0) or (right<width and x1==right-left) or
                    (top and y0==0) or (bottom<height and y1==bottom-top)):
                raise ValueError(f"isi frame {row+1}/{col+1} menyentuh batas potong")
            yield dict(x=left+x0,y=top+y0,w=x1-x0,h=y1-y0)


def repack(image, rows, columns):
    pixels = np.asarray(image.convert("RGBA"))
    mask = pixels[:, :, 3] > ALPHA_THRESHOLD
    labels, _ = ndimage.label(mask, structure=np.ones((3, 3)))
    candidates = []
    for number, bbox in enumerate(ndimage.find_objects(labels), 1):
        if bbox is None:
            continue
        y, x = bbox
        count = np.count_nonzero(labels[bbox] == number)
        if count >= 10:
            candidates.append((number, bbox, count, (x.start+x.stop)/2, (y.start+y.stop)/2))
    width, height = image.size
    sprites = [[] for _ in range(rows*columns)]
    expected = [
        ((column+.5)*width/columns,(row+.5)*height/rows)
        for row in range(rows) for column in range(columns)
    ]
    def cell(candidate):
        _, _, _, x,y = candidate
        return min(range(len(expected)),key=lambda i:
                   ((x-expected[i][0])/(width/columns))**2+
                   ((y-expected[i][1])/(height/rows))**2)
    for part in candidates:
        sprites[cell(part)].append(part)
    if any(not parts for parts in sprites):
        raise ValueError("ada pose kosong atau dua pose menyatu")
    # Bounding boxes can overlap even when their visible pixels are disconnected.
    pieces = []
    for parts in sprites:
        left = min(bbox[1].start for _, bbox, *_ in parts)
        top = min(bbox[0].start for _, bbox, *_ in parts)
        right = max(bbox[1].stop for _, bbox, *_ in parts)
        bottom = max(bbox[0].stop for _, bbox, *_ in parts)
        selection = np.isin(labels[top:bottom,left:right], [part[0] for part in parts])
        data = pixels[top:bottom,left:right].copy()
        data[~selection] = 0
        pieces.append(Image.fromarray(data))
    scale = min(1, (width//columns-12)/max(p.width for p in pieces),
                   (height//rows-12)/max(p.height for p in pieces))
    if scale < .66:
        raise ValueError("komponen terlalu besar untuk dipisah tanpa mengecilkan pose")
    packed = Image.new("RGBA", image.size)
    boxes = []
    for i,piece in enumerate(pieces):
        if scale < 1:
            piece = piece.resize((max(1, round(piece.width*scale)),max(1, round(piece.height*scale))),Image.Resampling.LANCZOS)
        row,col = divmod(i,columns)
        x = int((col+.5)*width/columns-piece.width/2)
        y = int((row+.5)*height/rows-piece.height/2)
        packed.paste(piece,(x,y))
        boxes.append(dict(x=x,y=y,w=piece.width,h=piece.height))
    return packed,boxes


def publish():
    BUNDLE.mkdir(parents=True, exist_ok=True)
    for _, filename, prompt in HEADER.findall(BRIEF):
        path = ART / filename
        if not path.exists():
            continue
        target = BUNDLE / (path.stem + ".webp")
        meta = path.with_suffix(".json")
        if " columns x " in prompt and not meta.exists():
            continue
        data = json.loads(meta.read_text(encoding="utf-8")) if meta.exists() else None
        source = ART / data["asset"] if data and "asset" in data else path
        if not target.exists() or source.stat().st_mtime > target.stat().st_mtime:
            with Image.open(source) as image:
                image.save(target, quality=88, alpha_quality=100, method=4)
        if data is not None:
            data.pop("asset", None)
            (BUNDLE / meta.name).write_text(json.dumps(data,indent=2)+"\n",encoding="utf-8")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    pending = []
    for number, filename, prompt in HEADER.findall(BRIEF):
        path = ART / filename
        if not path.exists():
            pending.append(f"{number} {filename}: gambar belum ada")
            continue
        grid = re.search(r"(\d+) columns x (\d+) rows", prompt)
        if grid is None:
            continue
        meta = path.with_suffix(".json")
        if meta.exists():
            continue
        columns,rows = map(int,grid.groups())
        try:
            with Image.open(path) as image:
                if image.mode != "RGBA" or image.getchannel("A").getextrema()[0] != 0:
                    raise ValueError("kanal alpha transparan diperlukan")
                alpha = image.getchannel("A").point(lambda value: 255 if value > ALPHA_THRESHOLD else 0)
                asset = None
                if filename == "kusut_ombak.png":
                    w,h = image.size
                    frames = [dict(x=x*w//columns,y=y*h//rows,w=w//columns,h=h//rows)
                              for y in range(rows) for x in range(columns)]
                else:
                    try:
                        frames = list(crop_data(alpha, rows, columns))
                    except ValueError:
                        packed,frames = repack(image, rows, columns)
                        asset = path.stem + "_packed.webp"
                        packed.save(ART / asset, lossless=True, method=4)
                if len(frames) != rows*columns:
                    raise ValueError("jumlah frame salah")
                labels = re.findall(r"Row \d+ \(([^,()]+), \d+ frames",prompt)
                if len(labels) == rows:
                    animations = []
                    for row,label in enumerate(labels):
                        sprites = []
                        for content in frames[row*columns:(row+1)*columns]:
                            anchor = dict(x=content["x"]+content["w"]/2,y=content["y"]+content["h"])
                            sprites.append(dict(content=content,anchor=anchor))
                        animations.append(dict(name=label.replace(" ","_"), fps=10, loop=row==0, frames=sprites))
                    data = dict(animations=animations)
                else:
                    data = dict(frames=[dict(name=f"cell_{i+1}",content=box) for i,box in enumerate(frames)])
                if asset is not None:
                    data["asset"] = asset
                meta.write_text(json.dumps(data,indent=2)+"\n",encoding="utf-8")
        except (OSError,ValueError) as error:
            pending.append(f"{number} {filename}: {error}")
    if args.publish:
        publish()
    print("\n".join(pending) if pending else "60 gambar tersedia dan semua atlas memiliki JSON.")
    return bool(pending)


if __name__ == "__main__":
    raise SystemExit(main())
