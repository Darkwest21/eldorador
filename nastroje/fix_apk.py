"""Oprava APK po exportu z Godotu: dva providery nesmí mít stejnou 'authorities'.

Použití: python3 fix_apk.py vstup.apk vystup.apk
Výstup je potřeba znovu zarovnat (zipalign -p 4) a podepsat (apksigner sign).
"""
import struct
import sys
import zipfile

PROVIDER = "androidx.startup.InitializationProvider"
SUFFIX = ".androidx-startup"


def u32(data, pos):
    return struct.unpack_from("<I", data, pos)[0]


def read_pool(xml):
    start = 8
    _, header, size, count, styles, flags, strings_at, _ = struct.unpack_from("<HHIIIIII", xml, start)
    assert styles == 0, "neocekavany format manifestu"
    utf8 = bool(flags & 0x100)
    offsets = [u32(xml, start + header + 4 * i) for i in range(count)]
    strings = []
    for off in offsets:
        p = start + strings_at + off
        if utf8:
            p += 2 if xml[p] & 0x80 else 1
            length = xml[p]
            p += 1
            if length & 0x80:
                length = ((length & 0x7F) << 8) | xml[p]
                p += 1
            strings.append(xml[p:p + length].decode("utf-8"))
        else:
            length = struct.unpack_from("<H", xml, p)[0]
            strings.append(xml[p + 2:p + 2 + 2 * length].decode("utf-16-le"))
    body = xml[start + strings_at:start + size]
    return start, header, size, flags, offsets, strings, body, utf8


def add_string(xml, text):
    start, header, size, flags, offsets, strings, body, utf8 = read_pool(xml)
    if utf8:
        raw = text.encode("utf-8")
        assert len(raw) < 128
        entry = bytes([len(text), len(raw)]) + raw + b"\0"
    else:
        entry = struct.pack("<H", len(text)) + text.encode("utf-16-le") + b"\0\0"
    offsets = offsets + [len(body)]
    body = body + entry
    body += b"\0" * (-len(body) % 4)
    strings_at = header + 4 * len(offsets)
    pool = struct.pack("<HHIIIIII", 1, header, strings_at + len(body), len(offsets), 0,
                       flags & ~1, strings_at, 0)
    pool += b"".join(struct.pack("<I", o) for o in offsets) + body
    out = bytearray(xml[:start] + pool + xml[start + size:])
    struct.pack_into("<I", out, 4, len(out))
    return out, len(strings)


def fix_manifest(xml):
    strings = read_pool(xml)[5]
    package = next(s for s in strings if s.endswith(".fileprovider"))[:-len(".fileprovider")]
    out, new_index = add_string(xml, package + SUFFIX)
    strings = read_pool(bytes(out))[5]
    pos, fixed = 8, 0
    while pos < len(out):
        kind, header, size = struct.unpack_from("<HHI", out, pos)
        if kind == 0x0102 and strings[u32(out, pos + 20)] == "provider":
            attr_start, attr_size, attr_count = struct.unpack_from("<HHH", out, pos + 24)
            attrs = {}
            for i in range(attr_count):
                a = pos + header + attr_start + i * attr_size
                attrs[strings[u32(out, a + 4)]] = a
            if strings[u32(out, attrs["name"] + 8)] == PROVIDER:
                a = attrs["authorities"]
                struct.pack_into("<I", out, a + 8, new_index)
                struct.pack_into("<I", out, a + 16, new_index)
                fixed += 1
        pos += size
    assert fixed == 1, "InitializationProvider nenalezen"
    return bytes(out)


def main(source, target):
    with zipfile.ZipFile(source) as src, zipfile.ZipFile(target, "w") as dst:
        for info in src.infolist():
            # Staré podpisy se zahazují, APK se podepíše znovu.
            if info.filename.startswith("META-INF/") and info.filename.endswith((".SF", ".RSA", ".MF")):
                continue
            data = src.read(info)
            if info.filename == "AndroidManifest.xml":
                data = fix_manifest(data)
            dst.writestr(info, data)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
