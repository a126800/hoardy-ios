import SwiftUI
import UIKit

struct BoardsView: View {
    @EnvironmentObject var model: AppModel

    @State private var editorBoard: BoardEditorTarget?
    @State private var deletingBoard: Board?

    var body: some View {
        NavigationView {
            Group {
                if model.store.boards.isEmpty {
                    EmptyStateView(systemImage: "square.grid.2x2",
                                   title: L("boards.empty"),
                                   message: L("boards.empty.body"),
                                   actionTitle: L("boards.new"),
                                   action: { editorBoard = .create })
                } else {
                    List {
                        ForEach(model.store.boards) { board in
                            NavigationLink(destination: BoardDetailView(boardID: board.id)) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(board.name).font(.body)
                                    Text(L("boards.count", model.store.posts(inBoard: board.id).count))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .contextMenu {
                                Button {
                                    editorBoard = .rename(board)
                                } label: {
                                    Label(L("boards.rename"), systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    deletingBoard = board
                                } label: {
                                    Label(L("boards.delete"), systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(L("boards.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        editorBoard = .create
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityIdentifier("addBoardButton")
                }
            }
            .sheet(item: $editorBoard) { target in
                BoardEditorSheet(target: target, onFinish: { editorBoard = nil })
                    .environmentObject(model)
            }
            .alert(item: $deletingBoard) { board in
                Alert(title: Text(L("boards.delete") + " " + board.name),
                      message: Text(L("boards.delete.confirm", board.name)),
                      primaryButton: .destructive(Text(L("common.delete"))) {
                          model.store.deleteBoard(id: board.id)
                      },
                      secondaryButton: .cancel(Text(L("common.cancel"))))
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

enum BoardEditorTarget: Identifiable {
    case create
    case rename(Board)

    var id: String {
        switch self {
        case .create: return "create"
        case .rename(let board): return board.id.uuidString
        }
    }

    var existingBoard: Board? {
        switch self {
        case .create: return nil
        case .rename(let board): return board
        }
    }
}

struct BoardEditorSheet: View {
    @EnvironmentObject var model: AppModel

    @Environment(\.dismiss) private var dismiss

    let target: BoardEditorTarget
    var onFinish: () -> Void = {}
    @State private var name = ""

    private func close() {
        onFinish()
        dismiss()
    }

    private func commit() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let board = target.existingBoard {
            model.store.renameBoard(id: board.id, to: trimmed)
        } else if model.store.createBoard(name: trimmed) == nil {
            return
        }
        close()
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(L("boards.name"))) {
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
            }
            .navigationTitle(target.existingBoard == nil ? L("boards.new") : L("common.rename"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("common.cancel")) { close() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("common.save")) { commit() }
                        .accessibilityIdentifier("saveBoardNavButton")
                }
            }
            .onAppear {
                name = target.existingBoard?.name ?? ""
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

struct BoardDetailView: View {
    @EnvironmentObject var model: AppModel
    let boardID: UUID

    private var posts: [Post] {
        model.store.posts(inBoard: boardID).sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        Group {
            if posts.isEmpty {
                EmptyStateView(systemImage: "square.grid.2x2",
                               title: L("boards.empty"),
                               message: L("boards.empty.body"),
                               actionTitle: nil,
                               action: nil)
            } else {
                List {
                    ForEach(posts) { post in
                        NavigationLink(destination: PostDetailView(postID: post.id)) {
                            PostRow(post: post,
                                    boardName: model.store.board(withID: post.boardID)?.name,
                                    localImageURL: post.localImageName.map { model.store.coverImageURL(named: $0) })
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(model.store.board(withID: boardID)?.name ?? L("boards.title"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
