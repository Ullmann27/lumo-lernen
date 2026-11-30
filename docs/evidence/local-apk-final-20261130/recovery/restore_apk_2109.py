#!/usr/bin/env python3
"""Recover the exact private LUMO 2109 APK backup using Python 3 stdlib only.

Archive paths may be renamed; their bytes, member names, CRCs and hashes may not.
No ZIP member is extracted to a path supplied by the archive. Verification uses
1 MiB blocks. Restoration requires an existing output directory and enough free
space for one APK plus 16 MiB. Atomic publication uses a hard link in that same
directory; filesystems without hard links fail safely instead of overwriting.
An existing regular output is reused only after its complete identity is checked.
This restores private backup bytes; it does not grant product/release acceptance.
"""

import argparse
from contextlib import ExitStack, contextmanager
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import sys
import tempfile
import time
import zipfile
import zlib

BLOCK_BYTES = 1024 * 1024
SPACE_RESERVE_BYTES = 16 * 1024 * 1024
MANIFEST_MEMBER = "BACKUP-MANIFEST.json"
CHECKSUM_MEMBER = "SHA256SUMS.txt"
SPEC = {
    "apk_name": "Lumo-Lernen-Neu.apk",
    "apk_bytes": 738343334,
    "apk_sha256": "3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2",
    "manifest_bytes": 1895,
    "manifest_sha256": "53f5a22e7fff8087e35c7e680992410b2d42a9096ed6b347220cbf585de160af",
    "manifest_crc32": "5324973e",
    "checksums_bytes": 86,
    "checksums_sha256": "e6a2b9e5acb7f9fc95118996bded576bc7914f2275dbfa430c764975cd7bd4d8",
    "checksums_crc32": "d07653ca",
    "parts": (
        {
            "order": 1,
            "archive_name": "Lumo-Lernen-2109-arm64-original-backup-part01-of02.zip",
            "archive_bytes": 402655545,
            "archive_sha256": "af105686f840f760994574d733500b7045074949da88de382459f72dd7045da6",
            "entry_name": "Lumo-Lernen-Neu.apk.part01-of02",
            "offset_bytes": 0,
            "bytes": 402653184,
            "sha256": "8e64d7a4fa2dbcd13e3e4d4a562ce254cf999587e4fff29c6907367ecf70d008",
            "crc32": "eb95db72",
        },
        {
            "order": 2,
            "archive_name": "Lumo-Lernen-2109-arm64-original-backup-part02-of02.zip",
            "archive_bytes": 335692511,
            "archive_sha256": "cbcf8f4b8734ed49478043a2159803de3a00986735711877eaa759dd2997d19d",
            "entry_name": "Lumo-Lernen-Neu.apk.part02-of02",
            "offset_bytes": 402653184,
            "bytes": 335690150,
            "sha256": "79345e2df80bea725dfe0f3bccb250fde99874aef5c14fdf81d0f143f7d2e994",
            "crc32": "8a49f73d",
        },
    ),
}


class RecoveryError(Exception):
    """An exact identity or safe-output requirement was not met."""


def require(condition, message):
    if not condition:
        raise RecoveryError(message)


def snapshot(value):
    return (value.st_dev, value.st_ino, value.st_size,
            value.st_mtime_ns, value.st_ctime_ns)


@contextmanager
def regular_reader(path):
    """Pin a regular file descriptor and reject replacement during reading."""
    path = Path(path)
    before = path.lstat()
    require(stat.S_ISREG(before.st_mode), "Not a regular non-symlink file: " + str(path))
    flags = os.O_RDONLY | getattr(os, "O_BINARY", 0) | getattr(os, "O_NOFOLLOW", 0)
    flags |= getattr(os, "O_NONBLOCK", 0)
    descriptor = os.open(str(path), flags)
    with os.fdopen(descriptor, "rb") as stream:
        opened = os.fstat(stream.fileno())
        require(stat.S_ISREG(opened.st_mode) and snapshot(opened) == snapshot(before),
                "Input changed while opening: " + str(path))
        yield stream
        require(snapshot(os.fstat(stream.fileno())) == snapshot(opened),
                "Input changed while reading: " + str(path))
        after = path.lstat()
        require(stat.S_ISREG(after.st_mode) and snapshot(after) == snapshot(opened),
                "Input path was replaced while reading: " + str(path))


def consume(stream, expected_bytes, expected_sha, label, whole=None, sink=None,
            expected_crc=None, collect=False):
    require(not collect or expected_bytes <= 65536, "Metadata is too large")
    digest = hashlib.sha256()
    checksum = 0
    count = 0
    blocks = [] if collect else None
    while True:
        block = stream.read(BLOCK_BYTES)
        if not block:
            break
        count += len(block)
        require(count <= expected_bytes, "Size exceeded: " + label)
        digest.update(block)
        if expected_crc is not None:
            checksum = zlib.crc32(block, checksum)
        if whole is not None:
            whole.update(block)
        if sink is not None:
            require(sink.write(block) == len(block), "Incomplete output write")
        if collect:
            blocks.append(block)
    require(count == expected_bytes, "Wrong size: " + label)
    actual = digest.hexdigest()
    require(actual == expected_sha, "SHA256 mismatch: " + label)
    crc = "%08x" % (checksum & 0xffffffff) if expected_crc is not None else None
    if expected_crc is not None:
        require(crc == expected_crc, "CRC32 mismatch: " + label)
    return {"bytes": count, "sha256": actual, "crc32": crc}, (
        b"".join(blocks) if collect else None)


def validate_spec(spec):
    require(len(spec["parts"]) == 2, "Exactly two ordered parts are required")
    offset = 0
    names = set()
    for order, part in enumerate(spec["parts"], 1):
        require(part["order"] == order and part["offset_bytes"] == offset,
                "Chunk order or contiguous offset mismatch")
        require(part["bytes"] > 0, "Empty chunk")
        name = part["entry_name"]
        require(name not in names and name not in (MANIFEST_MEMBER, CHECKSUM_MEMBER)
                and "/" not in name and "\\" not in name and name not in ("", ".", ".."),
                "Unsafe or duplicate chunk member name")
        names.add(name)
        offset += part["bytes"]
    require(offset == spec["apk_bytes"], "Chunk lengths do not match the APK")


def validate_manifest(data, spec):
    document = json.loads(data.decode("utf-8"))
    require(document.get("schema") == "lumo.chunked-original-apk-backup/v1",
            "Unexpected manifest schema")
    require(document.get("original") == {
        "name": spec["apk_name"], "bytes": spec["apk_bytes"],
        "sha256": spec["apk_sha256"]}, "Manifest APK identity mismatch")
    fields = ("order", "archive_name", "entry_name", "offset_bytes", "bytes", "sha256")
    expected = [{key: part[key] for key in fields} for part in spec["parts"]]
    require(document.get("chunks") == expected and document.get("chunk_count") == 2,
            "Manifest chunk identities or offsets mismatch")
    require(document.get("chunk_split_offset_bytes") == spec["parts"][1]["offset_bytes"],
            "Manifest split offset mismatch")
    require(document.get("zip_compression") == "ZIP_STORED", "Unexpected compression declaration")
    require(document.get("private_recovery_backup_only") is True
            and document.get("release_accepted") is False
            and document.get("direct_apk_delivery") is False,
            "Manifest recovery/acceptance scope mismatch")
    require(document.get("original_checksums") == {
        "archive_entry": CHECKSUM_MEMBER, "bytes": spec["checksums_bytes"],
        "sha256": spec["checksums_sha256"]}, "Manifest checksum identity mismatch")


def read_zip(stream, part, spec, whole, sink):
    expected_members = (
        (part["entry_name"], part["bytes"], part["sha256"], part["crc32"]),
        (MANIFEST_MEMBER, spec["manifest_bytes"], spec["manifest_sha256"], spec["manifest_crc32"]),
        (CHECKSUM_MEMBER, spec["checksums_bytes"], spec["checksums_sha256"], spec["checksums_crc32"]),
    )
    stream.seek(0)
    members = []
    with zipfile.ZipFile(stream, "r") as archive:
        infos = archive.infolist()
        require([info.filename for info in infos] == [item[0] for item in expected_members],
                "Missing, reordered, duplicate or unexpected ZIP member in " + part["archive_name"])
        for info, (name, length, digest, crc) in zip(infos, expected_members):
            kind = stat.S_IFMT(info.external_attr >> 16)
            require(not info.is_dir() and kind in (0, stat.S_IFREG), "Non-regular ZIP member: " + name)
            require(info.compress_type == zipfile.ZIP_STORED and not (info.flag_bits & 1),
                    "Encrypted or unexpectedly compressed ZIP member: " + name)
            require(info.file_size == length and info.compress_size == length
                    and info.CRC == int(crc, 16), "ZIP member metadata mismatch: " + name)
            is_chunk = name == part["entry_name"]
            with archive.open(info, "r") as member:
                proof, data = consume(member, length, digest, name,
                                      whole=whole if is_chunk else None,
                                      sink=sink if is_chunk else None,
                                      expected_crc=crc, collect=not is_chunk)
            if name == MANIFEST_MEMBER:
                validate_manifest(data, spec)
            elif name == CHECKSUM_MEMBER:
                expected = (spec["apk_sha256"] + "  " + spec["apk_name"] + "\n").encode("utf-8")
                require(data == expected, "Original APK checksum line mismatch")
            members.append({"name": name, **proof, "zip_crc_checked": True})
    return members


def output_path(value):
    raw = Path(value).expanduser().absolute()
    require(raw.name not in ("", ".", ".."), "Output must name a file")
    parent = raw.parent.resolve(strict=True)
    require(parent.is_dir(), "Output parent is not a directory")
    return parent / raw.name


def verify_existing(path, spec):
    with regular_reader(path) as stream:
        require(os.fstat(stream.fileno()).st_size == spec["apk_bytes"],
                "Existing output has a different size; refusing to overwrite")
        proof, _ = consume(stream, spec["apk_bytes"], spec["apk_sha256"], "existing output")
    return proof


def remove_owned_temp(path, identity):
    if path is None:
        return
    try:
        found = path.lstat()
    except FileNotFoundError:
        return
    require(stat.S_ISREG(found.st_mode) and (found.st_dev, found.st_ino) == identity,
            "Temporary path was replaced; refusing to remove it: " + str(path))
    path.unlink()


def recover(part_paths, output=None, verify_only=False, spec=SPEC):
    """Internal spec argument is for isolated small fixtures; the CLI pins SPEC."""
    validate_spec(spec)
    require(len(part_paths) == 2, "Both archive paths are required")
    require(verify_only or output is not None, "--output is required for restoration")
    started = time.monotonic()
    destination = None if verify_only else output_path(output)
    temporary = None
    temporary_identity = None
    result = None
    try:
        with ExitStack() as stack:
            streams = [stack.enter_context(regular_reader(Path(path))) for path in part_paths]
            archive_proofs = []
            for stream, path, part in zip(streams, part_paths, spec["parts"]):
                require(os.fstat(stream.fileno()).st_size == part["archive_bytes"],
                        "Archive size mismatch for part %02d" % part["order"])
                proof, _ = consume(stream, part["archive_bytes"], part["archive_sha256"],
                                   "archive part %02d" % part["order"])
                archive_proofs.append({"order": part["order"], "path": str(Path(path).absolute()),
                                       "expected_archive_name": part["archive_name"], **proof})

            sink = None
            existing = False
            if destination is not None:
                if os.path.lexists(destination):
                    verify_existing(destination, spec)
                    existing = True
                else:
                    required = spec["apk_bytes"] + SPACE_RESERVE_BYTES
                    require(shutil.disk_usage(destination.parent).free >= required,
                            "Insufficient free space for APK plus 16 MiB reserve")
                    descriptor, name = tempfile.mkstemp(prefix=".lumo-2109-", suffix=".tmp",
                                                        dir=str(destination.parent))
                    temporary = Path(name)
                    created = os.fstat(descriptor)
                    temporary_identity = (created.st_dev, created.st_ino)
                    sink = stack.enter_context(os.fdopen(descriptor, "wb"))

            whole = hashlib.sha256()
            offset = 0
            for stream, part, proof in zip(streams, spec["parts"], archive_proofs):
                require(offset == part["offset_bytes"], "Incorrect stream offset")
                proof["chunk_offset_bytes"] = offset
                proof["members"] = read_zip(stream, part, spec, whole, sink)
                offset += part["bytes"]
            require(offset == spec["apk_bytes"] and whole.hexdigest() == spec["apk_sha256"],
                    "Complete APK size or SHA256 mismatch")
            if sink is not None:
                sink.flush()
                os.fsync(sink.fileno())
                require(os.fstat(sink.fileno()).st_size == spec["apk_bytes"], "Output file length mismatch")
            result = {
                "schema": "lumo.private-apk-restoration/v1", "status": "VERIFIED",
                "mode": "verify-only" if verify_only else "restore",
                "recorded_utc": datetime.now(timezone.utc).isoformat(),
                "private_recovery_backup_only": True, "release_accepted": False,
                "apk": {"bytes": offset, "sha256": whole.hexdigest()},
                "manifest": {"bytes": spec["manifest_bytes"], "sha256": spec["manifest_sha256"]},
                "archives": archive_proofs, "all_zip_member_crcs_verified": True,
                "ordered_chunk_offsets_verified": True, "block_bytes": BLOCK_BYTES,
                "output": str(destination) if destination else None,
                "full_apk_file_created": False, "existing_identical_output_reused": False,
            }
        # All sources and metadata passed; the complete temporary output is closed.
        if destination is not None:
            if existing:
                verify_existing(destination, spec)
                result["existing_identical_output_reused"] = True
            else:
                verify_existing(temporary, spec)
                current = temporary.lstat()
                require((current.st_dev, current.st_ino) == temporary_identity, "Temporary file identity changed")
                try:
                    # link() atomically creates an absent destination and never replaces one.
                    os.link(str(temporary), str(destination))
                    result["full_apk_file_created"] = True
                except FileExistsError:
                    verify_existing(destination, spec)
                    result["existing_identical_output_reused"] = True
                remove_owned_temp(temporary, temporary_identity)
                temporary = None
                if os.name == "posix":
                    descriptor = os.open(str(destination.parent), os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
                    try:
                        os.fsync(descriptor)
                    finally:
                        os.close(descriptor)
            result["status"] = "RESTORED" if result["full_apk_file_created"] else "REUSED_IDENTICAL_OUTPUT"
        result["elapsed_seconds"] = round(time.monotonic() - started, 6)
        return result
    finally:
        remove_owned_temp(temporary, temporary_identity)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--part01", required=True, type=Path, help="First original backup ZIP")
    parser.add_argument("--part02", required=True, type=Path, help="Second original backup ZIP")
    parser.add_argument("--output", type=Path, help="APK destination; required except with --verify-only")
    parser.add_argument("--verify-only", action="store_true", help="Fully verify both archives and ordered APK stream without creating an APK")
    args = parser.parse_args(argv)
    if not args.verify_only and args.output is None:
        parser.error("--output is required unless --verify-only is selected")
    try:
        result = recover([args.part01, args.part02], args.output, args.verify_only)
    except (RecoveryError, OSError, ValueError, zipfile.BadZipFile, RuntimeError) as error:
        print(json.dumps({"status": "ERROR", "error": str(error),
                          "private_recovery_backup_only": True, "release_accepted": False}), file=sys.stderr)
        return 1
    print(json.dumps(result, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
