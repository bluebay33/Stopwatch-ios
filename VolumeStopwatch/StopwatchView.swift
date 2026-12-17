import SwiftUI

struct StopwatchView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var stopwatch = StopwatchModel()
    @StateObject private var voice = VoiceCommandListener()
    @EnvironmentObject private var store: PurchaseStore
    @State private var showPaywall = false
    /// 首次启动弹一次付费墙：说明 7 天试用已开始（否则用户发现不了语音功能），之后只在用户点按时出现。
    @AppStorage("didShowIntroPaywall") private var didShowIntroPaywall = false

    var body: some View {
        ZStack {
            Color(red: 0.043, green: 0.067, blue: 0.118)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                Spacer(minLength: 16)
                timeCard
                Text("SAY \"START\" OR \"GO\"  •  \"STOP\" RESETS")
                    .font(.caption2.weight(.semibold))
                    .tracking(1.1)
                    .foregroundStyle(Color.secondary.opacity(0.85))
                    .padding(.top, 16)
                    .padding(.bottom, 10)
                if store.access.includesPro {
                    Text(voice.statusMessage)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(voice.isListening ? Color.mint : Color.orange)
                        .padding(.bottom, 14)
                } else {
                    Button {
                        showPaywall = true
                    } label: {
                        Label("VOICE CONTROL IS A PRO FEATURE", systemImage: "lock.fill")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.orange)
                    }
                    .padding(.bottom, 14)
                }
                controls
                lapList
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 6)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showPaywall, onDismiss: { syncProFeatures() }) {
            PaywallView()
                .environmentObject(store)
        }
        .onAppear {
            syncProFeatures()
            applyPendingSystemAction()
        }
        .onDisappear {
            voice.stopListening()
            stopwatch.endAwakeWindow()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                // 回到前台重算资格，试用到期能及时生效。
                Task { await store.refresh() }
                applyPendingSystemAction()
            } else if newPhase == .background {
                stopwatch.endAwakeWindow()
            }
        }
        .onChange(of: store.access.includesPro) { _, _ in
            syncProFeatures()
        }
        .onChange(of: store.hasLoadedEntitlements) { _, loaded in
            guard loaded else { return }
            applyPendingSystemAction()
            if store.access != .unlocked && !didShowIntroPaywall {
                didShowIntroPaywall = true
                showPaywall = true
            }
            syncProFeatures()
        }
        .onReceive(NotificationCenter.default.publisher(for: MarkLapActionStore.didQueueAction)) { _ in
            applyPendingSystemAction()
        }
        .onChange(of: voice.commandSequence) { _, _ in
            guard store.access.includesPro, let command = voice.latestCommand else { return }
            stopwatch.handle(command)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("PRECISION TIMER")
                    .font(.caption.weight(.bold))
                    .tracking(2)
                    .foregroundStyle(Color.mint)
                Text("Eyes-up timing")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 8)
            // 权益读完再显示，免得已买断用户启动瞬间闪一下 "GET PRO"。
            if store.hasLoadedEntitlements {
                proBadge
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 右上角的 Pro 状态标记；没买断时点按打开付费墙。
    private var proBadge: some View {
        let isUnlocked = store.access == .unlocked
        return Button {
            showPaywall = true
        } label: {
            Text(badgeText)
                .font(.caption.weight(.bold))
                .tracking(1.2)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .foregroundStyle(isUnlocked ? Color.mint : Color(red: 0.04, green: 0.15, blue: 0.15))
                .background(isUnlocked ? Color.mint.opacity(0.15) : Color.mint, in: Capsule())
        }
        .disabled(isUnlocked)
        .accessibilityLabel(isUnlocked ? "MarkLap Pro unlocked" : "MarkLap Pro options")
    }

    private var badgeText: String {
        switch store.access {
        case .unlocked:
            return "PRO"
        case .trial(let endsAt):
            return "TRIAL · \(TrialPolicy.daysLeft(until: endsAt, now: Date()))D"
        case .trialEnded:
            return "GET PRO"
        }
    }

    /// 按资格开关语音监听与报时。试用到期且没买断的用户不会被弹麦克风/语音识别权限。
    private func syncProFeatures() {
        let hasPro = store.access.includesPro
        stopwatch.audioCoachingEnabled = hasPro
        // 首次启动的介绍页还没出现、或付费墙正开着时先不启动监听，
        // 免得麦克风权限弹窗压在介绍页上；付费墙关闭（onDismiss）后再启动。
        let introPending = !didShowIntroPaywall && store.access != .unlocked
        if hasPro && !showPaywall && !introPending {
            voice.requestAccessAndStart()
        } else if !hasPro {
            voice.stopListening()
        }
    }

    private func applyPendingSystemAction() {
        // 权益没读完前先别处理，免得 Siri 冷启动时把已付费用户误拦到付费墙。
        guard store.hasLoadedEntitlements else { return }
        guard let action = MarkLapActionStore.takePendingAction() else { return }
        guard store.access.includesPro else {
            showPaywall = true
            return
        }
        switch action {
        case .start:
            stopwatch.handle(.start)
        case .stopAndReset:
            stopwatch.handle(.stopAndReset)
        }
    }

    private var timeCard: some View {
        GeometryReader { proxy in
            let mainFontSize = min(max(64, proxy.size.width * 0.22), 96)
            HStack(alignment: .lastTextBaseline, spacing: 0) {
                Text(stopwatch.displayTime.main)
                    .font(.system(size: mainFontSize, weight: .bold, design: .monospaced))
                Text(stopwatch.displayTime.fraction)
                    .font(.system(size: mainFontSize * 0.48, weight: .bold, design: .monospaced))
                    .padding(.bottom, mainFontSize * 0.06)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .foregroundStyle(Color.mint)
            .frame(width: proxy.size.width, height: proxy.size.height)
            .accessibilityLabel("Elapsed time \(stopwatch.displayTime.full)")
        }
        .frame(height: 176)
        .frame(maxWidth: .infinity)
        .background(Color(red: 0.086, green: 0.129, blue: 0.216), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Button(stopwatch.isRunning ? "Pause" : (stopwatch.hasElapsed ? "Resume" : "Start")) {
                stopwatch.toggle()
            }
            .buttonStyle(StopwatchButtonStyle(fill: .mint, label: Color(red: 0.04, green: 0.15, blue: 0.15)))
            .accessibilityHint("Starts or pauses the stopwatch")

            Button(stopwatch.isRunning ? "Lap" : "Reset") {
                stopwatch.lapOrReset()
            }
            .buttonStyle(StopwatchButtonStyle(fill: Color(red: 0.13, green: 0.19, blue: 0.29), label: .white))
            .disabled(!stopwatch.isRunning && !stopwatch.hasElapsed)
            .opacity((!stopwatch.isRunning && !stopwatch.hasElapsed) ? 0.45 : 1)
            .accessibilityHint(stopwatch.isRunning ? "Records a lap" : "Resets the stopwatch")

            Button {
                if store.access.includesPro {
                    voice.restartListening()
                } else {
                    showPaywall = true
                }
            } label: {
                Image(systemName: store.access.includesPro
                      ? (voice.isListening ? "mic.fill" : "mic.slash.fill")
                      : "lock.fill")
            }
            .buttonStyle(VoiceButtonStyle(isActive: store.access.includesPro && voice.isListening))
            .accessibilityLabel(store.access.includesPro ? "Restart voice commands" : "Unlock voice commands")
        }
    }

    private var lapList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("LAPS")
                .font(.caption.weight(.bold))
                .tracking(1.8)
                .foregroundStyle(.secondary)
                .padding(.top, 27)

            if stopwatch.laps.isEmpty {
                ContentUnavailableView("No laps yet", systemImage: "flag.checkered", description: Text("Start the stopwatch, then tap Lap to record a split."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .foregroundStyle(.secondary)
            } else {
                List {
                    ForEach(stopwatch.laps) { lap in
                        HStack {
                            Text("LAP \(lap.number.formatted(.number.precision(.integerLength(2))))")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(StopwatchModel.format(lap.duration))
                                .fontDesign(.monospaced)
                                .foregroundStyle(.white)
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparatorTint(Color.white.opacity(0.12))
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

private struct VoiceButtonStyle: ButtonStyle {
    let isActive: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(isActive ? Color.mint : Color.orange)
            .frame(width: 54, height: 54)
            .background(Color(red: 0.13, green: 0.19, blue: 0.29), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

private struct StopwatchButtonStyle: ButtonStyle {
    let fill: Color
    let label: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(label)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(fill.opacity(configuration.isPressed ? 0.72 : 1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

@MainActor
final class StopwatchModel: ObservableObject {
    struct DisplayTime {
        let main: String
        let fraction: String
        let full: String
    }
    struct Lap: Identifiable {
        let id = UUID()
        let number: Int
        let duration: TimeInterval
    }

    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var isRunning = false
    @Published private(set) var laps: [Lap] = []

    private var startedAt: Date?
    private var lapStartedAt: Date?
    private var timer: Timer?
    private let haptics = UINotificationFeedbackGenerator()
    private let announcer = TimeAnnouncer()
    private let metronome = Metronome()
    private var nextAnnouncementSecond = 10
    private var lastTickedSecond = 0
    private var awakeWindowRelease: DispatchWorkItem?

    /// 报时和节拍音属于 Pro 功能（试用中或已买断才开）。
    var audioCoachingEnabled = false {
        didSet {
            guard audioCoachingEnabled != oldValue, !audioCoachingEnabled else { return }
            metronome.stop()
            announcer.stop()
        }
    }

    var displayTime: DisplayTime { Self.displayTime(for: elapsed) }
    var hasElapsed: Bool { elapsed > 0 }

    func toggle() {
        isRunning ? pause() : start()
    }

    func lapOrReset() {
        if isRunning {
            guard let lapStartedAt else { return }
            let now = Date()
            let lapDuration = now.timeIntervalSince(lapStartedAt)
            laps.insert(Lap(number: laps.count + 1, duration: lapDuration), at: 0)
            self.lapStartedAt = now
            haptics.notificationOccurred(.success)
        } else {
            reset()
        }
    }

    func start() {
        let now = Date()
        startedAt = now
        lapStartedAt = now
        isRunning = true
        beginAwakeWindow()
        haptics.prepare()
        beginUpdates()
    }

    private func beginAwakeWindow() {
        awakeWindowRelease?.cancel()
        UIApplication.shared.isIdleTimerDisabled = true

        let release = DispatchWorkItem {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        awakeWindowRelease = release
        DispatchQueue.main.asyncAfter(deadline: .now() + 10 * 60, execute: release)
    }

    func endAwakeWindow() {
        awakeWindowRelease?.cancel()
        awakeWindowRelease = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func pause() {
        updateElapsed()
        isRunning = false
        startedAt = nil
        timer?.invalidate()
        timer = nil
        metronome.stop()
        announcer.stop()
        haptics.notificationOccurred(.warning)
    }

    func reset() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        metronome.stop()
        announcer.stop()
        elapsed = 0
        startedAt = nil
        lapStartedAt = nil
        laps.removeAll()
        nextAnnouncementSecond = 10
        lastTickedSecond = 0
        haptics.notificationOccurred(.success)
    }

    private func beginUpdates() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.01, repeats: true) { [weak self] _ in
            self?.updateElapsed()
        }
        RunLoop.main.add(timer!, forMode: .common)
        updateElapsed()
    }

    private func updateElapsed() {
        guard let startedAt else { return }
        elapsed += Date().timeIntervalSince(startedAt)
        self.startedAt = Date()
        let seconds = Int(elapsed.rounded(.down))
        guard seconds > lastTickedSecond else { return }
        lastTickedSecond = seconds
        guard audioCoachingEnabled else {
            // 不出声，但报时进度照常推进：中途开通 Pro 时不会补报早已过去的整点。
            while seconds >= nextAnnouncementSecond { advanceAnnouncementSchedule() }
            return
        }
        if !announceMilestoneIfNeeded() {
            metronome.tick()
        }
    }

    func handle(_ command: VoiceCommand) {
        switch command {
        case .start:
            guard !isRunning else { return }
            start()
        case .stopAndReset:
            guard isRunning || hasElapsed else { return }
            reset()
        }
    }

    private func announceMilestoneIfNeeded() -> Bool {
        let seconds = Int(elapsed.rounded(.down))
        guard seconds >= nextAnnouncementSecond else { return false }

        // Timer callbacks aren't guaranteed to land exactly on an integer second.
        // Advance the schedule only after speaking, so 60, 90, 120… aren't skipped
        // when a frame arrives slightly late.
        announcer.speak(seconds: nextAnnouncementSecond)
        advanceAnnouncementSchedule()
        return true
    }

    /// 报时节奏：第一分钟每 10 秒，之后每 30 秒。
    private func advanceAnnouncementSchedule() {
        switch nextAnnouncementSecond {
        case 50:
            nextAnnouncementSecond = 60
        case 10, 20, 30, 40:
            nextAnnouncementSecond += 10
        default:
            nextAnnouncementSecond += 30
        }
    }

    static func format(_ interval: TimeInterval) -> String {
        let totalHundredths = max(0, Int((interval * 100).rounded(.down)))
        let minutes = totalHundredths / 6_000
        let seconds = (totalHundredths / 100) % 60
        let hundredths = totalHundredths % 100
        return String(format: "%02d:%02d.%02d", minutes, seconds, hundredths)
    }

    static func displayTime(for interval: TimeInterval) -> DisplayTime {
        let full = format(interval)
        let split = full.split(separator: ".", maxSplits: 1)
        return DisplayTime(main: String(split[0]), fraction: "." + String(split[1]), full: full)
    }
}

#Preview {
    StopwatchView()
        .environmentObject(PurchaseStore())
}
