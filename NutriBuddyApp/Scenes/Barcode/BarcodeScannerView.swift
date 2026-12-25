//
//  BarcodeScannerView.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 9/13/25.
//

import SwiftUI

/// Scans a barcode and looks the product up.
struct BarcodeScannerView: View {
    /// The app's own light or dark look, kept for the card below the camera.
    let appearance: ColorScheme
    let onFound: (FoodPick) -> Void
    /// Passes the product name along when that much is known.
    let onEnterManually: (String) -> Void
    let onClose: () -> Void

    private enum Phase: Equatable {
        case scanning
        case lookingUp(String)
        case failed(Problem)
    }

    private enum Problem: Equatable {
        case notFound
        case noNutrition(name: String)
        case noConnection(code: String)
        case noCamera
    }

    @State private var phase: Phase = .scanning
    private let service = BarcodeFoodService()

    var body: some View {
        ZStack {
            CameraPreviewView(
                isScanning: phase == .scanning,
                onBarcode: { phase = .lookingUp($0) },
                onUnavailable: { phase = .failed(.noCamera) }
            )
            .background(Color.scannerBackground)
            .ignoresSafeArea()
            .accessibilityHidden(true)

            ScannerFrame(isScanning: phase == .scanning)

            controls
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomCard }
        .animation(.spring(duration: 0.4), value: phase)
        .task(id: phase) {
            if case .lookingUp(let code) = phase { await lookUp(code) }
        }
        .environment(\.colorScheme, appearance)
        // Light status bar over the camera, also in light mode.
        .preferredColorScheme(.dark)
    }

    private func lookUp(_ code: String) async {
        AccessibilityNotification.Announcement("Looking up this product").post()
        do {
            let food = try await service.fetchFoodInfo(barcode: code)
            guard !Task.isCancelled else { return }
            if let food, food.hasCalories {
                onFound(FoodPick(food))
            } else if let food {
                phase = .failed(.noNutrition(name: food.name))
            } else {
                phase = .failed(.notFound)
            }
        } catch {
            guard !Task.isCancelled else { return }
            print("Barcode lookup failed: \(error)")
            phase = .failed(.noConnection(code: code))
        }
    }

    // MARK: - Controls

    private var controls: some View {
        VStack {
            ZStack {
                Text("Scan a barcode")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    CircleIconButton(systemImage: "xmark", label: "Close", action: onClose)
                        .overlay(Circle().strokeBorder(.white.opacity(0.25)).allowsHitTesting(false))
                    Spacer()
                }
            }
            Spacer()
            if phase == .scanning {
                Button { onEnterManually("") } label: {
                    Label("Enter manually", systemImage: "pencil")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .frame(minHeight: 52)
                        .background(Color.scannerBackground.opacity(0.75), in: Capsule())
                        .overlay(Capsule().strokeBorder(.white.opacity(0.25)))
                }
                .buttonStyle(.plain)
                .padding(.bottom, 16)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    // MARK: - Bottom card

    @ViewBuilder
    private var bottomCard: some View {
        switch phase {
        case .scanning:
            EmptyView()
        case .lookingUp:
            card {
                ProgressView()
                    .controlSize(.large)
                    .tint(.violet)
                    .padding(.bottom, 8)
                message("Looking up this product", "This usually takes a second.")
            }
        case .failed(let problem):
            card {
                Image(systemName: icon(for: problem))
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(Color.violet)
                    .frame(width: 72, height: 72)
                    .background(Color.violetSoft, in: Circle())
                    .accessibilityHidden(true)
                    .padding(.bottom, 4)
                explanation(of: problem)
                actions(for: problem)
                    .padding(.top, 12)
            }
        }
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        let stack = VStack(spacing: 8, content: content)
            .padding(.horizontal, 16)
            .padding(.top, 28)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity)

        // Scrolls only when very large text doesn't fit.
        return ViewThatFits(in: .vertical) {
            stack
            ScrollView { stack }
        }
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous)
                .fill(Color.scannerCard)
                .ignoresSafeArea()
        }
        .transition(.move(edge: .bottom))
    }

    private func message(_ title: String, _ detail: String) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .font(.callout)
                .foregroundStyle(Color.inkSecondary)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 16)
    }

    private func icon(for problem: Problem) -> String {
        switch problem {
        case .notFound, .noNutrition: return "barcode.viewfinder"
        case .noConnection: return "wifi.slash"
        case .noCamera: return "camera"
        }
    }

    @ViewBuilder
    private func explanation(of problem: Problem) -> some View {
        switch problem {
        case .notFound:
            message("We couldn't find this product", "Enter the numbers from the label, or try scanning it again.")
        case .noNutrition(let name):
            message("No calories listed", "We found \(name), but not its nutrition. You can copy it from the label.")
        case .noConnection:
            message("We couldn't look this up", "Check your internet connection, then try again.")
        case .noCamera:
            message("No camera available", "Scanning needs a camera. You can enter the food manually instead.")
        }
    }

    @ViewBuilder
    private func actions(for problem: Problem) -> some View {
        switch problem {
        case .noConnection(let code):
            primaryButton("Try again") { phase = .lookingUp(code) }
            secondaryButton("Enter it manually") { onEnterManually("") }
        case .notFound:
            primaryButton("Enter it manually") { onEnterManually("") }
            secondaryButton("Scan again") { phase = .scanning }
        case .noNutrition(let name):
            primaryButton("Enter it manually") { onEnterManually(name) }
            secondaryButton("Scan again") { phase = .scanning }
        case .noCamera:
            primaryButton("Enter it manually") { onEnterManually("") }
        }
    }

    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action).buttonStyle(LilacPrimaryButtonStyle())
    }

    private func secondaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color.ink)
                .frame(maxWidth: .infinity, minHeight: 50)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Frame

/// Darkens the camera picture around a clear window with white corners.
private struct ScannerFrame: View {
    let isScanning: Bool

    @State private var lineIsLow = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let radius: CGFloat = 28
    private let height: CGFloat = 190

    var body: some View {
        ZStack {
            Color.scannerBackground.opacity(isScanning ? 0.6 : 0.8)
                .overlay {
                    window(RoundedRectangle(cornerRadius: radius, style: .circular))
                        .blendMode(.destinationOut)
                        .opacity(isScanning ? 1 : 0.4)
                }
                .compositingGroup()

            window(FrameCorners(radius: radius)
                .stroke(.white.opacity(isScanning ? 1 : 0.5), style: StrokeStyle(lineWidth: 4, lineCap: .round)))

            if isScanning {
                window(Color.clear.overlay {
                    Capsule()
                        .fill(Color.scannerLine)
                        .frame(height: 3)
                        .padding(.horizontal, 20)
                        .offset(y: reduceMotion ? 0 : (lineIsLow ? 1 : -1) * (height / 2 - 28))
                })
                .onAppear {
                    guard !reduceMotion else { return }
                    withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { lineIsLow = true }
                }
                .onDisappear { lineIsLow = false }

                window(Color.clear.overlay(alignment: .top) {
                    Text("Hold the barcode inside the frame")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(y: height + 28)
                })
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private func window<Content: View>(_ content: Content) -> some View {
        content
            .frame(maxWidth: 340)
            .frame(height: height)
            .padding(.horizontal, 36)
            .offset(y: -60)
    }
}

private struct FrameCorners: Shape {
    let radius: CGFloat
    private let arm: CGFloat = 26

    func path(in rect: CGRect) -> Path {
        var path = Path()
        // Draws the top left corner, then mirrors it into the other three.
        var corner = Path()
        corner.move(to: CGPoint(x: 0, y: radius + arm))
        corner.addLine(to: CGPoint(x: 0, y: radius))
        corner.addArc(center: CGPoint(x: radius, y: radius), radius: radius,
                      startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        corner.addLine(to: CGPoint(x: radius + arm, y: 0))
        for (flipX, flipY) in [(false, false), (true, false), (false, true), (true, true)] {
            let transform = CGAffineTransform(translationX: flipX ? rect.maxX : rect.minX, y: flipY ? rect.maxY : rect.minY)
                .scaledBy(x: flipX ? -1 : 1, y: flipY ? -1 : 1)
            path.addPath(corner, transform: transform)
        }
        return path
    }
}
