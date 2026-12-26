#!/usr/bin/env python3
"""生成 iOS 应用图标（原创图形，不复用原应用图标资源）。

用法：python tools/make_icons.py
输出：HoardyIOS/Assets.xcassets/AppIcon.appiconset/*.png
"""
import json
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "HoardyIOS", "Assets.xcassets", "AppIcon.appiconset")

# iOS 15 需要的 iphone 图标尺寸（pt, scale）
IPHONE_SPECS = [
    (20, 2), (20, 3),
    (29, 2), (29, 3),
    (40, 2), (40, 3),
    (60, 2), (60, 3),
]

MARKETING = 1024

BG_TOP = (214, 138, 74)
BG_BOTTOM = (150, 82, 46)
INK = (255, 249, 240)
ACCENT = (255, 214, 168)


def rounded_mask(size, radius_ratio=0.22):
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    radius = int(size * radius_ratio)
    draw.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    return mask


def gradient(size):
    img = Image.new("RGB", (size, size), BG_TOP)
    draw = ImageDraw.Draw(img)
    for y in range(size):
        t = y / max(1, size - 1)
        color = tuple(int(BG_TOP[i] + (BG_BOTTOM[i] - BG_TOP[i]) * t) for i in range(3))
        draw.line([(0, y), (size, y)], fill=color)
    return img


def draw_basket(draw, size):
    # 提篮主体：梯形 + 横纹 + 提手，作为「收藏/囤积」的概念图形。
    left = size * 0.20
    right = size * 0.80
    top = size * 0.46
    bottom = size * 0.80
    inset = size * 0.06
    body = [
        (left, top),
        (right, top),
        (right - inset, bottom),
        (left + inset, bottom),
    ]
    draw.polygon(body, fill=INK)

    # 提手
    handle_width = int(size * 0.055)
    box = [left + size * 0.12, top - size * 0.20, right - size * 0.12, top + size * 0.05]
    draw.arc(box, start=180, end=360, fill=INK, width=handle_width)

    # 横纹
    for i in range(2):
        y = top + size * (0.11 + 0.09 * i)
        draw.line([(left + inset * 0.4, y), (right - inset * 0.4, y)], fill=BG_BOTTOM, width=int(size * 0.028))

    # 篮口
    draw.rounded_rectangle(
        [left - size * 0.015, top - size * 0.035, right + size * 0.015, top + size * 0.035],
        radius=size * 0.035,
        fill=ACCENT,
    )


def make_icon(size, rounded=False):
    img = gradient(size)
    draw = ImageDraw.Draw(img)
    draw_basket(draw, size)
    if rounded:
        img = img.convert("RGBA")
        img.putalpha(rounded_mask(size))
        return img
    return img.convert("RGBA")


def save_icon(img, path):
    # App Store 图标不允许带 alpha 通道，统一输出 RGB
    img.convert("RGB").save(path, "PNG")


def main():
    os.makedirs(OUT, exist_ok=True)
    images = []

    marketing = make_icon(MARKETING)
    save_icon(marketing, os.path.join(OUT, "AppIcon-1024.png"))
    images.append({
        "filename": "AppIcon-1024.png",
        "idiom": "ios-marketing",
        "scale": "1x",
        "size": "1024x1024",
    })

    for pt, scale in IPHONE_SPECS:
        px = pt * scale
        name = f"AppIcon-{px}.png"
        icon = make_icon(px)
        save_icon(icon, os.path.join(OUT, name))
        images.append({
            "filename": name,
            "idiom": "iphone",
            "scale": f"{scale}x",
            "size": f"{pt}x{pt}",
        })

    contents = {"images": images, "info": {"author": "xcode", "version": 1}}
    with open(os.path.join(OUT, "Contents.json"), "w", encoding="utf-8") as handle:
        json.dump(contents, handle, indent=2)
        handle.write("\n")
    print("wrote %d icons to %s" % (len(images), OUT))


if __name__ == "__main__":
    main()
