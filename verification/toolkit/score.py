"""Render a VXL motion score or workshop replay to stereo PCM. Python 3.10+, standard library."""
import argparse
from array import array
from contextlib import nullcontext
import io
import json
import math
from pathlib import Path
import sys
import wave
import zipfile


def integer(value, label, minimum=1, maximum=2**52):
    if type(value) is not int or not minimum <= value <= maximum:
        raise ValueError(f"{label} needs an integer from {minimum} to {maximum}")
    return value


def scalar(value, label, low, high):
    if type(value) not in (int, float) or not math.isfinite(value) or not low <= value <= high:
        raise ValueError(f"{label} must be finite and in [{low}, {high}]")
    return value


def read_voice(bank, name, rate):
    if not name or "\\" in name or ":" in name or any(p in ("", ".", "..") for p in name.split("/")):
        raise ValueError(f"Expected an asset path relative to the sound bank, got {name!r}")
    if isinstance(bank, zipfile.ZipFile):
        size = bank.getinfo(name).file_size
        source = None
    else:
        path = (bank / name).resolve()
        if not path.is_relative_to(bank):
            raise ValueError(f"Asset outside sound bank: {name}")
        size = path.stat().st_size
        source = str(path)
    if size > 8 * 1024 * 1024:
        raise ValueError(f"Sample larger than 8 MiB: {name}")
    if source is None:
        source = io.BytesIO(bank.read(name))
    with wave.open(source, "rb") as clip:
        channels = clip.getnchannels()
        if clip.getsampwidth() != 2 or clip.getframerate() != rate or channels not in (1, 2):
            raise ValueError(f"{name} needs mono/stereo PCM16 at {rate} Hz")
        frames = clip.getnframes()
        if frames < 1 or frames * channels * 2 > size:
            raise ValueError(f"Invalid PCM length: {name}")
        data = array("h", clip.readframes(frames))
        if len(data) != channels * frames:
            raise ValueError(f"Truncated sample: {name}")
        if sys.byteorder != "little":
            data.byteswap()
    return data, channels


def schedule(rows, ticks, hz, rate, substeps, prefix):
    """Preserve insertion order. Voice IDs count all rows, including stops."""
    if rows == {}:  # An empty Luau table may encode as an object.
        rows = []
    if not isinstance(rows, list) or len(rows) > 65536:
        raise ValueError("Expected up to 65536 score rows")
    voices, active = [], {}
    last = (0, 0)
    for index, row in enumerate(rows, 1):
        if isinstance(row, list):
            tick, name, gain, pan, *extra = row
            row = dict(tick=tick, source=name, gain=gain, pan=pan, loop=extra[0] if extra else False)
        tick = integer(row["tick"], "tick", 1, ticks)
        sub = integer(row.get("substep", 0), "substep", 0, substeps - 1)
        if (tick, sub) < last:
            raise ValueError(f"Score events out of order at row {index}")
        last = tick, sub
        # Round absolute positions, never the per-tick interval.
        start = ((tick - 1) * substeps + sub) * rate / (hz * substeps)
        if "stop" in row:
            voice = active.pop(integer(row["stop"], "stop ID"), None)
            if voice is None:
                raise ValueError(f"Unknown or stopped voice at row {index}")
            voice["stop"] = start
            continue
        name = row["source"]
        if not name.lower().endswith(".wav"):
            name += ".wav"
        if prefix:
            name = prefix.rstrip("/") + "/" + name
        loop = row.get("loop", False)
        if type(loop) is not bool:
            raise ValueError(f"Expected a boolean loop flag at row {index}")
        voice = dict(name=name, start=start, stop=ticks * rate / hz, loop=loop,
                     gain=scalar(row.get("gain", 1), "gain", 0, 1),
                     pan=scalar(row.get("pan", 0), "pan", -1, 1))
        voices.append(voice)
        active[index] = voice
    return voices


def mix(bank, voices, frames, rate, reflections):
    if frames < 1 or frames > 16000000:
        raise ValueError("Render a slice between 1 and 16 million stereo frames")
    out = array("d", [0.0]) * (frames * 2)
    for voice in voices:
        pcm, channels = read_voice(bank, voice["name"], rate)
        length = len(pcm) // channels
        n = round(voice["stop"]) - round(voice["start"])
        if not voice["loop"]:
            n = min(n, length)
        for ch, side in enumerate((-1, 1)):
            taps = [(0, 1 + side * voice["pan"])]
            taps.extend((tap[ch], tap[2]) for tap in reflections)
            source = pcm[ch % channels::channels]
            for delay, level in taps:
                at = round(voice["start"] + delay * rate)
                for i in range(min(n, frames - at)):
                    out[2 * (at + i) + ch] += source[i % length] / 32768 * voice["gain"] * level
    return out


def save(path, out, rate, peak):
    high = max(map(abs, out))
    factor = peak * 32767 / high if high and peak is not None else 32768
    clipped = 0
    with path.open("xb") as stream, wave.open(stream, "wb") as wav:
        wav.setparams((2, 2, rate, len(out) // 2, "NONE", ""))
        for i in range(0, len(out), 65536):
            block = array("h")
            for value in out[i:i + 65536]:
                x = round(value * factor)
                if x > 32767 or x < -32768:
                    clipped += 1
                    x = min(32767, max(-32768, x))
                block.append(x)
            if sys.byteorder != "little":
                block.byteswap()
            wav.writeframesraw(block.tobytes())
    return clipped


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("score", type=Path, help="score JSON or replay with state.score")
    parser.add_argument("bank", type=Path, help="asset root directory or .vxl containing the samples")
    parser.add_argument("output", type=Path, help="new PCM16 stereo WAV")
    parser.add_argument("--rate", default=48000, type=int, help="input and output sample rate")
    parser.add_argument("--ticks", type=int, help="score duration in simulation ticks")
    parser.add_argument("--hz", type=int, help="simulation rate")
    parser.add_argument("--substeps", type=int, default=1, help="equal substeps per tick, indexed from 0")
    parser.add_argument("--prefix", default="", help="relative sound folder for symbolic cue names")
    parser.add_argument("--peak", type=float, help="normalise to this fraction of full scale")
    parser.add_argument("--reflection", type=float, nargs=3, action="append", default=[],
                        metavar=("LEFT_SECONDS", "RIGHT_SECONDS", "GAIN"))
    args = parser.parse_args()
    raw = json.loads(args.score.read_text(encoding="utf-8-sig"))
    data = raw["state"]["score"] if isinstance(raw, dict) and "state" in raw else raw
    score = data if isinstance(data, dict) and data else {"events": data}
    hz = integer(args.hz if args.hz is not None else score.get("hz"), "hz", 1, 10000)
    ticks = integer(args.ticks if args.ticks is not None else score.get("ticks"), "ticks")
    rate = integer(args.rate, "sample rate", 1, 192000)
    substeps = integer(args.substeps, "substeps", 1, 65536)
    if args.output.exists():
        raise FileExistsError(args.output)
    if args.peak is not None:
        scalar(args.peak, "peak", 0, 1)
    for left, right, gain in args.reflection:
        scalar(left, "left delay", 0, 60)
        scalar(right, "right delay", 0, 60)
        scalar(gain, "reflection gain", 0, 2)
    voices = schedule(score["events"], ticks, hz, rate, substeps, args.prefix)
    bank = args.bank.resolve()
    with (nullcontext(bank) if bank.is_dir() else zipfile.ZipFile(bank)) as source:
        out = mix(source, voices, round(ticks * rate / hz), rate, args.reflection)
    clipped = save(args.output, out, rate, args.peak)
    print(json.dumps(dict(voices=len(voices), frames=len(out) // 2, rate=rate,
                          peak_before_gain=max(map(abs, out)), clipped_samples=clipped)))


if __name__ == "__main__":
    main()
