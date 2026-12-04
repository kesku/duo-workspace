import AVFoundation
import SwiftUI
import VisionKit

struct InvitationScanButton: View {
    let received: (String) -> Void
    @State private var scanning = false
    @State private var unavailable = false

    var body: some View {
        if DataScannerViewController.isSupported {
            Button("Scan invitation", systemImage: "qrcode.viewfinder") {
                Task {
                    guard await AVCaptureDevice.requestAccess(for: .video),
                          DataScannerViewController.isAvailable else {
                        unavailable = true
                        return
                    }
                    scanning = true
                }
            }
            .sheet(isPresented: $scanning) {
                NavigationStack {
                    InvitationScanner { value in
                        scanning = false
                        if let value { received(value) } else { unavailable = true }
                    }
                    .navigationTitle("Scan invitation")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { scanning = false }
                        }
                    }
                }
            }
            .alert("Camera unavailable", isPresented: $unavailable) {
                Button("OK") {}
            } message: {
                Text("Paste the invitation from your Mac.")
            }
        }
    }
}

private struct InvitationScanner: UIViewControllerRepresentable {
    let finish: (String?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(finish: finish) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])])
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        guard !scanner.isScanning, context.coordinator.finish != nil else { return }
        do { try scanner.startScanning() }
        catch { Task { context.coordinator.complete(nil) } }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        coordinator.finish = nil
        scanner.stopScanning()
    }

    @MainActor final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var finish: ((String?) -> Void)?
        init(finish: @escaping (String?) -> Void) { self.finish = finish }

        func complete(_ value: String?) {
            let action = finish
            finish = nil
            action?(value)
        }

        func dataScanner(_ scanner: DataScannerViewController, didAdd items: [RecognizedItem], allItems: [RecognizedItem]) {
            for case .barcode(let code) in items {
                if let value = code.payloadStringValue { complete(value); return }
            }
        }

        func dataScanner(_ scanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            complete(nil)
        }
    }
}
