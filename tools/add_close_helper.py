import sys

base = r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS"

def patch(path, header_old, header_new, extra_after_header=None):
    s = open(path, encoding="utf-8").read()
    if header_old not in s:
        print("!! header not found in", path)
        return
    s = s.replace(header_old, header_new, 1)
    if extra_after_header:
        old, new = extra_after_header
        if old not in s:
            print("!! extra not found in", path)
            return
        s = s.replace(old, new, 1)
    # onFinish() -> close()  只替换调用，不替换声明
    s = s.replace("            onFinish()", "            close()")
    s = s.replace("                    onFinish()", "                    close()")
    s = s.replace("                                onFinish()", "                                close()")
    s = s.replace("                            onFinish()", "                            close()")
    s = s.replace("                        onFinish()", "                        close()")
    s = s.replace("                onFinish()", "                close()")
    open(path, "w", encoding="utf-8", newline="\n").write(s)
    print(path, "close():", s.count("close()"), "onFinish decl:", s.count("var onFinish"))

# AddLinkView
patch(
    base + r"\AddLinkView.swift",
    """    /// 由呈现方关闭 sheet：比 presentationMode 在「sheet 内再套 NavigationView」时更可靠。
    var onFinish: () -> Void = {}
""",
    """    @Environment(\\.dismiss) private var dismiss

    /// 由呈现方关闭 sheet；同时调用 dismiss 兜底，避免任一路径失效。
    var onFinish: () -> Void = {}
""",
    (
        """    private var parsedTags: [String] {""",
        """    private func close() {
        onFinish()
        dismiss()
    }

    private var parsedTags: [String] {""",
    ),
)

# BoardEditorSheet
patch(
    base + r"\BoardsView.swift",
    """    let target: BoardEditorTarget
    var onFinish: () -> Void = {}
""",
    """    @Environment(\\.dismiss) private var dismiss

    let target: BoardEditorTarget
    var onFinish: () -> Void = {}
""",
    (
        """    private func commit() {""",
        """    private func close() {
        onFinish()
        dismiss()
    }

    private func commit() {""",
    ),
)

# StudioEditorSheet
patch(
    base + r"\StudioView.swift",
    """    let target: StudioEditorTarget
    var onFinish: () -> Void = {}
""",
    """    @Environment(\\.dismiss) private var dismiss

    let target: StudioEditorTarget
    var onFinish: () -> Void = {}
""",
    (
        """    private func commit() {""",
        """    private func close() {
        onFinish()
        dismiss()
    }

    private func commit() {""",
    ),
)
