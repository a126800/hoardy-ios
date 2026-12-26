import SwiftUI
import UIKit
import Photos
import SafariServices
import PhotosUI
import UniformTypeIdentifiers

// MARK: - Safari

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = false
        let controller = SFSafariViewController(url: url, configuration: config)
        controller.preferredControlTintColor = .systemBlue
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

// MARK: - 分享

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - 照片选择

struct PhotoPicker: UIViewControllerRepresentable {
    var onPicked: (Data, String, Int, Int) -> Void
    var onCancel: () -> Void = {}

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: PHPhotoLibrary.shared())
        config.filter = .images
        config.selectionLimit = 1
        let controller = PHPickerViewController(configuration: config)
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPicked: onPicked, onCancel: onCancel) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPicked: (Data, String, Int, Int) -> Void
        let onCancel: () -> Void

        init(onPicked: @escaping (Data, String, Int, Int) -> Void, onCancel: @escaping () -> Void) {
            self.onPicked = onPicked
            self.onCancel = onCancel
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let provider = results.first?.itemProvider else {
                DispatchQueue.main.async { self.onCancel() }
                return
            }
            if provider.canLoadObject(ofClass: UIImage.self) {
                provider.loadObject(ofClass: UIImage.self) { object, _ in
                    guard let image = object as? UIImage,
                          let data = image.jpegData(compressionQuality: 0.9) else { return }
                    let width = Int(image.size.width * image.scale)
                    let height = Int(image.size.height * image.scale)
                    DispatchQueue.main.async {
                        self.onPicked(data, "jpg", width, height)
                    }
                }
            }
        }
    }
}

// MARK: - 文件导入

struct DocumentPicker: UIViewControllerRepresentable {
    var onPicked: (URL) -> Void
    var onCancel: () -> Void = {}

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let types: [UTType] = [.json, .plainText, .data]
        let controller = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        controller.allowsMultipleSelection = false
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPicked: onPicked, onCancel: onCancel) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPicked: (URL) -> Void
        let onCancel: () -> Void

        init(onPicked: @escaping (URL) -> Void, onCancel: @escaping () -> Void) {
            self.onPicked = onPicked
            self.onCancel = onCancel
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else {
                onCancel()
                return
            }
            onPicked(url)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onCancel()
        }
    }
}

// MARK: - 图片加载

final class ImageCache {
    static let shared = ImageCache()
    private let cache = NSCache<NSString, UIImage>()

    func image(for key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    func store(_ image: UIImage, for key: String) {
        cache.setObject(image, forKey: key as NSString)
    }
}

struct RemoteImage: View {
    let remoteURLString: String?
    var localFileURL: URL?

    @State private var image: UIImage?
    @State private var didFail = false

    var body: some View {
        ZStack {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                placeholder
            }
        }
        .task(id: cacheKey) { await loadIfNeeded() }
    }

    private var cacheKey: String {
        if let local = localFileURL { return "file:" + local.path }
        return "url:" + (remoteURLString ?? "")
    }

    private var placeholder: some View {
        ZStack {
            Color(UIColor.secondarySystemFill)
            Image(systemName: didFail ? "photo" : "photo.on.rectangle")
                .font(.system(size: 18))
                .foregroundColor(.secondary)
        }
    }

    private func loadIfNeeded() async {
        if image != nil { return }
        if let cached = ImageCache.shared.image(for: cacheKey) {
            image = cached
            return
        }
        if let local = localFileURL {
            if let data = try? Data(contentsOf: local), let loaded = UIImage(data: data) {
                ImageCache.shared.store(loaded, for: cacheKey)
                image = loaded
            } else {
                didFail = true
            }
            return
        }
        guard let raw = remoteURLString, let url = URL(string: raw) else {
            didFail = true
            return
        }
        do {
            let result = try await URLSession.shared.data(from: url)
            guard let loaded = UIImage(data: result.0) else {
                didFail = true
                return
            }
            ImageCache.shared.store(loaded, for: cacheKey)
            image = loaded
        } catch {
            didFail = true
        }
    }
}

// MARK: - 空状态

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?
    var secondaryTitle: String?
    var secondaryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 44, weight: .light))
                .foregroundColor(.secondary)
                .padding(.bottom, 4)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            if let actionTitle = actionTitle, let action = action {
                Button(actionTitle, action: action)
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
            }
            if let secondaryTitle = secondaryTitle, let secondaryAction = secondaryAction {
                Button(secondaryTitle, action: secondaryAction)
                    .buttonStyle(.bordered)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
    }
}

// MARK: - 标签片

struct TagChip: View {
    let text: String
    var onRemove: (() -> Void)?

    var body: some View {
        HStack(spacing: 4) {
            Text(text)
                .font(.caption)
                .lineLimit(1)
            if let onRemove = onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption2)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("common.delete") + " " + text)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(UIColor.tertiarySystemFill))
        .clipShape(Capsule())
    }
}
