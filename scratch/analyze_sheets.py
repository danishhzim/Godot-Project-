import os
import numpy as np
from PIL import Image

dir_path = 'C:/Users/danis/OneDrive/Desktop/FYP/All the Prompts/Design/Character Design/'
files = ['maleWaking.jpg', 'maleIdle.jpg', 'femaleWalking.jpg', 'femaleIdle.jpg']

for fname in files:
    path = os.path.join(dir_path, fname)
    im = Image.open(path).convert('RGB')
    arr = np.array(im)
    h, w, _ = arr.shape
    
    # Check background: white (r>230, g>230, b>230) or gray (|r-g|<10, |g-b|<10, 80<r<130)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    is_white = (r > 225) & (g > 225) & (b > 225)
    is_gray = (np.abs(r.astype(int) - g.astype(int)) < 15) & \
              (np.abs(g.astype(int) - b.astype(int)) < 15) & \
              (r > 75) & (r < 135)
    is_bg = is_white | is_gray
    is_fg = ~is_bg
    
    # Projection along columns and rows
    col_fg = np.sum(is_fg, axis=0)
    row_fg = np.sum(is_fg, axis=1)
    
    # Active rows
    active_rows = np.where(row_fg > 20)[0]
    row_min, row_max = (active_rows[0], active_rows[-1]) if len(active_rows) > 0 else (0, 0)
    
    # Find contiguous columns or peaks
    print(f"=== {fname} ===")
    print(f"Dimensions: {w}x{h}, Active rows: {row_min} to {row_max} (height: {row_max - row_min})")
    
    # Smooth col_fg to find frames
    kernel = np.ones(15) / 15
    smoothed = np.convolve(col_fg, kernel, mode='same')
    
    # Let's see active segments (where col_fg > 30)
    in_seg = False
    seg_start = 0
    segments = []
    for x in range(w):
        if col_fg[x] > 40:
            if not in_seg:
                in_seg = True
                seg_start = x
        else:
            if in_seg:
                in_seg = False
                segments.append((seg_start, x))
    if in_seg:
        segments.append((seg_start, w))
    
    print(f"Detected {len(segments)} segments:")
    for i, (s, e) in enumerate(segments):
        # find bounding box inside segment
        sub_fg = is_fg[:, s:e]
        sub_rows = np.where(np.sum(sub_fg, axis=1) > 0)[0]
        if len(sub_rows) > 0:
            ymin, ymax = sub_rows[0], sub_rows[-1]
            print(f"  Frame {i+1}: X=[{s}, {e}] (width {e-s}), Y=[{ymin}, {ymax}] (height {ymax-ymin})")
        else:
            print(f"  Frame {i+1}: X=[{s}, {e}] (width {e-s}) (empty)")
