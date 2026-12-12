import AVFoundation
import SwiftUI
import UIKit

struct GuidedPracticeView: View {
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("lab.language") private var language = LabTarget.defaultLanguage
    @EnvironmentObject private var profile: AppModel
    @StateObject private var session = PracticeSession()
    @State private var target: LabTarget
    @State private var speaker = "jackson"
    @State private var mirrorItem: PracticeItem?
    @State private var active = false

    init(item: PracticeItem? = nil) {
        _target = State(initialValue: item.map(LabTarget.from) ?? LabTarget.mandarin[2])
    }
    private var chinese: Bool { language == "中文" }
    private func t(_ zh: String, _ en: String) -> String { chinese ? zh : en }
    private var recording: Bool { session.state == .recording }

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    targetBar.id("exercise")
                    status
                    if session.hasPrevious && !session.busy { turnChooser }
                    if let map = session.map {
                        PronunciationMapView(map: map, previous: session.showingPrevious, recording: recording,
                                             cursor: reduceMotion ? nil : session.cursor, chinese: chinese)
                    }
                    if let cue = session.retryCue {
                        Label(cue.value(chinese), systemImage: "arrow.clockwise")
                            .font(.body.weight(.medium)).fixedSize(horizontal: false, vertical: true)
                    }
                    if let report = session.result { feedback(report) }
                    if !session.busy && session.hasModel { playback }
                    if target.isEnglishLesson && !session.busy { mouthButton }
                }
                .frame(maxWidth: 680, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: session.completions) { _, _ in
                if active {
                    profile.recordCompletion(target.item)
                    scroll.scrollTo("exercise", anchor: .top)
                }
            }
            .onChange(of: session.state) { _, state in
                if state == .recording { scroll.scrollTo("exercise", anchor: .top) }
            }
        }
        .background(AmbientBackground())
        .safeAreaInset(edge: .bottom) {
            if session.hasModel { recordButton }
        }
        .navigationTitle(session.result == nil ? t("发音跟练","Practice") : t("发音对照","Compare"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu(language) {
                    Button("中文") { language = "中文" }
                    Button("English") { language = "English" }
                }
            }
        }
        .sheet(item: $mirrorItem) { item in MirrorPractice(item: item, chinese: chinese) }
        .onAppear {
            if !active { active = true; load() }
        }
        .onDisappear { active = false; session.reset() }
        .onChange(of: target) { _,_ in load() }
        .onChange(of: speaker) { _,_ in load() }
        .onChange(of: scene) { _, phase in
            if active && phase == .background { session.interrupt() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { n in
            if active, let v = n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
               v == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue ||
               v == AVAudioSession.RouteChangeReason.newDeviceAvailable.rawValue { session.interrupt() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { n in
            if active, let v = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
               v == AVAudioSession.InterruptionType.began.rawValue { session.interrupt() }
        }
    }

    private func load() { session.load(target, speaker: speaker) }

    private var targetBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { chooseTarget; Spacer(); listen }
                VStack(alignment: .leading, spacing: 4) { chooseTarget; listen }
            }
            if target.item.mode == .both {
                Picker(t("语气","Intonation"), selection: $target.question) {
                    Text(t("陈述","Say it")).tag(false)
                    Text(t("提问","Ask it")).tag(true)
                }.pickerStyle(.segmented).disabled(session.busy)
            }
            if target.digit != nil {
                Picker(t("示范人","Speaker"), selection: $speaker) {
                    Text("Jackson").tag("jackson")
                    Text("Nicolas").tag("nicolas")
                }.pickerStyle(.segmented).disabled(session.busy)
            }
            if target.item.kind == .sound {
                Text(t("系统读单音时可能多带一个音，可配合口型练习。","A system voice may add a vowel. Use the mouth cue as well."))
                    .font(.footnote).foregroundStyle(SayLumeTheme.creamMuted)
            }
        }
    }

    private var chooseTarget: some View {
        Menu {
            Section(t("普通话","Mandarin")) { choices(LabTarget.mandarin) }
            Menu(t("英语数字","English digits")) { choices(LabTarget.digits) }
            Menu(t("英语单音","English sounds")) { choices(ContentLibrary.sounds.map(LabTarget.from)) }
            Menu(t("英语单词","English words")) { choices(ContentLibrary.words.map(LabTarget.from)) }
            Menu(t("英语句子","English phrases")) { choices(ContentLibrary.sentences.map(LabTarget.from)) }
        } label: {
            HStack(spacing: 10) {
                Text(target.label).font(.title.bold()).multilineTextAlignment(.leading)
                Image(systemName: "chevron.up.chevron.down").font(.subheadline.bold())
            }.frame(minHeight: 44)
        }
        .accessibilityHint(t("更换练习内容","Choose a new exercise"))
        .disabled(session.busy && session.state != .loading)
    }
    private func choices(_ items: [LabTarget]) -> some View {
        ForEach(items) { item in Button(item.label) { target = item } }
    }
    @ViewBuilder private var listen: some View {
        if session.hasModel && !session.busy {
            let text = target.digit == nil && target.tone == nil ? t("听合成示范","Play system voice") : t("听示范","Play model")
            playButton(.model, title: text, icon: "speaker.wave.2.fill")
        }
    }

    @ViewBuilder private var status: some View {
        switch session.state {
        case .loading: ProgressView(t("正在准备示范","Preparing the model"))
        case .comparing: ProgressView(t("正在对照两次发音","Comparing your voice with the model"))
        case .asking: ProgressView(t("等待麦克风","Waiting for the microphone"))
        case .recording:
            HStack {
                Label(t("正在录音","Recording"), systemImage: "record.circle.fill")
                    .foregroundStyle(SayLumeTheme.coral)
                Spacer()
                Text(t("还剩 \(max(0,20-session.seconds)) 秒","\(max(0,20-session.seconds)) seconds left")).monospacedDigit()
            }.font(.subheadline.bold())
        case .ready: EmptyView()
        }
        if let issue = session.issue {
            VStack(alignment: .leading, spacing: 4) {
                Label(message(issue), systemImage: "exclamationmark.circle")
                if issue == .reference {
                    Button(t("重新加载示范","Reload model")) { load() }.frame(minHeight: 44)
                }
                if issue == .microphone && session.microphoneDenied {
                    Button(t("打开设置","Open Settings")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }.frame(minHeight: 44)
                }
                if session.hasRecording && issue != .playback {
                    Text(t("下方仍是之前成功录下的发音。","The last saved comparison remains below.")).font(.footnote)
                }
            }.foregroundStyle(SayLumeTheme.coral)
        }
    }

    private func message(_ issue: PracticeSession.Issue) -> String {
        switch issue {
        case .clipped: return t("这次声音过强，把手机移远一点再说。","The recording was too loud. Move the phone away slightly.")
        case .silence: return t("没听清完整的声音。靠近一点，再说一次。","Too little clear sound. Move a little closer and try again.")
        case .reference: return t("示范暂时无法读取。可以换一个普通话单字或英语数字。","Model unavailable. Try a recorded Mandarin syllable or English digit.")
        case .microphone: return t("无法录音。请检查麦克风权限、设备连接和可用空间。","Can't record. Check microphone access, connections and storage.")
        case .interrupted: return t("录音中断了。确认麦克风连接后再试一次。","Recording interrupted. Check your microphone and try again.")
        case .read: return t("录音没有保存成功。请再说一次。","The take could not be saved. Please try again.")
        case .playback: return t("无法播放，请检查音频设备。","Check your output device and try again.")
        }
    }

    private var turnChooser: some View {
        HStack(spacing: 6) {
            turnButton(true, title: t("上一遍","Previous"))
            turnButton(false, title: t("这一次","Current"))
        }
        .padding(4)
        .background(SayLumeTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }
    private func turnButton(_ old: Bool, title: String) -> some View {
        let selected = session.showingPrevious == old
        return Button { session.select(previous: old) } label: {
            Text(title).font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(selected ? SayLumeTheme.ink : SayLumeTheme.cream)
                .background(selected ? SayLumeTheme.cream : Color.clear, in: RoundedRectangle(cornerRadius: 12))
        }.accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func feedback(_ r: PronunciationResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(r.focusName.value(chinese), systemImage: r.close ? "checkmark.circle.fill" : "scope")
                .font(.headline)
                .foregroundStyle(r.close ? SayLumeTheme.jade : SayLumeTheme.amber)
                .accessibilityAddTraits(.isHeader)
            Text(r.finding.value(chinese)).fixedSize(horizontal: false, vertical: true)
            if !session.showingPrevious, let change = r.change {
                Text(change.value(chinese)).font(.subheadline.weight(.semibold))
                    .foregroundStyle(SayLumeTheme.cream)
            }
            Divider()
            Text(t("下一遍这样试","Try this next")).font(.headline)
            Text(r.action.value(chinese)).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
        .background(SayLumeTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 18))
    }

    private var playback: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 22) { playOptions }
            VStack(alignment: .leading) { playOptions }
        }
    }
    @ViewBuilder private var playOptions: some View {
        if !reduceMotion {
            playButton(.watch, title: t("看示范节奏","Watch rhythm"), icon: "play.circle")
        }
        if session.hasRecording {
            let label = session.showingPrevious ? t("听上一遍","Play previous") : t("听这一次","Play my turn")
            playButton(.mine, title: label, icon: "ear")
        }
    }
    private func playButton(_ mode: PracticeSession.Playing, title: String, icon: String) -> some View {
        let playing = session.playing == mode
        return Button { session.play(mode) } label: {
            Label(playing ? t("停止","Stop") : title, systemImage: playing ? "stop.circle.fill" : icon)
                .font(.subheadline.bold()).frame(minHeight: 44)
        }
    }
    private var mouthButton: some View {
        Button {
            session.stopPlayback()
            mirrorItem = target.item
        } label: {
            Label(t("对照口型","Compare mouth movements"), systemImage: "person.crop.rectangle")
        }.buttonStyle(SecondaryActionButtonStyle())
    }
    private var recordButton: some View {
        VStack {
            if recording {
                Button { session.finish() } label: {
                    Label(t("说完了","Finish recording"), systemImage: "stop.fill")
                }.buttonStyle(StopActionButtonStyle())
            } else {
                Button { session.record() } label: {
                    Label(session.hasRecording ? t("再说一次","Try again") : t("轮到我说","My turn"), systemImage: "mic.fill")
                }.buttonStyle(PrimaryActionButtonStyle()).disabled(session.busy)
            }
        }
        .frame(maxWidth: 680)
        .padding(.horizontal).padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
}
