"""Generates warm, cozy kalimba/music-box WAV sound effects, distinct per-pet
pentatonic combo notes (100% reliable across Android/iOS/Web without relying on
MediaPlayer.setPlaybackRate), and looping BGM.

Usage: python3 tool/generate_audio.py
"""
import math
import os
import struct
import wave

SAMPLE_RATE = 22050
SFX_RATE = 16000
OUT_DIR = "assets/audio"

# Rising C-major pentatonic scale across a full octave (clearly audible climb!)
PENTATONIC = [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50]


def write_wav(filename: str, samples: list[float], rate: int = SAMPLE_RATE) -> None:
    path = os.path.join(OUT_DIR, filename)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(rate)
        frames = bytearray()
        for s in samples:
            clamped = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(frames)


def bell_tone(
    freq: float,
    dur: float,
    vol: float = 0.5,
    decay: float = 8.0,
    rate: int = SAMPLE_RATE,
) -> list[float]:
    n = int(rate * dur)
    out = []
    for i in range(n):
        t = i / rate
        attack = min(1.0, t / 0.008)
        env = attack * math.exp(-decay * t)
        sig = math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(4 * math.pi * freq * t)
        out.append(sig * env * vol * 0.7)
    return out


def mix_at(dst: list[float], src: list[float], start_sec: float, rate: int = SAMPLE_RATE) -> None:
    start = int(start_sec * rate)
    for i, val in enumerate(src):
        idx = start + i
        if idx < len(dst):
            dst[idx] += val


def synth_pet_note(pet: str, base_freq: float) -> list[float]:
    """Distinct acoustic timbre per pet at the exact pentatonic pitch."""
    rate = SFX_RATE
    dur = 0.28
    n = int(rate * dur)
    buf = [0.0] * n

    for i in range(n):
        t = i / rate
        attack = min(1.0, t / 0.006)
        phase = 2.0 * math.pi * t

        if pet == "cat":
            # Silky upward meow-chirp glide + bright bell overtone
            glide = base_freq * (0.94 + 0.14 * min(1.0, t / 0.11))
            env = attack * math.exp(-9.0 * t)
            buf[i] = (
                0.78 * math.sin(2 * math.pi * glide * t)
                + 0.30 * math.sin(4 * math.pi * glide * t)
                + 0.12 * math.sin(6 * math.pi * glide * t)
            ) * env * 0.55
        elif pet == "ginger_cat":
            # Bright sparkling music-box chime (higher octave sparkle)
            env = attack * math.exp(-8.5 * t)
            buf[i] = (
                0.68 * math.sin(phase * base_freq)
                + 0.36 * math.sin(phase * base_freq * 2.0)
                + 0.20 * math.sin(phase * base_freq * 3.0)
            ) * env * 0.52
        elif pet == "corgi":
            # Warm bouncy wood-marimba / low boop-bark
            f = base_freq * 0.68 * (1.0 - 0.14 * min(1.0, t / 0.06))
            env = attack * math.exp(-12.5 * t)
            buf[i] = (
                0.85 * math.sin(2 * math.pi * f * t)
                + 0.38 * math.sin(4 * math.pi * f * t)
            ) * env * 0.64
        elif pet == "bunny":
            # Crisp, airy high double-blip pop
            f = base_freq * 1.25
            env = attack * math.exp(-15.0 * t)
            sig = math.sin(phase * f) + 0.18 * math.sin(phase * f * 2.0)
            if t > 0.065:
                t2 = t - 0.065
                env2 = min(1.0, t2 / 0.004) * math.exp(-16.0 * t2)
                sig = sig * env + (math.sin(2 * math.pi * f * 1.25 * t2) * env2 * 0.85)
                buf[i] = sig * 0.42
            else:
                buf[i] = sig * env * 0.48
        elif pet == "capybara":
            # Mellow deep kalimba/woodblock chill tone
            f = base_freq * 0.55
            env = attack * math.exp(-7.5 * t)
            buf[i] = (
                0.92 * math.sin(phase * f)
                + 0.18 * math.sin(phase * f * 2.0)
            ) * env * 0.62
        elif pet == "fox":
            # Playful quick plucked harp arpeggio
            env = attack * math.exp(-11.0 * t)
            buf[i] = (
                0.70 * math.sin(phase * base_freq)
                + 0.42 * math.sin(phase * base_freq * 2.0) * math.exp(-8.0 * t)
                + 0.18 * math.sin(phase * base_freq * 4.0) * math.exp(-18.0 * t)
            ) * env * 0.55
        elif pet == "panda":
            # Hollow cozy bamboo tube plink (odd harmonic!)
            f = base_freq * 0.82
            env = attack * math.exp(-10.0 * t)
            buf[i] = (
                0.85 * math.sin(phase * f)
                + 0.34 * math.sin(phase * f * 3.0) * math.exp(-14.0 * t)
            ) * env * 0.55
        else:  # owl
            # Soft airy flute / gentle hoot harmonic
            f = base_freq * 0.90
            att = min(1.0, t / 0.022)
            vib = 1.0 + 0.012 * math.sin(2 * math.pi * 6.5 * t)
            env = att * math.exp(-6.5 * t)
            buf[i] = (
                0.90 * math.sin(2 * math.pi * f * vib * t)
                + 0.16 * math.sin(4 * math.pi * f * vib * t)
            ) * env * 0.56

    return buf


import random


def make_sfx_ui() -> list[float]:
    """Soft, tiny warm wooden pop for tabs, buttons & room interactions."""
    return bell_tone(640.0, 0.065, vol=0.28, decay=44.0)


def make_sfx_tap() -> list[float]:
    """Realistic cozy two-stroke felt-tip/pencil X cross-out sound ('shk-shk!')."""
    rng = random.Random(42)
    dur = 0.145
    n = int(SAMPLE_RATE * dur)
    buf = [0.0] * n

    def add_stroke(start_s: float, length_s: float, hp: float, lp: float, vol: float) -> None:
        start = int(start_s * SAMPLE_RATE)
        length = int(length_s * SAMPLE_RATE)
        prev = 0.0
        lp_state = 0.0
        for i in range(length):
            idx = start + i
            if idx >= n:
                break
            u = i / max(1, length - 1)
            # Smooth brisk pen-stroke envelope (quick catch, crisp tail).
            env = math.sin(math.pi * u) ** 0.72
            # Subtle paper-grain amplitude texture.
            grain = 0.8 + 0.2 * math.sin(2 * math.pi * 110 * u)
            white = rng.uniform(-1.0, 1.0)
            # Simple 1-pole high-pass + low-pass band filter for crisp paper scratch.
            hp_sig = white - hp * prev
            prev = white
            lp_state = lp_state + lp * (hp_sig - lp_state)
            buf[idx] += lp_state * env * grain * vol

    # First diagonal stroke (slightly lower/softer).
    add_stroke(0.0, 0.056, hp=0.72, lp=0.38, vol=0.52)
    # Second crossing stroke (tiny pause, slightly brighter).
    add_stroke(0.068, 0.058, hp=0.78, lp=0.45, vol=0.56)
    return buf


def make_sfx_pet() -> list[float]:
    buf = [0.0] * int(SAMPLE_RATE * 0.34)
    mix_at(buf, bell_tone(523.25, 0.22, vol=0.45, decay=11.0), 0.0)
    mix_at(buf, bell_tone(783.99, 0.26, vol=0.45, decay=9.0), 0.075)
    return buf


def make_sfx_error() -> list[float]:
    buf = [0.0] * int(SAMPLE_RATE * 0.28)
    mix_at(buf, bell_tone(220.0, 0.14, vol=0.5, decay=14.0), 0.0)
    mix_at(buf, bell_tone(165.0, 0.18, vol=0.5, decay=12.0), 0.08)
    return buf


def make_sfx_hint() -> list[float]:
    buf = [0.0] * int(SAMPLE_RATE * 0.32)
    mix_at(buf, bell_tone(880.0, 0.24, vol=0.36, decay=10.0), 0.0)
    mix_at(buf, bell_tone(1174.66, 0.25, vol=0.28, decay=10.0), 0.06)
    return buf


def make_sfx_win() -> list[float]:
    notes = [523.25, 659.25, 783.99, 1046.50]
    buf = [0.0] * int(SAMPLE_RATE * 0.85)
    for i, f in enumerate(notes):
        mix_at(buf, bell_tone(f, 0.48, vol=0.42, decay=6.0), i * 0.095)
    return buf


def make_bgm_cozy() -> list[float]:
    dur = 12.0
    buf = [0.0] * int(SAMPLE_RATE * dur)
    chords = [
        (0.0, [261.63, 329.63, 392.00, 523.25]),
        (3.0, [220.00, 261.63, 329.63, 440.00]),
        (6.0, [174.61, 220.00, 261.63, 349.23]),
        (9.0, [196.00, 246.94, 293.66, 392.00]),
    ]
    melody = [
        (0.5, 659.25), (1.25, 783.99), (2.0, 659.25),
        (3.5, 523.25), (4.25, 659.25), (5.0, 587.33),
        (6.5, 523.25), (7.25, 440.00), (8.0, 523.25),
        (9.5, 587.33), (10.25, 493.88), (11.0, 523.25),
    ]
    for start, notes in chords:
        for j, freq in enumerate(notes):
            mix_at(buf, bell_tone(freq, 2.2, vol=0.12, decay=1.8), start + j * 0.16)
    for start, freq in melody:
        mix_at(buf, bell_tone(freq, 1.3, vol=0.15, decay=2.8), start)
    return buf


def warm_pad(freq: float, dur: float, vol: float = 0.08) -> list[float]:
    """Soft silky electric-piano/pad chord voice (zero noise!)."""
    n = int(SAMPLE_RATE * dur)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        att = min(1.0, t / 0.14)
        rel = min(1.0, (dur - t) / 0.35)
        env = att * rel
        sig = (
            0.75 * math.sin(2 * math.pi * freq * t)
            + 0.25 * math.sin(2 * math.pi * freq * 2.0 * t)
        )
        out.append(sig * env * vol)
    return out


def make_bgm_rain() -> list[float]:
    """Genuinely melodic cozy kalimba waltz (16s seamless loop in F major, ZERO noise!)."""
    dur = 16.0
    buf = [0.0] * int(SAMPLE_RATE * dur)
    # Warm Fmaj7 -> Dm7 -> Bbmaj7 -> C6 progression (4s per chord).
    chords = [
        (0.0, 174.61, [261.63, 329.63, 349.23, 440.00]),  # Fmaj7
        (4.0, 146.83, [220.00, 261.63, 293.66, 349.23]),  # Dm7
        (8.0, 116.54, [233.08, 293.66, 349.23, 440.00]),  # Bbmaj7
        (12.0, 130.81, [196.00, 261.63, 329.63, 440.00]), # C6
    ]
    for start, bass, pad_notes in chords:
        mix_at(buf, warm_pad(bass, 3.85, vol=0.10), start)
        for p in pad_notes:
            mix_at(buf, warm_pad(p, 3.7, vol=0.055), start)
        # Gentle rhythmic bass pluck on beat 1 & 3.
        mix_at(buf, bell_tone(bass * 2.0, 0.9, vol=0.13, decay=3.6), start)
        mix_at(buf, bell_tone(bass * 2.0, 0.7, vol=0.09, decay=4.2), start + 2.0)

    # Catchy, relaxed kalimba melody across 16s!
    melody = [
        # Bar 1 (Fmaj7)
        (0.0, 698.46), (0.5, 659.25), (1.0, 587.33), (1.5, 523.25),
        (2.0, 659.25), (2.75, 523.25), (3.25, 587.33),
        # Bar 2 (Dm7)
        (4.0, 698.46), (4.5, 880.00), (5.25, 783.99), (6.0, 698.46),
        (6.75, 587.33), (7.25, 523.25),
        # Bar 3 (Bbmaj7)
        (8.0, 587.33), (8.5, 698.46), (9.0, 659.25), (9.5, 587.33),
        (10.0, 523.25), (10.75, 440.00), (11.25, 523.25),
        # Bar 4 (C6 -> gentle turnaround to F)
        (12.0, 587.33), (12.75, 659.25), (13.5, 783.99),
        (14.25, 659.25), (15.0, 523.25),
    ]
    for start, freq in melody:
        mix_at(buf, bell_tone(freq, 1.15, vol=0.20, decay=3.2), start)
        # Subtle sparkle octave ghost note.
        mix_at(buf, bell_tone(freq * 2.0, 0.55, vol=0.045, decay=6.0), start)
    return buf


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    print("Generating Meowdoku cozy audio assets...")
    write_wav("sfx_tap.wav", make_sfx_tap())
    write_wav("sfx_ui.wav", make_sfx_ui())
    write_wav("sfx_pet.wav", make_sfx_pet())
    write_wav("sfx_error.wav", make_sfx_error())
    write_wav("sfx_hint.wav", make_sfx_hint())
    write_wav("sfx_win.wav", make_sfx_win())
    write_wav("bgm_cozy.wav", make_bgm_cozy())
    write_wav("bgm_rain.wav", make_bgm_rain())

    pets = ["cat", "ginger_cat", "corgi", "bunny", "capybara", "fox", "panda", "owl"]
    for pet in pets:
        for idx, freq in enumerate(PENTATONIC, start=1):
            write_wav(f"sfx_pet_{pet}_{idx}.wav", synth_pet_note(pet, freq), rate=SFX_RATE)
    total_kb = sum(
        os.path.getsize(os.path.join(OUT_DIR, f))
        for f in os.listdir(OUT_DIR)
        if f.endswith(".wav")
    ) / 1024
    print(f"Done! Total audio size: {total_kb:.1f} KB")


if __name__ == "__main__":
    main()
