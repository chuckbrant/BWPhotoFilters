import UIKit
import SwiftUI
import UniformTypeIdentifiers
import CoreImage

/// Entry point for the Share Extension (NSExtensionPointIdentifier: com.apple.share-services).
/// Lets the app show up in Photos' (and any other app's) share sheet as a destination for
/// a single image, which is edited and saved back to the library via the same
/// `PHAssetCreationRequest` path the standalone app uses — this never touches
/// `PHContentEditingOutput`, so it isn't affected by the PhotoKit validation failure that
/// broke the old Photo Editing Extension.
final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        loadInputImage()
    }

    private func loadInputImage() {
        guard let item = extensionContext?.inputItems.first as? NSExtensionItem,
              let attachment = item.attachments?.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.image.identifier) }) else {
            close(error: "No image was provided.")
            return
        }

        attachment.loadItem(forTypeIdentifier: UTType.image.identifier, options: nil) { [weak self] item, error in
            guard let self else { return }
            let ciImage: CIImage? = {
                switch item {
                case let url as URL:
                    return CIImage(contentsOf: url, options: [.applyOrientationProperty: true])
                case let image as UIImage:
                    return image.ciImage ?? image.cgImage.map { CIImage(cgImage: $0) }
                case let data as Data:
                    return CIImage(data: data, options: [.applyOrientationProperty: true])
                default:
                    return nil
                }
            }()

            DispatchQueue.main.async {
                guard let ciImage else {
                    self.close(error: "Couldn't load that photo.")
                    return
                }
                self.present(ciImage)
            }
        }
    }

    private func present(_ image: CIImage) {
        let model = EditModel()
        model.setBaseImage(image)

        let editorView = ShareEditorView(
            model: model,
            onCancel: { [weak self] in
                self?.extensionContext?.cancelRequest(withError: NSError(domain: "iPadPhotoFiltersShare", code: 0))
            },
            onSaved: { [weak self] in
                self?.extensionContext?.completeRequest(returningItems: nil)
            }
        )
        // The system presents share extensions in a small popover on iPad (anchored to
        // the share button). Presenting our own view controller full-screen from here
        // ignores that container's size and covers the whole screen instead.
        let hosting = UIHostingController(rootView: editorView)
        hosting.modalPresentationStyle = .fullScreen
        hosting.view.backgroundColor = .black
        present(hosting, animated: true)
    }

    private func close(error message: String) {
        extensionContext?.cancelRequest(withError: NSError(
            domain: "iPadPhotoFiltersShare", code: 1,
            userInfo: [NSLocalizedDescriptionKey: message]
        ))
    }
}

private struct ShareEditorView: View {
    @ObservedObject var model: EditModel
    let onCancel: () -> Void
    let onSaved: () -> Void

    @State private var isSaving = false
    @State private var saveError: String?

    var body: some View {
        NavigationStack {
            EditView(model: model)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", action: onCancel)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { save() }
                            .disabled(isSaving)
                    }
                }
                .overlay {
                    if isSaving {
                        ProgressView("Saving…")
                            .padding()
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                .alert("Couldn't Save", isPresented: .constant(saveError != nil), actions: {
                    Button("OK") { saveError = nil }
                }, message: {
                    Text(saveError ?? "")
                })
        }
    }

    private func save() {
        isSaving = true
        model.save { result in
            isSaving = false
            switch result {
            case .success:
                onSaved()
            case .failure(let error):
                saveError = error.localizedDescription
            }
        }
    }
}
