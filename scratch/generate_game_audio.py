import os
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 22050  # Clean retro 16-bit sample rate, compact APK footprint

BGM_DIR = "assets/audio/bgm"
SFX_DIR = "assets/audio/sfx"
os.makedirs(BGM_DIR, exist_ok=True)
os.makedirs(SFX_DIR, exist_ok=True)


def save_wav(path: str, audio: np.ndarray, peak: float = 0.85) -> None:
    max_val = np.max(np.abs(audio))
    if max_val > 1e-6:
        audio = audio / max_val * peak
    pcm = np.clip(audio * 32767.0, -32767.0, 32767.0).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def lowpass(data: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    nyq = 0.5 * SR
    b, a = butter(order, min(cutoff / nyq, 0.95), btype="low")
    return lfilter(b, a, data)


def highpass(data: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    nyq = 0.5 * SR
    b, a = butter(order, max(cutoff / nyq, 0.01), btype="high")
    return lfilter(b, a, data)


def add_reverb_tail(audio: np.ndarray, delays_ms=(45, 95, 165, 250, 360), decays=(0.32, 0.24, 0.17, 0.11, 0.07)) -> np.ndarray:
    """Adds a rich spatial echo/reverb decay so extended SFX sound natural as they fade out."""
    out = audio.copy()
    n = len(audio)
    for d_ms, gain in zip(delays_ms, decays):
        d_samp = int(d_ms * 0.001 * SR)
        if d_samp < n:
            out[d_samp:] += audio[:n - d_samp] * gain
    return out


def apply_smooth_fade_out(audio: np.ndarray, fade_sec: float = 0.85) -> np.ndarray:
    """Applies a smooth raised-cosine + exponential fade-out over the last fade_sec seconds to exact zero."""
    out = audio.copy()
    n = len(out)
    fade_n = min(int(fade_sec * SR), int(n * 0.65))
    if fade_n > 0:
        t_norm = np.linspace(0.0, 1.0, fade_n)
        # Smooth cosine curve combined with gentle exponential decay
        fade_curve = 0.5 * (1.0 + np.cos(np.pi * t_norm)) * np.exp(-2.2 * t_norm)
        fade_curve[-1] = 0.0
        out[-fade_n:] *= fade_curve
    return out


def midi_to_freq(midi: int) -> float:
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def osc_pulse(freq_arr: np.ndarray, duty: float = 0.5) -> np.ndarray:
    phase = np.cumsum(freq_arr / SR) % 1.0
    return np.where(phase < duty, 1.0, -1.0)


def osc_saw(freq_arr: np.ndarray) -> np.ndarray:
    phase = np.cumsum(freq_arr / SR) % 1.0
    return 2.0 * phase - 1.0


def osc_triangle(freq_arr: np.ndarray) -> np.ndarray:
    phase = np.cumsum(freq_arr / SR) % 1.0
    return 4.0 * np.abs(phase - 0.5) - 1.0


def osc_sine(freq_arr: np.ndarray) -> np.ndarray:
    phase = np.cumsum(freq_arr / SR)
    return np.sin(2.0 * np.pi * phase)


def adsr_env(n: int, attack: float = 0.01, decay: float = 0.08, sustain: float = 0.65, release: float = 0.06) -> np.ndarray:
    a = min(int(attack * SR), n)
    d = min(int(decay * SR), max(0, n - a))
    r = min(int(release * SR), max(0, n - a - d))
    s = max(0, n - a - d - r)
    parts = []
    if a > 0:
        parts.append(np.linspace(0.0, 1.0, a, endpoint=False))
    if d > 0:
        parts.append(np.linspace(1.0, sustain, d, endpoint=False))
    if s > 0:
        parts.append(np.full(s, sustain))
    if r > 0:
        parts.append(np.linspace(sustain, 0.0, r, endpoint=True))
    env = np.concatenate(parts) if parts else np.zeros(n)
    return env[:n]


def render_note(midi: int, dur_sec: float, wave_type: str = "pulse", duty: float = 0.25, vib_depth: float = 0.0) -> np.ndarray:
    n = int(round(dur_sec * SR))
    if n <= 0 or midi <= 0:
        return np.zeros(max(1, n))
    t = np.arange(n) / SR
    base_f = midi_to_freq(midi)
    freq = np.full(n, base_f)
    if vib_depth > 0.0:
        freq = freq * (1.0 + vib_depth * np.sin(2.0 * np.pi * 5.5 * t))
    if wave_type == "pulse":
        raw = osc_pulse(freq, duty)
        env = adsr_env(n, 0.008, 0.06, 0.55, min(0.06, dur_sec * 0.3))
    elif wave_type == "triangle":
        raw = osc_triangle(freq)
        env = adsr_env(n, 0.005, 0.04, 0.85, min(0.04, dur_sec * 0.25))
    elif wave_type == "arp":
        raw = osc_pulse(freq, 0.125)
        env = np.exp(-t * 9.0)
    else:
        raw = osc_sine(freq)
        env = adsr_env(n, 0.03, 0.10, 0.70, min(0.10, dur_sec * 0.35))
    return raw * env


def render_drum(kind: str, dur_sec: float) -> np.ndarray:
    n = int(round(dur_sec * SR))
    t = np.arange(n) / SR
    rng = np.random.default_rng(42)
    if kind == "kick":
        freq = 150.0 * np.exp(-t * 28.0) + 42.0
        return np.sin(2.0 * np.pi * np.cumsum(freq / SR)) * np.exp(-t * 14.0)
    elif kind == "snare":
        noise = rng.uniform(-1.0, 1.0, n)
        tone = np.sin(2.0 * np.pi * 190.0 * t) * np.exp(-t * 26.0)
        return (highpass(noise, 1100.0) * 0.7 + tone * 0.4) * np.exp(-t * 18.0)
    else:  # hihat
        noise = rng.uniform(-1.0, 1.0, n)
        return highpass(noise, 4500.0) * np.exp(-t * 45.0) * 0.5


def build_seamless_loop_track(bpm: float, steps: int, step_beats: float, melody, bass, arp=None, drums=None,
                              mel_type="pulse", mel_duty=0.25, cutoff=5200.0, peak=0.35):
    """
    Renders a 100% seamless loop by:
    1. Enforcing exact integer samples per step so bar boundaries align to the exact sample.
    2. Wrapping any note tails / reverb tails that extend past the loop end around to the loop start.
    3. Filtering across two full back-to-back cycles and extracting the 2nd cycle so filter state
       and waveform continuity match identically at the loop seam (zero click, zero volume dip).
    """
    step_samples = int(round((60.0 / bpm) * step_beats * SR))
    total_n = steps * step_samples
    buf = np.zeros(total_n)

    def place_cyclic(seq, fn):
        if not seq:
            return
        for idx, val in enumerate(seq):
            if val is None or (isinstance(val, (int, float)) and val <= 0):
                continue
            start = (idx % steps) * step_samples
            if isinstance(val, tuple):
                note, mult = val
            else:
                note, mult = val, 1.0
            dur_sec = (step_samples * mult) / SR
            clip = fn(note, dur_sec)
            # Wrap-add clip into cyclic buffer so overhanging release tails blend into loop start
            c_len = len(clip)
            if start + c_len <= total_n:
                buf[start:start + c_len] += clip
            else:
                first_part = total_n - start
                buf[start:] += clip[:first_part]
                rem = c_len - first_part
                if rem > 0:
                    buf[:rem] += clip[first_part:first_part + min(rem, total_n)]

    place_cyclic(melody, lambda m, d: render_note(m, d, mel_type, mel_duty, 0.004) * 0.48)
    place_cyclic(bass, lambda m, d: render_note(m, d, "triangle") * 0.55)
    if arp:
        place_cyclic(arp, lambda m, d: render_note(m, d, "arp") * 0.25)
    if drums:
        place_cyclic(drums, lambda k, d: render_drum(k, min(d, 0.22)) * 0.32)

    # Subtle room echo wrapped cyclically
    echo_delay = step_samples  # 1 eighth-note delay
    echo_buf = buf + 0.14 * np.roll(buf, echo_delay)

    # Filter 2 full cycles back-to-back and extract the 2nd cycle for steady-state filter continuity
    two_cycles = np.concatenate([echo_buf, echo_buf])
    filtered_two = lowpass(two_cycles, cutoff)
    seamless_cycle = filtered_two[total_n:2 * total_n].copy()

    # Micro 32-sample (~1.4ms) cyclic blend at boundary to guarantee zero sample jump
    blend = 32
    for i in range(blend):
        w = i / float(blend)
        # Blend last few samples smoothly toward first sample
        seamless_cycle[total_n - blend + i] = (1.0 - w) * seamless_cycle[total_n - blend + i] + w * seamless_cycle[0]

    return seamless_cycle, peak


def generate_bgm():
    # 1. Main Menu / Tabs: Warm Wuxia-Fantasy Pentatonic Chiptune (104 BPM, 64 eighth-note steps = 8 bars)
    # Ends on the dominant/pickup phrase that resolves directly back into bar 1 note 74 (D5)
    mel_menu = [
        (74, 2), 0, (76, 1), (79, 1), (81, 2), 0, (79, 2), 0,
        (76, 2), 0, (74, 1), (72, 1), (74, 3), 0, (76, 1), 0,
        (69, 2), 0, (72, 1), (74, 1), (76, 2), 0, (79, 2), 0,
        (81, 2), 0, (79, 1), (76, 1), (74, 3), 0, (81, 1), 0,
        (86, 2), 0, (84, 1), (81, 1), (79, 2), 0, (76, 2), 0,
        (79, 2), 0, (76, 1), (74, 1), (72, 3), 0, (69, 1), 0,
        (74, 2), 0, (76, 1), (79, 1), (81, 2), 0, (76, 2), 0,
        (74, 2), 0, (72, 1), (69, 1), (72, 2), 0, (69, 2), 0,
    ]
    bass_menu = [
        (50, 4), 0, 0, 0, (45, 4), 0, 0, 0,
        (48, 4), 0, 0, 0, (50, 4), 0, 0, 0,
        (45, 4), 0, 0, 0, (48, 4), 0, 0, 0,
        (50, 4), 0, 0, 0, (45, 4), 0, 0, 0,
    ] * 2
    arp_menu = [62, 69, 74, 69, 57, 64, 69, 64, 60, 67, 72, 67, 62, 69, 74, 69] * 4
    buf, pk = build_seamless_loop_track(104, 64, 0.5, mel_menu, bass_menu, arp_menu, None, "pulse", 0.25, 4200.0, 0.32)
    save_wav(f"{BGM_DIR}/bgm_menu.wav", buf, pk)

    # 2. Campfire: Slow, soothing, calm study chiptune (74 BPM, 64 eighth-note steps = 8 bars)
    # Fixed bass & arp to exact 16-step (2-bar) harmonic cycles x 4 = 64 steps so the loop resolves cleanly
    mel_camp = [
        (72, 3), 0, 0, (76, 1), (79, 3), 0, 0, (76, 1),
        (74, 3), 0, 0, (72, 1), (69, 3), 0, 0, (71, 1),
        (67, 3), 0, 0, (69, 1), (72, 3), 0, 0, (74, 1),
        (72, 3), 0, 0, (69, 1), (67, 3), 0, 0, (71, 1),
        (76, 3), 0, 0, (79, 1), (81, 3), 0, 0, (79, 1),
        (76, 3), 0, 0, (74, 1), (72, 3), 0, 0, (71, 1),
        (69, 3), 0, 0, (72, 1), (74, 3), 0, 0, (76, 1),
        (74, 3), 0, 0, (71, 1), (67, 3), 0, 0, (71, 1),
    ]
    # Exact 16-step chord progression (C -> Am -> F -> G) repeated 4 times = 64 steps
    bass_camp = [
        (48, 4), 0, 0, 0, (45, 4), 0, 0, 0,
        (41, 4), 0, 0, 0, (43, 4), 0, 0, 0,
    ] * 4
    arp_camp = [
        60, 64, 67, 72, 57, 60, 64, 69,
        53, 57, 60, 65, 55, 59, 62, 67,
    ] * 4
    buf, pk = build_seamless_loop_track(74, 64, 0.5, mel_camp, bass_camp, arp_camp, None, "sine", 0.5, 2600.0, 0.28)
    save_wav(f"{BGM_DIR}/bgm_campfire.wav", buf, pk)

    # 3. Normal Battle: Lower-intensity rhythmic fantasy chiptune (124 BPM, 64 eighth-note steps)
    # Bar 8 ends on dominant E/G# pickup leading seamlessly back to A minor root (69)
    mel_bat = [
        (69, 1), (72, 1), (76, 2), 0, (74, 1), (72, 1), (71, 2), 0,
        (69, 1), (71, 1), (72, 2), 0, (67, 2), 0, (69, 2), 0,
        (72, 1), (76, 1), (79, 2), 0, (76, 1), (74, 1), (72, 2), 0,
        (74, 1), (72, 1), (71, 2), 0, (69, 2), 0, (71, 1), (72, 1),
        (69, 1), (72, 1), (76, 2), 0, (74, 1), (72, 1), (71, 2), 0,
        (69, 1), (71, 1), (72, 2), 0, (67, 2), 0, (69, 2), 0,
        (72, 1), (76, 1), (79, 2), 0, (76, 1), (74, 1), (72, 2), 0,
        (74, 1), (72, 1), (71, 2), 0, (68, 2), 0, (71, 2), 0,
    ]
    bass_bat = [45, 45, 57, 45, 43, 43, 55, 43, 41, 41, 53, 41, 40, 40, 52, 40] * 4
    drums_bat = ["kick", "hat", "snare", "hat"] * 16
    buf, pk = build_seamless_loop_track(124, 64, 0.5, mel_bat, bass_bat, None, drums_bat, "pulse", 0.25, 4600.0, 0.30)
    save_wav(f"{BGM_DIR}/bgm_battle_normal.wav", buf, pk)

    # 4. Boss Battle: Intense, clean, minimal-noise chiptune (148 BPM, 64 eighth-note steps)
    # Bar 8 ends on B4/D#5 turnaround resolving cleanly into E4 (64)
    mel_boss = [
        (64, 1), (67, 1), (71, 1), (76, 1), (75, 1), (76, 1), (79, 2), 0,
        (76, 1), (74, 1), (72, 1), (71, 1), (69, 2), 0, (71, 2), 0,
        (64, 1), (69, 1), (72, 1), (76, 1), (79, 1), (76, 1), (81, 2), 0,
        (79, 1), (76, 1), (74, 1), (72, 1), (71, 2), 0, (67, 2), 0,
        (76, 1), (76, 1), (79, 1), (76, 1), (74, 1), (74, 1), (76, 1), (74, 1),
        (72, 1), (72, 1), (74, 1), (72, 1), (71, 2), 0, (67, 2), 0,
        (69, 1), (71, 1), (72, 1), (74, 1), (76, 1), (79, 1), (83, 2), 0,
        (81, 1), (79, 1), (76, 1), (75, 1), (71, 2), 0, (66, 2), 0,
    ]
    bass_boss = [40, 40, 52, 40, 40, 40, 52, 40, 43, 43, 55, 43, 47, 47, 59, 47] * 4
    drums_boss = ["kick", "hat", "snare", "kick", "kick", "hat", "snare", "hat"] * 8
    buf, pk = build_seamless_loop_track(148, 64, 0.5, mel_boss, bass_boss, None, drums_boss, "pulse", 0.5, 5000.0, 0.34)
    save_wav(f"{BGM_DIR}/bgm_battle_boss.wav", buf, pk)

    # 5. Celestial Sovereign Dragon Boss: Grand, majestic, intense imperial Wuxia finale (160 BPM, 128 eighth-note steps = 16 bars)
    # Multi-layered harmonic lead + counter-brass + cascading guzheng arpeggio + driving war-drum gallop, warm & balanced (peak=0.25, not too loud)
    mel_sov = [
        # Phrase A: Imperial Dragon Awakening (D minor / Harmonic minor)
        (62, 2), 0, (65, 1), (69, 1), (74, 2), 0, (73, 1), (74, 1),
        (77, 2), 0, (76, 1), (74, 1), (69, 3), 0, (72, 1), 0,
        (70, 2), 0, (74, 1), (77, 1), (81, 2), 0, (79, 1), (77, 1),
        (76, 2), 0, (74, 1), (73, 1), (74, 3), 0, (69, 1), 0,
        # Phrase B: Ascent Through the Clouds
        (74, 1), (76, 1), (77, 2), 0, (76, 1), (77, 1), (79, 2), 0,
        (81, 2), 0, (79, 1), (77, 1), (76, 2), 0, (73, 2), 0,
        (74, 1), (77, 1), (81, 2), 0, (82, 1), (81, 1), (79, 2), 0,
        (77, 1), (76, 1), (74, 2), 0, (73, 2), 0, (69, 2), 0,
        # Phrase C: Climax of the 150 Heavenly Runes
        (86, 2), 0, (84, 1), (81, 1), (79, 2), 0, (81, 2), 0,
        (82, 2), 0, (81, 1), (77, 1), (76, 3), 0, (74, 1), 0,
        (79, 2), 0, (77, 1), (74, 1), (73, 2), 0, (76, 2), 0,
        (74, 2), 0, (70, 1), (69, 1), (67, 2), 0, (69, 2), 0,
        # Phrase D: Sovereign Resolution & Turnaround
        (62, 1), (65, 1), (69, 1), (74, 1), (77, 2), 0, (76, 1), (74, 1),
        (70, 1), (74, 1), (77, 1), (81, 1), (79, 2), 0, (77, 1), (76, 1),
        (74, 2), 0, (77, 2), 0, (81, 2), 0, (79, 2), 0,
        (77, 1), (76, 1), (74, 1), (70, 1), (69, 2), 0, (73, 2), 0,
    ]
    bass_sov = [
        38, 38, 50, 38, 38, 38, 50, 38, 38, 38, 50, 38, 45, 45, 57, 45,
        46, 46, 58, 46, 43, 43, 55, 43, 45, 45, 57, 45, 38, 38, 50, 45,
    ] * 4
    arp_sov = [
        62, 65, 69, 74, 69, 65, 62, 69, 62, 65, 69, 77, 69, 64, 61, 69,
        58, 62, 65, 70, 55, 58, 62, 67, 57, 61, 64, 69, 62, 65, 69, 73,
    ] * 4
    drums_sov = [
        "kick", "hat", "kick", "hat", "snare", "hat", "kick", "hat",
        "kick", "kick", "snare", "hat", "kick", "hat", "snare", "kick",
    ] * 8
    buf_lead, _ = build_seamless_loop_track(160, 128, 0.5, mel_sov, bass_sov, arp_sov, drums_sov, "pulse", 0.5, 3800.0, 0.25)
    # Add rich imperial fifth/third orchestral brass layer underneath for extra grandeur
    harm_sov = [(m[0] - 7, m[1]) if isinstance(m, tuple) else 0 for m in mel_sov]
    buf_harm, _ = build_seamless_loop_track(160, 128, 0.5, harm_sov, None, None, None, "triangle", 0.5, 3200.0, 0.14)
    buf_sov = np.tanh((buf_lead + buf_harm * 0.45) * 1.15)
    save_wav(f"{BGM_DIR}/bgm_battle_sovereign.wav", buf_sov, 0.25)
    print("Generated 5 seamless BGM tracks (including grand Celestial Sovereign theme).")


def generate_sfx():
    rng = np.random.default_rng(123)

    # 1. UI Click (Warm, low-pitch, relaxing tactile wood/mechanical switch click — NO high-pitched tone)
    n = int(0.075 * SR)
    t = np.arange(n) / SR
    # Soft warm low-mid body thump (260Hz -> 135Hz) + gentle wooden switch transient (520Hz)
    f_body = 260.0 * np.exp(-t * 58.0) + 135.0
    body = osc_triangle(f_body) * np.exp(-t * 48.0) * 0.78
    wood_tap = osc_sine(np.full(n, 510.0)) * np.exp(-t * 95.0) * 0.35
    soft_transient = lowpass(rng.uniform(-1.0, 1.0, n), 1400.0) * np.exp(-t * 140.0) * 0.25
    click = lowpass(body + wood_tap + soft_transient, 2100.0)
    click = apply_smooth_fade_out(click, fade_sec=0.035)
    save_wav(f"{SFX_DIR}/ui_click.wav", click, 0.52)

    # 2. The Erasure (Za Hando bass scrape + spatial void swipe + 1s dark sub-echo fade, 1.70s)
    n = int(1.70 * SR)
    t = np.arange(n) / SR
    f_bass = 220.0 * np.exp(-t * 3.0) + 42.0
    sub = np.tanh((osc_pulse(f_bass, 0.5) * 0.8 + osc_triangle(f_bass * 0.5) * 0.7) * 1.8)
    scrape = lowpass(rng.uniform(-1.0, 1.0, n), 1400.0) * np.exp(-np.abs(t - 0.20) * 9.0) * 0.85
    env = adsr_env(n, 0.015, 0.20, 0.55, 1.10)
    erasure = add_reverb_tail((sub + scrape) * env)
    erasure = apply_smooth_fade_out(lowpass(erasure, 2600.0), fade_sec=0.95)
    save_wav(f"{SFX_DIR}/sfx_erasure.wav", erasure, 0.88)

    # 3. Second Wind (golden ascending chime aura + shimmering harmonic sustain & fade, 1.85s)
    notes = [72, 76, 79, 84, 88, 91]
    n = int(1.85 * SR)
    chime = np.zeros(n)
    for i, m in enumerate(notes):
        s = int(i * 0.10 * SR)
        dur = 1.25 - i * 0.08
        c = render_note(m, dur, "sine", vib_depth=0.005) * 0.6 + render_note(m + 12, dur, "pulse", 0.25) * 0.22
        end = min(n, s + len(c))
        chime[s:end] += c[:end - s]
    chime = add_reverb_tail(chime, delays_ms=(60, 130, 220, 340, 480), decays=(0.38, 0.28, 0.20, 0.14, 0.09))
    chime = apply_smooth_fade_out(lowpass(chime, 6000.0), fade_sec=0.95)
    save_wav(f"{SFX_DIR}/sfx_second_wind_on.wav", chime, 0.75)

    # 4. Double Score (POW impact + cascading coin scatter + sparkling echo fade, 1.85s)
    n = int(1.85 * SR)
    t = np.arange(n) / SR
    pow_hit = np.tanh(np.sin(2.0 * np.pi * np.cumsum((280.0 * np.exp(-t * 18.0) + 55.0) / SR)) * 2.0) * np.exp(-t * 10.0)
    coins = np.zeros(n)
    for idx, off in enumerate([0.10, 0.19, 0.28, 0.38, 0.49, 0.62, 0.76]):
        s = int(off * SR)
        cn = render_note(88 + (idx % 4) * 3, 0.45, "pulse", 0.25) * (0.48 * (0.88 ** idx))
        end = min(n, s + len(cn))
        coins[s:end] += cn[:end - s]
    dbl = add_reverb_tail(pow_hit + coins)
    dbl = apply_smooth_fade_out(lowpass(dbl, 6500.0), fade_sec=0.90)
    save_wav(f"{SFX_DIR}/sfx_double_score_pop.wav", dbl, 0.82)

    # 5. Time Stop Drop (Heavy crunchy bass drop just like Time Erasure + Za Warudo warp + smooth fade, 2.20s)
    n = int(2.20 * SR)
    t = np.arange(n) / SR
    # Heavy pulse + sub-triangle bass drop (same crunchy harmonic punch as Time Erasure, pitching down hard)
    drop_f = 195.0 * np.exp(-t * 3.2) + 38.0
    heavy_bass = (
        osc_pulse(drop_f, 0.5) * 0.85
        + osc_triangle(drop_f * 0.5) * 0.75
        + osc_saw(drop_f * 2.0) * 0.35 * np.exp(-t * 4.5)
    )
    # Drive through warm saturation so the heavy drop hits hard on all speakers
    heavy_bass = np.tanh(heavy_bass * 2.2) * adsr_env(n, 0.01, 0.25, 0.75, 1.35) * 0.90
    # Za Warudo time-warp downward phase sweep & glitch crunch at the impact
    warp_f = 950.0 * np.exp(-t * 5.5) + 48.0 + 25.0 * np.sin(2.0 * np.pi * 16.0 * t) * np.exp(-t * 3.0)
    warp_layer = osc_pulse(warp_f, 0.25) * np.exp(-t * 3.2) * 0.42
    # Deep impact thump + spatial pressure noise burst
    thump_noise = lowpass(rng.uniform(-1.0, 1.0, n), 1600.0) * np.exp(-np.abs(t - 0.12) * 8.0) * 0.65
    ts_drop = add_reverb_tail(heavy_bass + warp_layer + thump_noise)
    ts_drop = apply_smooth_fade_out(lowpass(ts_drop, 3400.0), fade_sec=1.05)
    save_wav(f"{SFX_DIR}/sfx_time_stop_drop.wav", ts_drop, 0.92)

    # 6. Time Stop Drone (low sub-bass drone + ticking clock motif + smooth fade-out, 3.00s)
    n = int(3.00 * SR)
    t = np.arange(n) / SR
    drone = (
        osc_triangle(np.full(n, 55.0)) * 0.55
        + np.sin(2.0 * np.pi * 56.5 * t) * 0.45
        + osc_pulse(np.full(n, 110.0), 0.5) * 0.15
    ) * 0.55
    ticks = np.zeros(n)
    for beat in [0.0, 0.5, 1.0, 1.5, 2.0, 2.5]:
        s = int(beat * SR)
        tk_n = int(0.06 * SR)
        tk_t = np.arange(tk_n) / SR
        tk = highpass(rng.uniform(-1.0, 1.0, tk_n), 2800.0) * np.exp(-tk_t * 85.0) * 0.65
        tk += np.sin(2.0 * np.pi * 1650.0 * tk_t) * np.exp(-tk_t * 95.0) * 0.45
        ticks[s:s + tk_n] += tk
    ts_drone = add_reverb_tail(drone + ticks)
    ts_drone = apply_smooth_fade_out(lowpass(ts_drone, 4500.0), fade_sec=0.90)
    save_wav(f"{SFX_DIR}/sfx_time_stop_drone.wav", ts_drone, 0.60)

    # 7. Revert (Mandom clock rewind sweep + echoing tape spin down fade, 1.75s)
    n = int(1.75 * SR)
    t = np.arange(n) / SR
    # Upward rewind sweep during first 0.85s, followed by resonant clockwork tail fading out
    rev_f = np.where(t < 0.85, 380.0 + 950.0 * (t / 0.85), 1330.0 * np.exp(-(t - 0.85) * 2.5) + 220.0)
    rev_f += 85.0 * np.sin(2.0 * np.pi * 19.0 * t) * np.exp(-t * 1.4)
    rev = osc_triangle(rev_f) * 0.55 + osc_pulse(rev_f * 0.5, 0.25) * 0.32
    rev = rev * adsr_env(n, 0.02, 0.18, 0.65, 1.05)
    rev = add_reverb_tail(rev)
    rev = apply_smooth_fade_out(lowpass(rev, 5200.0), fade_sec=0.90)
    save_wav(f"{SFX_DIR}/sfx_revert.wav", rev, 0.80)

    # 8. Frenzy (fiery ignition roar + rising power chord + crackling flame fade, 1.80s)
    n = int(1.80 * SR)
    t = np.arange(n) / SR
    fire_noise = lowpass(rng.uniform(-1.0, 1.0, n), 1900.0) * adsr_env(n, 0.04, 0.25, 0.55, 1.15) * 0.75
    chord = (
        render_note(64, 1.80, "pulse", 0.25, vib_depth=0.006)
        + render_note(71, 1.80, "pulse", 0.25, vib_depth=0.006)
        + render_note(76, 1.80, "pulse", 0.25, vib_depth=0.006)
    ) * 0.34
    frenzy = add_reverb_tail(fire_noise + chord)
    frenzy = apply_smooth_fade_out(lowpass(frenzy, 4800.0), fade_sec=0.95)
    save_wav(f"{SFX_DIR}/sfx_frenzy.wav", frenzy, 0.84)

    # 9. The Truth (HARD-HITTING Thunder Strike: explosive impact slam + electric crack + heavy rolling bass rumble, 1.85s)
    n = int(1.85 * SR)
    t = np.arange(n) / SR
    # Layer A: Initial devastating lightning bolt impact punch (0.0s) + secondary shockwave punch (0.08s)
    impact_f1 = 320.0 * np.exp(-t * 28.0) + 36.0
    impact_1 = np.tanh(
        (osc_pulse(impact_f1, 0.5) * 0.9 + osc_triangle(impact_f1 * 0.5) * 0.8) * 2.8
    ) * np.exp(-t * 7.5)
    t2 = np.maximum(0.0, t - 0.085)
    impact_f2 = 240.0 * np.exp(-t2 * 22.0) + 34.0
    impact_2 = (t >= 0.085) * np.tanh(
        (osc_pulse(impact_f2, 0.5) * 0.85 + osc_triangle(impact_f2 * 0.5) * 0.85) * 2.5
    ) * np.exp(-t2 * 5.0) * 0.85
    # Layer B: Sharp high-voltage electric arc SNAP/CRACK at the strike instant
    zap_f = 2400.0 * np.exp(-t * 18.0) + 120.0
    zap = osc_pulse(zap_f, 0.25) * np.exp(-t * 11.0) * 0.75
    crack_noise = highpass(rng.uniform(-1.0, 1.0, n), 1200.0) * np.exp(-t * 14.0) * 0.95
    # Layer C: Heavy rolling thunder roar & chest-rattling low-end rumble that decays across 1.85s
    rumble_mod = 0.65 + 0.35 * np.sin(2.0 * np.pi * 11.0 * t + 1.5 * np.sin(2.0 * np.pi * 3.5 * t))
    thunder_roar = lowpass(rng.uniform(-1.0, 1.0, n), 1450.0) * rumble_mod * adsr_env(n, 0.005, 0.25, 0.60, 1.25) * 1.10
    sub_boom = osc_triangle(75.0 * np.exp(-t * 2.2) + 35.0) * adsr_env(n, 0.005, 0.30, 0.55, 1.20) * 0.85
    thunder = np.tanh((impact_1 + impact_2 + zap + crack_noise + thunder_roar + sub_boom) * 1.35)
    thunder = add_reverb_tail(thunder, delays_ms=(55, 125, 215, 330, 470), decays=(0.40, 0.30, 0.22, 0.15, 0.09))
    thunder = apply_smooth_fade_out(lowpass(thunder, 4800.0), fade_sec=0.95)
    save_wav(f"{SFX_DIR}/sfx_truth_thunder.wav", thunder, 0.94)

    # 10. One Above All Shield Break (heavy resonant metallic/crystal shatter + ringing debris fade, 1.80s)
    n = int(1.80 * SR)
    t = np.arange(n) / SR
    clang = (
        osc_pulse(np.full(n, 290.0), 0.5) * 0.5
        + osc_pulse(np.full(n, 435.0), 0.25) * 0.4
        + osc_sine(np.full(n, 870.0)) * 0.35
    ) * np.exp(-t * 3.8)
    shatter = highpass(rng.uniform(-1.0, 1.0, n), 1600.0) * np.exp(-t * 5.5) * 0.85
    thud = np.tanh(np.sin(2.0 * np.pi * np.cumsum((165.0 * np.exp(-t * 16.0) + 42.0) / SR)) * 2.0) * np.exp(-t * 7.0) * 0.85
    # Secondary crystal shard chimes during tail
    shards = np.zeros(n)
    for idx, off in enumerate([0.12, 0.24, 0.38, 0.55, 0.74]):
        s = int(off * SR)
        sh = render_note(84 + (idx % 3) * 5, 0.55, "sine") * (0.35 * (0.82 ** idx))
        end = min(n, s + len(sh))
        shards[s:end] += sh[:end - s]
    shield_brk = add_reverb_tail(clang + shatter + thud + shards)
    shield_brk = apply_smooth_fade_out(lowpass(shield_brk, 5400.0), fade_sec=0.95)
    save_wav(f"{SFX_DIR}/sfx_shield_break.wav", shield_brk, 0.88)

    # 11. Time Erasure (King Crimson heavy bass drop + spatial skip + glitch slice + smooth fade, 2.05s)
    n = int(2.05 * SR)
    t = np.arange(n) / SR
    kc_f = 140.0 * np.exp(-t * 2.2) + 40.0
    kc_bass = np.tanh((osc_pulse(kc_f, 0.5) * 0.8 + osc_triangle(kc_f * 0.5) * 0.65) * 1.9)
    kc_bass *= adsr_env(n, 0.02, 0.25, 0.65, 1.25) * 0.82
    glitch = osc_pulse(np.where((np.arange(n) // 600) % 2 == 0, 880.0, 310.0), 0.125) * np.exp(-np.abs(t - 0.38) * 7.5) * 0.42
    skip_noise = lowpass(rng.uniform(-1.0, 1.0, n), 1900.0) * np.exp(-np.abs(t - 0.48) * 6.5) * 0.65
    kc_total = add_reverb_tail(kc_bass + glitch + skip_noise)
    kc_total = apply_smooth_fade_out(lowpass(kc_total, 3600.0), fade_sec=1.00)
    save_wav(f"{SFX_DIR}/sfx_time_erasure.wav", kc_total, 0.90)

    # 12. Super Saiyan Aura (golden ki flare + sustained pulsing hum + smooth fade, 2.00s)
    n = int(2.00 * SR)
    t = np.arange(n) / SR
    pulse_lfo = 0.75 + 0.25 * np.sin(2.0 * np.pi * 13.0 * t)
    ki_whoosh = lowpass(rng.uniform(-1.0, 1.0, n), 2200.0) * pulse_lfo * adsr_env(n, 0.05, 0.25, 0.55, 1.20) * 0.68
    ki_hum = (
        osc_triangle(np.full(n, 110.0))
        + 0.55 * osc_pulse(np.full(n, 220.5), 0.25)
    ) * pulse_lfo * adsr_env(n, 0.06, 0.20, 0.65, 1.20) * 0.52
    aura = add_reverb_tail(ki_whoosh + ki_hum)
    aura = apply_smooth_fade_out(lowpass(aura, 3800.0), fade_sec=0.95)
    save_wav(f"{SFX_DIR}/sfx_saiyan_aura.wav", aura, 0.80)

    # 13. Super Saiyan Hit Spark (punchy energy burst + heavy ki shockwave fade, 1.35s)
    n = int(1.35 * SR)
    t = np.arange(n) / SR
    burst_f = 780.0 * np.exp(-t * 12.0) + 58.0
    burst = np.tanh((osc_pulse(burst_f, 0.5) * 0.8 + osc_triangle(burst_f * 0.5) * 0.7) * 2.0) * np.exp(-t * 4.5) * 0.75
    spark = highpass(rng.uniform(-1.0, 1.0, n), 1400.0) * np.exp(-t * 7.5) * 0.65
    afterglow = osc_triangle(np.full(n, 116.0)) * np.exp(-t * 3.2) * 0.40
    hit = add_reverb_tail(burst + spark + afterglow)
    hit = apply_smooth_fade_out(lowpass(hit, 4800.0), fade_sec=0.80)
    save_wav(f"{SFX_DIR}/sfx_saiyan_hit.wav", hit, 0.86)

    # 14. Countdown Tick (3, 2, 1 — warm Wuxia woodblock / martial drum rim tap + fade, 0.45s)
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    tick_f = 540.0 * np.exp(-t * 28.0) + 290.0
    tick_tone = (osc_triangle(tick_f) * 0.75 + osc_sine(tick_f * 1.5) * 0.35) * np.exp(-t * 16.0)
    tick_rim = lowpass(rng.uniform(-1.0, 1.0, n), 2200.0) * np.exp(-t * 45.0) * 0.35
    cd_tick = apply_smooth_fade_out(add_reverb_tail(lowpass(tick_tone + tick_rim, 3400.0)), fade_sec=0.22)
    save_wav(f"{SFX_DIR}/sfx_countdown_tick.wav", cd_tick, 0.72)

    # 15. Countdown GO! (Battle start — resonant golden gong & bright fifth chord + fade, 0.95s)
    n = int(round(0.95 * SR))
    t = np.arange(n) / SR
    go_chord = (
        render_note(74, 0.95, "triangle") * 0.55
        + render_note(81, 0.95, "pulse", 0.25) * 0.35
        + render_note(86, 0.95, "sine") * 0.45
    )
    gong_shimmer = lowpass(rng.uniform(-1.0, 1.0, n), 3200.0) * np.exp(-t * 8.5) * 0.35
    cd_go = apply_smooth_fade_out(add_reverb_tail(lowpass(go_chord[:n] + gong_shimmer, 4800.0)), fade_sec=0.45)
    save_wav(f"{SFX_DIR}/sfx_countdown_go.wav", cd_go, 0.80)

    # 16. Victory Fanfare (Triumphant Wuxia pentatonic fanfare: D5 -> F#5 -> A5 -> D6, 1.95s)
    n = int(1.95 * SR)
    vic = np.zeros(n)
    vic_notes = [(74, 0.0, 0.28), (78, 0.16, 0.28), (81, 0.32, 0.30), (86, 0.50, 1.25)]
    for midi_n, start_s, dur_s in vic_notes:
        s = int(start_s * SR)
        lead = render_note(midi_n, dur_s, "pulse", 0.25, vib_depth=0.005) * 0.55 + render_note(midi_n - 12, dur_s, "triangle") * 0.45
        end = min(n, s + len(lead))
        vic[s:end] += lead[:end - s]
    # Add harmonic fifth under final note
    s_fin = int(0.50 * SR)
    harm = render_note(81, 1.25, "sine") * 0.35 + render_note(74, 1.25, "triangle") * 0.35
    end_fin = min(n, s_fin + len(harm))
    vic[s_fin:end_fin] += harm[:end_fin - s_fin]
    vic = apply_smooth_fade_out(add_reverb_tail(lowpass(vic, 5200.0)), fade_sec=0.85)
    save_wav(f"{SFX_DIR}/sfx_victory.wav", vic, 0.82)

    # 17. Defeat Sound (Somber descending Wuxia minor cadence: A4 -> F4 -> E4 -> D4, 1.85s)
    n = int(1.85 * SR)
    def_buf = np.zeros(n)
    def_notes = [(69, 0.0, 0.32), (65, 0.24, 0.32), (64, 0.48, 0.32), (62, 0.72, 1.05)]
    for midi_n, start_s, dur_s in def_notes:
        s = int(start_s * SR)
        lead = render_note(midi_n, dur_s, "triangle", vib_depth=0.004) * 0.60 + render_note(midi_n - 12, dur_s, "pulse", 0.5) * 0.32
        end = min(n, s + len(lead))
        def_buf[s:end] += lead[:end - s]
    def_buf = apply_smooth_fade_out(add_reverb_tail(lowpass(def_buf, 3200.0)), fade_sec=0.85)
    save_wav(f"{SFX_DIR}/sfx_defeat.wav", def_buf, 0.78)

    # 18. Title Card Smash Entrance (Heavy cinematic slam impact + rock/anvil crack + sub-bass thud, 1.45s)
    n = int(1.45 * SR)
    t = np.arange(n) / SR
    smash_f = 260.0 * np.exp(-t * 24.0) + 36.0
    smash_sub = np.tanh((osc_pulse(smash_f, 0.5) * 0.85 + osc_triangle(smash_f * 0.5) * 0.85) * 2.6) * np.exp(-t * 5.0)
    smash_crack = highpass(rng.uniform(-1.0, 1.0, n), 900.0) * np.exp(-t * 16.0) * 0.85
    smash_rumble = lowpass(rng.uniform(-1.0, 1.0, n), 650.0) * adsr_env(n, 0.005, 0.18, 0.45, 0.95) * 0.75
    title_smash = apply_smooth_fade_out(add_reverb_tail(lowpass(smash_sub + smash_crack + smash_rumble, 4200.0)), fade_sec=0.75)
    save_wav(f"{SFX_DIR}/sfx_title_smash.wav", title_smash, 0.92)

    # 19. Title Mandarin Banner Stamp (Crisp imperial seal stamp / scroll snap impact, 0.90s)
    n = int(round(0.90 * SR))
    t = np.arange(n) / SR
    stamp_f = 340.0 * np.exp(-t * 32.0) + 68.0
    stamp_thud = np.tanh(osc_triangle(stamp_f) * 2.2) * np.exp(-t * 11.0) * 0.85
    scroll_snap = lowpass(rng.uniform(-1.0, 1.0, n), 2800.0) * np.exp(-t * 24.0) * 0.65
    chime_accent = render_note(86, 0.90, "sine")[:n] * 0.28
    title_banner = apply_smooth_fade_out(add_reverb_tail(lowpass(stamp_thud + scroll_snap + chime_accent, 4600.0)), fade_sec=0.50)
    save_wav(f"{SFX_DIR}/sfx_title_banner.wav", title_banner, 0.84)

    # 20. Player White Sword Slash SFX (Crisp metallic blade whoosh + steel cut impact, 1.15s)
    n = int(1.15 * SR)
    t = np.arange(n) / SR
    whoosh_f = np.linspace(1450.0, 320.0, n)
    blade_ring = (osc_sine(np.full(n, 1680.0)) * 0.3 + osc_triangle(whoosh_f) * 0.45) * np.exp(-t * 11.0)
    slash_air = highpass(lowpass(rng.uniform(-1.0, 1.0, n), 4800.0), 900.0) * np.exp(-np.abs(t - 0.06) * 18.0) * 0.85
    hit_thud = np.tanh(osc_triangle(190.0 * np.exp(-t * 25.0) + 52.0) * 1.9) * np.exp(-t * 12.0) * 0.70
    sword_sfx = apply_smooth_fade_out(add_reverb_tail(lowpass(blade_ring + slash_air + hit_thud, 5400.0)), fade_sec=0.65)
    save_wav(f"{SFX_DIR}/sfx_sword_slash.wav", sword_sfx, 0.86)

    # 21. Grunt 3-Claw Slash SFX (Triple rapid spectral claw rip + eerie green flame swipe, 1.20s)
    n = int(1.20 * SR)
    t = np.arange(n) / SR
    claw_buf = np.zeros(n)
    for idx, off_s in enumerate([0.0, 0.055, 0.11]):
        s = int(off_s * SR)
        seg_n = n - s
        seg_t = np.arange(seg_n) / SR
        rip_f = (1280.0 - idx * 140.0) * np.exp(-seg_t * 18.0) + 180.0
        rip = (osc_saw(rip_f) * 0.45 + highpass(rng.uniform(-1.0, 1.0, seg_n), 1200.0) * 0.65) * np.exp(-seg_t * 14.0)
        claw_buf[s:] += rip * 0.65
    claw_sfx = apply_smooth_fade_out(add_reverb_tail(lowpass(claw_buf, 4600.0)), fade_sec=0.68)
    save_wav(f"{SFX_DIR}/sfx_claw_slash.wav", claw_sfx, 0.86)

    # 22. Huge Knight Black-Red Spear Pierce SFX (Armor-piercing lance thrust + heavy crimson impact, 1.25s)
    n = int(1.25 * SR)
    t = np.arange(n) / SR
    pierce_f = 620.0 * np.exp(-t * 22.0) + 44.0
    lance_punch = np.tanh((osc_pulse(pierce_f, 0.25) * 0.85 + osc_triangle(pierce_f * 0.5) * 0.8) * 2.4) * np.exp(-t * 7.5)
    metal_spike = (osc_sine(np.full(n, 940.0)) + 0.5 * osc_sine(np.full(n, 1410.0))) * np.exp(-t * 16.0) * 0.45
    thrust_air = lowpass(rng.uniform(-1.0, 1.0, n), 2600.0) * np.exp(-t * 13.0) * 0.70
    pierce_sfx = apply_smooth_fade_out(add_reverb_tail(lowpass(lance_punch + metal_spike + thrust_air, 4400.0)), fade_sec=0.72)
    save_wav(f"{SFX_DIR}/sfx_spear_pierce.wav", pierce_sfx, 0.90)

    # 23. Pumpkin Jack & Mummy King Curved Slash SFX (Wicked scythe/khopesh arc + dark pharaoh/autumn bite, 1.25s)
    n = int(1.25 * SR)
    t = np.arange(n) / SR
    curve_f = 920.0 * np.exp(-t * 14.0) + 110.0 + 35.0 * np.sin(2.0 * np.pi * 16.0 * t)
    scythe_arc = (osc_pulse(curve_f, 0.25) * 0.5 + osc_triangle(curve_f * 0.5) * 0.55) * np.exp(-t * 8.5)
    sand_swipe = lowpass(highpass(rng.uniform(-1.0, 1.0, n), 600.0), 3600.0) * np.exp(-np.abs(t - 0.08) * 14.0) * 0.80
    curse_sfx = apply_smooth_fade_out(add_reverb_tail(lowpass(scythe_arc + sand_swipe, 4600.0)), fade_sec=0.72)
    save_wav(f"{SFX_DIR}/sfx_curse_slash.wav", curse_sfx, 0.88)

    # 24. Dark Knight Fiery Slash SFX (Heavy greatsword cleave + blazing hellfire eruption, 1.35s)
    n = int(1.35 * SR)
    t = np.arange(n) / SR
    cleave_f = 280.0 * np.exp(-t * 18.0) + 42.0
    cleave_hit = np.tanh((osc_pulse(cleave_f, 0.5) * 0.8 + osc_saw(cleave_f) * 0.6) * 2.3) * np.exp(-t * 7.0)
    flame_roar = lowpass(rng.uniform(-1.0, 1.0, n), 2100.0) * adsr_env(n, 0.01, 0.16, 0.55, 0.85) * 0.90
    fire_slash = apply_smooth_fade_out(add_reverb_tail(lowpass(cleave_hit + flame_roar, 4400.0)), fade_sec=0.78)
    save_wav(f"{SFX_DIR}/sfx_fire_slash.wav", fire_slash, 0.90)

    print("Generated 24 SFX files (including new relaxing UI click, countdown, victory/defeat, title smash, and 5 combat slashes).")


if __name__ == "__main__":
    generate_bgm()
    generate_sfx()
