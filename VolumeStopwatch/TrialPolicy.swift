import Foundation

/// Pro 功能（语音口令、报时、Siri）的使用资格。
/// 只依赖 Foundation，Codemagic 构建前会用 `Tests/TrialPolicyChecks` 单独编译运行做回归检查。
enum ProAccess: Equatable {
    /// 已买断。
    case unlocked
    /// 试用中，到 `endsAt` 结束。
    case trial(endsAt: Date)
    /// 试用已结束且没买断。
    case trialEnded

    var includesPro: Bool {
        switch self {
        case .unlocked, .trial:
            return true
        case .trialEnded:
            return false
        }
    }
}

/// 试用规则：从首次打开 App 起算 7 天，不需要任何内购。
/// （App Store Connect 已无 $0 内购价位，指南 3.1.1 的 "$0 试用内购" 做法用不了。）
enum TrialPolicy {
    static let trialDays = 7
    /// 试用按"从首次打开那一刻起满 7×24 小时"算，与时区、日历日无关，
    /// 所以不存在"按哪个时区算今天"的问题。
    static let trialLength: TimeInterval = TimeInterval(trialDays) * 24 * 60 * 60

    /// - Parameters:
    ///   - ownsUnlock: 是否持有买断内购。
    ///   - trialStartedAt: 首次打开 App 的时间（用 `resolveTrialStart` 校正过）。
    ///   - now: 用 `effectiveNow` 修正过的当前时间。
    static func access(ownsUnlock: Bool, trialStartedAt: Date, now: Date) -> ProAccess {
        if ownsUnlock { return .unlocked }
        let end = trialStartedAt.addingTimeInterval(trialLength)
        return now < end ? .trial(endsAt: end) : .trialEnded
    }

    /// 决定试用起点：没记录过就是现在；记录过就用记录值，
    /// 但不晚于当前设备时间——防止"先把时钟拨到未来再首次打开，然后拨回来"白拿长期试用。
    static func resolveTrialStart(stored: Date?, deviceNow: Date) -> Date {
        guard let stored else { return deviceNow }
        return min(stored, deviceNow)
    }

    /// 剩余天数，向上取整：还剩 1 秒也显示 1 天，到点后为 0。
    static func daysLeft(until end: Date, now: Date) -> Int {
        let remaining = end.timeIntervalSince(now)
        guard remaining > 0 else { return 0 }
        return Int((remaining / 86_400).rounded(.up))
    }

    /// 防止把系统时钟往回拨来延长试用：取设备时间与曾经见过的最晚时间中较晚者。
    static func effectiveNow(deviceNow: Date, lastSeen: Date?) -> Date {
        guard let lastSeen else { return deviceNow }
        return max(deviceNow, lastSeen)
    }
}
