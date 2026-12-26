import glob
import re
import sys

ROOT = r"C:\Users\Lenovo\1111\hoardy-ios"
files = sorted(glob.glob(ROOT + r"\HoardyIOS\*.swift") + glob.glob(ROOT + r"\HoardyIOSTests\*.swift") + glob.glob(ROOT + r"\HoardyIOSUITests\*.swift"))

problems = 0
for path in files:
    src = open(path, encoding="utf-8").read()
    # strip block comments
    src = re.sub(r"/\*.*?\*/", "", src, flags=re.S)
    out = []
    in_string = False
    in_multiline = False
    i = 0
    line = 1
    depth = 0
    paren = 0
    while i < len(src):
        ch = src[i]
        if ch == "\n":
            line += 1
        if in_multiline:
            if src[i:i + 3] == '"""':
                in_multiline = False
                i += 3
                continue
            i += 1
            continue
        if in_string:
            if ch == "\\":
                i += 2
                continue
            if ch == '"':
                in_string = False
            i += 1
            continue
        if src[i:i + 3] == '"""':
            in_multiline = True
            i += 3
            continue
        if ch == '"':
            in_string = True
            i += 1
            continue
        if ch == "/" and src[i:i + 2] == "//":
            while i < len(src) and src[i] != "\n":
                i += 1
            continue
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth < 0:
                print("%s:%d unbalanced closing brace" % (path, line))
                problems += 1
                depth = 0
        elif ch == "(":
            paren += 1
        elif ch == ")":
            paren -= 1
            if paren < 0:
                print("%s:%d unbalanced closing paren" % (path, line))
                problems += 1
                paren = 0
        i += 1
    if depth != 0:
        print("%s: brace depth %d at EOF" % (path, depth))
        problems += 1
    if paren != 0:
        print("%s: paren depth %d at EOF" % (path, paren))
        problems += 1
    # suspicious: two statements on one line (identifier or ) followed by identifier keyword)
    for idx, text in enumerate(open(path, encoding="utf-8"), 1):
        if re.search(r"\)\s{2,}(let|var|XCTAssert)", text):
            print("%s:%d looks like joined statements: %s" % (path, idx, text.strip()))
            problems += 1
        if re.search(r"\}\s{2,}[A-Za-z]", text) or re.search(r"\)\s{2,}[A-Z][A-Za-z]*\(", text):
            print("%s:%d looks like joined lines: %s" % (path, idx, text.strip()))
            problems += 1

print("files checked:", len(files), "problems:", problems)
sys.exit(1 if problems else 0)
