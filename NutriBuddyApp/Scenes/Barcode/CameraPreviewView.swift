//
//  CameraPreviewView.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 9/13/25.
//

import SwiftUI

struct CameraPreviewView: UIViewRepresentable {
    let isScanning: Bool
    let onBarcode: (String) -> Void
    let onUnavailable: () -> Void

    func makeUIView(context: Context) -> CameraPreview {
        let preview = CameraPreview()
        if !preview.isAvailable {
            // Reported after this update, because it changes the screen's state.
            DispatchQueue.main.async(execute: onUnavailable)
        }
        return preview
    }

    func updateUIView(_ preview: CameraPreview, context: Context) {
        preview.onBarcode = onBarcode
        preview.setScanning(isScanning)
    }

    static func dismantleUIView(_ preview: CameraPreview, coordinator: ()) {
        preview.setScanning(false)
    }
}
