import AVFoundation
import UIKit
import SwiftUI

struct MouthComparisonRow: View {
    let item: PracticeItem
    let camera: CameraController
    let isPlaying: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            FrontMouthCard(
                item: item,
                isPlaying: isPlaying,
                onToggle: onToggle
            )

            VStack(spacing: 8) {
                SideMouthCard(item: item, isPlaying: isPlaying)
                CameraTile(camera: camera)
            }
            .frame(width: 102)
        }
        .frame(height: item.kind == .sentence ? 144 : 160)
    }
}

struct FrontMouthCard: View {
    let item: PracticeItem
    let isPlaying: Bool
    let onToggle: () -> Void

    var body: some View {
        ZStack {
            ContentSurface(
                shape: Rectangle(),
                tint: Color(red: 0.07, green: 0.045, blue: 0.035).opacity(0.34)
            )

            LocalMouthAnimationView(
                symbol: item.focusSound,
                kind: .front,
                isPlaying: isPlaying
            )

            if !isPlaying {
                VStack(spacing: 8) {
                    Image(systemName: "pause.circle")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(SayLumeTheme.cream.opacity(0.78))
                    Text("Animation paused")
                        .font(.caption)
                        .foregroundStyle(SayLumeTheme.creamMuted)
                }
            }

            LinearGradient(
                colors: [.clear, .black.opacity(0.28)],
                startPoint: .center,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack {
                HStack {
                    Text("Built-in · front")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(SayLumeTheme.cream.opacity(0.9))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background {
                            Capsule().fill(Color.black.opacity(0.32))
                        }
                    Spacer()
                    Button(action: onToggle) {
                        Image(systemName: isPlaying ? "pause" : "play.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(width: 44, height: 44)
                            .background {
                                Circle().fill(Color.black.opacity(0.30))
                            }
                    }
                    .buttonStyle(SoftPressButtonStyle())
                    .foregroundStyle(SayLumeTheme.cream)
                    .accessibilityLabel(
                        isPlaying
                            ? "Pause mouth animation"
                            : "Play mouth animation"
                    )
                }
                Spacer()
                HStack {
                    Circle()
                        .fill(isPlaying ? SayLumeTheme.jade : SayLumeTheme.creamMuted)
                        .frame(width: 5, height: 5)
                    Text("Front · \(item.cueLabel) · \(item.focusSound)")
                        .font(.caption2.weight(.semibold))
                    Spacer()
                }
                .foregroundStyle(SayLumeTheme.cream.opacity(0.9))
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color.black.opacity(0.30))
                }
            }
            .padding(6)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Front mouth animation for \(item.focusSound)")
    }
}

struct SideMouthCard: View {
    let item: PracticeItem
    let isPlaying: Bool

    var body: some View {
        ZStack {
            ContentSurface(
                shape: Rectangle(),
                tint: Color(red: 0.10, green: 0.075, blue: 0.06).opacity(0.34)
            )

            LocalMouthAnimationView(
                symbol: item.focusSound,
                kind: .side,
                isPlaying: isPlaying
            )

            VStack {
                HStack {
                    Text("Built-in · side")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(SayLumeTheme.cream.opacity(0.85))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background {
                            Capsule().fill(Color.black.opacity(0.30))
                        }
                    Spacer()
                }
                Spacer()
                Text("Side · tongue")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(SayLumeTheme.cream.opacity(0.9))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 3)
                    .background {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.black.opacity(0.30))
                    }
            }
            .padding(5)

            if !isPlaying {
                Image(systemName: "pause.circle")
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(SayLumeTheme.cream.opacity(0.78))
                    .allowsHitTesting(false)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Side tongue animation for \(item.focusSound)")
    }
}

struct CameraTile: View {
    let camera: CameraController

    var body: some View {
        ZStack {
            ContentSurface(
                shape: Rectangle(),
                tint: Color(red: 0.10, green: 0.075, blue: 0.06).opacity(0.34)
            )
            if camera.isReady {
                CameraPreview(session: camera.session)
            } else {
                VStack(spacing: 5) {
                    Image(systemName: "person.crop.circle")
                        .font(.system(size: 25, weight: .light))
                    Text(LocalizedStringKey(camera.permissionDenied ? "Camera off" : "Camera"))
                        .font(.caption2)
                }
                .foregroundStyle(SayLumeTheme.creamMuted)
            }
            VStack {
                Spacer()
                Text("You · camera")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(SayLumeTheme.cream.opacity(0.84))
            }
            .padding(5)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .accessibilityLabel("Your front camera")
    }
}

struct MirrorPractice: View {
    let item: PracticeItem
    let chinese: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var camera = CameraController()
    @State private var playing = false

    var body: some View {
        NavigationStack {
            VStack(alignment:.leading,spacing:16) {
                Text(item.title).font(.largeTitle.bold())
                MouthComparisonRow(item:item,camera:camera,isPlaying:playing) {
                    playing.toggle()
                }
                Text(chinese ? "对照两侧的嘴唇，看它们何时合拢、何时张开。回到跟练再录一遍。" :
                        "Compare when the lips close and open. Return to practice to try it yourself.")
                Spacer()
            }.padding().background(AmbientBackground())
            .navigationTitle(chinese ? "口型对照" : "Mouth cues")
            .toolbar {
                ToolbarItem(placement:.confirmationAction) {
                    Button(chinese ? "回到跟练" : "Back to practice") { dismiss() }
                }
            }
        }
        .onAppear { playing = !reduceMotion; camera.requestAndStart() }
        .onChange(of:scene) { _,state in
            if state == .background { camera.stop() }
            else if state == .active { camera.requestAndStart() }
        }
        .onDisappear { camera.stop() }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> CameraPreviewSurface {
        let view = CameraPreviewSurface()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: CameraPreviewSurface, context: Context) {
        uiView.previewLayer.session = session
    }
}

final class CameraPreviewSurface: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}
