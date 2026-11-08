# MASTER PROMPT: Godot Level Selection & World Map System

Copy and paste the prompt below into your AI assistant or Godot development workflow:

---

```markdown
# Context & Role
You are an expert Game Developer specializing in Godot Engine 4.x (GDScript) and UI/UX design. Your task is to design, code, and guide the implementation of an interactive **Level Selection / World Map Screen** for a 2D game.

---

## 1. Project Overview & Assets
I have custom 2D art assets that need to be assembled into a responsive, animated, and state-driven level selection map in Godot:

1. **Background Map Asset:**
   - File: `Frame 2 (1).png`
   - Role: The master background map containing visual paths and circular anchor points/slots for each level node.
   - Requirement: Replaces any existing old map background, maintaining proper aspect ratio (`Keep Aspect Centered` or fullscreen canvas).

2. **Level Button Spritesheets:**
   - Normal Levels: `Normal level buttons.png`
   - Boss Level: `Boss level buttons.png`
   - Layout: Each spritesheet contains 3 visual states arranged horizontally from left to right:
     - **Frame 0 (Left):** `LOCKED` state.
     - **Frame 1 (Center):** `UNLOCKED` (Available/Current) state.
     - **Frame 2 (Right):** `COMPLETED` state.

3. **Level Indicator & Effect Assets:**
   - File: `04_Indicator_and_Effects.png`
   - Indicators:
     - **Purplish Indicator:** Visual marker/pointer positioned over the active or selected Normal Level.
     - **Red / Gold / Yellow Indicator:** Enhanced visual marker/pointer positioned over the Boss Level.

---

## 2. Core Functional Requirements

### A. Level Placement & Ordering
- Place level buttons sequentially in order: **Level 1 → Level 2 → Level 3 (Boss Level)**.
- Each button must be aligned and centered precisely inside the circular waypoints illustrated on the `Frame 2` background map.
- The system must support easy coordinate adjustments via Godot's 2D editor or exported `Vector2` position arrays.

### B. Button States & Progression Logic
Define a clean state management enum for level buttons:
- `LOCKED`: Button cannot be launched. Clicking/tapping triggers a subtle "shake" or locked warning animation + locked sound cue.
- `UNLOCKED`: Active level ready to play. Fully interactive.
- `COMPLETED`: Cleared level. Replayable with visual "completed" badge/frame.
- Automatically query a global progression manager (e.g. `GameManager.is_level_unlocked(id)` or `SaveManager`).

### C. Visual Interaction & Micro-Animations
Implement rich visual feedback for all button interactions (using `Tween` or Godot's built-in button properties):
- **Hover / Focus:** Subtle scale increase (e.g. `1.05x`) with smooth easing (`EASE_OUT`).
- **Pressed / Clicked:**
  - Visual dimming/darkening (e.g. `modulate = Color(0.75, 0.75, 0.75, 1.0)`).
  - Physical press effect: Quick downward translation offset (e.g. `position.y += 3px` while pressed, resetting on release).
- **Indicator Animation:**
  - Hovering indicator marker above the current level node.
  - Idle floating/bobbing animation (smooth vertical sine wave loop via `Tween` or `AnimationPlayer`).
  - Active color distinction (Purple indicator for Normal Levels 1–2, Red/Gold indicator for Boss Level 3).

---

## 3. Architecture & Godot Scene Hierarchy
Provide a clean, modular node hierarchy following Godot best practices:

```text
WorldMap (Control / CanvasLayer)
├── Background (TextureRect - Frame 2)
├── LevelPath (Optional Line2D or Texture for connecting lines)
├── LevelContainer (Control / Node2D)
│   ├── LevelNode_1 (Custom LevelNode / TextureButton - Normal)
│   ├── LevelNode_2 (Custom LevelNode / TextureButton - Normal)
│   └── LevelNode_Boss (Custom LevelNode / TextureButton - Boss)
├── Indicators (Node2D / Control)
│   ├── NormalIndicator (Sprite2D / TextureRect - Purplish)
│   └── BossIndicator (Sprite2D / TextureRect - Red/Gold)
└── UIOverlay (Back button, Title, Stars/Score summary)
```

---

## 4. Deliverables Needed

Please provide:
1. **Spritesheet Slicing Guide:** Exact instructions on how to slice `Normal level buttons.png`, `Boss level buttons.png`, and `04_Indicator_and_Effects.png` using `AtlasTexture` or Godot's SpriteFrames/Animation editor.
2. **`LevelNode.gd` Script:**
   - Exported variables for `level_id`, `is_boss`, `target_scene_path`, and custom textures (`AtlasTexture` for Locked, Unlocked, Completed).
   - Dynamic texture switching based on state (`LOCKED`, `UNLOCKED`, `COMPLETED`).
   - Tween-based press animation (downward shift + dimming modulation) and hover effects.
   - Signal emissions (`level_selected(level_id, scene_path)`).
3. **`WorldMap.gd` Script:**
   - Initializing node states from save data / progression.
   - Placing and animating the correct indicator (Normal Purple vs. Boss Red/Gold) over the active level.
   - Level transition handling with smooth screen fade or scene load.
4. **Step-by-Step Godot Setup Guide:** Clear steps to configure the nodes, set anchor presets, adjust collision/mouse filter, and wire up the signals in the Godot Inspector.
```
