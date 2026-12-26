"""发版后校验：下载 Release 里的 IPA，跑结构校验，把真实 SHA-256/大小写回 README。

用法：python tools/postrelease.py 1.0.1
"""
import hashlib
import os
import re
import subprocess
import sys

TAG = sys.argv[1] if len(sys.argv) > 1 else "1.0.1"
REPO = "a126800/hoardy-ios"
NAME = "hoardy-%s-unsigned.ipa" % TAG.replace("v", "")
URL = "https://github.com/%s/releases/download/v%s/%s" % (REPO, TAG.replace("v", ""), NAME)
OUT = os.path.join("dist-local", NAME)

os.makedirs("dist-local", exist_ok=True)
subprocess.check_call(["curl", "-sSL", "-o", OUT, URL])
data = open(OUT, "rb").read()
sha = hashlib.sha256(data).hexdigest()
size = len(data)
print("downloaded:", URL)
print("size:", size, "sha256:", sha)

env = dict(os.environ, APP_VERSION=TAG.replace("v", ""), BUILD_NUMBER=os.environ.get("BUILD_NUMBER", "2"))
subprocess.check_call([sys.executable, "tools/verify_ipa.py", OUT], env=env)

readme = open("README.md", encoding="utf-8").read()
readme = re.sub(r"\| 大小 \| [^|]+\|", "| 大小 | %s 字节 |" % format(size, ","), readme, count=1)
readme = re.sub(r"\| SHA-256 \| `[0-9a-f]{64}` \|", "| SHA-256 | `%s` |" % sha, readme, count=1)
open("README.md", "w", encoding="utf-8", newline="\n").write(readme)
print("README updated")
