import sys

# LibraryView: 传入 onFinish
p = r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS\LibraryView.swift"
s = open(p, encoding="utf-8").read()
s = s.replace(
    "            .sheet(isPresented: $showAdd) {\n"
    "                AddLinkView()\n"
    "                    .environmentObject(model)\n"
    "                    .environmentObject(settings)\n"
    "            }",
    "            .sheet(isPresented: $showAdd) {\n"
    "                AddLinkView(onFinish: { showAdd = false })\n"
    "                    .environmentObject(model)\n"
    "                    .environmentObject(settings)\n"
    "            }",
)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("LibraryView AddLinkView(onFinish:", s.count("AddLinkView(onFinish:"))

# PostDetailView: StudioPickerSheet 用 onFinish
p = r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS\PostDetailView.swift"
s = open(p, encoding="utf-8").read()
s = s.replace(
    "            StudioPickerSheet(postID: post.id)\n"
    "                .environmentObject(model)",
    "            StudioPickerSheet(postID: post.id, onFinish: { showStudioPicker = false })\n"
    "                .environmentObject(model)",
)
s = s.replace(
    "struct StudioPickerSheet: View {\n"
    "    @EnvironmentObject var model: AppModel\n"
    "    @Environment(\\.presentationMode) var presentationMode\n"
    "\n"
    "    let postID: UUID\n",
    "struct StudioPickerSheet: View {\n"
    "    @EnvironmentObject var model: AppModel\n"
    "\n"
    "    let postID: UUID\n"
    "    var onFinish: () -> Void = {}\n",
)
# 只替换 StudioPickerSheet 内部的三处（结构体在文件后半段）
head, sep, tail = s.partition("struct StudioPickerSheet: View {")
tail = tail.replace("presentationMode.wrappedValue.dismiss()", "onFinish()")
s = head + sep + tail
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("PostDetailView presentationMode left:", s.count("presentationMode"))
