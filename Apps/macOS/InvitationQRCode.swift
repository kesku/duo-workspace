import CoreImage.CIFilterBuiltins
import SwiftUI

struct InvitationQRCode: View {
    let link: String
    private static let context = CIContext()

    var body: some View {
        if let image = Self.render(link) {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(width: 224, height: 224)
                .padding(16)
                .background(.white)
                .accessibilityLabel("Pairing QR code")
        }
    }

    static func render(_ link: String) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(link.utf8)
        return filter.outputImage.flatMap { context.createCGImage($0, from: $0.extent) }
    }
}
