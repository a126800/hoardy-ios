#!/usr/bin/env python3
"""校验未签名 IPA：结构、Info.plist、Mach-O 架构/平台、可执行位、无签名残留。

用法：python tools/verify_ipa.py <path-to-ipa>
不依赖 macOS 工具（lipo/vtool），直接解析 zip 与 Mach-O。
"""
import hashlib
import os
import plistlib
import struct
import sys
import zipfile

PLATFORM_IOS = 2
CPU_TYPE_ARM64 = 0x0100000C


def fail(message):
    print("FAIL:", message)
    sys.exit(1)


def check_macho(blob, label):
    if len(blob) < 32:
        fail("%s too small" % label)
    magic = struct.unpack(">I", blob[:4])[0]
    if magic in (0xCAFEBABE, 0xCAFEBABF):
        fail("%s is a fat binary; expected thin arm64" % label)
    magic_le = struct.unpack("<I", blob[:4])[0]
    if magic_le != 0xFEEDFACF:
        fail("%s is not a 64-bit Mach-O (magic %08x)" % (label, magic_le))
    cputype, cpusub, filetype, ncmds, sizeofcmds, flags, _ = struct.unpack("<iiIIIII", blob[4:32])
    if cputype != CPU_TYPE_ARM64:
        fail("%s cputype %d is not arm64" % (label, cputype))
    print("  %s: Mach-O 64-bit arm64 (subtype %d, filetype %d, %d load commands)"
          % (label, cpusub, filetype, ncmds))
    off = 32
    platform = None
    for _ in range(ncmds):
        if off + 8 > len(blob):
            break
        cmd, cmdsize = struct.unpack("<II", blob[off:off + 8])
        if cmdsize <= 0:
            break
        if cmd == 0x32:  # LC_BUILD_VERSION
            plat, minos, sdk, _ntools = struct.unpack("<IIII", blob[off + 8:off + 24])
            platform = plat
            print("  LC_BUILD_VERSION platform=%d minos=%d.%d.%d sdk=%d.%d.%d"
                  % (plat, minos >> 16, (minos >> 8) & 0xFF, minos & 0xFF,
                     sdk >> 16, (sdk >> 8) & 0xFF, sdk & 0xFF))
        elif cmd == 0x24:  # LC_VERSION_MIN_IPHONEOS
            ver, sdk = struct.unpack("<II", blob[off + 8:off + 16])
            platform = PLATFORM_IOS
            print("  LC_VERSION_MIN_IPHONEOS %d.%d (sdk %d)" % (ver >> 16, (ver >> 8) & 0xFF, sdk))
        elif cmd == 0x2E:  # LC_ENCRYPTION_INFO_64
            _cryptoff, _cryptsize, cryptid = struct.unpack("<III", blob[off + 8:off + 20])
            if cryptid != 0:
                fail("%s is still encrypted (cryptid=%d)" % (label, cryptid))
        off += cmdsize
    if platform != PLATFORM_IOS:
        fail("%s build platform is %s, expected iOS (2)" % (label, platform))
    print("  platform check: iOS OK")


def main():
    if len(sys.argv) < 2:
        fail("usage: verify_ipa.py <ipa>")
    path = sys.argv[1]
    if not os.path.exists(path):
        fail("missing file: " + path)

    raw = open(path, "rb").read()
    print("ipa:", path)
    print("size:", len(raw), "bytes")
    print("sha256:", hashlib.sha256(raw).hexdigest())

    with zipfile.ZipFile(path) as zf:
        names = zf.namelist()
        tops = {n.split("/")[0] for n in names if n}
        if tops != {"Payload"}:
            fail("IPA root must contain only Payload/, got %s" % sorted(tops))

        apps = {n.split("/")[1] for n in names if n.startswith("Payload/") and n.count("/") >= 1 and n.split("/")[1]}
        if len(apps) != 1:
            fail("expected exactly one .app in Payload/, got %s" % sorted(apps))
        app = apps.pop()
        if not app.endswith(".app"):
            fail("Payload entry is not an .app bundle: " + app)
        prefix = "Payload/%s/" % app
        print("app bundle:", app)

        info_name = prefix + "Info.plist"
        if info_name not in names:
            fail("missing " + info_name)
        info = plistlib.loads(zf.read(info_name))

        exe_name = info.get("CFBundleExecutable")
        if not exe_name:
            fail("Info.plist has no CFBundleExecutable")
        exe_path = prefix + exe_name
        if exe_path not in names:
            fail("missing executable " + exe_path)

        info_zip = zf.getinfo(exe_path)
        mode = (info_zip.external_attr >> 16) & 0xFFFF
        if not mode & 0o111:
            fail("executable bit missing on %s (mode %o)" % (exe_path, mode))
        print("  executable bit: %o" % mode)

        joined = " ".join(names)
        for bad in ("embedded.mobileprovision", "_CodeSignature", "__MACOSX", ".DS_Store"):
            if bad in joined:
                fail("IPA must not contain " + bad)
        for bad in ("Sparkle.framework", "AppKit", "MacOS/"):
            if bad in joined:
                fail("IPA contains macOS-only artifact: " + bad)

        info_plist = dict(info)
        print("  CFBundleIdentifier:", info_plist.get("CFBundleIdentifier"))
        print("  CFBundleDisplayName:", info_plist.get("CFBundleDisplayName"))
        print("  CFBundleShortVersionString:", info_plist.get("CFBundleShortVersionString"))
        print("  CFBundleVersion:", info_plist.get("CFBundleVersion"))
        print("  MinimumOSVersion:", info_plist.get("MinimumOSVersion"))
        print("  CFBundleSupportedPlatforms:", info_plist.get("CFBundleSupportedPlatforms"))

        if info_plist.get("CFBundleIdentifier") != "io.github.a126800.hoardy":
            fail("unexpected CFBundleIdentifier")
        expected_version = os.environ.get("APP_VERSION")
        expected_build = os.environ.get("BUILD_NUMBER")
        if expected_version and info_plist.get("CFBundleShortVersionString") != expected_version:
            fail("unexpected CFBundleShortVersionString: %s (want %s)"
                 % (info_plist.get("CFBundleShortVersionString"), expected_version))
        if expected_build and info_plist.get("CFBundleVersion") != expected_build:
            fail("unexpected CFBundleVersion: %s (want %s)"
                 % (info_plist.get("CFBundleVersion"), expected_build))
        if info_plist.get("CFBundleSupportedPlatforms") != ["iPhoneOS"]:
            fail("CFBundleSupportedPlatforms must be [iPhoneOS]")
        minimum = info_plist.get("MinimumOSVersion", "")
        if minimum and not minimum.startswith("15."):
            fail("unexpected MinimumOSVersion " + minimum)

        utis = info_plist.get("UTExportedTypeDeclarations") or []
        uti_ids = [u.get("UTTypeIdentifier") for u in utis]
        print("  exported UTIs:", uti_ids)
        if "com.johnsion.seedbox.post" not in uti_ids:
            fail("missing com.johnsion.seedbox.post UTI")

        privacy = prefix + "PrivacyInfo.xcprivacy"
        print("  PrivacyInfo.xcprivacy present:", privacy in names)
        if privacy not in names:
            fail("missing PrivacyInfo.xcprivacy")

        blob = zf.read(exe_path)
        check_macho(blob, exe_name)
        print("  executable size:", len(blob), "bytes")

    print("OK: IPA verified")


if __name__ == "__main__":
    main()
