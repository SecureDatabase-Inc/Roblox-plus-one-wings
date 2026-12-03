#!/usr/bin/env python3
import json
import os
import subprocess

import numpy as np
from scipy import signal

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
LAYERS = os.path.join(HERE, "layers")
rng = np.random.default_rng(2512)

BASE = dict(wave_type=0, p_env_attack=0, p_env_sustain=0.05, p_env_punch=0, p_env_decay=0.2, p_base_freq=0.4,
            p_freq_limit=0, p_freq_ramp=0, p_freq_dramp=0, p_vib_strength=0, p_vib_speed=0, p_arp_mod=0, p_arp_speed=0,
            p_duty=0.5, p_duty_ramp=0, p_repeat_speed=0, p_pha_offset=0, p_pha_ramp=0, p_lpf_freq=1, p_lpf_ramp=0,
            p_lpf_resonance=0, p_hpf_freq=0, p_hpf_ramp=0)
SFXR = {
    "tick": dict(wave_type=0, p_base_freq=0.55, p_env_sustain=0.02, p_env_decay=0.13, p_env_punch=0.25, p_lpf_freq=0.5),
    "tick_soft": dict(wave_type=2, p_base_freq=0.72, p_env_sustain=0.02, p_env_decay=0.18),
    "coin": dict(wave_type=0, p_base_freq=0.5, p_env_sustain=0.04, p_env_decay=0.26, p_env_punch=0.45, p_arp_mod=0.45,
                 p_arp_speed=0.6, p_lpf_freq=0.75),
    "gain": dict(wave_type=2, p_base_freq=0.6, p_env_sustain=0.03, p_env_decay=0.15, p_env_punch=0.35, p_arp_mod=0.3,
                 p_arp_speed=0.58),
    "powerup": dict(wave_type=0, p_base_freq=0.3, p_freq_ramp=0.22, p_repeat_speed=0.55, p_env_sustain=0.22,
                    p_env_decay=0.3, p_duty=0.35, p_lpf_freq=0.65),
    "deny": dict(wave_type=0, p_base_freq=0.22, p_env_sustain=0.22, p_env_decay=0.3, p_arp_mod=-0.3, p_arp_speed=0.55,
                 p_lpf_freq=0.45),
    "crack1": dict(wave_type=3, p_base_freq=0.6, p_env_sustain=0.02, p_env_decay=0.1, p_env_punch=0.6, p_hpf_freq=0.25),
    "crack2": dict(wave_type=3, p_base_freq=0.45, p_env_sustain=0.03, p_env_decay=0.14, p_env_punch=0.5, p_hpf_freq=0.2),
    "beep": dict(wave_type=2, p_base_freq=0.48, p_env_sustain=0.2, p_env_decay=0.2),
    "go": dict(wave_type=2, p_base_freq=0.6, p_env_sustain=0.22, p_env_decay=0.28, p_env_punch=0.2),
    "zap_up": dict(wave_type=2, p_base_freq=0.35, p_freq_ramp=0.3, p_env_sustain=0.12, p_env_decay=0.2, p_vib_strength=0.15,
                   p_vib_speed=0.5),
    "sparkle": dict(wave_type=2, p_base_freq=0.82, p_env_sustain=0.18, p_env_decay=0.35, p_repeat_speed=0.72,
                    p_arp_mod=0.25, p_arp_speed=0.75, p_vib_strength=0.2, p_vib_speed=0.7),
    "pop": dict(wave_type=2, p_base_freq=0.3, p_freq_ramp=0.35, p_env_sustain=0.02, p_env_decay=0.1, p_env_punch=0.5),
}

def render_sfxr():
    layers = []
    for name, params in SFXR.items():
        p = dict(BASE)
        p.update(params)
        layers.append({"name": name, "params": p})
    os.makedirs(LAYERS, exist_ok=True)
    spec = os.path.join(LAYERS, "layers.json")
    with open(spec, "w") as f:
        json.dump(layers, f)
    subprocess.run(["node", os.path.join(HERE, "render-sfxr.js"), spec, LAYERS], check=True)
    return {n: np.fromfile(os.path.join(LAYERS, n + ".f32"), dtype="<f4").astype(np.float64) for n in SFXR}

def t_axis(dur):
    return np.arange(int(dur * SR)) / SR

def env_exp(n, attack=0.005, decay=0.3):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-np.maximum(t - attack, 0) / decay)

def bell(freq, dur, decay=0.5, bright=1.0):
    t = t_axis(dur)
    out = np.zeros_like(t)
    for ratio, amp, d in ((1, 1, 1), (2.0, 0.45 * bright, 0.6), (2.76, 0.3 * bright, 0.45), (5.4, 0.15 * bright, 0.25),
                          (8.93, 0.06 * bright, 0.15)):
        out += amp * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t / (decay * d))
    out *= np.clip(t / 0.003, 0, 1)
    return declick(out)

def declick(x, ms=25):
    n = min(len(x) // 3, int(ms / 1000 * SR))
    if n > 1:
        x[-n:] *= np.linspace(1, 0, n)
    return x

def tone(freq, dur, wave="sine", attack=0.01, decay=0.4, vib=0.0, vib_rate=6.0, glide_to=None):
    t = t_axis(dur)
    f = np.full_like(t, freq) if glide_to is None else freq * (glide_to / freq) ** (t / dur)
    f = f * (1 + vib * np.sin(2 * np.pi * vib_rate * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if wave == "sine":
        w = np.sin(ph)
    elif wave == "tri":
        w = 2 / np.pi * np.arcsin(np.sin(ph))
    else:
        w = sum(np.sin(k * ph) / k for k in (1, 3, 5, 7)) * 0.8
    return declick(w * env_exp(len(t), attack, decay))

def noise(dur):
    return rng.standard_normal(int(dur * SR))

def bandpass_sweep(x, f_from, f_to, q=1.2, steps=48):
    n = len(x)
    out = np.zeros(n)
    win = np.hanning(2 * (n // steps) + 2)
    hop = n // steps
    for i in range(steps + 1):
        a = max(0, i * hop - hop)
        b = min(n, i * hop + hop + 2)
        if b - a < 8:
            continue
        frac = i / steps
        fc = f_from * (f_to / f_from) ** frac
        lo, hi = fc / (1 + 1 / q), min(fc * (1 + 1 / q), SR / 2 - 100)
        sos = signal.butter(2, [lo, hi], btype="band", fs=SR, output="sos")
        seg = signal.sosfilt(sos, x[a:b])
        out[a:b] += seg * win[: b - a]
    return out

def lowpass(x, fc, order=2):
    return signal.sosfilt(signal.butter(order, fc, btype="low", fs=SR, output="sos"), x)

def highpass(x, fc, order=2):
    return signal.sosfilt(signal.butter(order, fc, btype="high", fs=SR, output="sos"), x)

def place(buf, x, at, gain=1.0, rate=1.0):
    if rate != 1.0:
        idx = np.arange(0, len(x) - 1, rate)
        x = np.interp(idx, np.arange(len(x)), x)
    i = int(at * SR)
    end = min(len(buf), i + len(x))
    if end > i:
        buf[i:end] += gain * x[: end - i]
    return buf

def reverb(x, wet=0.18, length=0.9, damp=3500):
    n = int(length * SR)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR / (length / 5))
    ir = lowpass(ir, damp)
    ir /= np.sqrt(np.sum(ir ** 2))
    tail = signal.fftconvolve(x, ir)
    dry = np.zeros(len(tail))
    dry[: len(x)] = x
    return dry * (1 - wet) + tail * wet

def finish(x, peak_db=-1.0, fade_in=0.002, fade_out=0.03, trim=True, rev=0.0):
    if rev > 0:
        x = reverb(x, wet=rev)
    x = np.tanh(x * 1.2) / np.tanh(1.2)
    if trim:
        nz = np.where(np.abs(x) > 1e-3 * np.max(np.abs(x)))[0]
        x = x[: nz[-1] + 1] if len(nz) else x
    fi, fo = min(int(fade_in * SR), len(x) // 4), min(int(fade_out * SR), len(x) // 3)
    x[:fi] *= np.linspace(0, 1, fi)
    x[-fo:] *= np.linspace(1, 0, fo)
    return x / np.max(np.abs(x)) * 10 ** (peak_db / 20)

def chord(notes, at_step, dur, decay, gain=1.0, kind="bell"):
    total = at_step * (len(notes) - 1) + dur
    buf = np.zeros(int(total * SR) + 1)
    for i, f in enumerate(notes):
        part = bell(f, dur, decay) if kind == "bell" else tone(f, dur, "sq", 0.005, decay)
        place(buf, part, i * at_step, gain)
    return buf

C5, E5, G5, C6, E6, G6, A5, D6, F5 = 523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0, 880.0, 1174.7, 698.46

def build(S):
    sounds = {}
    sounds["ui_click"] = (finish(place(place(np.zeros(int(0.12 * SR)), S["tick"], 0, 0.6), S["tick_soft"], 0, 0.5)),
                          "UI button press: soft plastic pop")
    sounds["ui_hover"] = (finish(S["tick_soft"] * 0.6, peak_db=-8), "UI hover: tiny tick (quiet)")
    gain = np.zeros(int(0.5 * SR))
    place(gain, S["gain"], 0, 0.7)
    place(gain, highpass(bandpass_sweep(noise(0.25), 2500, 7000), 1500) * env_exp(int(0.25 * SR), 0.01, 0.06), 0, 0.25)
    sounds["power_gain"] = (finish(gain, rev=0.08), "+1 Wing Power: quick rising glassy blip with an airy puff")
    train = np.zeros(int(0.45 * SR))
    place(train, lowpass(noise(0.3), 900) * env_exp(int(0.3 * SR), 0.004, 0.07), 0, 0.7)
    place(train, tone(150, 0.25, "sine", 0.003, 0.06, glide_to=90), 0, 0.8)
    place(train, S["gain"], 0.04, 0.35, rate=0.8)
    sounds["train_hit"] = (finish(train), "Training action: soft thump with a lift")
    sounds["coin"] = (finish(S["coin"], rev=0.1), "Coin pickup: two-note ping")
    feather = np.zeros(int(0.7 * SR))
    place(feather, bell(G6, 0.6, 0.25, 0.6), 0, 0.5)
    place(feather, bell(C6 * 1.5, 0.5, 0.2, 0.4), 0.06, 0.35)
    place(feather, bandpass_sweep(noise(0.45), 1800, 6000) * env_exp(int(0.45 * SR), 0.05, 0.12), 0, 0.35)
    sounds["feather"] = (finish(feather, rev=0.15), "Feather collected: airy sparkle")
    flap = np.zeros(int(0.7 * SR))
    for at, g in ((0, 1.0), (0.32, 0.55)):
        burst = bandpass_sweep(noise(0.28), 300, 1400, q=0.8) * env_exp(int(0.28 * SR), 0.02, 0.07)
        place(flap, burst, at, g)
        place(flap, tone(95, 0.2, "sine", 0.01, 0.06, glide_to=70), at, 0.6 * g)
    sounds["wing_flap"] = (finish(lowpass(flap, 4000)), "Wing flap: deep whoomp of air and a rustle")
    whoosh = bandpass_sweep(noise(0.9), 250, 3000, q=1.0) * np.sin(np.linspace(0, np.pi, int(0.9 * SR))) ** 2
    sounds["whoosh"] = (finish(whoosh), "Take-off / dash whoosh")
    dur, xf = 8.0, 1.0
    wind = np.cumsum(noise(dur + xf)) * 0.02
    wind = highpass(wind, 60)
    lfo = 500 + 400 * (0.5 + 0.5 * np.sin(2 * np.pi * np.arange(len(wind)) / SR / 4.0))
    blocks = np.array_split(np.arange(len(wind)), 160)
    shaped = np.zeros_like(wind)
    for b in blocks:
        fc = float(np.mean(lfo[b]))
        shaped[b] = lowpass(wind[max(0, b[0] - 2000): b[-1] + 1], fc)[-len(b):]
    shaped += 0.25 * bandpass_sweep(noise(dur + xf), 1200, 1800, q=2)
    n, m = int(dur * SR), int(xf * SR)
    loop = shaped[:n].copy()
    fade = np.linspace(0, 1, m)
    loop[:m] = loop[:m] * fade + shaped[n:n + m] * (1 - fade)
    loop = loop / np.max(np.abs(loop)) * 10 ** (-3 / 20)
    sounds["wind_loop"] = (loop, "Flying wind (seamless 8 s loop)")
    ring = np.zeros(int(1.0 * SR))
    place(ring, tone(700, 0.45, "sine", 0.005, 0.25, glide_to=1400), 0, 0.5)
    place(ring, bell(E6, 0.8, 0.35, 0.7), 0.08, 0.45)
    place(ring, S["sparkle"], 0.05, 0.25)
    sounds["ring"] = (finish(ring, rev=0.15), "Race ring: rising shwing and sparkle")
    up = chord([C5, E5, G5, C6], 0.08, 1.0, 0.45)
    place(up, S["sparkle"], 0.25, 0.25)
    sounds["unlock"] = (finish(up, rev=0.2), "Unlock: rising bell arpeggio")
    evolve = np.zeros(int(2.4 * SR))
    place(evolve, bandpass_sweep(noise(1.0), 200, 5000, q=1.2) * np.linspace(0, 1, int(1.0 * SR)) ** 2, 0, 0.6)
    place(evolve, tone(220, 1.0, "tri", 0.6, 3.0, vib=0.01, glide_to=880), 0, 0.35)
    place(evolve, chord([C5, G5, C6, E6, G6], 0.0, 1.4, 0.7), 1.0, 0.7)
    place(evolve, S["sparkle"], 1.0, 0.35)
    place(evolve, S["sparkle"], 1.25, 0.25, rate=1.2)
    sounds["wing_evolve"] = (finish(evolve, rev=0.25), "New wing stage: riser into a big bright chord")
    hatch = np.zeros(int(1.3 * SR))
    place(hatch, S["crack1"], 0.0, 0.6)
    place(hatch, S["crack2"], 0.22, 0.6)
    place(hatch, S["crack1"], 0.38, 0.7, rate=0.85)
    place(hatch, S["pop"], 0.55, 0.7)
    place(hatch, chord([G5, C6, E6], 0.06, 0.7, 0.35), 0.6, 0.5)
    sounds["egg_hatch"] = (finish(hatch, rev=0.12), "Egg hatch: three cracks, a pop and a chime")
    rebirth = np.zeros(int(3.0 * SR))
    place(rebirth, tone(110, 1.6, "tri", 1.2, 4.0, vib=0.015, glide_to=880), 0, 0.5)
    place(rebirth, bandpass_sweep(noise(1.6), 150, 6000, q=0.9) * np.linspace(0, 1, int(1.6 * SR)) ** 3, 0, 0.6)
    place(rebirth, chord([C5 / 2, C5, G5, C6, E6], 0.0, 1.4, 0.9), 1.6, 0.8)
    place(rebirth, chord([G6, C6 * 2], 0.1, 0.8, 0.4), 1.7, 0.25)
    sounds["rebirth"] = (finish(rebirth, rev=0.3), "Rebirth: long riser into a deep shining chord")
    fan = np.zeros(int(2.0 * SR))
    for i, f in enumerate((G5 / 2, C5, E5, G5)):
        place(fan, tone(f, 0.25, "sq", 0.005, 0.12), i * 0.12, 0.3)
        place(fan, bell(f, 0.25, 0.15, 0.5), i * 0.12, 0.3)
    place(fan, lowpass(chord([C5, E5, G5, C6], 0.0, 1.2, 0.8, kind="sq"), 3500), 0.5, 0.5)
    place(fan, chord([C6, E6, G6], 0.0, 1.0, 0.6), 0.5, 0.35)
    sounds["victory"] = (finish(fan, rev=0.2), "Victory fanfare")
    sounds["countdown"] = (finish(S["beep"], rev=0.05), "Race countdown beep")
    sounds["race_go"] = (finish(S["go"], rev=0.08), "Race GO!")
    buy = np.zeros(int(0.8 * SR))
    place(buy, S["powerup"], 0, 0.6)
    place(buy, S["coin"], 0.05, 0.35)
    sounds["purchase"] = (finish(buy, rev=0.1), "Upgrade or purchase")
    sounds["deny"] = (finish(S["deny"]), "Not enough coins / locked")
    note = chord([E6, G6], 0.11, 0.6, 0.3)
    sounds["notify"] = (finish(note, rev=0.15), "Notification / quest complete")
    daily = np.zeros(int(1.3 * SR))
    for i in range(7):
        place(daily, S["coin"], i * 0.07 + rng.uniform(0, 0.02), 0.45, rate=rng.uniform(0.9, 1.15))
    place(daily, bell(C6, 0.8, 0.4), 0.55, 0.4)
    sounds["daily_claim"] = (finish(daily, rev=0.15), "Daily reward: shower of coins")
    land = np.zeros(int(0.5 * SR))
    place(land, tone(80, 0.3, "sine", 0.002, 0.08, glide_to=50), 0, 0.9)
    place(land, lowpass(noise(0.2), 700) * env_exp(int(0.2 * SR), 0.002, 0.05), 0, 0.6)
    sounds["land"] = (finish(land), "Landing thump")
    sounds["level_up"] = (finish(place(chord([G5, C6, E6, G6], 0.06, 0.9, 0.5), S["zap_up"], 0, 0.3), rev=0.2),
                          "Level up / milestone")
    return sounds

def export(sounds):
    os.makedirs(OUT, exist_ok=True)
    meta = []
    for name, (x, desc) in sounds.items():
        wav = os.path.join(OUT, name + ".wav")
        pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
        from scipy.io import wavfile
        wavfile.write(wav, SR, pcm)
        for ext, args in (("ogg", ["-c:a", "libvorbis", "-q:a", "6"]), ("mp3", ["-c:a", "libmp3lame", "-b:a", "192k"])):
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, *args, os.path.join(OUT, name + "." + ext)],
                           check=True)
        meta.append({"name": name, "description": desc, "seconds": round(len(x) / SR, 2), "loop": name.endswith("_loop")})
    with open(os.path.join(OUT, "sounds.json"), "w") as f:
        json.dump(meta, f, indent=1)
    return meta

if __name__ == "__main__":
    meta = export(build(render_sfxr()))
    for m in meta:
        print(f"{m['name']:<14} {m['seconds']:>5}s  {m['description']}")
