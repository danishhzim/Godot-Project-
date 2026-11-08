import os
import numpy as np
from PIL import Image
from collections import deque

design_dir = 'C:/Users/danis/OneDrive/Desktop/FYP/All the Prompts/Design/Character Design'
artifact_dir = 'C:/Users/danis/.gemini/antigravity/brain/f7e0f765-6640-491e-8cf6-9c7c6ce36c59'
test_dir = os.path.join(artifact_dir, 'extracted_test')
os.makedirs(test_dir, exist_ok=True)

files = {
    'male_walk': 'maleWaking.jpg',
    'male_idle': 'maleIdle.jpg',
    'female_walk': 'femaleWalking.jpg',
    'female_idle': 'femaleIdle.jpg'
}

def remove_bg_and_crop(cell_arr):
    h, w, _ = cell_arr.shape
    r = cell_arr[:, :, 0].astype(int)
    g = cell_arr[:, :, 1].astype(int)
    b = cell_arr[:, :, 2].astype(int)
    diff = np.maximum(np.maximum(np.abs(r-g), np.abs(g-b)), np.abs(r-b))
    
    # Candidate bg: neutral grayscale with intensity > 50
    # Also allow slight compression artifact near borders
    candidate_bg = (diff < 16) & (r > 48)
    
    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    
    # Seed all border pixels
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
                    
    # Also check enclosed holes
    for y in range(h):
        for x in range(w):
            if not visited[y, x] and candidate_bg[y, x]:
                hole_q = deque([(y, x)])
                hole_vis = {(y, x)}
                while hole_q:
                    hy, hx = hole_q.popleft()
                    for dy, dx in [(-1,0), (1,0), (0,-1), (0,1)]:
                        ny, nx = hy + dy, hx + dx
                        if 0 <= ny < h and 0 <= nx < w:
                            if candidate_bg[ny, nx] and (ny, nx) not in hole_vis:
                                hole_vis.add((ny, nx))
                                hole_q.append((ny, nx))
                # If hole has typical checkerboard pattern (both white and gray)
                vals = [cell_arr[py, px, 0] for py, px in hole_vis]
                if len(vals) > 40 and max(vals) > 190 and min(vals) < 140:
                    for py, px in hole_vis:
                        visited[py, px] = True
                        
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = cell_arr
    rgba[:, :, 3] = 255
    rgba[visited, 3] = 0
    return rgba

# Process all 4 files
results = {}
for key, fname in files.items():
    p = os.path.join(design_dir, fname)
    im = Image.open(p).convert('RGB')
    arr = np.array(im)
    col_w = im.size[0] // 4
    results[key] = []
    
    for i in range(4):
        cell = arr[:, i*col_w : (i+1)*col_w]
        cleaned_rgba = remove_bg_and_crop(cell)
        
        # Find character bounding box
        alpha = cleaned_rgba[:, :, 3]
        rows = np.where(np.sum(alpha > 0, axis=1) > 0)[0]
        cols = np.where(np.sum(alpha > 0, axis=0) > 0)[0]
        
        if len(rows) > 0 and len(cols) > 0:
            ymin, ymax = rows[0], rows[-1]
            xmin, xmax = cols[0], cols[-1]
        else:
            ymin, ymax, xmin, xmax = 0, cleaned_rgba.shape[0]-1, 0, cleaned_rgba.shape[1]-1
            
        print(f"{key}_{i}: bbox y=[{ymin}, {ymax}], x=[{xmin}, {xmax}]")
        
        # Crop with 6px margin
        m = 6
        cy0 = max(0, ymin - m)
        cy1 = min(cleaned_rgba.shape[0], ymax + m + 1)
        cx0 = max(0, xmin - m)
        cx1 = min(cleaned_rgba.shape[1], xmax + m + 1)
        
        crop_arr = cleaned_rgba[cy0:cy1, cx0:cx1]
        crop_im = Image.fromarray(crop_arr)
        out_name = f"{key}_{i}.png"
        crop_im.save(os.path.join(test_dir, out_name))
        results[key].append((out_name, crop_im.size, ymax))

print("All frames extracted!")
