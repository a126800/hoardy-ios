import sys

path = sys.argv[1]
s = open(path, encoding="utf-8").read()
target = "    @Environment(\\.presentationMode) var presentationMode\n\n    let target = "
# 具体替换：删除 presentationMode 声明，并为目标结构体加 onFinish
s = s.replace(
    "struct BoardEditorSheet: View {\n"
    "    @EnvironmentObject var model: AppModel\n"
    "    @Environment(\\.presentationMode) var presentationMode\n"
    "\n"
    "    let target: BoardEditorTarget\n"
    "    @State private var name = \"\"\n",
    "struct BoardEditorSheet: View {\n"
    "    @EnvironmentObject var model: AppModel\n"
    "\n"
    "    let target: BoardEditorTarget\n"
    "    var onFinish: () -> Void = {}\n"
    "    @State private var name = \"\"\n",
)
s = s.replace(
    "struct StudioEditorSheet: View {\n"
    "    @EnvironmentObject var model: AppModel\n"
    "    @Environment(\\.presentationMode) var presentationMode\n"
    "\n"
    "    let target: StudioEditorTarget\n"
    "    @State private var name = \"\"\n",
    "struct StudioEditorSheet: View {\n"
    "    @EnvironmentObject var model: AppModel\n"
    "\n"
    "    let target: StudioEditorTarget\n"
    "    var onFinish: () -> Void = {}\n"
    "    @State private var name = \"\"\n",
)
open(path, "w", encoding="utf-8", newline="\n").write(s)
print("presentationMode left:", s.count("presentationMode"), "onFinish:", s.count("onFinish"))
