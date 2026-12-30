#!/usr/bin/env python3
"""Runs a built RePKG binary on a small PKG made here and checks what it extracts.

Usage: smoke_test.py path/to/repkg
"""
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path


def i32(*values):
    return struct.pack(f"<{len(values)}i", *values)


def lz4_literals(data):
    """A valid LZ4 block that stores data as literals only."""
    n = len(data)
    if n < 15:
        return bytes([n << 4]) + data
    rest = n - 15
    return b"\xf0" + b"\xff" * (rest // 255) + bytes([rest % 255]) + data


def tex(fmt, container, width, height, data, lz4=False, flags=0):
    out = b"TEXV0005\0TEXI0001\0"
    out += i32(fmt, flags, width, height, width, height, 0)
    out += container + b"\0" + i32(1)  # one image
    if container == b"TEXB0003":
        out += i32(-1)  # no embedded image format, raw pixels
    out += i32(1, width, height)  # one mipmap
    if container != b"TEXB0001":
        out += i32(int(lz4), len(data))
        data = lz4_literals(data) if lz4 else data
    return out + i32(len(data)) + data


def gif_frames(size, positions):
    """Frame list that cuts square frames out of a sprite sheet."""
    out = b"TEXS0003\0" + i32(len(positions), size, size)
    for x, y in positions:
        out += struct.pack("<i7f", 0, 0.1, x, y, size, 0, 0, size)
    return out


def pkg(entries):
    header = i32(8) + b"PKGV0005" + i32(len(entries))
    body = b""
    for name, data in entries.items():
        raw = name.encode()
        header += i32(len(raw)) + raw + i32(len(body), len(data))
        body += data
    return header + body


def png_rgba(path):
    """Decodes an 8 bit, non interlaced PNG to (width, height, RGBA bytes)."""
    raw = path.read_bytes()
    assert raw[:8] == b"\x89PNG\r\n\x1a\n", f"{path} is not a PNG"
    pos, idat = 8, b""
    while pos < len(raw):
        size, kind = struct.unpack(">I4s", raw[pos:pos + 8])
        chunk = raw[pos + 8:pos + 8 + size]
        if kind == b"IHDR":
            width, height, depth, color, _, _, interlace = struct.unpack(">IIBBBBB", chunk)
        elif kind == b"IDAT":
            idat += chunk
        pos += size + 12
    assert (depth, color, interlace) == (8, 6, 0), f"unexpected PNG layout in {path}"
    data, stride = zlib.decompress(idat), width * 4
    previous, pixels = bytearray(stride), bytearray()
    for y in range(height):
        start = y * (stride + 1)
        method, line = data[start], bytearray(data[start + 1:start + 1 + stride])
        for x in range(stride):
            a = line[x - 4] if x >= 4 else 0
            b = previous[x]
            c = previous[x - 4] if x >= 4 else 0
            if method == 1:
                add = a
            elif method == 2:
                add = b
            elif method == 3:
                add = (a + b) // 2
            elif method == 4:
                p = a + b - c
                add = min((abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c))[2]
            else:
                add = 0
            line[x] = (line[x] + add) & 0xFF
        pixels += line
        previous = line
    return width, height, bytes(pixels)


def main():
    built = Path(sys.argv[1]).resolve()
    work = Path(tempfile.mkdtemp())

    # Run a lone copy with an empty environment, so nothing beside it and no installed .NET can help.
    binary = work / "bin" / "repkg"
    binary.parent.mkdir()
    shutil.copy2(built, binary)
    env = {"HOME": str(work), "PATH": "/usr/bin:/bin", "DOTNET_ROOT": "/nonexistent", "LANG": "en_US.UTF-8"}

    def run(*args):
        print("$ repkg", *args, flush=True)
        done = subprocess.run([binary, *args], cwd=work, env=env, text=True, encoding="utf-8",
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
        print(done.stdout, flush=True)
        # RePKG prints errors and still exits normally, so look at the text too.
        assert "Exception" not in done.stdout and "Failed" not in done.stdout, "RePKG reported an error"
        return done

    help_text = run("help").stdout
    assert "extract" in help_text and "info" in help_text

    pixels = bytes((x * 16, y * 16, 128, 255 - x)[c] for y in range(16) for x in range(16) for c in range(4))
    red_block = struct.pack("<HHI", 0xF800, 0xF800, 0)  # DXT1, 4x4, all red
    red_block5 = b"\xff\xff" + bytes(6) + red_block  # the same in DXT5, opaque
    video = b"\0\0\0\x18ftypmp42" + bytes(range(64))
    project = work / "wallpapers" / "123456"
    project.mkdir(parents=True)
    (project / "project.json").write_text(json.dumps({"title": "测试 wallpaper", "preview": "preview.jpg"}), "utf-8")
    (project / "preview.jpg").write_bytes(b"preview")
    (project / "scene.pkg").write_bytes(pkg({
        "scene.json": b'{"hello": "world"}',
        "materials/plain.tex": tex(0, b"TEXB0001", 16, 16, pixels),
        "materials/nested/lz4.tex": tex(0, b"TEXB0003", 16, 16, pixels, lz4=True),
        "materials/dxt1.tex": tex(7, b"TEXB0002", 4, 4, red_block),
        "materials/dxt5.tex": tex(4, b"TEXB0003", 4, 4, red_block5, lz4=True),
        "materials/animated.tex": tex(0, b"TEXB0003", 16, 16, pixels, flags=4) + gif_frames(8, [(0, 0), (8, 0), (8, 8)]),
        "materials/video.tex": tex(0, b"TEXB0003", 16, 16, video, flags=32),
    }))

    listing = run("info", "-e", "-p", "*", "wallpapers").stdout
    assert "materials/nested/lz4.tex" in listing and "测试 wallpaper" in listing

    run("extract", "-c", "-n", "-o", "out", "wallpapers")
    out = work / "out" / "测试 wallpaper"
    assert (out / "scene.json").read_bytes() == b'{"hello": "world"}'
    assert (out / "project.json").exists() and (out / "preview.jpg").read_bytes() == b"preview"
    assert png_rgba(out / "materials/plain.png") == (16, 16, pixels)
    assert png_rgba(out / "materials/nested/lz4.png") == (16, 16, pixels)
    assert png_rgba(out / "materials/dxt1.png") == (4, 4, b"\xff\x00\x00\xff" * 16)
    assert png_rgba(out / "materials/dxt5.png") == (4, 4, b"\xff\x00\x00\xff" * 16)
    # Upstream 0.4.0 saves animations as GIF data in a file named .png; accept .gif too, should that change.
    gif = next(f for f in (out / "materials").glob("animated.*") if f.suffix in (".gif", ".png")).read_bytes()
    assert gif[:6] == b"GIF89a" and struct.unpack("<HH", gif[6:10]) == (8, 8)
    assert gif.count(b"\x21\xf9\x04") == 3, "expected 3 GIF frames"
    assert (out / "materials/video.mp4").read_bytes() == video
    assert json.loads((out / "materials/plain.tex-json").read_text("utf-8"))

    shutil.rmtree(work)
    print("Smoke test passed")


if __name__ == "__main__":
    main()
