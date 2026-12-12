import AVFoundation
import SwiftUI
import UIKit

enum SayLumeTheme {
    static let cream = Color(red: 0.973, green: 0.957, blue: 0.925)
    static let creamMuted = Color(red: 0.72, green: 0.69, blue: 0.64)
    static let creamSubtle = Color(red: 0.56, green: 0.53, blue: 0.49)
    static let amber = Color(red: 0.949, green: 0.694, blue: 0.447)
    static let coral = Color(red: 0.906, green: 0.584, blue: 0.49)
    static let jade = Color(red: 0.659, green: 0.796, blue: 0.655)
    static let night = Color(red: 0.039, green: 0.039, blue: 0.047)
    static let ink = Color(red: 0.055, green: 0.047, blue: 0.039)
    static let surface = Color(red: 0.118, green: 0.112, blue: 0.102)
    static let surfaceRaised = Color(red: 0.153, green: 0.145, blue: 0.132)
    static let surfaceQuiet = Color(red: 0.086, green: 0.082, blue: 0.075)
    static let hairline = Color.white.opacity(0.11)
}

struct AmbientBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.075, green: 0.067, blue: 0.055),
                    SayLumeTheme.night,
                    Color(red: 0.02, green: 0.02, blue: 0.025)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            Circle()
                .fill(Color(red: 0.34, green: 0.24, blue: 0.14).opacity(0.34))
                .frame(width: 330, height: 330)
                .blur(radius: 72)
                .offset(x: 104, y: -282)

            Circle()
                .fill(Color(red: 0.12, green: 0.19, blue: 0.26).opacity(0.28))
                .frame(width: 360, height: 360)
                .blur(radius: 82)
                .offset(x: -122, y: 54)

            Circle()
                .fill(Color(red: 0.20, green: 0.12, blue: 0.08).opacity(0.22))
                .frame(width: 260, height: 260)
                .blur(radius: 66)
                .offset(x: 108, y: 318)

            LinearGradient(
                colors: [.clear, .black.opacity(0.48)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}

struct ContentSurface<S: Shape>: View {
    let shape: S
    var tint: Color = .clear
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var schemeContrast

    init(shape: S, tint: Color = .clear) {
        self.shape = shape
        self.tint = tint
    }

    var body: some View {
        ZStack {
            shape.fill(
                reduceTransparency
                    ? SayLumeTheme.surfaceRaised
                    : SayLumeTheme.surface.opacity(0.92)
            )
            shape.fill(tint)
            shape.stroke(
                schemeContrast == .increased
                    ? SayLumeTheme.cream.opacity(0.34)
                    : SayLumeTheme.cream.opacity(0.12),
                lineWidth: schemeContrast == .increased ? 1.5 : 1
            )
        }
    }
}

struct FloatingGlassSurface<S: Shape>: View {
    let shape: S
    var tint: Color = .clear
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var schemeContrast

    init(shape: S, tint: Color = .clear) {
        self.shape = shape
        self.tint = tint
    }

    var body: some View {
        ZStack {
            if reduceTransparency || schemeContrast == .increased {
                shape.fill(SayLumeTheme.surfaceRaised)
            } else {
                shape.fill(.regularMaterial)
                shape.fill(tint)
            }
            shape.stroke(
                SayLumeTheme.cream.opacity(schemeContrast == .increased ? 0.42 : 0.20),
                lineWidth: schemeContrast == .increased ? 1.5 : 1
            )
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
    }
}

struct ContentCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .background {
                ContentSurface(
                    shape: RoundedRectangle(cornerRadius: 20, style: .continuous),
                    tint: Color.clear
                )
            }
            .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
    }
}

struct PrimaryActionButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(SayLumeTheme.ink)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(SayLumeTheme.cream)
            }
            .opacity(configuration.isPressed ? 0.88 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct SecondaryActionButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(SayLumeTheme.cream)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background {
                ContentSurface(
                    shape: RoundedRectangle(cornerRadius: 15, style: .continuous),
                    tint: Color.white.opacity(configuration.isPressed ? 0.07 : 0.01)
                )
            }
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct SoftPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.72 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.12),
                value: configuration.isPressed
            )
    }
}

struct StopActionButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(SayLumeTheme.ink)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(
                        configuration.isPressed
                            ? SayLumeTheme.coral.opacity(0.88)
                            : SayLumeTheme.coral
                    )
            }
            .overlay(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .stroke(SayLumeTheme.coral.opacity(0.42), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            AmbientBackground()
            if model.isOnboarded {
                MainTabView()
                    .transition(
                        reduceMotion
                            ? AnyTransition.opacity
                            : AnyTransition.opacity.combined(with: .scale(scale: 0.985))
                    )
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(
            reduceMotion ? nil : .easeInOut(duration: 0.32),
            value: model.isOnboarded
        )
    }
}

enum MainTab: Int {
    case today
    case progress
    case album
}

struct MainTabView: View {
    @State private var selectedTab: MainTab = .today

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                TodayView()
                    .navigationDestination(for: PracticeItem.self) { item in
                        GuidedPracticeView(item: item)
                    }
            }
            .tabItem {
                Label("Today", systemImage: "house.fill")
            }
            .tag(MainTab.today)

            NavigationStack {
                ProgressScreen()
            }
            .tabItem {
                Label("Progress", systemImage: "chart.bar.fill")
            }
            .tag(MainTab.progress)

            NavigationStack {
                AlbumScreen()
                    .navigationDestination(for: PracticeItem.self) { item in
                        GuidedPracticeView(item: item)
                    }
            }
            .tabItem {
                Label("Album", systemImage: "book.closed.fill")
            }
            .tag(MainTab.album)
        }
        .tint(SayLumeTheme.amber)
    }
}

struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    @State private var name = ""
    @State private var age = 6
    @State private var permissionMessage = ""
    @FocusState private var nameFocused: Bool

    private var microphoneDenied: Bool {
        AVAudioApplication.shared.recordPermission == .denied
    }

    private var cameraDenied: Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        return status == .denied || status == .restricted
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if step > 0 {
                    Button {
                        changeStep(to: step - 1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(SoftPressButtonStyle())
                    .foregroundStyle(SayLumeTheme.cream)
                    .accessibilityLabel("Back")
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }

                Spacer()
                Text("\(step + 1) / 4")
                    .font(.caption.weight(.semibold))
                    .tracking(0.8)
                    .foregroundStyle(SayLumeTheme.creamMuted)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            ZStack {
                switch step {
                case 0:
                    profileStep
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case 1:
                    microphoneStep
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case 2:
                    cameraStep
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                default:
                    CalibrationStep { range in
                        model.updateVoiceRange(range)
                        model.finishOnboarding()
                    } onSkip: {
                        model.updateVoiceRange("—")
                        model.finishOnboarding()
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: step)
        }
        .background(AmbientBackground())
        .onAppear {
            name = model.profile?.name ?? ""
            age = model.profile?.age ?? 6
        }
        .onChange(of: step) { _, _ in
            permissionMessage = ""
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            if step == 1 {
                permissionMessage = microphoneDenied
                    ? "Microphone is still off. Open Settings when you are ready."
                    : "Microphone is ready. Continue when you are ready."
            } else if step == 2 {
                permissionMessage = cameraDenied
                    ? "Camera is still off. Open Settings when you are ready."
                    : "Camera is ready. Continue when you are ready."
            }
        }
    }

    private var profileStep: some View {
        ScrollView {
            VStack(spacing: 22) {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 48, weight: .ultraLight))
                    .foregroundStyle(SayLumeTheme.amber)
                    .padding(.top, 38)

                VStack(spacing: 8) {
                    Text("Who’s practising?")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .tracking(-1.2)
                        .multilineTextAlignment(.center)
                    Text("See how your voice compares with a model and try one change at a time.")
                        .font(.subheadline)
                        .foregroundStyle(SayLumeTheme.creamMuted)
                        .multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Name")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SayLumeTheme.creamMuted)
                        TextField("e.g. Maya", text: $name)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .textContentType(.name)
                            .focused($nameFocused)
                            .padding(.horizontal, 15)
                            .frame(minHeight: 50)
                            .background {
                                ContentSurface(
                                    shape: RoundedRectangle(cornerRadius: 14),
                                    tint: Color.white.opacity(0.02)
                                )
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(
                                        nameFocused ? SayLumeTheme.amber : Color.clear,
                                        lineWidth: 1.5
                                    )
                            }
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Age")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SayLumeTheme.creamMuted)
                        HStack(spacing: 8) {
                            Button {
                                age = max(3, age - 1)
                            } label: {
                                Image(systemName: "minus")
                                    .frame(width: 48, height: 48)
                            }
                            .buttonStyle(SoftPressButtonStyle())
                            .disabled(age <= 3)
                            .opacity(age <= 3 ? 0.45 : 1)
                            .accessibilityLabel("Decrease age")
                            .background {
                                ContentSurface(
                                    shape: RoundedRectangle(cornerRadius: 14),
                                    tint: Color.white.opacity(0.015)
                                )
                            }

                            Text("\(age)")
                                .font(.title3.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 48)
                            .padding(.horizontal, 15)
                            .background {
                                ContentSurface(
                                    shape: RoundedRectangle(cornerRadius: 14),
                                    tint: Color.white.opacity(0.02)
                                )
                            }
                                .accessibilityLabel("Age")
                                .accessibilityValue("\(age)")

                            Button {
                                age = min(110, age + 1)
                            } label: {
                                Image(systemName: "plus")
                                    .frame(width: 48, height: 48)
                            }
                            .buttonStyle(SoftPressButtonStyle())
                            .disabled(age >= 110)
                            .opacity(age >= 110 ? 0.45 : 1)
                            .accessibilityLabel("Increase age")
                            .background {
                                ContentSurface(
                                    shape: RoundedRectangle(cornerRadius: 14),
                                    tint: Color.white.opacity(0.015)
                                )
                            }
                        }
                    }
                }

                Button("Continue") {
                    let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !cleanName.isEmpty else {
                        nameFocused = true
                        return
                    }
                    model.saveProfile(name: cleanName, age: age)
                    changeStep(to: 1)
                }
                .buttonStyle(PrimaryActionButtonStyle())
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)

                Text("Your profile stays on this device.")
                    .font(.caption)
                    .foregroundStyle(SayLumeTheme.creamMuted)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 30)
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var microphoneStep: some View {
        permissionStep(
            icon: "waveform",
            title: "See your sound",
            body: "Watch your voice appear below the model as you speak. Your recording stays on this device.",
            primaryTitle: microphoneDenied ? "Microphone is off" : "Allow microphone",
            secondaryTitle: "Not now",
            message: permissionMessage,
            showSettings: microphoneDenied
        ) {
            if microphoneDenied {
                openSettings()
                return
            }
            Task { @MainActor in
                let granted = await AVAudioApplication.requestRecordPermission()
                permissionMessage = granted ? "Microphone ready." : "You can enable the microphone in Settings."
                if granted {
                    changeStep(to: 2)
                }
            }
        } secondaryAction: {
            changeStep(to: 2)
        }
    }

    private var cameraStep: some View {
        permissionStep(
            icon: "camera",
            title: "See your mouth",
            body: "Use the front camera to compare your lips with the example. You can practise without it.",
            primaryTitle: cameraDenied ? "Camera is off" : "Allow camera",
            secondaryTitle: "Not now",
            message: permissionMessage,
            showSettings: cameraDenied
        ) {
            if cameraDenied {
                openSettings()
                return
            }
            CameraController.requestPermission { _ in
                changeStep(to: 3)
            }
        } secondaryAction: {
            changeStep(to: 3)
        }
    }

    private func changeStep(to newStep: Int) {
        if reduceMotion {
            step = newStep
        } else {
            withAnimation(.easeInOut(duration: 0.25)) {
                step = newStep
            }
        }
    }

    private func permissionStep(
        icon: String,
        title: String,
        body: String,
        primaryTitle: String,
        secondaryTitle: String,
        message: String,
        showSettings: Bool = false,
        primaryAction: @escaping () -> Void,
        secondaryAction: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 22) {
            Spacer(minLength: 30)
            Image(systemName: icon)
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(SayLumeTheme.jade)
                .frame(width: 104, height: 104)
                .background {
                    ContentSurface(shape: Circle(), tint: Color.white.opacity(0.015))
                }

            Text(LocalizedStringKey(title))
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .tracking(-1.2)
                .multilineTextAlignment(.center)
            Text(LocalizedStringKey(body))
                .font(.body)
                .foregroundStyle(SayLumeTheme.creamMuted)
                .multilineTextAlignment(.center)
                .lineSpacing(4)

            if showSettings {
                Text("Access was turned off earlier. VocalVision needs it to draw your voice line.")
                    .font(.caption)
                    .foregroundStyle(SayLumeTheme.coral)
                    .multilineTextAlignment(.center)
            } else if !message.isEmpty {
                Text(LocalizedStringKey(message))
                    .font(.caption)
                    .foregroundStyle(SayLumeTheme.amber)
            }

            Spacer()
            Button(LocalizedStringKey(showSettings ? "Open Settings" : primaryTitle), action: primaryAction)
                .buttonStyle(PrimaryActionButtonStyle())
            Button(LocalizedStringKey(secondaryTitle), action: secondaryAction)
                .buttonStyle(SecondaryActionButtonStyle())
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 26)
    }
}

struct CalibrationStep: View {
    let onComplete: (String) -> Void
    let onSkip: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var recorder = VoiceRecorder()
    @State private var finished = false
    @State private var measuredRange = "—"
    @State private var calibrationMessage = ""
    @State private var wasInterrupted = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 24)
            Text("Try your microphone")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .tracking(-1.2)
            Text("Say “ah” at a comfortable pitch until the circle fills.")
                .font(.body)
                .foregroundStyle(SayLumeTheme.creamMuted)
                .multilineTextAlignment(.center)

            ZStack {
                ContentSurface(shape: Circle(), tint: Color.white.opacity(0.012))
                Circle()
                    .stroke(Color.white.opacity(0.10), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: recorder.isRecording ? recorder.progress : (finished ? 1 : 0))
                    .stroke(
                        SayLumeTheme.amber,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(
                        reduceMotion ? nil : .easeOut(duration: 0.15),
                        value: recorder.progress
                    )

                VStack(spacing: 6) {
                    Text(LocalizedStringKey(finished ? "Ready" : "ah"))
                        .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                    Text(LocalizedStringKey(finished ? "Voice detected" : "Keep going"))
                        .font(.caption)
                        .foregroundStyle(SayLumeTheme.creamMuted)
                }
            }
            .frame(width: 184, height: 184)
            .padding(.vertical, 10)

            Text("Keep the sound steady until the ring fills.")
                .font(.caption)
                .foregroundStyle(SayLumeTheme.creamMuted)

            if let error = recorder.errorMessage {
                Text(LocalizedStringKey(error))
                    .font(.caption)
                    .foregroundStyle(SayLumeTheme.coral)
                    .multilineTextAlignment(.center)
            }
            if !calibrationMessage.isEmpty {
                Text(LocalizedStringKey(calibrationMessage))
                    .font(.caption)
                    .foregroundStyle(SayLumeTheme.amber)
                    .multilineTextAlignment(.center)
            }

            Spacer()
            Button(LocalizedStringKey(finished ? "Continue" : "Try the microphone")) {
                if finished {
                    onComplete(measuredRange)
                } else {
                    recorder.clear()
                    calibrationMessage = ""
                    wasInterrupted = false
                    recorder.start(duration: 2.6)
                }
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .disabled(recorder.isRecording)
            .opacity(recorder.isRecording ? 0.7 : 1)

            Button("Skip for now", action: onSkip)
                .buttonStyle(SecondaryActionButtonStyle())
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 24)
        .onChange(of: recorder.isRecording) { oldValue, newValue in
            guard oldValue, !newValue else { return }
            if wasInterrupted {
                wasInterrupted = false
                calibrationMessage = "Recording interrupted. Try again when you are ready."
                finished = false
                return
            }
            if let measured = recorder.calibration {
                measuredRange = measured
                calibrationMessage = ""
                finished = true
            } else {
                calibrationMessage = "Move a little closer and try one steady “ah”."
                finished = false
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                wasInterrupted = recorder.isRecording
                recorder.stop()
            }
        }
        .onDisappear {
            recorder.stop()
            recorder.clear()
        }
    }

}

struct TodayView: View {
    @AppStorage("lab.language") private var language = LabTarget.defaultLanguage
    @EnvironmentObject private var model: AppModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showLearningTip = false
    @State private var showSettings = false
    @ScaledMetric(relativeTo: .largeTitle) private var heroFontSize: CGFloat = 72

    private var featured: PracticeItem {
        language == "中文" ? LabTarget.mandarin[2].item : ContentLibrary.words[0]
    }

    private var featuredDescription: String {
        featured.id == "word-more" ? "when you want more" : featured.hint
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    header

                    Spacer(minLength: 28)

                    VStack(spacing: 10) {
                        Text(featured.title)
                            .font(.system(size: heroFontSize, weight: .bold, design: .rounded))
                            .tracking(-heroFontSize * 0.035)
                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                            .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 0.8 : 0.58)
                            .frame(maxWidth: .infinity)

                        Text(featured.phonetic)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(SayLumeTheme.creamMuted)

                        Text(language == "中文" ? "读一遍，看看你的声音像不像示范" : featuredDescription)
                            .font(.subheadline)
                            .foregroundStyle(SayLumeTheme.cream.opacity(0.76))
                            .multilineTextAlignment(.center)
                    }

                    Spacer(minLength: 28)

                    VStack(spacing: 10) {
                        modeSelector

                        HStack(spacing: 9) {
                            ZStack {
                                Circle()
                                    .stroke(SayLumeTheme.amber.opacity(0.55), lineWidth: 1)
                                Capsule()
                                    .fill(SayLumeTheme.amber)
                                    .frame(width: 9, height: 1.5)
                            }
                                .frame(width: 22, height: 22)
                            Text(language == "中文" ? "第三声，先轻轻往下，再抬起来。" : "Close your lips for m, then open for the vowel.")
                                .font(.caption)
                                .foregroundStyle(SayLumeTheme.creamMuted)
                                .lineLimit(2)
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 46)
                        .background {
                            ContentSurface(
                                shape: RoundedRectangle(cornerRadius: 14, style: .continuous),
                                tint: Color.white.opacity(0.012)
                            )
                        }

                        NavigationLink(value: featured) {
                            Text(language == "中文" ? "跟练「马」" : "Practise more")
                        }
                        .buttonStyle(PrimaryActionButtonStyle())

                        NavigationLink {
                            GuidedPracticeView(item: language == "中文" ? ContentLibrary.words[0] : LabTarget.mandarin[2].item)
                        } label: {
                            Label(language == "中文" ? "英语跟练" : "Practise Mandarin",
                                  systemImage: "character.bubble")
                        }
                        .buttonStyle(SecondaryActionButtonStyle())

                        NavigationLink {
                            ProgressScreen()
                        } label: {
                            HStack(spacing: 8) {
                                practiceDots
                                Text(
                                    model.practiceDaysThisMonth == 0
                                        ? (language == "中文" ? "开始第一次练习" : "Start your first practice day")
                                        : (language == "中文" ? "本月已练习 \(model.practiceDaysThisMonth) 天" : "\(model.practiceDaysThisMonth) practice days this month")
                                )
                                    .font(.caption)
                                    .foregroundStyle(SayLumeTheme.creamMuted)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(SayLumeTheme.creamMuted)
                            }
                            .frame(minHeight: 44)
                        }
                        .buttonStyle(SoftPressButtonStyle())
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 10)
                .padding(.bottom, 18)
                .frame(minHeight: max(0, proxy.size.height - 12))
            }
            .scrollIndicators(.hidden)
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showSettings) {
            SettingsScreen()
                .environmentObject(model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .overlay {
            if showLearningTip {
                LearningTipOverlay {
                    model.markTipSeen()
                    if reduceMotion {
                        showLearningTip = false
                    } else {
                        withAnimation(.easeOut(duration: 0.2)) {
                            showLearningTip = false
                        }
                    }
                }
            }
        }
        .onAppear {
            if !model.hasSeenLearningTip {
                showLearningTip = true
            }
        }
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center) {
                profileIdentity
                Spacer(minLength: 16)
                settingsButton
            }

            VStack(alignment: .leading, spacing: 10) {
                profileIdentity
                settingsButton
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private var profileIdentity: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.learnerName + " · " + String(model.age) + (language == "中文" ? " 岁" : " years"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(SayLumeTheme.cream)
                .lineLimit(2)
            Text(dateLine)
                .font(.caption2)
                .foregroundStyle(SayLumeTheme.creamMuted)
        }
    }

    private var settingsButton: some View {
        Button {
            showSettings = true
        } label: {
            Label("Settings", systemImage: "gearshape.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(SayLumeTheme.cream)
                .padding(.horizontal, 13)
                .frame(minHeight: 44)
                .background {
                    ContentSurface(
                        shape: Capsule(),
                        tint: Color.white.opacity(0.015)
                    )
                }
        }
        .buttonStyle(SoftPressButtonStyle())
        .accessibilityHint("Edit profile, permissions and practice setup.")
    }

    private var dateLine: String {
        let day = Date.now.formatted(.dateTime.weekday(.wide))
        return language == "中文" ? "\(day) · 第 \(weekNumber) 周" : "\(day) · Week \(weekNumber)"
    }

    private var weekNumber: Int {
        Calendar.current.component(.weekOfYear, from: .now)
    }

    private var modeSelector: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 4))
            : AnyLayout(HStackLayout(spacing: 4))

        return layout {
            modeLink(
                "Sounds",
                count: ContentLibrary.sounds.count,
                selected: false,
                destination: SoundLibraryView()
            )
            modeLink(
                "Words",
                count: ContentLibrary.words.count,
                selected: true,
                destination: WordLibraryView()
            )
            modeLink(
                "Sentences",
                count: ContentLibrary.sentences.count,
                selected: false,
                destination: SentenceLibraryView()
            )
        }
        .padding(5)
        .background {
            ContentSurface(
                shape: RoundedRectangle(cornerRadius: 18, style: .continuous),
                tint: Color.white.opacity(0.012)
            )
        }
    }

    private func modeLink<Destination: View>(
        _ title: String,
        count: Int,
        selected: Bool,
        destination: Destination
    ) -> some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 4) {
                Text(LocalizedStringKey(title))
                    .font(.caption.weight(selected ? .semibold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                Text("\(count)")
                    .font(.caption2.monospacedDigit())
                    .opacity(0.60)
            }
            .foregroundStyle(
                selected
                    ? SayLumeTheme.ink
                    : SayLumeTheme.creamMuted
            )
            .frame(maxWidth: .infinity, minHeight: 44)
            .background {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(selected ? SayLumeTheme.cream : Color.clear)
            }
        }
        .buttonStyle(SoftPressButtonStyle())
    }

    private var practiceDots: some View {
        HStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { index in
                Circle()
                    .fill(
                        index < min(5, model.weeklyTotal)
                            ? SayLumeTheme.jade
                            : Color.clear
                    )
                    .frame(width: 6, height: 6)
                    .overlay {
                        Circle()
                            .stroke(
                                index < min(5, model.weeklyTotal)
                                    ? Color.clear
                                    : SayLumeTheme.cream.opacity(0.28),
                                lineWidth: 1
                            )
                    }
            }
        }
    }
}

struct SettingsScreen: View {
    @AppStorage("lab.language") private var language = LabTarget.defaultLanguage
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var activeSheet: SettingsSheet?
    @State private var showLearningTip = false
    @State private var showResetConfirmation = false
    @State private var refreshToken = 0

    private enum SettingsSheet: String, Identifiable {
        case profile
        case calibration

        var id: String { rawValue }
    }

    private var cameraPermission: AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .video)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Settings")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .tracking(-1.1)
                        Text("Profile, permissions and practice setup")
                            .font(.subheadline)
                            .foregroundStyle(SayLumeTheme.creamMuted)
                    }
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(SayLumeTheme.cream)
                            .frame(width: 44, height: 44)
                            .background {
                                ContentSurface(
                                    shape: Circle(),
                                    tint: Color.white.opacity(0.018)
                                )
                            }
                    }
                    .buttonStyle(SoftPressButtonStyle())
                    .accessibilityLabel("Close Settings")
                }

                ContentCard {
                    VStack(alignment: .leading, spacing: 15) {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 14) {
                                profileIcon
                                profileDescription
                                Spacer()
                                editProfileButton
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 14) {
                                    profileIcon
                                    profileDescription
                                }
                                editProfileButton
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                            }
                        }

                        Divider().overlay(Color.white.opacity(0.08))
                        Picker(language == "中文" ? "界面语言" : "Language", selection: $language) {
                            Text("中文").tag("中文")
                            Text("English").tag("English")
                        }.pickerStyle(.segmented)
                        sectionTitle("Permissions")

                        permissionRow(
                            icon: "mic.fill",
                            title: "Microphone",
                            detail: "Used to compare your voice with the model.",
                            status: microphoneStatusText,
                            allowed: microphoneAllowed,
                            action: microphoneAction
                        )
                        Divider().overlay(Color.white.opacity(0.08))
                        permissionRow(
                            icon: "camera.fill",
                            title: "Camera",
                            detail: "Used only for the front-view mouth comparison.",
                            status: cameraStatusText,
                            allowed: cameraPermission == .authorized,
                            action: cameraAction
                        )

                        Divider().overlay(Color.white.opacity(0.08))
                        sectionTitle("Practice setup")

                        HStack {
                            Label("Microphone check", systemImage: "mic")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text(LocalizedStringKey(model.voiceRange == "—" ? "Not checked" : "Ready"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(SayLumeTheme.amber)
                        }

                        Button {
                            activeSheet = .calibration
                        } label: {
                            HStack {
                                Label("Check again", systemImage: "waveform")
                                    .font(.subheadline.weight(.medium))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SayLumeTheme.creamMuted)
                            }
                            .foregroundStyle(SayLumeTheme.cream)
                            .frame(minHeight: 44)
                        }
                        .buttonStyle(SoftPressButtonStyle())

                        Divider().overlay(Color.white.opacity(0.08))

                        HStack {
                            Label("Learning tip", systemImage: "lightbulb")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Button(model.hasSeenLearningTip ? "Show again" : "Show") {
                                showLearningTip = true
                            }
                            .buttonStyle(SoftPressButtonStyle())
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SayLumeTheme.amber)
                            .frame(minHeight: 44)
                        }
                        .frame(minHeight: 44)
                    }
                }
                .id(refreshToken)

                Button {
                    showResetConfirmation = true
                } label: {
                    Label("Reset profile and run setup again", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(SecondaryActionButtonStyle())

                Text("VocalVision keeps the profile and practice history on this device. Audio analysis happens locally.")
                    .font(.caption)
                    .foregroundStyle(SayLumeTheme.creamMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 12)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AmbientBackground())
        .navigationBarHidden(true)
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .profile:
                ProfileEditorSheet(
                    initialName: model.profile?.name ?? "",
                    initialAge: model.age
                )
                .environmentObject(model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            case .calibration:
                CalibrationStep { range in
                    model.updateVoiceRange(range)
                    activeSheet = nil
                } onSkip: {
                    activeSheet = nil
                }
                .background(AmbientBackground())
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
        .confirmationDialog(
            "Return to setup?",
            isPresented: $showResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Reset setup", role: .destructive) {
                model.resetSetup()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears your profile and practice history and opens setup again.")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                refreshToken += 1
            }
        }
        .overlay {
            if showLearningTip {
                LearningTipOverlay {
                    model.markTipSeen()
                    if reduceMotion {
                        showLearningTip = false
                    } else {
                        withAnimation(.easeOut(duration: 0.2)) {
                            showLearningTip = false
                        }
                    }
                }
            }
        }
    }

    private var microphoneAction: (() -> Void)? {
        switch AVAudioApplication.shared.recordPermission {
        case .undetermined:
            return {
                Task { @MainActor in
                    _ = await AVAudioApplication.requestRecordPermission()
                    refreshToken += 1
                }
            }
        case .denied:
            return openSystemSettings
        case .granted:
            return nil
        @unknown default:
            return openSystemSettings
        }
    }

    private var cameraAction: (() -> Void)? {
        switch cameraPermission {
        case .notDetermined:
            return {
                CameraController.requestPermission { _ in
                    refreshToken += 1
                }
            }
        case .denied, .restricted:
            return openSystemSettings
        case .authorized:
            return nil
        @unknown default:
            return openSystemSettings
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    private var microphoneAllowed: Bool {
        AVAudioApplication.shared.recordPermission == .granted
    }

    private var microphoneStatusText: String {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: return "Allowed"
        case .denied: return "Off"
        case .undetermined: return "Not set"
        @unknown default: return "Unknown"
        }
    }

    private var cameraStatusText: String {
        switch cameraPermission {
        case .authorized: return "Allowed"
        case .denied, .restricted: return "Off"
        case .notDetermined: return "Not set"
        @unknown default: return "Unknown"
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .tracking(0.8)
            .foregroundStyle(SayLumeTheme.creamMuted)
    }

    private func permissionRow(
        icon: String,
        title: String,
        detail: String,
        status: String,
        allowed: Bool,
        action: (() -> Void)?
    ) -> some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 10) {
                    permissionIdentity(icon: icon, title: title, detail: detail, status: status, allowed: allowed)
                    if let action {
                        permissionAction(title: status, action: action)
                    }
                }
            } else {
                HStack(alignment: .top, spacing: 12) {
                    permissionIdentity(icon: icon, title: title, detail: detail, status: status, allowed: allowed)
                    Spacer(minLength: 6)
                    if let action {
                        permissionAction(title: status, action: action)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var profileIcon: some View {
        ZStack {
            Circle().fill(SayLumeTheme.amber.opacity(0.12))
            Image(systemName: "person.fill")
                .font(.title2)
                .foregroundStyle(SayLumeTheme.amber)
        }
        .frame(width: 52, height: 52)
        .accessibilityHidden(true)
    }

    private var profileDescription: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.learnerName)
                .font(.title3.weight(.semibold))
                .lineLimit(2)
            Text(language == "中文" ? "\(model.age) 岁 · 保存在这台设备上" : "Age \(model.age) · stored on this iPhone")
                .font(.caption)
                .foregroundStyle(SayLumeTheme.creamMuted)
        }
    }

    private var editProfileButton: some View {
        Button("Edit") {
            activeSheet = .profile
        }
        .buttonStyle(SoftPressButtonStyle())
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(SayLumeTheme.amber)
        .frame(minWidth: 52, minHeight: 44)
        .accessibilityHint("Edit the learner name and age.")
    }

    private func permissionIdentity(
        icon: String,
        title: String,
        detail: String,
        status: String,
        allowed: Bool
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(allowed ? SayLumeTheme.jade : SayLumeTheme.amber)
                .frame(width: 34, height: 34)
                .background {
                    Circle().fill(
                        (allowed ? SayLumeTheme.jade : SayLumeTheme.amber).opacity(0.10)
                    )
                }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(LocalizedStringKey(detail))
                    .font(.caption)
                    .foregroundStyle(SayLumeTheme.creamMuted)
                Text(status)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(allowed ? SayLumeTheme.jade : SayLumeTheme.amber)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(status). \(detail)")
    }

    private func permissionAction(title: String, action: @escaping () -> Void) -> some View {
        Button(title == "Not set" ? "Allow" : "Open Settings", action: action)
            .buttonStyle(SoftPressButtonStyle())
            .font(.caption.weight(.semibold))
            .foregroundStyle(SayLumeTheme.cream)
            .frame(
                maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 128,
                minHeight: 44
            )
            .padding(.horizontal, 10)
            .background {
                ContentSurface(
                    shape: Capsule(),
                    tint: SayLumeTheme.amber.opacity(0.04)
                )
            }
    }
}

struct ProfileEditorSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused: Bool
    @State private var name: String
    @State private var age: Int

    init(initialName: String, initialAge: Int) {
        _name = State(initialValue: initialName)
        _age = State(initialValue: initialAge)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Name")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SayLumeTheme.creamMuted)
                        TextField("e.g. Maya", text: $name)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .textContentType(.name)
                            .focused($nameFocused)
                            .padding(.horizontal, 15)
                            .frame(minHeight: 50)
                            .background {
                                ContentSurface(
                                    shape: RoundedRectangle(cornerRadius: 14),
                                    tint: Color.white.opacity(0.02)
                                )
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(
                                        nameFocused ? SayLumeTheme.amber : Color.clear,
                                        lineWidth: 1.5
                                    )
                            }
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Age")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SayLumeTheme.creamMuted)
                        HStack(spacing: 8) {
                            Button {
                                age = max(3, age - 1)
                            } label: {
                                Image(systemName: "minus")
                                    .frame(width: 50, height: 50)
                            }
                            .buttonStyle(SoftPressButtonStyle())
                            .disabled(age <= 3)
                            .accessibilityLabel("Decrease age")
                            .background {
                                ContentSurface(
                                    shape: RoundedRectangle(cornerRadius: 14),
                                    tint: Color.white.opacity(0.015)
                                )
                            }

                            Text("\(age)")
                                .font(.title2.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background {
                                    ContentSurface(
                                        shape: RoundedRectangle(cornerRadius: 14),
                                        tint: Color.white.opacity(0.02)
                                    )
                                }

                            Button {
                                age = min(110, age + 1)
                            } label: {
                                Image(systemName: "plus")
                                    .frame(width: 50, height: 50)
                            }
                            .buttonStyle(SoftPressButtonStyle())
                            .disabled(age >= 110)
                            .accessibilityLabel("Increase age")
                            .background {
                                ContentSurface(
                                    shape: RoundedRectangle(cornerRadius: 14),
                                    tint: Color.white.opacity(0.015)
                                )
                            }
                        }
                    }

                    Text("These details are used only to personalize feedback on this device.")
                        .font(.caption)
                        .foregroundStyle(SayLumeTheme.creamMuted)
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(AmbientBackground())
            .navigationTitle("Edit profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanName.isEmpty else {
                            nameFocused = true
                            return
                        }
                        model.saveProfile(name: cleanName, age: age)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct LearningTipOverlay: View {
    let dismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.48)
                .ignoresSafeArea()
                .onTapGesture(perform: dismiss)

            VStack(alignment: .leading, spacing: 16) {
                Text("How it goes")
                    .font(.headline)
                Text("Watch the model, record your voice and follow one cue. Try again to compare your turns.")
                    .font(.body)
                    .lineSpacing(4)
                Button("Got it", action: dismiss)
                    .buttonStyle(PrimaryActionButtonStyle())
            }
            .padding(20)
            .background {
                ContentSurface(
                    shape: RoundedRectangle(cornerRadius: 22, style: .continuous),
                    tint: Color.white.opacity(0.02)
                )
            }
            .padding(26)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

}
