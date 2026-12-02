#!/usr/bin/env python3
"""Synthesises assets/sounds/chime.wav, the short prayer-alert chime.

The sound is generated here from sine waves (no recording or sample is
used), so it is an original work released under CC0 1.0. Re-run to
reproduce the file byte for byte:  python3 tool/make_chime.py
"""
import math
import struct
import sys
import wave

RATE = 22050
SECONDS = 1.6
# A soft two-note bell: E5 then A5, each with a few inharmonic partials and an
# exponential decay, so it is gentle rather than piercing.
NOTES = [(0.0, 659.25), (0.28, 880.0)]
PARTIALS = [(1.0, 1.0), (2.01, 0.35), (3.02, 0.12)]


def sample(t):
    v = 0.0
    for start, freq in NOTES:
        dt = t - start
        if dt < 0:
            continue
        attack = min(1.0, dt / 0.006)
        env = attack * math.exp(-dt * 3.2)
        for mult, amp in PARTIALS:
            v += amp * env * math.sin(2 * math.pi * freq * mult * dt)
    return v * 0.32


def main(path):
    n = int(RATE * SECONDS)
    frames = bytearray()
    for i in range(n):
        fade = min(1.0, (n - i) / (RATE * 0.05))  # 50 ms fade-out, no click
        s = max(-1.0, min(1.0, sample(i / RATE) * fade))
        frames += struct.pack('<h', int(s * 32767))
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(bytes(frames))


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else 'assets/sounds/chime.wav')
