import sys

base = r"C:\Users\Lenovo\1111\hoardy-ios\HoardyIOS"

# ---------- AddLinkView: 表单内增加保存按钮 ----------
p = base + r"\AddLinkView.swift"
s = open(p, encoding="utf-8").read()
s = s.replace(
    """                if let errorText = errorText {
                    Section {
                        Text(errorText).font(.footnote).foregroundColor(.red)
                    }
                }
""",
    """                if let errorText = errorText {
                    Section {
                        Text(errorText).font(.footnote).foregroundColor(.red)
                    }
                }

                Section {
                    Button {
                        performSave(force: false)
                    } label: {
                        Text(L("add.save"))
                            .frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("saveLinkButton")
                }
""",
)
s = s.replace(
    """                    Button(L("add.save")) { performSave(force: false) }
                        .accessibilityIdentifier("saveLinkButton")""",
    """                    Button(L("add.save")) { performSave(force: false) }
                        .accessibilityIdentifier("saveLinkNavButton")""",
)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("AddLinkView saveLinkButton:", s.count('"saveLinkButton"'), "nav:", s.count('"saveLinkNavButton"'))

# ---------- BoardsView: 表单内增加保存按钮 ----------
p = base + r"\BoardsView.swift"
s = open(p, encoding="utf-8").read()
s = s.replace(
    """                Section(header: Text(L("boards.name"))) {
                    TextField(L("boards.name"), text: $name)
                        .accessibilityIdentifier("boardNameField")
                }
""",
    """                Section(header: Text(L("boards.name"))) {
                    TextField(L("boards.name"), text: $name)
                        .accessibilityIdentifier("boardNameField")
                }
                Section {
                    Button {
                        commit()
                    } label: {
                        Text(L("common.save")).frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("saveBoardButton")
                }
""",
)
s = s.replace(
    """                    Button(L("common.save")) {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        if let board = target.existingBoard {
                            model.store.renameBoard(id: board.id, to: trimmed)
                        } else if model.store.createBoard(name: trimmed) == nil {
                            return
                        }
                        onFinish()
                    }
                    .accessibilityIdentifier("saveBoardButton")""",
    """                    Button(L("common.save")) { commit() }
                        .accessibilityIdentifier("saveBoardNavButton")""",
)
# 插入 commit() 方法
s = s.replace(
    """            .onAppear {
                name = target.existingBoard?.name ?? ""
            }""",
    """            .onAppear {
                name = target.existingBoard?.name ?? ""
            }""",
)
s = s.replace(
    """    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(L("boards.name"))) {""",
    """    private func commit() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let board = target.existingBoard {
            model.store.renameBoard(id: board.id, to: trimmed)
        } else if model.store.createBoard(name: trimmed) == nil {
            return
        }
        onFinish()
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(L("boards.name"))) {""",
    1,
)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("BoardsView commit():", s.count("private func commit()"), "saveBoardButton:", s.count('"saveBoardButton"'))

# ---------- StudioView: 表单内增加保存按钮 ----------
p = base + r"\StudioView.swift"
s = open(p, encoding="utf-8").read()
s = s.replace(
    """                Section(footer: Text(L("studio.pro.note")).font(.caption2)) {
                    EmptyView()
                }
""",
    """                Section(footer: Text(L("studio.pro.note")).font(.caption2)) {
                    Button {
                        commit()
                    } label: {
                        Text(L("common.save")).frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("saveProjectButton")
                }
""",
)
s = s.replace(
    """                    Button(L("common.save")) {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        if let project = target.existingProject {
                            model.store.renameProject(id: project.id, to: trimmed)
                        } else if model.store.createProject(name: trimmed) == nil {
                            return
                        }
                        onFinish()
                    }
                    .accessibilityIdentifier("saveProjectButton")""",
    """                    Button(L("common.save")) { commit() }
                        .accessibilityIdentifier("saveProjectNavButton")""",
)
s = s.replace(
    """    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(L("studio.name"))) {""",
    """    private func commit() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let project = target.existingProject {
            model.store.renameProject(id: project.id, to: trimmed)
        } else if model.store.createProject(name: trimmed) == nil {
            return
        }
        onFinish()
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(L("studio.name"))) {""",
    1,
)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("StudioView commit():", s.count("private func commit()"), "saveProjectButton:", s.count('"saveProjectButton"'))
