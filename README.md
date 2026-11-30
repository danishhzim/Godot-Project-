# ⚔️ Mandarin Conquest: Gamified 2D Wuxia Mobile RPG for Mandarin Mastery

> An interactive 2D pixel-art Wuxia mobile RPG built with **Godot Engine 4** and **Firebase**, tailored to the **Universiti Teknologi MARA (UiTM) Introductory Mandarin syllabus** to transform beginner Mandarin vocabulary, Pinyin tones, and spoken pronunciation into an engaging RPG adventure.

![Godot Engine](https://img.shields.io/badge/Engine-Godot%204.7.2-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Language-GDScript-26855F?logo=godotengine&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android%20(ARM64)-3DDC84?logo=android&logoColor=black)
![Firebase](https://img.shields.io/badge/Backend-Firebase%20Auth%20%26%20Firestore-FFCA28?logo=firebase&logoColor=black)
![Figma](https://img.shields.io/badge/UI%2FUX-Figma-F24E1E?logo=figma&logoColor=white)
![Vercel](https://img.shields.io/badge/Web%20Portal-Vercel-000000?logo=vercel&logoColor=white)
![Release](https://img.shields.io/badge/Release-v1.0-E5A823)

🌐 **Official Showcase & UAT Portal:** [mandarin-conquest.vercel.app](https://mandarin-conquest.vercel.app)  
📲 **Direct Android APK Download:** [MandarinConquest_v1.0.apk (GitHub Releases)](https://github.com/danishhzim/Godot-Project-/releases/download/v1.0/MandarinConquest_v1.0.apk)

---

## 📌 Executive Summary

Learning beginner Mandarin as a university student often struggles with rote memorization, unfamiliar Hanzi characters, and distinguishing tonal pronunciation. **Mandarin Conquest** addresses three core educational and engagement challenges:

1. **How can students learn Mandarin vocabulary *before* being tested, reducing quiz anxiety?**
2. **How can tonal listening and active recall feel rewarding rather than repetitive?**
3. **How can learners track weak vocabulary, measure mastery, and stay motivated across an entire semester syllabus?**

Designed around a **"Learn-Before-Battle"** pedagogical loop, players first enter the **Campfire Study Hub** to inspect Hanzi, Pinyin tone marks, and native Mandarin voice audio before stepping into timed martial combat, Guardian Boss encounters, and the endgame **Celestial Raid**. Progress is stored offline for Guest players and synced to **Firebase Cloud Firestore** for registered accounts—complete with live **Hall of Scholars** rankings and an integrated **Vercel + Google Sheets** User Acceptance Testing (UAT) pipeline.

---

## 🎯 Project Objectives

| Objective | Description |
| :--- | :--- |
| **Curriculum-Aligned Learning** | Map all 6 Realms and 20 campaign stages directly to core **UiTM Introductory Mandarin** vocabulary topics (`168+` words, `211/211` offline Hanzi + Pinyin coverage) |
| **Learn-Before-Battle Loop** | Pair every stage with an interactive **Campfire Study Hub** featuring flashcards and native Mandarin pronunciation audio prior to combat |
| **Gamified Active Recall** | Combine 10-second timed translation trials, **Audio Hearing Trials**, combo multipliers, Guardian Bosses, and unlockable tactical **Battle Powers** |
| **Retention & Weak Words Tracking** | Automatically log missed battle vocabulary into the **Vocabulary Codex ("Weak Words")** with instant audio replay, flashcard hide mode, and dismissal upon review |
| **Cloud Sync & Live Rankings** | Provide secure Email/Password authentication (with Forgot Password support), offline-first Guest mode, Firestore save synchronization, and live **Campaign + Celestial Raid** leaderboards |

---

## 🏗️ System Architecture

The application follows a modular, offline-resilient client-cloud architecture across the Godot mobile app, Firebase backend, and Vercel UAT web portal:

```text
┌────────────────────────────────────────────────────────────────────────────┐
│                    Mandarin Conquest (Godot 4.7.2 Android)                 │
│                                                                            │
│  ┌──────────────────┐   ┌────────────────────┐   ┌──────────────────────┐  │
│  │  ui_manager.gd   │──▶│ campfire_panel.gd  │──▶│   battle_panel.gd    │  │
│  │ (Auth, World Map │   │ (Flashcards &      │   │ (Timed Quiz Combat,  │  │
│  │  Codex, Powers,  │   │  Native Voice TTS) │   │  Bosses, VFX, Raid)  │  │
│  │  Profile, Raid)  │   └────────────────────┘   └──────────────────────┘  │
│  └────────┬─────────┘                                       │              │
│           │                                                 ▼              │
│           ▼                                      ┌──────────────────────┐  │
│  ┌──────────────────┐     curriculum.gd          │      global.gd       │  │
│  │ audio_manager.gd │◀── (vocabulary_latest.csv) │ (Local user:// Save, │  │
│  │ (BGM, SFX, Voice)│                            │  Weak Words, Stats)  │  │
│  └──────────────────┘                            └──────────┬───────────┘  │
└─────────────────────────────────────────────────────────────┼──────────────┘
                                                              │
              ┌───────────────────────────────────────────────┼──────────────────────────────┐
              ▼                                               ▼                              ▼
┌──────────────────────────┐                   ┌──────────────────────────┐   ┌───────────────────────────┐
│   Firebase Auth & Rules  │                   │   Cloud Firestore DB     │   │  Vercel Web & UAT Portal  │
│  (Email/Pass, Password   │                   │  • users/{uid} (Saves)   │   │  mandarin-conquest        │
│   Reset, Token Refresh)  │                   │  • leaderboard_public    │   │   .vercel.app/#feedback   │
└──────────────────────────┘                   └──────────────────────────┘   └─────────────┬─────────────┘
                                                                                            │
                                                                                            ▼
                                                                              ┌───────────────────────────┐
                                                                              │ Google Apps Script Webhook│
                                                                              │  ──▶ Google Sheets (.xlsx)│
                                                                              └───────────────────────────┘
```

---

## 📱 Mobile Gameplay Showcase

<table>
  <tr>
    <td align="center" width="25%">
      <img src="website/images/screen_charselect.jpg" alt="Choose Your Warrior" width="100%" /><br />
      <b>Character Selection</b>
    </td>
    <td align="center" width="25%">
      <img src="website/images/screen_map.jpg" alt="World Map & Realms" width="100%" /><br />
      <b>Animated World Map</b>
    </td>
    <td align="center" width="25%">
      <img src="website/images/screen_campfire.jpg" alt="Campfire Study Hub" width="100%" /><br />
      <b>Campfire Study Hub</b>
    </td>
    <td align="center" width="25%">
      <img src="website/images/screen_boss.jpg" alt="Guardian Boss Battles" width="100%" /><br />
      <b>Guardian Boss Battles</b>
    </td>
  </tr>
  <tr>
    <td align="center" width="25%">
      <img src="website/images/screen_powerfx.jpg" alt="Battle Power VFX" width="100%" /><br />
      <b>Battle Power VFX &amp; SFX</b>
    </td>
    <td align="center" width="25%">
      <img src="website/images/screen_powers.jpg" alt="Battle Powers Armory" width="100%" /><br />
      <b>3-Slot Powers Armory</b>
    </td>
    <td align="center" width="25%">
      <img src="website/images/screen_codex.jpg" alt="Vocabulary Codex" width="100%" /><br />
      <b>Codex &amp; Weak Words</b>
    </td>
    <td align="center" width="25%">
      <img src="website/images/screen_profile.jpg" alt="Martial Scholar Profile" width="100%" /><br />
      <b>Scholar Guild Card</b>
    </td>
  </tr>
</table>

---

## 🗺️ Six Realms & UiTM Curriculum Progression

| Realm | Stages | Guardian Boss | Core Mandarin Focus |
| :--- | :---: | :--- | :--- |
| **World 1 · Sunlit Meadow** | Stages 1 – 3 | Meadow Boss | Greetings, Pronouns & Basic Courtesy |
| **World 2 · Autumn Harvest** | Stages 4 – 6 | Pumpkin Jack | Family Members, Numbers & Introductions |
| **World 3 · Sunlit Oasis** | Stages 7 – 9 | Mummified King | Days, Time & Daily Schedules |
| **World 4 · Market Town** | Stages 10 – 12 | Stone Golem | Food, Drinks, Months & Everyday Trades |
| **World 5 · Snow Highlands** | Stages 13 – 15 | Evil Ice Wizard | Places, Malaysian Cities & Directions |
| **World 6 · Dragon Citadel** | Stages 16 – 20 | Dark Knight & Red Dragon | Weather, Seasons & Comprehensive Trials |
| **Endgame · Raid Sanctum** | Stage 21 | **Celestial Sovereign (150 HP)** | All 6 Realms Vocabulary + Per-Boss Raid Statistics |

---

## 📁 Repository Structure

```text
Godot-Project-/
├── addons/
│   └── godot-firebase/          # Firebase Auth & Cloud Firestore integration
├── assets/
│   ├── audio/                   # Native Mandarin pronunciation clips, BGM & combat SFX
│   ├── characters/              # Swordsman, Swordswoman, Master Lao, Bosses & Sovereign sprites
│   ├── fonts/                   # Pixelify Sans + ZCOOL XiaoWei + Noto Sans SC (offline CJK)
│   ├── icons/                   # Android adaptive launcher icons
│   ├── ui/                      # Cloud transitions, circular Raid medallion & Wuxia UI assets
│   └── world_map/               # 6-Realm stitched map tiles & ambient weather layers
├── data/
│   └── vocabulary_latest.csv    # Structured UiTM Mandarin vocabulary & stage mappings
├── ui/
│   ├── ui_manager.gd            # Main app shell, auth, animated map, Codex, Powers, Raid Sanctum
│   ├── battle_panel.gd          # Timed quiz combat, Audio Hearing Trials, Bosses & Power VFX
│   ├── campfire_panel.gd        # Interactive Campfire study sanctuary & flashcard viewer
│   ├── campfire_world.gd        # 2D top-down campfire exploration & portal transition
│   └── tutorial_guide.gd        # Sequenced Master Lao & Boss story dialogue system
├── website/
│   ├── index.html               # Official Wuxia showcase, APK download & UAT feedback portal
│   ├── Code.gs                  # Google Apps Script webhook -> Google Sheets (.xlsx)
│   └── images/                  # App icon, flying Sovereign dragon & gameplay screenshots
├── audio_manager.gd             # Autoloaded BGM, SFX & voice playback controller
├── curriculum.gd                # Vocabulary loader & stage pool generator
├── database_manager.gd          # Firebase Auth, token auto-refresh, cloud sync & leaderboards
├── global.gd                    # Persistent campaign state, Weak Words & per-boss Raid stats
├── export_presets.cfg           # Android ARM64 export configuration (v1.0)
├── project.godot                # Godot 4.7.2 project configuration (720×1280 portrait)
└── README.md
```

---

## 🛠️ Technology Stack

| Layer | Tools & Technologies |
| :--- | :--- |
| **Game Engine & Scripting** | **Godot Engine 4.7.2**, GDScript, 2D Pixel-Art Animation & Shader/Tween VFX |
| **Cloud Backend & Database** | **Firebase Authentication** (Email/Password + Reset), **Cloud Firestore** (Saves & Leaderboards) |
| **UI / UX Prototyping** | **Figma** (Mobile portrait `720×1280` layouts, camera-cutout safe areas, Wuxia theme) |
| **Typography & Offline CJK** | `Pixelify Sans`, `ZCOOL XiaoWei`, `Noto Sans SC` (100% offline Hanzi & Pinyin rendering) |
| **Web Portal & UAT Pipeline** | **Vercel** (Static HTTPS hosting), **HTML5 / CSS3 / Vanilla JS**, **Google Sheets & Apps Script** |
| **Version Control & Releases** | **Git & GitHub** (Source repository & Android `.apk` release distribution) |

---

## 🚀 Getting Started

### Option 1 — Install Directly on Android (Recommended)
1. Download **`MandarinConquest_v1.0.apk`** from [GitHub Releases](https://github.com/danishhzim/Godot-Project-/releases/download/v1.0/MandarinConquest_v1.0.apk) or via the [Official Website](https://mandarin-conquest.vercel.app/#download).
2. Open the APK on your Android device (Android 8.0+ / ARM64) and allow **Install from Unknown Sources** if prompted.
3. Launch **Mandarin Conquest**, sign in or play as Guest, and share your feedback at **[mandarin-conquest.vercel.app/#feedback](https://mandarin-conquest.vercel.app/#feedback)**.

### Option 2 — Run from Source in Godot 4.7.2
```bash
git clone https://github.com/danishhzim/Godot-Project-.git
cd Godot-Project-
```
1. Open **`project.godot`** in **Godot Engine 4.7.2** (Standard Edition).
2. Configure your Firebase credentials in `addons/godot-firebase/.env` *(excluded from Git for security)*.
3. Press **F5** to run in mobile portrait mode (`720×1280`), or verify headlessly via CLI:
   ```powershell
   godot --headless --path . --quit-after 100
   ```

---

## 🎖️ Credits

Designed and developed by **Danish Hazim bin Mohamed Zahirulfaiza** as a Computer Science Final Year Project at **Universiti Teknologi MARA (UiTM)**, tailored to the current UiTM Introductory Mandarin syllabus.
