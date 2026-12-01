from collections import deque
from PIL import Image

ART_DIR = r"C:\Users\Zero_One Programmer\.gemini\antigravity\brain\d55762c6-5fa5-4611-ac3a-ad0739e7737b"

# 1. Fix ONLY corners on lantern icon (all 5 dots of أنيسي are already present and accurate!)
img1 = Image.open(f"{ART_DIR}\\anisi_app_icon_1795837700558.jpg").convert("RGBA")
w, h = img1.size
px1 = img1.load()
bg1 = px1[150, 150]
# Replace outer rounded corner pixels (outside inscribed squircle radius or bright corner pixels)
visited = set()
q = deque([(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)])
corner_pts = set()
while q:
    x, y = q.popleft()
    if (x, y) in visited:
        continue
    visited.add((x, y))
    r, g, b, _ = px1[x, y]
    if r > 60 or g > 90 or b > 75:
        corner_pts.add((x, y))
        for nx, ny in ((x+1, y), (x-1, y), (x, y+1), (x, y-1)):
            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in visited:
                q.append((nx, ny))
# Expand 3px to catch the subtle grey/white anti-aliased edge ring
expanded = set(corner_pts)
for x, y in corner_pts:
    for dx in range(-3, 4):
        for dy in range(-3, 4):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h:
                expanded.add((nx, ny))
for x, y in expanded:
    px1[x, y] = bg1
img1.save(f"{ART_DIR}\\aneesi_icon_lantern_fixed.png", "PNG")
print("Saved clean full-bleed lantern icon.")

# 2. Fix missing Noon dot on companion hands icon
img2 = Image.open(f"{ART_DIR}\\anisi_app_icon_1795837701513.jpg").convert("RGBA")
px2 = img2.load()
ivory_seen = set()
comps = []
for y in range(620, 920):
    for x in range(200, 820):
        if (x, y) in ivory_seen:
            continue
        r, g, b, _ = px2[x, y]
        if r > 200 and g > 200 and b > 170:
            pts = []
            stack = [(x, y)]
            ivory_seen.add((x, y))
            while stack:
                cx, cy = stack.pop()
                pts.append((cx, cy))
                for nx, ny in ((cx+1, cy), (cx-1, cy), (cx, cy+1), (cx, cy-1)):
                    if 620 <= ny < 920 and 200 <= nx < 820 and (nx, ny) not in ivory_seen:
                        rr, gg, bb, _ = px2[nx, ny]
                        if rr > 200 and gg > 200 and bb > 170:
                            ivory_seen.add((nx, ny))
                            stack.append((nx, ny))
            xs = [p[0] for p in pts]
            ys = [p[1] for p in pts]
            comps.append((len(pts), min(xs), min(ys), max(xs), max(ys)))

dots = [c for c in comps if 250 <= c[0] <= 900 and abs((c[3]-c[1]) - (c[4]-c[2])) < 10]
dots.sort(key=lambda c: c[1])
print("Companion dots:", dots)
# Rightmost dot of medial Ya
rd = max(dots, key=lambda c: c[1])
crop = img2.crop((rd[1]-2, rd[2]-2, rd[3]+3, rd[4]+3))
cw, ch = crop.size
# In companion image, Noon tooth is right next to Alef (around x=655..680, y=690..750)
alef = max([c for c in comps if c[1] > 680 and (c[4]-c[2]) > 80], key=lambda c: c[4]-c[2])
tooth_pts = []
for y in range(670, 760):
    for x in range(rd[3] + 15, alef[1] - 12):
        r, g, b, _ = px2[x, y]
        if r > 200 and g > 200 and b > 170:
            tooth_pts.append((x, y))
tooth_top_y = min(p[1] for p in tooth_pts)
top_xs = [p[0] for p in tooth_pts if p[1] <= tooth_top_y + 10]
tooth_cx = (min(top_xs) + max(top_xs)) // 2

paste_x = tooth_cx - cw // 2
paste_y = tooth_top_y - ch - 14
bg2 = px2[paste_x, paste_y]
for dy in range(ch):
    for dx in range(cw):
        rr, gg, bb, _ = crop.getpixel((dx, dy))
        if rr > bg2[0] + 15:
            img2.putpixel((paste_x + dx, paste_y + dy), (rr, gg, bb, 255))
img2.save(f"{ART_DIR}\\aneesi_icon_companion_fixed.png", "PNG")
print("Saved clean companion icon with Noon dot at", (paste_x, paste_y))
