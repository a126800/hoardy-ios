import sys

path = sys.argv[1]
s = open(path, encoding="utf-8").read()

# 1) 呈现方传 onFinish
s = s.replace(
    "            .sheet(item: $editorTarget) { target in\n"
    "                StudioEditorSheet(target: target)\n"
    "                    .environmentObject(model)\n"
    "            }",
    "            .sheet(item: $editorTarget) { target in\n"
    "                StudioEditorSheet(target: target, onFinish: { editorTarget = nil })\n"
    "                    .environmentObject(model)\n"
    "            }",
)
s = s.replace(
    "        .sheet(isPresented: $showReferencePicker) {\n"
    "            ReferencePickerSheet(projectID: project.id).environmentObject(model)\n"
    "        }",
    "        .sheet(isPresented: $showReferencePicker) {\n"
    "            ReferencePickerSheet(projectID: project.id, onFinish: { showReferencePicker = false })\n"
    "                .environmentObject(model)\n"
    "        }",
)

# 2) 结构体去掉 presentationMode，加 onFinish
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
s = s.replace(
    "struct ReferencePickerSheet: View {\n"
    "    @EnvironmentObject var model: AppModel\n"
    "    @Environment(\\.presentationMode) var presentationMode\n"
    "\n"
    "    let projectID: UUID\n",
    "struct ReferencePickerSheet: View {\n"
    "    @EnvironmentObject var model: AppModel\n"
    "\n"
    "    let projectID: UUID\n"
    "    var onFinish: () -> Void = {}\n",
)

# 3) dismiss -> onFinish
s = s.replace("presentationMode.wrappedValue.dismiss()", "onFinish()")

open(path, "w", encoding="utf-8", newline="\n").write(s)
print("presentationMode left:", s.count("presentationMode"), "onFinish:", s.count("onFinish"))
