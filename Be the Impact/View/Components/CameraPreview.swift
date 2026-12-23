//  CameraPreview.swift
//  Views/Components – يعرض اللي تشوفه الكاميرا داخل SwiftUI

import SwiftUI
import AVFoundation

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill   // تعبي الإطار كامل
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    /// UIView طبقتها الأساسية هي معاينة الكاميرا
    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
