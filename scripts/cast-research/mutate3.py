#!/usr/bin/env python3
"""Round 3: codec-bitstream mutation generator.

Takes real ffmpeg-generated base media (corpus3/*.mp4/.webm/.ogg/.flac/.mp3/.mkv)
and produces byte-level mutations weighted toward the codec data region
(the last 60% of the file = mdat/codec payload), plus truncations, size-field
corruptions and chunk splices. Output: corpus3/mut/<id>.<ext> + manifest.json.
"""
import json, os, random, sys

BASE = os.path.dirname(os.path.abspath(__file__))
CORPUS = os.path.join(BASE, "corpus3")
MUTDIR = os.path.join(CORPUS, "mut")

# base file -> content type for Cast LOAD
CTYPE = {
    "h264.mp4": "video/mp4",
    "aac.m4a": "audio/mp4",
    "vp8opus.webm": "video/webm",
    "vp9.webm": "video/webm",
    "vorbis.ogg": "audio/ogg",
    "flac.flac": "audio/flac",
    "tone.mp3": "audio/mpeg",
    "vp8opus.mkv": "video/x-matroska",
}

PER_BASE = int(os.environ.get("PER_BASE", "24"))
SEED = int(os.environ.get("SEED", "1337"))


def codec_region(data):
    return max(1, int(len(data) * 0.4))


def mutate(data, rng):
    kind = rng.choice(["flip", "flip", "flip", "trunc", "sizefield", "splice", "zero"])
    d = bytearray(data)
    lo = codec_region(d)
    if kind == "flip":
        n = rng.randint(1, 6)
        for _ in range(n):
            i = rng.randrange(lo, len(d))
            d[i] ^= 1 << rng.randrange(8)
    elif kind == "trunc":
        cut = rng.randrange(lo, len(d))
        d = d[:cut]
    elif kind == "sizefield":
        # corrupt random 4-byte BE big-endian size/length fields
        for _ in range(rng.randint(1, 3)):
            i = rng.randrange(lo, max(lo + 1, len(d) - 4))
            v = rng.choice([0xFFFFFFFF, 0x7FFFFFFF, 0xFFFFFFFE, rng.randrange(1 << 31)])
            d[i:i + 4] = v.to_bytes(4, "big")
    elif kind == "splice":
        a = rng.randrange(lo, len(d))
        b = min(len(d), a + rng.randrange(16, 4096))
        chunk = bytes(d[a:b])
        i = rng.randrange(lo, len(d))
        d[i:i] = chunk
    elif kind == "zero":
        i = rng.randrange(lo, len(d))
        n = min(len(d) - i, rng.choice([1, 4, 16, 256, 4096]))
        d[i:i + n] = b"\x00" * n
    return bytes(d)


def main():
    rng = random.Random(SEED)
    os.makedirs(MUTDIR, exist_ok=True)
    manifest = {}
    for base, ctype in CTYPE.items():
        path = os.path.join(CORPUS, base)
        if not os.path.exists(path):
            print(f"skip {base}: missing")
            continue
        data = open(path, "rb").read()
        stem = os.path.splitext(base)[0] + "_" + os.path.splitext(base)[1].lstrip(".")
        ext = os.path.splitext(base)[1]
        for i in range(PER_BASE):
            mid = f"{stem}_m{i:02d}"
            m = mutate(data, rng)
            with open(os.path.join(MUTDIR, mid + ext), "wb") as f:
                f.write(m)
            manifest[mid] = {"file": f"mut/{mid}{ext}", "ctype": ctype, "base": base,
                             "len": len(m)}
        print(f"{base}: {PER_BASE} mutations")
    with open(os.path.join(MUTDIR, "manifest.json"), "w") as f:
        json.dump(manifest, f, indent=1)
    print(f"total {len(manifest)} mutations -> {MUTDIR}")


if __name__ == "__main__":
    main()