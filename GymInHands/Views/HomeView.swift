import SwiftUI
import PhotosUI
import VisionKit

struct HomeView: View {
    @Environment(PlanStore.self) private var store
    @State private var importer = ImportViewModel()

    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var photoItem: PhotosPickerItem?
    @State private var showPaste = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.plans) { plan in
                    NavigationLink(value: plan.id) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(plan.title).font(.headline)
                            Text("\(plan.blocks.count) blocos · \(plan.createdAt.formatted(date: .abbreviated, time: .omitted))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { store.delete(at: $0) }
            }
            .overlay {
                if store.plans.isEmpty {
                    ContentUnavailableView {
                        Label("Nenhum treino ainda", systemImage: "doc.text.viewfinder")
                    } description: {
                        Text("Tire uma foto da ficha da academia e o GymInHands monta o treino para você.")
                    } actions: {
                        Button("Escanear ficha") { openCamera() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .overlay {
                if case .working(let message) = importer.state {
                    ProgressView(message)
                        .padding(24)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .navigationTitle("GymInHands")
            .navigationDestination(for: UUID.self) { id in
                PlanView(planId: id)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Escanear ficha", systemImage: "doc.viewfinder") { openCamera() }
                        Button("Escolher da galeria", systemImage: "photo") { showLibrary = true }
                        Button("Colar texto", systemImage: "doc.on.clipboard") { showPaste = true }
                        Button("Testar com exemplo", systemImage: "wand.and.stars") {
                            Task { await importer.process(text: SampleSheet.text) }
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                Group {
                    if VNDocumentCameraViewController.isSupported {
                        DocumentScanner { image in
                            Task { await importer.process(image: image) }
                        }
                    } else {
                        CameraPicker { image in
                            Task { await importer.process(image: image) }
                        }
                    }
                }
                .ignoresSafeArea()
            }
            .photosPicker(isPresented: $showLibrary, selection: $photoItem, matching: .images)
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await importer.process(image: image)
                    }
                    photoItem = nil
                }
            }
            .sheet(isPresented: $showPaste) {
                PasteTextView { text in
                    Task { await importer.process(text: text) }
                }
            }
            .sheet(item: $importer.draft) { draft in
                ReviewView(plan: draft, isNew: true) { saved in
                    store.save(saved)
                }
            }
            .alert("Ops", isPresented: failedBinding) {
                Button("OK") { importer.state = .idle }
            } message: {
                if case .failed(let message) = importer.state { Text(message) }
            }
        }
    }

    private var failedBinding: Binding<Bool> {
        Binding(
            get: { if case .failed = importer.state { return true } else { return false } },
            set: { if !$0 { importer.state = .idle } }
        )
    }

    private func openCamera() {
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            showCamera = true
        } else {
            showLibrary = true
        }
    }
}

struct PasteTextView: View {
    var onSubmit: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .font(.body.monospaced())
                .padding()
                .navigationTitle("Colar ficha")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Interpretar") {
                            onSubmit(text)
                            dismiss()
                        }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImage(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

/// Scanner de documentos do iOS: recorta a folha e corrige a perspectiva, o que melhora muito o OCR.
struct DocumentScanner: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: DocumentScanner
        init(_ parent: DocumentScanner) { self.parent = parent }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFinishWith scan: VNDocumentCameraScan) {
            if scan.pageCount > 0 {
                parent.onImage(scan.imageOfPage(at: 0))
            }
            parent.dismiss()
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.dismiss()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            parent.dismiss()
        }
    }
}
