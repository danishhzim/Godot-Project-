import os
import numpy as np
from PIL import Image

artifact_dir = "C:/Users/danis/.gemini/antigravity/brain/f7e0f765-6640-491e-8cf6-9c7c6ce36c59"
design_dir = "C:/Users/danis/OneDrive/Desktop/FYP/All the Prompts/Design/Character Design"
crops_dir = os.path.join(artifact_dir, "crop_inspection")
os.makedirs(crops_dir, exist_ok=True)

files = {
    "Male Walking": "maleWaking.jpg",
    "Male Idle": "maleIdle.jpg",
    "Female Walking": "femaleWalking.jpg",
    "Female Idle": "femaleIdle.jpg"
}

html = """<!DOCTYPE html>
<html>
<head>
<style>
body { background: #1a1a24; color: #eee; font-family: sans-serif; padding: 20px; }
h2 { color: #4ade80; margin-top: 30px; }
.row { display: flex; gap: 15px; flex-wrap: wrap; margin-bottom: 20px; }
.card { background: #262636; padding: 10px; border-radius: 8px; text-align: center; }
.card img { max-width: 280px; height: auto; border: 1px solid #444; background: #333; }
</style>
</head>
<body>
<h1>New Character Animations Inspection</h1>
"""

for label, fname in files.items():
    p = os.path.join(design_dir, fname)
    im = Image.open(p).convert("RGB")
    w, h = im.size
    col_w = w // 4
    html += f"<h2>{label} ({fname}) - {w}x{h}</h2><div class='row'>"
    
    for i in range(4):
        crop = im.crop((i * col_w, 0, (i + 1) * col_w, h))
        out_name = f"{fname.replace('.jpg', '')}_cell_{i}.png"
        crop.save(os.path.join(crops_dir, out_name))
        html += f"""
        <div class='card'>
            <div>Frame {i} (X: {i*col_w} to {(i+1)*col_w})</div>
            <img src='crop_inspection/{out_name}'>
        </div>
        """
    html += "</div>"

html += "</body></html>"

with open(os.path.join(artifact_dir, "character_crops_inspection.html"), "w", encoding="utf-8") as f:
    f.write(html)

print("Inspection HTML generated successfully!")
