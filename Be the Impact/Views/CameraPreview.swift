import SwiftUI
import AVFoundation

// يعرض البث داخل SwiftUI
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session                // نربطه بالكاميرا
        view.previewLayer.videoGravity = .resizeAspectFill // يملأ الإطار بدون مط
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    // عنصر طبقته الأساسية هي بث الكاميرا
    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
