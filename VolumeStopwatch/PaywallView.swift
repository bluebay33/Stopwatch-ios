import SwiftUI

/// MarkLap Pro 付费墙。
/// 审核指南 3.1.1 要求：开始试用前写清楚试用时长、到期后哪些功能不能用、之后要付多少钱。
struct PaywallView: View {
    @EnvironmentObject private var store: PurchaseStore
    @Environment(\.dismiss) private var dismiss

    private let background = Color(red: 0.043, green: 0.067, blue: 0.118)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("MARKLAP PRO")
                            .font(.caption.weight(.bold))
                            .tracking(2)
                            .foregroundStyle(Color.mint)
                        Text("Time it hands-free")
                            .font(.largeTitle.weight(.bold))
                            .foregroundStyle(.white)
                        Text(statusLine)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        feature(icon: "mic.fill",
                                title: "Voice commands",
                                detail: "Say \"Go\" to start and \"Stop\" to reset. No need to touch your phone.")
                        feature(icon: "speaker.wave.2.fill",
                                title: "Spoken time calls",
                                detail: "Hear your time every 10 seconds for the first minute, then every 30 seconds, with a soft tick in between.")
                        feature(icon: "waveform",
                                title: "Siri & Shortcuts",
                                detail: "\"Hey Siri, Start MarkLap\" or \"Stop MarkLap\", even from the Action button.")
                    }

                    Text("The stopwatch and laps are always free.")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.mint)

                    actions

                    Text(finePrint)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(24)
            }
            .background(background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(Color.mint)
                }
            }
        }
        .preferredColorScheme(.dark)
        .alert("MarkLap Pro", isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
        .onChange(of: store.access) { oldValue, newValue in
            // 刚开始试用或刚买断就自动关闭。
            if newValue == .unlocked || (!oldValue.includesPro && newValue.includesPro) {
                dismiss()
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: 12) {
            if store.access == .trialAvailable {
                Button {
                    Task { await store.startTrial() }
                } label: {
                    Text("Start \(TrialPolicy.trialDays)-Day Free Trial")
                }
                .buttonStyle(PaywallButtonStyle(prominent: true))
            }

            if store.access != .unlocked {
                Button {
                    Task { await store.unlock() }
                } label: {
                    Text(unlockTitle)
                }
                .buttonStyle(PaywallButtonStyle(prominent: store.access != .trialAvailable))

                Button("Restore Purchases") {
                    Task { await store.restore() }
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.mint)
                .padding(.top, 4)
            }

            if store.isBusy {
                ProgressView()
                    .tint(.mint)
            }
        }
        .frame(maxWidth: .infinity)
        .disabled(store.isBusy)
    }

    private func feature(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.mint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var unlockTitle: String {
        if let price = store.unlockPrice {
            return "Unlock Forever · \(price)"
        }
        return "Unlock Forever"
    }

    private var priceText: String {
        store.unlockPrice ?? "a one-time price"
    }

    private var statusLine: String {
        switch store.access {
        case .trialAvailable:
            return "Try every Pro feature free for \(TrialPolicy.trialDays) days."
        case .trial(let endsAt):
            let days = TrialPolicy.daysLeft(until: endsAt, now: Date())
            return "Free trial: \(days) day\(days == 1 ? "" : "s") left."
        case .trialEnded:
            return "Your free trial has ended."
        case .unlocked:
            return "MarkLap Pro is unlocked. Thank you!"
        }
    }

    private var finePrint: String {
        switch store.access {
        case .trialAvailable:
            return "The \(TrialPolicy.trialDays)-day trial is free, doesn't renew, and never charges you. When it ends, voice commands, spoken time calls and Siri shortcuts stop working until you unlock MarkLap Pro with a one-time purchase of \(priceText). The stopwatch and laps keep working either way."
        case .trial, .trialEnded:
            return "MarkLap Pro is a one-time purchase of \(priceText). No subscription. The stopwatch and laps keep working either way."
        case .unlocked:
            return ""
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )
    }
}

private struct PaywallButtonStyle: ButtonStyle {
    let prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(prominent ? Color(red: 0.04, green: 0.15, blue: 0.15) : Color.mint)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                prominent ? Color.mint : Color(red: 0.13, green: 0.19, blue: 0.29),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}
