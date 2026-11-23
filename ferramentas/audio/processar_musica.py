"""Prepara as faixas do ACE-Step para o jogo: silêncio das pontas cortado, volume padronizado (-16 LUFS), início e fim emendados
(o final é sobreposto ao início com fade para o loop não ter corte) e conversão para Ogg Vorbis.

Uso: python processar_musica.py <entrada.flac> <saida.ogg> [--emenda 3.0]
"""
import sys, subprocess, tempfile, os, wave
import numpy as np

ent, sai = sys.argv[1], sys.argv[2]
emenda = float(sys.argv[sys.argv.index("--emenda") + 1]) if "--emenda" in sys.argv else 3.0
tmp = tempfile.mkdtemp(); a = os.path.join(tmp, "a.wav"); b = os.path.join(tmp, "b.wav")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", ent, "-af", "silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse,loudnorm=I=-16:TP=-1.5:LRA=11", "-ar", "44100", "-ac", "2", a], check=True)
with wave.open(a) as w:
    x = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, 2).astype(np.float32)
n = int(44100 * emenda)
cauda, x = x[-n:], x[:-n]
f = np.linspace(0, 1, n)[:, None]
x[:n] = x[:n] * np.sqrt(f) + cauda * np.sqrt(1 - f)   # crossfade de potência constante
with wave.open(b, "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes(np.clip(x, -32768, 32767).astype(np.int16).tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", b, "-c:a", "libvorbis", "-q:a", "5", sai], check=True)
print(sai, round(len(x) / 44100, 1), "s")
