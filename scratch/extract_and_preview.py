import os
import numpy as np
from PIL import Image

artifact_dir = "C:/Users/danis/.gemini/antigravity/brain/f7e0f765-6640-491e-8cf6-9c7c6ce36c59"
design_dir = "C:/Users/danis/OneDrive/Desktop/FYP/All the Prompts/Design/Character Design"

files = {
    "male_walk": "maleWaking.jpg",
    "male_idle": "maleIdle.jpg",
    "female_walk": "femaleWalking.jpg",
    "female_idle": "femaleIdle.jpg"
}

os.makedirs(os.path.join(artifact_dir, "preview_crops"), exist_ok=True)

# For each image, let's divide into 4 columns (1376 / 4 = 344 each)
# Col 0: 0..344, Col 1: 344..688, Col 2: 688..1032, Col 3: 1032..1376
col_w = 1376 // 4

preview_data = {}

for key, fname in files.items():
    p = os.path.join(design_dir, fname)
    im = Image.open(p).convert("RGB")
    arr = np.array(im)
    preview_data[key] = []
    
    for i in range(4):
        sub_arr = arr[:, i*col_w : (i+1)*col_w]
        
        # Detect background
        r, g, b = sub_arr[:, :, 0], sub_arr[:, :, 1], sub_arr[:, :, 2]
        is_white = (r > 225) & (g > 225) & (b > 225)
        is_gray = (np.abs(r.astype(int) - g.astype(int)) < 15) & \
                  (np.abs(g.astype(int) - b.astype(int)) < 15) & \
                  (r > 75) & (r < 135)
        is_bg = is_white | is_gray
        is_fg = ~is_bg
        
        # Bounding box of character
        rows = np.where(np.sum(is_fg, axis=1) > 5)[0]
        cols = np.where(np.sum(is_fg, axis=0) > 5)[0]
        
        if len(rows) > 0 and len(cols) > 0:
            ymin, ymax = rows[0], rows[-1]
            xmin, xmax = cols[0], cols[-1]
            print(f"{key} Frame {i}: y=[{ymin}, {ymax}] (h={ymax-ymin}), x=[{xmin}, {xmax}] (w={xmax-xmin})")
        else:
            print(f"{key} Frame {i}: EMPTY")
            ymin, ymax, xmin, xmax = 0, sub_arr.shape[0]-1, 0, sub_arr.shape[1]-1
            
        # Save raw cell crop
        cell_img = Image.fromarray(sub_arr)
        out_name = f"{key}_{i}.png"
        cell_img.save(os.path.join(artifact_dir, "preview_crops", out_name))
        preview_data[key].append(out_name)

print("Saved preview crops!")
