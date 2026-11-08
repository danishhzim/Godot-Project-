import os
import shutil
import numpy as np
from PIL import Image
from collections import deque
from scipy.ndimage import binary_dilation, label

design_dir = r'C:\Users\danis\OneDrive\Desktop\FYP\All the Prompts\Design\Character Design'
project_root = r'C:\Users\danis\OneDrive\Documents\Godot project\fyp-project'

def defringe_image(im):
    arr = np.array(im.convert('RGBA')).copy()
    for it in range(5):
        alpha = arr[:, :, 3]
        bg = (alpha == 0)
        border = (alpha > 0) & binary_dilation(bg)
        r = arr[:, :, 0].astype(int)
        g = arr[:, :, 1].astype(int)
        b = arr[:, :, 2].astype(int)
        diff = np.maximum(np.maximum(np.abs(r - g), np.abs(g - b)), np.abs(r - b))
        brightness = (r + g + b) / 3.0
        
        # Fringe criteria:
        # border pixel with high brightness (>120) and neutral color (diff < 30)
        # OR very bright (r>160 and g>160 and b>160)
        is_fringe = border & (((brightness > 120) & (diff < 30)) | ((r > 160) & (g > 160) & (b > 160)))
        # Preserve intentional dark pixel-art outline
        is_outline = (r < 70) & (g < 70) & (b < 70)
        is_fringe = is_fringe & (~is_outline)
        
        if not np.any(is_fringe):
            break
        arr[is_fringe, 3] = 0
    return Image.fromarray(arr)


def clean_row0_cell(cell_arr):
    h, w, _ = cell_arr.shape
    r = cell_arr[:, :, 0].astype(int)
    g = cell_arr[:, :, 1].astype(int)
    b = cell_arr[:, :, 2].astype(int)
    diff = np.maximum(np.maximum(np.abs(r - g), np.abs(g - b)), np.abs(r - b))
    
    # Dark outline (r, g, b < 60)
    outline = (r < 60) & (g < 60) & (b < 60)
    impassable = binary_dilation(outline, iterations=2)
    
    # Candidate bg: neutral grayscale (>65) or bright (>190) not inside outline
    candidate_bg = (((diff < 18) & (r > 65)) | ((r > 190) & (g > 190) & (b > 190))) & (~impassable)
    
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
        for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w:
                if not visited[ny, nx] and candidate_bg[ny, nx]:
                    visited[ny, nx] = True
                    q.append((ny, nx))
                    
    halo = binary_dilation(visited, iterations=1) & (diff < 20) & (r > 65) & (~outline)
    visited |= halo
    
    char_mask = ~visited
    char_mask[:5, :] = False
    char_mask[188:, :] = False
    char_mask[:, :5] = False
    char_mask[:, -5:] = False
    
    labeled, num_features = label(char_mask)
    sizes = np.bincount(labeled.ravel())
    for fid in range(1, len(sizes)):
        if sizes[fid] < 80:
            char_mask[labeled == fid] = False
            
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = cell_arr
    rgba[:, :, 3] = np.where(char_mask, 255, 0).astype(np.uint8)
    
    # Initial defringe peeling
    for it in range(4):
        alpha = rgba[:, :, 3]
        bg = (alpha == 0)
        border = (alpha > 0) & binary_dilation(bg)
        cr = rgba[:, :, 0].astype(int)
        cg = rgba[:, :, 1].astype(int)
        cb = rgba[:, :, 2].astype(int)
        cdiff = np.maximum(np.maximum(np.abs(cr - cg), np.abs(cg - cb)), np.abs(cr - cb))
        cbrightness = (cr + cg + cb) / 3.0
        is_fringe = border & (((cbrightness > 120) & (cdiff < 30)) | ((cr > 160) & (cg > 160) & (cb > 160)))
        is_outline = (cr < 70) & (cg < 70) & (cb < 70)
        is_fringe = is_fringe & (~is_outline)
        if not np.any(is_fringe):
            break
        rgba[is_fringe, 3] = 0
        
    return rgba


def extract_and_save_walk_south(gender, source_filename):
    p = os.path.join(design_dir, source_filename)
    im = Image.open(p).convert('RGB')
    arr = np.array(im)
    r0 = arr[0:192, 0:640]
    sections = [(0, 160), (160, 320), (320, 480), (480, 640)]
    
    raw_cells = []
    max_h = 0
    for i, (x0, x1) in enumerate(sections):
        cell = r0[:, x0:x1]
        cleaned = clean_row0_cell(cell)
        alpha = cleaned[:, :, 3]
        ys, xs = np.where(alpha > 0)
        ymin, ymax = ys.min(), ys.max()
        xmin, xmax = xs.min(), xs.max()
        crop = Image.fromarray(cleaned[ymin:ymax+1, xmin:xmax+1])
        raw_cells.append(crop)
        if crop.size[1] > max_h:
            max_h = crop.size[1]
            
    # Target height 110 to match idle and walk_side perfectly
    scale_factor = 110.0 / float(max_h)
    out_dir = os.path.join(project_root, f'assets/characters/{gender}/walk_south')
    os.makedirs(out_dir, exist_ok=True)
    
    # Remove any extra frames in target directory
    for f in os.listdir(out_dir):
        if f.endswith('.png'):
            os.remove(os.path.join(out_dir, f))
            
    for i, crop in enumerate(raw_cells):
        new_w = max(1, int(round(crop.size[0] * scale_factor)))
        new_h = max(1, int(round(crop.size[1] * scale_factor)))
        resized = crop.resize((new_w, new_h), Image.Resampling.LANCZOS)
        res_arr = np.array(resized)
        res_arr[:, :, 3] = np.where(res_arr[:, :, 3] > 60, 255, 0).astype(np.uint8)
        resized_clean = Image.fromarray(res_arr)
        
        # Defringe after resize
        defringed = defringe_image(resized_clean)
        
        # Place on 144x144 canvas, baseline at Y=130
        canvas = Image.new('RGBA', (144, 144), (0, 0, 0, 0))
        pos_x = (144 - defringed.size[0]) // 2
        pos_y = 130 - defringed.size[1]
        canvas.paste(defringed, (pos_x, pos_y), defringed)
        
        target_path = os.path.join(out_dir, f'walk_south_{i}.png')
        canvas.save(target_path)
        print(f'Saved {gender} walk_south_{i}.png ({defringed.size[0]}x{defringed.size[1]})')


def defringe_existing_frames(gender):
    for anim in ['idle', 'walk_side', 'walk_north', 'attack', 'hit']:
        d = os.path.join(project_root, f'assets/characters/{gender}/{anim}')
        if not os.path.exists(d):
            continue
        # Limit idle and walk_side to 4 frames (0..3) if there were extra frames
        files = sorted([f for f in os.listdir(d) if f.endswith('.png')])
        if anim in ['idle', 'walk_side', 'walk_north']:
            # keep only 0..3
            for f in files:
                idx_str = f.replace('.png', '').split('_')[-1]
                if idx_str.isdigit() and int(idx_str) >= 4:
                    os.remove(os.path.join(d, f))
                    print(f'Removed stale frame {gender}/{anim}/{f}')
        
        files = sorted([f for f in os.listdir(d) if f.endswith('.png')])
        for f in files:
            fp = os.path.join(d, f)
            im = Image.open(fp)
            defringed = defringe_image(im)
            defringed.save(fp)
            print(f'Defringed {gender}/{anim}/{f}')


def build_and_export_spritesheets(gender):
    char_dir = os.path.join(project_root, f'assets/characters/{gender}')
    
    # 1. Build master sheet (4 rows x 4 cols: idle, walk_south, walk_side, walk_north)
    animations = ['idle', 'walk_south', 'walk_side', 'walk_north']
    cols = 4
    rows = 4
    cell_size = 144
    master_w = cols * cell_size
    master_h = rows * cell_size
    master_im = Image.new('RGBA', (master_w, master_h), (0, 0, 0, 0))
    
    for r, anim in enumerate(animations):
        anim_dir = os.path.join(char_dir, anim)
        for c in range(cols):
            fpath = os.path.join(anim_dir, f'{anim}_{c}.png')
            if os.path.exists(fpath):
                frame_im = Image.open(fpath).convert('RGBA')
                master_im.paste(frame_im, (c * cell_size, r * cell_size), frame_im)
                
    master_target = os.path.join(char_dir, f'{gender}_master_sheet.png')
    master_im.save(master_target)
    print(f'Saved master sheet: {master_target} ({master_w}x{master_h})')
    
    # Export to Design folder
    design_export_1 = os.path.join(design_dir, f'MandarinConquest_{gender.capitalize()}_Spritesheet.png')
    design_export_2 = os.path.join(design_dir, f'{gender}_master_sheet.png')
    master_im.save(design_export_1)
    master_im.save(design_export_2)
    print(f'Exported to {design_export_1}')
    
    # Build individual row spritesheets
    for anim in animations:
        sheet_w = cols * cell_size
        sheet_h = cell_size
        sheet_im = Image.new('RGBA', (sheet_w, sheet_h), (0, 0, 0, 0))
        anim_dir = os.path.join(char_dir, anim)
        for c in range(cols):
            fpath = os.path.join(anim_dir, f'{anim}_{c}.png')
            if os.path.exists(fpath):
                frame_im = Image.open(fpath).convert('RGBA')
                sheet_im.paste(frame_im, (c * cell_size, 0), frame_im)
        target = os.path.join(char_dir, f'spritesheet_{anim}.png')
        sheet_im.save(target)
        if anim == 'walk_south':
            # Also save general walk spritesheet as copy of walk_south
            walk_target = os.path.join(char_dir, 'spritesheet_walk.png')
            sheet_im.save(walk_target)
        print(f'Saved individual sheet: {target}')


def write_tres(gender):
    tres_path = os.path.join(project_root, f'assets/characters/{gender}/{gender}_frames.tres')
    
    # Format standard Godot 4 SpriteFrames resource
    content = f'''[gd_resource type="SpriteFrames" format=3]

[ext_resource type="Texture2D" path="res://assets/characters/{gender}/idle/idle_0.png" id="1_id_0"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/idle/idle_1.png" id="2_id_1"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/idle/idle_2.png" id="3_id_2"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/idle/idle_3.png" id="4_id_3"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_south/walk_south_0.png" id="5_ws_0"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_south/walk_south_1.png" id="6_ws_1"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_south/walk_south_2.png" id="7_ws_2"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_south/walk_south_3.png" id="8_ws_3"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_side/walk_side_0.png" id="9_wsi_0"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_side/walk_side_1.png" id="10_wsi_1"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_side/walk_side_2.png" id="11_wsi_2"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_side/walk_side_3.png" id="12_wsi_3"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_north/walk_north_0.png" id="13_wn_0"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_north/walk_north_1.png" id="14_wn_1"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_north/walk_north_2.png" id="15_wn_2"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_north/walk_north_3.png" id="16_wn_3"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/attack/attack_0.png" id="17_at_0"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/attack/attack_1.png" id="18_at_1"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/attack/attack_2.png" id="19_at_2"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/attack/attack_3.png" id="20_at_3"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/attack/attack_4.png" id="21_at_4"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/hit/hit_0.png" id="22_ht_0"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/hit/hit_1.png" id="23_ht_1"]
[ext_resource type="Texture2D" path="res://assets/characters/{gender}/hit/hit_2.png" id="24_ht_2"]

[resource]
animations = [{{
"frames": [{{
"duration": 1.0,
"texture": ExtResource("1_id_0")
}}, {{
"duration": 1.0,
"texture": ExtResource("2_id_1")
}}, {{
"duration": 1.0,
"texture": ExtResource("3_id_2")
}}, {{
"duration": 1.0,
"texture": ExtResource("4_id_3")
}}],
"loop": true,
"name": &"idle",
"speed": 4.0
}}, {{
"frames": [{{
"duration": 1.0,
"texture": ExtResource("5_ws_0")
}}, {{
"duration": 1.0,
"texture": ExtResource("6_ws_1")
}}, {{
"duration": 1.0,
"texture": ExtResource("7_ws_2")
}}, {{
"duration": 1.0,
"texture": ExtResource("8_ws_3")
}}],
"loop": true,
"name": &"walk",
"speed": 6.0
}}, {{
"frames": [{{
"duration": 1.0,
"texture": ExtResource("5_ws_0")
}}, {{
"duration": 1.0,
"texture": ExtResource("6_ws_1")
}}, {{
"duration": 1.0,
"texture": ExtResource("7_ws_2")
}}, {{
"duration": 1.0,
"texture": ExtResource("8_ws_3")
}}],
"loop": true,
"name": &"walk_south",
"speed": 6.0
}}, {{
"frames": [{{
"duration": 1.0,
"texture": ExtResource("9_wsi_0")
}}, {{
"duration": 1.0,
"texture": ExtResource("10_wsi_1")
}}, {{
"duration": 1.0,
"texture": ExtResource("11_wsi_2")
}}, {{
"duration": 1.0,
"texture": ExtResource("12_wsi_3")
}}],
"loop": true,
"name": &"walk_side",
"speed": 6.0
}}, {{
"frames": [{{
"duration": 1.0,
"texture": ExtResource("13_wn_0")
}}, {{
"duration": 1.0,
"texture": ExtResource("14_wn_1")
}}, {{
"duration": 1.0,
"texture": ExtResource("15_wn_2")
}}, {{
"duration": 1.0,
"texture": ExtResource("16_wn_3")
}}],
"loop": true,
"name": &"walk_north",
"speed": 6.0
}}, {{
"frames": [{{
"duration": 1.0,
"texture": ExtResource("17_at_0")
}}, {{
"duration": 1.0,
"texture": ExtResource("18_at_1")
}}, {{
"duration": 1.0,
"texture": ExtResource("19_at_2")
}}, {{
"duration": 1.0,
"texture": ExtResource("20_at_3")
}}, {{
"duration": 1.0,
"texture": ExtResource("21_at_4")
}}],
"loop": false,
"name": &"attack",
"speed": 6.0
}}, {{
"frames": [{{
"duration": 1.0,
"texture": ExtResource("22_ht_0")
}}, {{
"duration": 1.0,
"texture": ExtResource("23_ht_1")
}}, {{
"duration": 1.0,
"texture": ExtResource("24_ht_2")
}}],
"loop": false,
"name": &"hit",
"speed": 5.0
}}]
'''
    with open(tres_path, 'w', encoding='utf-8') as f:
        f.write(content)
    print(f'Wrote updated {tres_path}')


if __name__ == '__main__':
    for gender, source_sheet in [('male', 'newMaleAnimation.jpg'), ('female', 'newFemaleAnimation.jpg')]:
        print(f'\n================ Processing {gender} ================')
        extract_and_save_walk_south(gender, source_sheet)
        defringe_existing_frames(gender)
        build_and_export_spritesheets(gender)
        write_tres(gender)
    print('\nAll processing completed successfully!')
