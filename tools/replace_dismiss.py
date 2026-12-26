import sys

path = sys.argv[1]
old_pairs = [
    ('Button(L("common.cancel")) { presentationMode.wrappedValue.dismiss() }',
     'Button(L("common.cancel")) { onFinish() }'),
]
s = open(path, encoding="utf-8").read()
for old, new in old_pairs:
    s = s.replace(old, new)
s = s.replace("presentationMode.wrappedValue.dismiss()", "onFinish()")
open(path, "w", encoding="utf-8", newline="\n").write(s)
print("presentationMode left:", s.count("presentationMode"), "onFinish:", s.count("onFinish"))
