"""对生成的 pbxproj 做结构自检：UUID 定义/引用一致、括号平衡、Scheme 可解析。"""
import plistlib
import re
import sys
import xml.etree.ElementTree as ET

PATH = r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS.xcodeproj\project.pbxproj"
SCHEME = r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS.xcodeproj\xcshareddata\xcschemes\HoardyIOS.xcscheme"
INFO = r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS\Info.plist"

text = open(PATH, encoding="utf-8").read()

# 括号平衡（忽略注释字符串里的括号：这里内容简单，粗略检查）
depth = 0
for ch in text:
    if ch == "{":
        depth += 1
    elif ch == "}":
        depth -= 1
    if depth < 0:
        sys.exit("unbalanced braces")
if depth != 0:
    sys.exit("unbalanced braces: %d" % depth)

defined = set(re.findall(r"^\t\t([0-9A-F]{24}) ", text, flags=re.M))
referenced = set(re.findall(r"\b([0-9A-F]{24})\b", text))
missing = sorted(referenced - defined)
print("objects defined:", len(defined))
print("uuids referenced:", len(referenced))
if missing:
    sys.exit("referenced but undefined: %s" % missing)

# 每个 section 都应成对出现
for begin, _body, end in re.findall(r"/\* Begin (\w+) section \*/(.*?)/\* End (\w+) section \*/", text, flags=re.S):
    if begin != end:
        sys.exit("section mismatch %s/%s" % (begin, end))

counts = {}
for name in re.findall(r"isa = (\w+);", text):
    counts[name] = counts.get(name, 0) + 1
print("isa counts:", counts)

root = re.search(r"rootObject = ([0-9A-F]{24})", text).group(1)
assert root in defined, "rootObject undefined"
print("rootObject OK:", root)

ET.parse(SCHEME)
print("scheme XML OK")
with open(INFO, "rb") as f:
    info = plistlib.load(f)
print("Info.plist OK:", info["CFBundleDisplayName"], info.get("CFBundleShortVersionString"))
print("UTI:", info["UTExportedTypeDeclarations"][0]["UTTypeIdentifier"])
