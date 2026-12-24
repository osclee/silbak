#!/usr/bin/env python3
"""Turns the Mixin Gibbon songs in audio/songs/ into finished audio.

    python3 audio/build.py            # every song
    python3 audio/build.py clearing   # just these

For each song: render with `gibbon`, fold a loop's ring-out back into its start so it repeats
seamlessly, set the level, and write
  ios/Silbak/Audio/<name>.caf   what the app ships: loops as stereo AAC, effects as mono PCM
  audio/out/<name>.wav          the same audio uncompressed, for listening (not committed)
Then it decodes each .caf again and checks its length, peak and join.
Exits non-zero if a check fails. A song is a loop if its loop region is switched on in Gibbon.

Needs a mixin-gibbon checkout beside this repo (or set GIBBON_REPO) and `cargo`. Standard
library and macOS's `afconvert` only. See docs/SOUND-PLAN.md.
"""
import json, math, os, subprocess, sys, tempfile, wave
from array import array
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
GIBBON_REPO = Path(os.environ.get("GIBBON_REPO", HERE.parent.parent / "mixin-gibbon"))
SR = 48_000
# Loops are set by loudness (LUFS), one-shots by peak (dBFS). The board sits under reading.
# `board-dare` plays on top of `board`, and `jungle-air` under `clearing`.
LOOP_LUFS = {"clearing": -20.0, "board": -25.0, "board-dare": -25.0, "hut": -23.0, "jungle-air": -36.0}
SHOT_PEAK = {"solved": -3.0, "clean-read": -3.0, "unsolved": -7.0, "submit": -8.0, "swap": -12.0,
             "pick": -18.0, "coin": -12.0, "buy": -10.0, "place-item": -11.0, "open-place": -15.0}
AAC_BITRATE = 160_000
# iPhone speakers barely play anything under about 300 Hz.
MAX_PHONE_LOSS = 8.0
IOS_DIR = HERE.parent / "ios/Silbak/Audio"
DEFAULT_LUFS, DEFAULT_PEAK, CEILING = -22.0, -9.0, -1.5


def db(x):
    return 20 * math.log10(max(x, 1e-9))


def read24(path):
    with wave.open(str(path)) as w:
        assert (w.getsampwidth(), w.getnchannels(), w.getframerate()) == (3, 2, SR)
        raw = w.readframes(w.getnframes())
    # Widen 24-bit little-endian to 32-bit so `array` can parse it.
    wide = bytearray(len(raw) // 3 * 4)
    wide[1::4], wide[2::4], wide[3::4] = raw[0::3], raw[1::3], raw[2::3]
    s = array("i", bytes(wide))
    k = 1 / 2**31
    return [x * k for x in s[0::2]], [x * k for x in s[1::2]]


def biquad(x, b0, b1, b2, a1, a2):
    out, x1, x2, y1, y2 = [], 0.0, 0.0, 0.0, 0.0
    for v in x:
        y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, v, y1, y
        out.append(y)
    return out


def highpass(x, hz):
    w = 2 * math.pi * hz / SR
    c, al = math.cos(w), math.sin(w) / math.sqrt(2)
    a0 = 1 + al
    return biquad(x, (1 + c) / 2 / a0, -(1 + c) / a0, (1 + c) / 2 / a0, -2 * c / a0, (1 - al) / a0)


def lufs(l, r):
    """Integrated loudness, ITU-R BS.1770 (48 kHz coefficients), with both gates."""
    ks = []
    for ch in (l, r):
        y = biquad(ch, 1.53512485958697, -2.69169618940638, 1.19839281085285, -1.69065929318241, 0.73248077421585)
        ks.append(biquad(y, 1.0, -2.0, 1.0, -1.99004745483398, 0.99007225036621))
    hop, size, n = SR // 10, SR * 4 // 10, len(l)
    hops = [sum(v * v for ch in ks for v in ch[i:i + hop]) for i in range(0, n - hop + 1, hop)]
    blocks = [sum(hops[i:i + 4]) / size for i in range(len(hops) - 3)]
    loud = lambda p: -0.691 + 10 * math.log10(max(p, 1e-12))
    kept = [p for p in blocks if loud(p) > -70]
    if not kept:
        return -70.0
    gate = loud(sum(kept) / len(kept)) - 10
    kept = [p for p in kept if loud(p) > gate]
    return loud(sum(kept) / len(kept))


def write16(path, channels):
    pcm = array("h", bytes(2 * len(channels) * len(channels[0])))
    for i, ch in enumerate(channels):
        pcm[i::len(channels)] = array("h", (round(v * 32767) for v in ch))
    with wave.open(str(path), "wb") as w:
        w.setnchannels(len(channels)), w.setsampwidth(2), w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def check_caf(caf, left, is_loop):
    """Decodes what the app will play and compares it with what we meant to ship."""
    with tempfile.TemporaryDirectory() as tmp:
        back = Path(tmp) / "back.wav"
        subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16", str(caf), str(back)], check=True)
        with wave.open(str(back)) as w:
            channels, rate, frames = w.getnchannels(), w.getframerate(), w.getnframes()
            pcm = array("h", w.readframes(frames))
    problems = []
    if (channels, rate) != ((2 if is_loop else 1), SR):
        problems.append(f"caf is {channels} channels at {rate} Hz")
    if frames != len(left):
        problems.append(f"caf decodes to {frames} samples, not {len(left)}: it would not loop cleanly")
        return problems
    if max(map(abs, pcm)) >= 32767:
        problems.append("caf clips when decoded")
    got = [v / 32767 for v in pcm[0::channels]]
    # Compression noise, relative to the signal, and the join as decoded.
    noise = sum((a - b) ** 2 for a, b in zip(got, left)) / max(sum(b * b for b in left), 1e-12)
    if noise > 0.03:
        problems.append(f"caf differs from the source ({10 * math.log10(noise):.0f} dB): shifted or damaged")
    if is_loop and abs(got[0] - got[-1]) > max(abs(got[i + 1] - got[i]) for i in range(frames - 1)):
        problems.append("the join is the biggest jump in the decoded caf")
    return problems


def build(name):
    song = json.loads((HERE / "songs" / f"{name}.gibbon").read_text())
    loop = song["settings"].get("loop", {})
    is_loop = loop.get("enabled", False)
    with tempfile.TemporaryDirectory() as tmp:
        raw = Path(tmp) / "raw.wav"
        run = subprocess.run(
            [str(GIBBON_REPO / "target/debug/gibbon"), "render", str(HERE / "songs" / f"{name}.gibbon"), str(raw),
             "--range", "loop" if is_loop else "song", "--sample-rate", str(SR), "--bit-depth", "24", "--tail", "0"],
            capture_output=True, text=True)
        if run.returncode:
            return name, None, [run.stderr.strip()]
        l, r = read24(raw)
    problems = []
    if "missing" in (run.stdout + run.stderr).lower():
        problems.append("a track's instrument is missing")
    raw_peak = db(max(max(map(abs, l)), max(map(abs, r))))
    if raw_peak > -0.5:
        problems.append(f"hits Gibbon's limiter ({raw_peak:.1f} dBFS): turn the tracks down")
    if is_loop:
        frames = (loop["end"] - loop["start"]) * 60 * SR / (song["settings"]["tempo_bpm"] * song["settings"]["ppq"])
        n = round(frames)
        if abs(frames - n) > 1e-6:
            problems.append(f"loop is {frames} samples; pick a tempo and length that give a whole number")
        for ch in (l, r):
            for i in range(n, len(ch)):
                ch[i % n] += ch[i]
            del ch[n:]
        target = LOOP_LUFS.get(name, DEFAULT_LUFS)
        gain = 10 ** ((target - lufs(l, r)) / 20)
    else:
        # Trim the silent end, then fade 5 ms so it never stops on a step.
        end = max((i for i in range(len(l)) if abs(l[i]) > 3e-4 or abs(r[i]) > 3e-4), default=0) + 1
        fade = min(240, end)
        # Effects ship in mono.
        l = [(a + b) / 2 for a, b in zip(l, r)]
        r = l[:]
        mono_peak = db(max(map(abs, l)))
        for ch in (l, r):
            del ch[end:]
            for i in range(fade):
                ch[end - 1 - i] *= i / fade
        gain = 10 ** ((SHOT_PEAK.get(name, DEFAULT_PEAK) - mono_peak) / 20)
    l, r = [x * gain for x in l], [x * gain for x in r]
    peak = db(max(max(map(abs, l)), max(map(abs, r))))
    if peak > CEILING:
        problems.append(f"peak {peak:.1f} dBFS is over {CEILING}")
    rms = lambda x: math.sqrt(sum(v * v for v in x) / len(x))
    phone = highpass(highpass(l, 300), 300)
    stats = {"seconds": round(len(l) / SR, 3), "samples": len(l), "loop": is_loop, "peak_db": round(peak, 1),
             "lufs": round(lufs(l, r), 1), "lost_on_phone_db": round(db(rms(l)) - db(rms(phone)), 1), "gain_db": round(db(gain), 1)}
    if stats["lost_on_phone_db"] > MAX_PHONE_LOSS:
        problems.append(f"loses {stats['lost_on_phone_db']} dB on a phone speaker: too much of it is below 300 Hz")
    if is_loop:
        # The join, against the biggest sample-to-sample step inside the loop.
        step = max(abs(l[i + 1] - l[i]) for i in range(len(l) - 1))
        stats["join_vs_max_step"] = round(abs(l[0] - l[-1]) / step, 2)
        if abs(l[0] - l[-1]) > step:
            problems.append("the loop's join is the biggest jump in the file")
    out = HERE / "out" / f"{name}.wav"
    write16(out, (l, r) if is_loop else (l,))
    caf = IOS_DIR / f"{name}.caf"
    coding = ["-d", "aac", "-b", str(AAC_BITRATE), "-s", "0"] if is_loop else ["-d", "LEI16"]
    subprocess.run(["afconvert", "-f", "caff", *coding, str(out), str(caf)], check=True)
    stats["caf_kb"] = round(caf.stat().st_size / 1000)
    problems += check_caf(caf, l, is_loop)
    return name, stats, problems


def main():
    names = sys.argv[1:] or sorted(p.stem for p in (HERE / "songs").glob("*.gibbon"))
    subprocess.run(["cargo", "build", "-q", "-p", "gibbon-cli"], cwd=GIBBON_REPO, check=True)
    (HERE / "out").mkdir(exist_ok=True)
    IOS_DIR.mkdir(parents=True, exist_ok=True)
    failed = False
    with ProcessPoolExecutor(max_workers=min(4, os.cpu_count() or 1)) as pool:
        for name, stats, problems in pool.map(build, names):
            print(f"{name:12}", json.dumps(stats) if stats else "not rendered")
            for p in problems:
                failed = True
                print(f"{'':12} PROBLEM: {p}")
    sys.exit(failed)


if __name__ == "__main__":
    main()
