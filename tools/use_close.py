import sys

paths = [
    r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS\AddLinkView.swift",
    r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS\BoardsView.swift",
    r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS\StudioView.swift",
]
for p in paths:
    s = open(p, encoding="utf-8").read()
    s = s.replace("\n        onFinish()\n    }", "\n        close()\n    }")
    s = s.replace('Button(L("common.cancel")) { onFinish() }', 'Button(L("common.cancel")) { close() }')
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print(p.split("\\")[-1], "close calls:", s.count("close()"), "bare onFinish calls:", s.count("onFinish()"))
