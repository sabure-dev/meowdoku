"""Generates warm, cozy kalimba/music-box WAV sound effects and looping BGM.

Usage: python3 tool/generate_audio.py
"""
import math
import os
import struct
import wave

SAMPLE_RATE = 22050
OUT_DIR = "assets/audio"


def write_wav(filename: str, samples: list[float]) -> None:
    path = os.path.join(OUT_DIR, filename)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(frames)
    kb = os.path.getsize(path) / 1024
    print(f"  {filename}: {len(samples) / SAMPLE_RATE:.2f}s ({kb:.1f} KB)")


def bell_tone(freq: float, dur: float, vol: float = 0.5, decay: float = 8.0) -> list[float]:
    n = int(SAMPLE_RATE * dur)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        attack = min(1.0, t / 0.008)
        env = attack * math.exp(-decay * t)
        # Fundamental + gentle warm overtone
        sig = math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(4 * math.pi * freq * t)
        out.append(sig * env * vol * 0.7)
    return out


def mix_at(dst: list[float], src: list[float], start_sec: float) -> None:
    start = int(start_sec * SAMPLE_RATE)
    for i, val in enumerate(src):
        idx = start + i
        if idx < len(dst):
            dst[idx] += val


def make_sfx_tap() -> list[float]:
    return bell_tone(560.0, 0.075, vol=0.38, decay=42.0)


def make_sfx_pet() -> list[float]:
    buf = [0.0] * int(SAMPLE_RATE * 0.34)
    mix_at(buf, bell_tone(523.25, 0.22, vol=0.45, decay=11.0), 0.0)   # C5
    mix_at(buf, bell_tone(783.99, 0.26, vol=0.45, decay=9.0), 0.075)  # G5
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
    notes = [523.25, 659.25, 783.99, 1046.50]  # C5 E5 G5 C6
    buf = [0.0] * int(SAMPLE_RATE * 0.85)
    for i, f in enumerate(notes):
        mix_at(buf, bell_tone(f, 0.48, vol=0.42, decay=6.0), i * 0.095)
    return buf


def make_bgm_cozy() -> list[float]:
    # Gentle 12-second looping music-box progression (C -> Am -> F -> G)
    dur = 12.0
    buf = [0.0] * int(SAMPLE_RATE * dur)
    chords = [
        (0.0, [261.63, 329.63, 392.00, 523.25]),  # Cmaj
        (3.0, [220.00, 261.63, 329.63, 440.00]),  # Amin
        (6.0, [174.61, 220.00, 261.63, 349.23]),  # Fmaj
        (9.0, [196.00, 246.94, 293.66, 392.00]),  # Gmaj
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


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    print("Generating Meowdoku cozy audio assets...")
    write_wav("sfx_tap.wav", make_sfx_tap())
    write_wav("sfx_pet.wav", make_sfx_pet())
    write_wav("sfx_error.wav", make_sfx_error())
    write_wav("sfx_hint.wav", make_sfx_hint())
    write_wav("sfx_win.wav", make_sfx_win())
    write_wav("bgm_cozy.wav", make_bgm_cozy())


if __name__ == "__main__":
    main()
