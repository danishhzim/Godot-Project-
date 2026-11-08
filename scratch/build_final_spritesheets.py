import os
import numpy as np
from PIL import Image
from collections import deque
from scipy.ndimage import binary_dilation, label

design_dir = 'C:/Users/danis/OneDrive/Desktop/FYP/All the Prompts/Design/Character Design'
artifact_dir = 'C:/Users/danis/.gemini/antigravity/brain/f7e0f765-6640-491e-8cf6-9c7c6ce36c59'
project_root = 'C:/Users/danis/OneDrive/Documents/Godot project/fyp-project'

splits = [(0, 380), (380, 700), (700, 1020), (1020, 1376)]

tasks = [
    ('male', 'walk_side', 'maleWaking.jpg'),
    ('male', 'idle', 'maleIdle.jpg'),
    ('female', 'walk_side', 'femaleWalking.jpg'),
    ('female', 'idle', 'femaleIdle.jpg')
]

def clean_cell(cell_arr):
    h, w, _ = cell_arr.shape
    r = cell_arr[:, :, 0].astype(int)
    g = cell_arr[:, :, 1].astype(int)
    b = cell_arr[:, :, 2].astype(int)
    diff = np.maximum(np.maximum(np.abs(r-g), np.abs(g-b)), np.abs(r-b))
    
    # Dark outline (r, g, b < 50)
    outline = (r < 50) & (g < 50) & (b < 50)
    impassable = binary_dilation(outline, iterations=3)
    
    # Candidate bg: neutral grayscale (>55) or bright white (>210) not inside impassable outline
    candidate_bg = (((diff < 15) & (r > 55)) | ((r > 210) & (g > 210) & (b > 210))) & (~impassable)
    
    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    
    for x in range(w):
        if candidate_bg[0, x]: q.append((0, x)); visited[0, x] = True
        if candidate_bg[h-1, x]: q.append((h-1, x)); visited[h-1, x] = True
    for y in range(h):
        if candidate_bg[y, 0]: q.append((y, 0)); visited[y, 0] = True
        if candidate_bg[y, w-1]: q.append((y, w-1)); visited[y, w-1] = True
        
    while q:
        cy, cx = q.popleft()
        for dy, dx in [(-1,0), (1,0), (0,-1), (0,1)]:
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w:
                if not visited[ny, nx] and candidate_bg[ny, nx]:
                    visited[ny, nx] = True
                    q.append((ny, nx))
                    
    # Clean 1-pixel halo
    halo = binary_dilation(visited, iterations=1) & (diff < 16) & (r > 55) & (~outline)
    visited |= halo
    
    char_mask = ~visited
    char_mask[:100, :] = False
    char_mask[580:, :] = False
    char_mask[:, :25] = False
    char_mask[:, -25:] = False
    
    # Remove small disconnected islands (< 50 pixels)
    labeled, num_features = label(char_mask)
    sizes = np.bincount(labeled.ravel())
    for fid in range(1, len(sizes)):
        if sizes[fid] < 80:
            char_mask[labeled == fid] = False
            
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = cell_arr
    rgba[:, :, 3] = np.where(char_mask, 255, 0).astype(np.uint8)
    return rgba

# Process and save
extracted_frames = {}

for gender, anim_name, fname in tasks:
    p = os.path.join(design_dir, fname)
    im = Image.open(p).convert('RGB')
    arr = np.array(im)
    key = f"{gender}_{anim_name}"
    extracted_frames[key] = []
    
    out_dir = os.path.join(project_root, f"assets/characters/{gender}/{anim_name}")
    os.makedirs(out_dir, exist_ok=True)
    
    # 1. Clean all 4 cells and find bounding boxes
    raw_cells = []
    max_h = 0
    for i, (x0, x1) in enumerate(splits):
        cell = arr[:, x0:x1]
        rgba = clean_cell(cell)
        alpha = rgba[:, :, 3]
        rows = np.where(np.sum(alpha > 0, axis=1) > 0)[0]
        cols = np.where(np.sum(alpha > 0, axis=0) > 0)[0]
        ymin, ymax = rows[0], rows[-1]
        xmin, xmax = cols[0], cols[-1]
        crop = Image.fromarray(rgba[ymin:ymax+1, xmin:xmax+1])
        raw_cells.append((crop, ymin, ymax, xmin, xmax))
        if crop.size[1] > max_h:
            max_h = crop.size[1]
            
    # Scale to fit standard character height (~108 to 110 pixels in 144x144)
    # Target height: 110
    scale_factor = 110.0 / float(max_h)
    
    for i, (crop, ymin, ymax, xmin, xmax) in enumerate(raw_cells):
        new_w = max(1, int(round(crop.size[0] * scale_factor)))
        new_h = max(1, int(round(crop.size[1] * scale_factor)))
        
        # Use high quality pixel-preserving resize
        resized = crop.resize((new_w, new_h), Image.Resampling.LANCZOS)
        # Clean alpha threshold to keep crisp pixel borders
        res_arr = np.array(resized)
        res_arr[:, :, 3] = np.where(res_arr[:, :, 3] > 60, 255, 0).astype(np.uint8)
        resized_clean = Image.fromarray(res_arr)
        
        # Place on 144x144 canvas, baseline at Y=130
        canvas = Image.new('RGBA', (144, 144), (0, 0, 0, 0))
        pos_x = (144 - new_w) // 2
        pos_y = 130 - new_h
        canvas.paste(resized_clean, (pos_x, pos_y), resized_clean)
        
        frame_filename = f"{anim_name}_{i}.png"
        target_path = os.path.join(out_dir, frame_filename)
        canvas.save(target_path)
        extracted_frames[key].append(target_path)
        print(f"Saved {gender} {anim_name} frame {i} -> {target_path} (char size: {new_w}x{new_h})")

print("All frames generated successfully!")
