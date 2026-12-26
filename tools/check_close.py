import glob
import re

ROOT = r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS"
problems = 0
for path in sorted(glob.glob(ROOT + r"\*.swift")):
    src = open(path, encoding="utf-8").read()
    # 按 struct 切块
    starts = [(m.start(), m.group(1)) for m in re.finditer(r"struct (\w+): View \{", src)]
    for idx, (pos, name) in enumerate(starts):
        end = starts[idx + 1][0] if idx + 1 < len(starts) else len(src)
        body = src[pos:end]
        uses = len(re.findall(r"\bclose\(\)", body))
        defines = body.count("private func close()")
        if uses and not defines:
            print("%s: struct %s calls close() %d times but does not define it" % (path.split("\\")[-1], name, uses))
            problems += 1
        if defines and uses <= 1:
            print("%s: struct %s defines close() but never calls it" % (path.split("\\")[-1], name))
            problems += 1
print("problems:", problems)
