import os
import numpy as np
from PIL import Image
from collections import deque
from scipy.ndimage import binary_dilation

design_dir = 'C:/Users/danis/OneDrive/Desktop/FYP/All the Prompts/Design/Character Design'
artifact_dir = 'C:/Users/danis/.gemini/antigravity/brain/f7e0f765-6640-491e-8cf6-9c7c6ce36c59'
preview_dir = os.path.join(artifact_dir, 'final_extracted_frames')
os.makedirs(preview_dir, exist_ok=True)

# Split points
splits = [(0, 380), (380, 700), (700, 1020), (1020, 1376)]

tasks = [
    ('male', 'walk_side', 'maleWaking.jpg'),
    ('male', 'idle', 'maleIdle.jpg'),
    ('female', 'walk_side', 'femaleWalking.jpg'),
    ('female', 'idle', 'femaleIdle.jpg')
]

def clean_cell_flood(cell_arr):
    h, w, _ = cell_arr.shape
    r = cell_arr[:, :, 0].astype(int)
    g = cell_arr[:, :, 1].astype(int)
    b = cell_arr[:, :, 2].astype(int)
    diff = np.maximum(np.maximum(np.abs(r-g), np.abs(g-b)), np.abs(r-b))
    
    # Dark outline
    outline = (r < 50) & (g < 50) & (b < 50)
    impassable = binary_dilation(outline, iterations=3)
    
    # Candidate bg: neutral grayscale (>55) or white (>210) not inside outline
    candidate_bg = (((diff < 15) & (r > 55)) | ((r > 210) & (g > 210) & (b > 210))) & (~impassable)
    
    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    
    # Seed top, bottom, and left/right borders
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
    # Mask out far margins
    char_mask[:100, :] = False
    char_mask[600:, :] = False
    char_mask[:, :25] = False
    char_mask[:, -25:] = False
    
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = cell_arr
    rgba[:, :, 3] = np.where(char_mask, 255, 0).astype(np.uint8)
    return rgba

extracted_info = {}

for gender, anim_name, fname in tasks:
    p = os.path.join(design_dir, fname)
    im = Image.open(p).convert('RGB')
    arr = np.array(im)
    key = f"{gender}_{anim_name}"
    extracted_info[key] = []
    
    for i, (x0, x1) in enumerate(splits):
        cell = arr[:, x0:x1]
        rgba = clean_cell_flood(cell)
        
        alpha = rgba[:, :, 3]
        rows = np.where(np.sum(alpha > 0, axis=1) > 0)[0]
        cols = np.where(np.sum(alpha > 0, axis=0) > 0)[0]
        
        if len(rows) > 0 and len(cols) > 0:
            ymin, ymax = rows[0], rows[-1]
            xmin, xmax = cols[0], cols[-1]
        else:
            ymin, ymax, xmin, xmax = 150, 485, 50, 250
            
        crop_arr = rgba[ymin:ymax+1, xmin:xmax+1]
        crop_im = Image.fromarray(crop_arr)
        
        # Save raw clean crop
        raw_name = f"{key}_{i}_raw.png"
        crop_im.save(os.path.join(preview_dir, raw_name))
        extracted_info[key].append({
            'index': i,
            'raw_name': raw_name,
            'w': crop_im.size[0],
            'h': crop_im.size[1],
            'crop_im': crop_im
        })
        print(f"Extracted {key}_{i}: {crop_im.size[0]}x{crop_im.size[1]}")

print("All 16 frames extracted successfully!")
