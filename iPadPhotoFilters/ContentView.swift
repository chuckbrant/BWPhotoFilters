import SwiftUI
import PhotosUI
import CoreImage
import Photos

struct ContentView: View {
    @State private var pickerItem: PhotosPickerItem?
    @State private var model: EditModel?
    @State private var isLoading = false
    @State private var loadError: String?

    var body: some View {
        Group {
            if let model {
                EditorScreen(model: model, onDone: { self.model = nil; pickerItem = nil })
            } else {
                pickerScreen
            }
        }
    }

    private var pickerScreen: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.filters")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)

            Text("Crop & Filter")
                .font(.title.bold())

            if isLoading {
                ProgressView("Loading photo…")
            } else {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Label("Choose a Photo", systemImage: "photo.on.rectangle")
                        .font(.title3)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }

            if let loadError {
                Text(loadError)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .padding()
        .onChange(of: pickerItem) { _, newValue in
            guard let newValue else { return }
            loadError = nil
            isLoading = true
            Task {
                defer { isLoading = false }
                do {
                    guard let data = try await newValue.loadTransferable(type: Data.self),
                          let ciImage = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
                        loadError = "Couldn't load that photo."
                        return
                    }
                    let newModel = EditModel()
                    newModel.setBaseImage(ciImage)
                    model = newModel
                } catch {
                    loadError = error.localizedDescription
                }
            }
        }
    }
}

private struct EditorScreen: View {
    @ObservedObject var model: EditModel
    let onDone: () -> Void

    @State private var isSaving = false
    @State private var saveError: String?
    @State private var didSave = false

    var body: some View {
        NavigationStack {
            EditView(model: model)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", action: onDone)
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
                .alert("Saved", isPresented: $didSave, actions: {
                    Button("OK", action: onDone)
                }, message: {
                    Text("Your edited photo was saved to your library.")
                })
        }
    }

    private func save() {
        isSaving = true
        model.save { result in
            isSaving = false
            switch result {
            case .success:
                didSave = true
            case .failure(let error):
                saveError = error.localizedDescription
            }
        }
    }
}

#Preview {
    ContentView()
}
