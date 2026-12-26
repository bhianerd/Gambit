"""Build the four pack wrappers from Tools/pack-sources.

1. Midnight Gambit and Royal Revelry were drawn without a mode badge. Their label box is
   grown a little at the top and bottom, and the badge from the matching pack is set in:
   REMOTE from Knight Courier, IN PERSON from Courtyard Clash.
2. The cream backdrop around each wrapper is removed so packs sit cleanly on any screen.
Run from the repository root: python3 Tools/pack_art.py (needs Pillow and NumPy).
"""
import json, pathlib
import numpy as np
from PIL import Image, ImageFilter

SRC = pathlib.Path("Tools/pack-sources")
ASSETS = pathlib.Path("MessagesExtension/Assets.xcassets")
UP, DOWN = 12, 12
# Badge crops (left, top, right, bottom) including a cream margin.
BADGES = {"remote": (0, (145, 431, 283, 455)), "inPerson": (3, (96, 432, 241, 456))}
# Packs that need a badge. cols: label box columns. split: a clean, straight row between the
# title and "1 CARD". count: the rows of "1 CARD". inner: the cream columns of the box.
GROW = {1: dict(cols=(34, 310), top=388, split=430, count=(431, 444), inner=(43, 297), end=463, badge="remote"),
        2: dict(cols=(75, 348), top=388, split=429, count=(431, 444), inner=(86, 340), end=463, badge="inPerson")}

def load(i):
    return np.asarray(Image.open(SRC / f"Pack{i}.jpg").convert("RGB")).copy()

def add_badge(a, spec):
    l, r = spec["cols"]
    split = spec["split"]
    clean = a[split, l:r].copy()
    # Keep the row's outline and trim, but make its inside one flat cream so nothing streaks.
    i0, i1 = spec["inner"][0] + 3 - l, spec["inner"][1] - 3 - l
    clean[i0:i1] = np.median(clean[i0:i1], axis=0).round().astype(clean.dtype)
    out = a.copy()
    # Open the label box between the title and the count: the top half moves up, the bottom half down.
    out[spec["top"] - UP:split - UP + 1, l:r] = a[spec["top"]:split + 1, l:r]
    out[split + 1 + DOWN:spec["end"] + DOWN + 1, l:r] = a[split + 1:spec["end"] + 1, l:r]
    for y in range(split - UP + 1, split + 1 + DOWN):
        out[y, l:r] = clean
    # Lift "1 CARD" into the opening, leaving room above the bottom corners for the badge.
    il, ir = spec["inner"][0] + 10, spec["inner"][1] - 10
    c0, c1 = spec["count"][0] + DOWN, spec["count"][1] + DOWN
    lift = DOWN + 12
    out[c0 - lift:c1 - lift + 1, il:ir] = out[c0:c1 + 1, il:ir].copy()
    for y in range(c1 - lift + 1, c1 + 1):
        out[y, il:ir] = clean[il - l:ir - l]
    free = range(c1 - lift + 2, c1 + 2)
    source, box = BADGES[spec["badge"]]
    pill = Image.fromarray(load(source)).crop(box)
    h = len(free)
    w = round(pill.width * h / pill.height)
    pill = pill.resize((w, h), Image.LANCZOS)
    edge = np.full((h, w), 255, np.uint8)
    for k in range(3):
        v = int(255 * (k + 1) / 4)
        edge[k, :] = np.minimum(edge[k, :], v); edge[-1 - k, :] = np.minimum(edge[-1 - k, :], v)
        edge[:, k] = np.minimum(edge[:, k], v); edge[:, -1 - k] = np.minimum(edge[:, -1 - k], v)
    canvas = Image.fromarray(out)
    canvas.paste(pill, ((il + ir) // 2 - w // 2, free.start), Image.fromarray(edge))
    return np.asarray(canvas).copy()

def cut_backdrop(a):
    h, w, _ = a.shape
    bg = np.median(np.concatenate([a[:4].reshape(-1, 3), a[-4:].reshape(-1, 3)]), axis=0)
    dist = np.sqrt(((a.astype(float) - bg) ** 2).sum(2))
    near = dist < 38
    outside = np.zeros((h, w), bool)
    stack = [(y, x) for y in (0, h - 1) for x in range(w)] + [(y, x) for x in (0, w - 1) for y in range(h)]
    while stack:
        y, x = stack.pop()
        if outside[y, x] or not near[y, x]:
            continue
        outside[y, x] = True
        if y > 0: stack.append((y - 1, x))
        if y < h - 1: stack.append((y + 1, x))
        if x > 0: stack.append((y, x - 1))
        if x < w - 1: stack.append((y, x + 1))
    alpha = np.where(outside, 0, 255).astype(np.uint8)
    # Along the cut, pixels are a blend of ink and backdrop. Estimate how much backdrop each
    # holds and take it out of the color too, so no pale halo is left on dark screens.
    ring = (np.asarray(Image.fromarray(alpha).filter(ImageFilter.MinFilter(5))) < 255) & ~outside
    ink = np.array([24, 18, 38], float)
    span = np.sqrt(((ink - bg) ** 2).sum())
    coverage = np.clip(dist / span * 1.15, 0, 1)
    alpha = np.where(ring, (coverage * 255).round(), alpha).astype(np.uint8)
    cov = np.maximum(coverage, 0.05)[..., None]
    clean = np.clip((a.astype(float) - (1 - cov) * bg) / cov, 0, 255)
    a = np.where(ring[..., None], clean, a).round().astype(np.uint8)
    rgba = np.dstack([a, alpha])
    ys, xs = np.nonzero(alpha)
    return Image.fromarray(rgba).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

for i in range(4):
    art = load(i)
    if i in GROW:
        art = add_badge(art, GROW[i])
    image = cut_backdrop(art)
    folder = ASSETS / f"Pack{i}.imageset"
    for old in folder.glob("Pack*.*"):
        old.unlink()
    image.save(folder / f"Pack{i}.png", optimize=True)
    (folder / "Contents.json").write_text(json.dumps({
        "images": [{"filename": f"Pack{i}.png", "idiom": "universal", "scale": "1x"}],
        "info": {"author": "xcode", "version": 1}}) + "\n")
    print(f"Pack{i}: {image.size}")
