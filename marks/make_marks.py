"""The marks a page is drawn with that the engine's own font does not have, made as a font: arrows, a tick and a cross.

Usage: python make_marks.py   (from anywhere; it writes ../addons/gd_chime/marks.gd's TTF line again)

gd-chime. MIT licensed; see the LICENCE file in addons/gd_chime. The shapes are drawn here, from no other font.

Godot's default font, Open Sans, has none of them, and the engine then draws each from whatever font the machine has:
a machine with none shows a box (T-801). Each takes the room it was given where it was first drawn, a Linux machine's
DejaVu Sans, measured on 4.6.2, so a page that had it moves nowhere. Heights are Open Sans' own, so no line grows.

Add a mark by a line in MARKS: its character, how far it moves the pen, and its outlines, in ems from the baseline, each
clockwise. Then name it in tests/test_marks.gd. It needs Python alone.
"""
import base64
import pathlib
import re
import struct

EM = 2000
ASCENT, DESCENT = 1.069, 0.293


def bar(ax, ay, bx, by, thick):
    """A straight stroke from a to b, `thick` across, as one clockwise outline."""
    along = ((bx - ax) ** 2 + (by - ay) ** 2) ** 0.5
    nx, ny = -(by - ay) / along * thick / 2, (bx - ax) / along * thick / 2
    return [(ax + nx, ay + ny), (bx + nx, by + ny), (bx - nx, by - ny), (ax - nx, ay - ny)]


def arrow(tail, tip):
    """A level arrow from `tail` to `tip`: its shaft, and the two strokes of its head."""
    back = tip + (0.23 if tail > tip else -0.23)
    level = 0.301
    strokes = [bar(tail, level, tip, level, 0.09), bar(back, level + 0.225, tip, level, 0.1), bar(back, level - 0.225, tip, level, 0.1)]
    return strokes


# each mark: its pen's move, and its outlines
MARKS = {
    "\u25b2": (1577 / 2048, [[(0.03, -0.12), (0.385, 0.64), (0.74, -0.12)]]),
    "\u25bc": (1577 / 2048, [[(0.03, 0.64), (0.74, 0.64), (0.385, -0.12)]]),
    "\u25b6": (1577 / 2048, [[(0.03, -0.12), (0.03, 0.64), (0.74, 0.26)]]),
    "\u25c0": (1577 / 2048, [[(0.74, -0.12), (0.03, 0.26), (0.74, 0.64)]]),
    "\u25b4": (1028 / 2048, [[(0.03, 0.015), (0.251, 0.505), (0.4725, 0.015)]]),
    "\u25be": (1028 / 2048, [[(0.03, 0.505), (0.4725, 0.505), (0.251, 0.015)]]),
    "\u2715": (1717 / 2048, [bar(0.165, 0.615, 0.672, 0.11, 0.1), bar(0.165, 0.11, 0.672, 0.615, 0.1)]),
    "\u2713": (1717 / 2048, [[(0.145, 0.33), (0.215, 0.385), (0.33, 0.245), (0.6, 0.635), (0.67, 0.585), (0.34, 0.0925)]]),
    "\u2190": (0.905, arrow(0.8725, 0.0525)),
    "\u2192": (0.905, arrow(0.0325, 0.8525)),
}


def area(outline):
    """Twice the outline's area, below nothing where it runs clockwise."""
    return sum(ax * by - bx * ay for (ax, ay), (bx, by) in zip(outline, outline[1:] + outline[:1]))


def glyph(outlines):
    """One glyph of the `glyf` table: straight lines only, every point on its outline."""
    drawn = [[(round(x * EM), round(y * EM)) for x, y in (one if area(one) < 0 else one[::-1])] for one in outlines]
    points = [point for one in drawn for point in one]
    if not points:
        return b"", (0, 0, 0, 0)
    xs, ys = [x for x, _ in points], [y for _, y in points]
    box = (min(xs), min(ys), max(xs), max(ys))
    ends, last = [], -1
    # where each outline's points end
    for one in drawn:
        last += len(one)
        ends.append(last)
    moves = [(x - px, y - py) for (x, y), (px, py) in zip(points, [(0, 0)] + points[:-1])]
    data = struct.pack(">h4h", len(drawn), *box) + b"".join(struct.pack(">H", end) for end in ends) + struct.pack(">H", 0)
    data += b"\x01" * len(points) + b"".join(struct.pack(">h", x) for x, _ in moves) + b"".join(struct.pack(">h", y) for _, y in moves)
    return data + b"\0" * (-len(data) % 4), box


def checksum(data):
    data += b"\0" * (-len(data) % 4)
    return sum(struct.unpack(f">{len(data) // 4}I", data)) & 0xFFFFFFFF


def font():
    """The font's file, its tables as the TrueType format lays them out."""
    codes = sorted(ord(mark) for mark in MARKS)
    # the first glyph is the one for a character the font does not have: nothing
    glyphs, widths = [glyph([])], [round(0.5 * EM)]
    # each mark, in its code's order
    for code in codes:
        moves, outlines = MARKS[chr(code)]
        glyphs.append(glyph(outlines))
        widths.append(round(moves * EM))
    count = len(glyphs)
    places, glyf = [0], b""
    # each glyph's bytes, and where the next begins
    for data, _ in glyphs:
        glyf += data
        places.append(len(glyf))
    boxes = [box for data, box in glyphs if data]
    whole = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    up, down = round(ASCENT * EM), round(DESCENT * EM)
    head = struct.pack(">IIIIHHQQ4hHHhhh", 0x10000, 0x10000, 0, 0x5F0F3CF5, 0x000B, EM, 0, 0, *whole, 0, 8, 2, 1, 0)
    hhea = struct.pack(">IhhhHhhhhhhhhhhhH", 0x10000, up, -down, 0, max(widths), whole[0], 0, whole[2], 1, 0, 0, 0, 0, 0, 0, 0, count)
    maxp = struct.pack(">IHHHHHHHHHHHHHH", 0x10000, count, 16, 4, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
    hmtx = b"".join(struct.pack(">Hh", width, box[0]) for width, (_, box) in zip(widths, glyphs))
    loca = b"".join(struct.pack(">I", place) for place in places)
    groups = b"".join(struct.pack(">III", code, code, at + 1) for at, code in enumerate(codes))
    cmap = struct.pack(">HHHHI", 0, 1, 3, 10, 12) + struct.pack(">HHIII", 12, 0, 16 + len(groups), 0, len(codes)) + groups
    os2 = struct.pack(">HhHHH11h10s4I4sHHHhhhHH2I", 3, round(0.7 * EM), 600, 5, 0, *[0] * 11, b"\0" * 10, 0, 0, 0, 0, b"LTSE", 0x40, min(codes), max(codes), up, -down, 0, up, down, 0, 0)
    os2 += struct.pack(">hhHHH", 0, 0, 0, 0, 0)
    words = [(1, "gd-chime marks"), (2, "Regular"), (4, "gd-chime marks"), (6, "gd-chime-marks")]
    text, listed = b"", b""
    # each name the format asks for
    for kind, word in words:
        said = word.encode("utf-16-be")
        listed += struct.pack(">HHHHHH", 3, 1, 0x409, kind, len(said), len(text))
        text += said
    name = struct.pack(">HHH", 0, len(words), 6 + len(listed)) + listed + text
    post = struct.pack(">IIhhIIIII", 0x30000, 0, 0, 0, 0, 0, 0, 0, 0)
    tables = {b"OS/2": os2, b"cmap": cmap, b"glyf": glyf, b"head": head, b"hhea": hhea, b"hmtx": hmtx, b"loca": loca, b"maxp": maxp, b"name": name, b"post": post}
    power = len(tables).bit_length() - 1
    out = struct.pack(">IHHHH", 0x10000, len(tables), 16 << power, power, 16 * len(tables) - (16 << power))
    at, body = 12 + 16 * len(tables), b""
    # each table: its line in the list, and its bytes on a whole four
    for tag, data in sorted(tables.items()):
        out += struct.pack(">4sIII", tag, checksum(data), at + len(body), len(data))
        body += data + b"\0" * (-len(data) % 4)
    whole_file = out + body
    where = whole_file.index(head)
    return whole_file[: where + 8] + struct.pack(">I", (0xB1B0AFBA - checksum(whole_file)) & 0xFFFFFFFF) + whole_file[where + 12:]


if __name__ == "__main__":
    script = pathlib.Path(__file__).resolve().parent.parent / "addons" / "gd_chime" / "marks.gd"
    text = script.read_text(encoding="utf-8")
    made = f'const TTF := "{base64.b64encode(font()).decode()}"'
    script.write_text(re.sub(r'^const TTF := ".*"$', lambda _: made, text, count=1, flags=re.M), encoding="utf-8", newline="\n")
    print(f"make_marks: {len(MARKS)} marks, {len(font())} bytes, in {script}")
