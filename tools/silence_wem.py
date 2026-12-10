"""Make a silent copy of a Wwise Vorbis .wem without re-encoding.

Every audio packet keeps its block mode and its exact size, but its floor
flags are cleared, which the Vorbis decoder treats as "channel unused" =
digital silence. Header, codebooks, seek table, sizes and length are kept,
so the game sees a normal file of the same length that plays nothing.
"""
import struct, sys


class Bits:
    def __init__(self, data):
        self.d, self.p = data, 0

    def read(self, n):
        v = 0
        for i in range(n):
            byte = self.d[self.p >> 3]
            v |= ((byte >> (self.p & 7)) & 1) << i
            self.p += 1
        return v


def ilog(v):
    r = 0
    while v:
        r += 1
        v >>= 1
    return r


def chunks(b):
    off = 12
    out = {}
    while off + 8 <= len(b):
        cid, size = bytes(b[off:off + 4]), struct.unpack_from("<I", b, off + 4)[0]
        out[cid] = (off + 8, size)
        off += 8 + size + (size & 1)
    return out


def parse_setup(setup, channels):
    """Walk Wwise's stripped Vorbis setup (external codebooks) to get the modes."""
    r = Bits(setup)
    for _ in range(r.read(8) + 1):
        r.read(10)                                   # external codebook id
    for _ in range(r.read(6) + 1):                   # floors (all floor1)
        parts = r.read(5)
        classes = [r.read(4) for _ in range(parts)]
        dims = []
        for _ in range(max(classes, default=-1) + 1):
            dims.append(r.read(3) + 1)
            sub = r.read(2)
            if sub:
                r.read(8)
            for _ in range(1 << sub):
                r.read(8)
        r.read(2)
        rb = r.read(4)
        for c in classes:
            for _ in range(dims[c]):
                r.read(rb)
    for _ in range(r.read(6) + 1):                   # residues
        r.read(2); r.read(24); r.read(24); r.read(24)
        ncls = r.read(6) + 1
        r.read(8)
        casc = []
        for _ in range(ncls):
            low = r.read(3)
            high = r.read(5) if r.read(1) else 0
            casc.append(high << 3 | low)
        for c in casc:
            for bit in range(8):
                if c >> bit & 1:
                    r.read(8)
    for _ in range(r.read(6) + 1):                   # mappings
        submaps = r.read(4) + 1 if r.read(1) else 1
        if r.read(1):
            for _ in range(r.read(8) + 1):
                r.read(ilog(channels - 1)); r.read(ilog(channels - 1))
        if r.read(2) != 0:
            raise ValueError("mapping reserved bits not zero: setup parse is off")
        if submaps > 1:
            for _ in range(channels):
                r.read(4)
        for _ in range(submaps):
            r.read(8); r.read(8); r.read(8)
    modes = []
    for _ in range(r.read(6) + 1):
        modes.append((r.read(1), r.read(8)))
    used = (r.p + 7) // 8
    return modes, used


def silence_bytes(data):
    """Return a silent copy of a .wem (same size). Raises ValueError if unsupported."""
    b = bytearray(data)
    ch = chunks(b)
    fo, fs = ch[b"fmt "]
    codec, channels = struct.unpack_from("<HH", b, fo)
    bits = struct.unpack_from("<H", b, fo + 14)[0]
    if codec == 0xFFFE and fs == 0x18 and bits == 16:
        # Wwise plain PCM: zero samples are silence.
        do, ds = ch[b"data"]
        b[do:do + ds] = bytes(ds)
        return bytes(b)
    if codec != 0xFFFF or fs != 0x42:
        raise ValueError(f"unsupported wem: codec {codec:#x}, fmt size {fs:#x}")
    vorb = fo + 0x18
    setup_off, audio_off = struct.unpack_from("<II", b, vorb + 0x10)
    do, ds = ch[b"data"]

    setup_size = struct.unpack_from("<H", b, do + setup_off)[0]
    setup = b[do + setup_off + 2: do + setup_off + 2 + setup_size]
    modes, used = parse_setup(setup, channels)
    if used != setup_size:
        raise ValueError("setup parse did not end at the packet end")
    keep = (1 << ilog(len(modes) - 1)) - 1
    p, end = do + audio_off, do + ds
    while p + 2 <= end:
        size = struct.unpack_from("<H", b, p)[0]
        pay = p + 2
        if size == 0 or pay + size > end:
            break
        b[pay:pay + size] = bytes([b[pay] & keep]) + bytes(size - 1)   # floors unused -> silence
        p = pay + size
    if p != end:
        raise ValueError("packet walk did not reach the end of the data")
    return bytes(b)


def main(src, dst):
    try:
        out = silence_bytes(open(src, "rb").read())
    except ValueError as e:
        sys.exit(str(e))
    open(dst, "wb").write(out)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
