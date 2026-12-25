//
//  CameraPreview.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 9/13/25.
//

import UIKit
import AVFoundation

/// Shows the camera and reports product barcodes.
final class CameraPreview: UIView {
    var onBarcode: ((String) -> Void)?

    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    private let session = AVCaptureSession()
    // Starting and stopping block, so they stay off the main thread and in order.
    private let sessionQueue = DispatchQueue(label: "NutriBuddy.camera")
    private(set) var isScanning = false

    /// False when there is no usable camera, for example in the simulator.
    private(set) var isAvailable = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAvailable = setUpSession()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        isAvailable = setUpSession()
    }

    private func setUpSession() -> Bool {
        guard let camera = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else { return false }
        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else { return false }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: .main)
        // Only the codes printed on products. QR codes hold links, not product numbers.
        let productCodes: [AVMetadataObject.ObjectType] = [.ean13, .ean8, .upce, .itf14]
        output.metadataObjectTypes = productCodes.filter(output.availableMetadataObjectTypes.contains)

        if let previewLayer = layer as? AVCaptureVideoPreviewLayer {
            previewLayer.session = session
            previewLayer.videoGravity = .resizeAspectFill
        }
        return true
    }

    func setScanning(_ scanning: Bool) {
        guard isAvailable, scanning != isScanning else { return }
        isScanning = scanning
        sessionQueue.async { [session] in
            if scanning {
                session.startRunning()
            } else {
                session.stopRunning()
            }
        }
    }
}

extension CameraPreview: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard isScanning,
              let code = metadataObjects.lazy
                .compactMap({ ($0 as? AVMetadataMachineReadableCodeObject)?.stringValue }).first
        else { return }
        // One result per scan; the screen turns scanning back on when it wants another.
        setScanning(false)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onBarcode?(code)
    }
}
