"""Fabrique la sonnerie du minuteur : python outils/son.py"""
import wave
from pathlib import Path

import numpy as np

FE = 22050
SORTIE = Path(__file__).resolve().parent.parent / "assets" / "sons" / "minuteur.wav"


def coup(frequence: float, duree: float) -> np.ndarray:
    """Un coup de clochette."""
    t = np.arange(int(FE * duree)) / FE
    onde = np.sin(2 * np.pi * frequence * t) + 0.5 * np.sin(2 * np.pi * frequence * 2.76 * t)
    return onde * np.exp(-6 * t) * np.minimum(1, t / 0.004)


son = np.concatenate([coup(f, 0.28) for f in (1047, 1319, 1568) * 2] + [coup(2093, 0.9)])
pcm = (son / np.max(np.abs(son)) * 0.9 * 32767).astype("<i2")
with wave.open(str(SORTIE), "wb") as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(FE)
    f.writeframes(pcm.tobytes())
