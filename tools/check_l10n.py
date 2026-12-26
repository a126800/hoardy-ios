import collections
import glob
import re

ROOT = r"C:\Users\Lenovo\1111\hoardy-ios"
src = open(ROOT + r"\HoardyIOS\Localization.swift", encoding="utf-8").read()
zh = src.split("static let zh")[1].split("static let en")[0]
en = src.split("static let en")[1]

for name, body in (("zh", zh), ("en", en)):
    keys = re.findall(r'^\s*"([^"]+)"\s*:', body, flags=re.M)
    dup = [k for k, c in collections.Counter(keys).items() if c > 1]
    print(name, "keys:", len(keys), "dupes:", dup)

zh_keys = set(re.findall(r'^\s*"([^"]+)"\s*:', zh, flags=re.M))
en_keys = set(re.findall(r'^\s*"([^"]+)"\s*:', en, flags=re.M))
print("only zh:", sorted(zh_keys - en_keys))
print("only en:", sorted(en_keys - zh_keys))

used = set()
for path in glob.glob(ROOT + r"\HoardyIOS\*.swift") + glob.glob(ROOT + r"\HoardyIOSTests\*.swift"):
    txt = open(path, encoding="utf-8").read()
    used |= set(re.findall(r'L\("([^"]+)"', txt))
used |= set(re.findall(r'"([a-z]+\.[a-zA-Z.\-]+)"', src))
print("used but missing:", sorted(used - zh_keys))
