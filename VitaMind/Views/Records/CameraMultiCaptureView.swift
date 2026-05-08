import SwiftUI
import AVFoundation
import UIKit

struct CameraMultiCaptureView: View {
    @Environment(\.dismiss) var dismiss
    let onCapture: ([UIImage]) -> Void

    @StateObject private var camera = CameraController()
    @State private var capturedImages: [UIImage] = []
    @State private var flashOpacity: Double = 0
    @State private var permissionDenied = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if permissionDenied {
                permissionDeniedView
            } else {
                CameraPreviewView(layer: camera.previewLayer)
                    .ignoresSafeArea()

                Color.white
                    .ignoresSafeArea()
                    .opacity(flashOpacity)
                    .allowsHitTesting(false)

                VStack(spacing: 0) {
                    topBar
                    Spacer()
                    if !capturedImages.isEmpty {
                        thumbnailStrip
                    }
                    shutterRow
                }
            }
        }
        .onAppear {
            camera.requestPermission { granted in
                if granted {
                    camera.start()
                } else {
                    permissionDenied = true
                }
            }
        }
        .onDisappear { camera.stop() }
    }

    private var topBar: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(12)
                    .background(Color.black.opacity(0.5))
                    .clipShape(Circle())
            }
            Spacer()
            if !capturedImages.isEmpty {
                Button(action: {
                    onCapture(capturedImages)
                    dismiss()
                }) {
                    HStack(spacing: 4) {
                        Text("完成")
                            .font(.system(size: 16, weight: .semibold))
                        Text("(\(capturedImages.count)张)")
                            .font(.system(size: 14))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(Color.blue)
                    .cornerRadius(22)
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .animation(.spring(response: 0.3), value: capturedImages.count)
    }

    private var thumbnailStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(capturedImages.enumerated()), id: \.offset) { index, img in
                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 64, height: 64)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        Button(action: { capturedImages.remove(at: index) }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.white)
                                .shadow(radius: 2)
                        }
                        .offset(x: 5, y: -5)
                    }
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(Color.black.opacity(0.5))
        .animation(.spring(response: 0.3), value: capturedImages.count)
    }

    private var shutterRow: some View {
        HStack {
            Button(action: { camera.switchCamera() }) {
                Image(systemName: "arrow.triangle.2.circlepath.camera")
                    .font(.system(size: 26))
                    .foregroundColor(.white)
            }
            .frame(maxWidth: .infinity)

            Button(action: capturePhoto) {
                ZStack {
                    Circle()
                        .stroke(Color.white, lineWidth: 3)
                        .frame(width: 80, height: 80)
                    Circle()
                        .fill(Color.white)
                        .frame(width: 66, height: 66)
                }
            }
            .frame(maxWidth: .infinity)

            ZStack {
                if !capturedImages.isEmpty {
                    Text("\(capturedImages.count)")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 48)
        .background(Color.black.opacity(0.4))
    }

    private var permissionDeniedView: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.slash")
                .font(.system(size: 56))
                .foregroundColor(.secondary)
            Text("需要相机权限")
                .font(.title3.bold())
            Text("请前往设置 → 脉络 → 相机，开启权限后重试。")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("去设置") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func capturePhoto() {
        camera.capturePhoto { image in
            guard let image else { return }
            withAnimation { capturedImages.append(image) }
            Task {
                withAnimation(.easeIn(duration: 0.05)) { flashOpacity = 0.7 }
                try? await Task.sleep(nanoseconds: 100_000_000)
                withAnimation(.easeOut(duration: 0.2)) { flashOpacity = 0 }
            }
        }
    }
}

// MARK: - Camera Preview

struct CameraPreviewView: UIViewRepresentable {
    let layer: AVCaptureVideoPreviewLayer

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        layer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(layer)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            layer.frame = uiView.bounds
        }
    }
}

// MARK: - Camera Controller

@MainActor
class CameraController: NSObject, ObservableObject {
    let previewLayer = AVCaptureVideoPreviewLayer()
    private let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private var currentPosition: AVCaptureDevice.Position = .back
    private var pendingCompletion: ((UIImage?) -> Void)?

    override init() {
        super.init()
        previewLayer.session = session
    }

    func requestPermission(completion: @escaping (Bool) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupSession()
            completion(true)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted { self?.setupSession() }
                    completion(granted)
                }
            }
        default:
            completion(false)
        }
    }

    private func setupSession(position: AVCaptureDevice.Position = .back) {
        session.beginConfiguration()
        session.inputs.forEach { session.removeInput($0) }

        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) {
            session.addInput(input)
        }

        if !session.outputs.contains(photoOutput), session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
        }

        session.commitConfiguration()
        currentPosition = position
    }

    func start() {
        guard !session.isRunning else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.startRunning()
        }
    }

    func stop() {
        session.stopRunning()
    }

    func switchCamera() {
        let next: AVCaptureDevice.Position = currentPosition == .back ? .front : .back
        setupSession(position: next)
    }

    func capturePhoto(completion: @escaping (UIImage?) -> Void) {
        pendingCompletion = completion
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
    }
}

extension CameraController: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        let image: UIImage? = {
            guard error == nil,
                  let data = photo.fileDataRepresentation(),
                  let raw = UIImage(data: data) else { return nil }
            return raw.fixedOrientation()
        }()
        DispatchQueue.main.async { [weak self] in
            self?.pendingCompletion?(image)
            self?.pendingCompletion = nil
        }
    }
}

// MARK: - UIImage orientation fix

private extension UIImage {
    func fixedOrientation() -> UIImage {
        guard imageOrientation != .up else { return self }
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        draw(in: CGRect(origin: .zero, size: size))
        let result = UIGraphicsGetImageFromCurrentImageContext() ?? self
        UIGraphicsEndImageContext()
        return result
    }
}
