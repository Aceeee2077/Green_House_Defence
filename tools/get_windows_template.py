"""Fetch just the x64 release template from Godot's official export archive."""
import argparse
import io
import struct
import urllib.request
import zipfile
import zlib
from pathlib import Path

VERSION = "4.5.2-stable"
URL = f"https://godot-releases.nbg1.your-objectstorage.com/{VERSION}/Godot_v{VERSION}_export_templates.tpz"
TARGET = "windows_release_x86_64.exe"

def read_range(spec):
    request = urllib.request.Request(URL, headers={"Range": "bytes=" + spec})
    with urllib.request.urlopen(request, timeout=45) as response:
        if response.status != 206:
            raise RuntimeError(f"Expected a partial download, got {response.status}")
        return response.read(), response.headers["Content-Range"]

def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    tail, _ = read_range("-65536")
    end = tail.rindex(b"PK\x05\x06")
    size, start = struct.unpack_from("<II", tail, end + 12)
    central, _ = read_range(f"{start}-{start+size-1}")
    end_record = bytearray(tail[end:])
    struct.pack_into("<I", end_record, 16, 0)
    with zipfile.ZipFile(io.BytesIO(central + end_record)) as zf:
        entry = next(i for i in zf.infolist() if i.filename.split("/")[-1] == TARGET)
    offset = entry.header_offset
    header, _ = read_range(f"{offset}-{offset+29}")
    if header[:4] != b"PK\x03\x04":
        raise RuntimeError("Invalid ZIP file entry")
    name_len, extra_len = struct.unpack_from("<HH", header, 26)
    begin = offset + 30 + name_len + extra_len
    encoded, _ = read_range(f"{begin}-{begin+entry.compress_size-1}")
    if entry.compress_type == zipfile.ZIP_DEFLATED:
        decoded = zlib.decompress(encoded, -15)
    elif entry.compress_type == zipfile.ZIP_STORED:
        decoded = encoded
    else:
        raise RuntimeError(f"Unsupported ZIP method {entry.compress_type}")
    if len(decoded) != entry.file_size or zlib.crc32(decoded) != entry.CRC or not decoded.startswith(b"MZ"):
        raise RuntimeError("Windows export template failed validation")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(decoded)
    print(f"{args.output} ({len(decoded):,} bytes, verified ZIP CRC {entry.CRC:08x})")

if __name__ == "__main__":
    main()
