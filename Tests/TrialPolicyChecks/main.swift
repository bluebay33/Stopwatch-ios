// TrialPolicy 的回归检查，不属于 App target。
// Codemagic 构建第一步执行：
//   swiftc VolumeStopwatch/TrialPolicy.swift Tests/TrialPolicyChecks/main.swift -o /tmp/trialchecks && /tmp/trialchecks
// 任一检查失败则退出码为 1，构建随之失败。
import Foundation

var failures = 0
var passed = 0

func check(_ condition: Bool, _ name: String) {
    if condition {
        passed += 1
    } else {
        failures += 1
        print("FAIL: \(name)")
    }
}

let start = Date(timeIntervalSince1970: 1_800_000_000)
let day: TimeInterval = 86_400
let end = start.addingTimeInterval(15 * day)

// 买断优先于一切
check(TrialPolicy.access(ownsUnlock: true, trialStartedAt: nil, now: start) == .unlocked, "买断、没试用过 → unlocked")
check(TrialPolicy.access(ownsUnlock: true, trialStartedAt: start, now: start.addingTimeInterval(100 * day)) == .unlocked, "买断、试用早已过期 → unlocked")

// 未开始试用
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: nil, now: start) == .trialAvailable, "没试用过 → trialAvailable")

// 试用中 / 边界
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: start, now: start) == .trial(endsAt: end), "刚开始 → trial")
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: start, now: end.addingTimeInterval(-1)) == .trial(endsAt: end), "结束前 1 秒 → 仍是 trial")
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: start, now: end) == .trialEnded, "正好满 15 天 → trialEnded")
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: start, now: end.addingTimeInterval(30 * day)) == .trialEnded, "过期很久 → trialEnded")

// includesPro
check(ProAccess.unlocked.includesPro, "unlocked 有 Pro")
check(ProAccess.trial(endsAt: end).includesPro, "trial 有 Pro")
check(!ProAccess.trialAvailable.includesPro, "trialAvailable 没有 Pro")
check(!ProAccess.trialEnded.includesPro, "trialEnded 没有 Pro")

// 剩余天数
check(TrialPolicy.daysLeft(until: end, now: start) == 15, "刚开始剩 15 天")
check(TrialPolicy.daysLeft(until: end, now: start.addingTimeInterval(1)) == 15, "过了 1 秒仍显示 15 天")
check(TrialPolicy.daysLeft(until: end, now: start.addingTimeInterval(14 * day)) == 1, "第 14 天整剩 1 天")
check(TrialPolicy.daysLeft(until: end, now: end.addingTimeInterval(-1)) == 1, "最后 1 秒显示 1 天")
check(TrialPolicy.daysLeft(until: end, now: end) == 0, "到点 0 天")
check(TrialPolicy.daysLeft(until: end, now: end.addingTimeInterval(5 * day)) == 0, "过期后不出现负数")

// 防回拨时钟
let later = start.addingTimeInterval(20 * day)
check(TrialPolicy.effectiveNow(deviceNow: start, lastSeen: later) == later, "时钟回拨 → 用见过的最晚时间")
check(TrialPolicy.effectiveNow(deviceNow: later, lastSeen: start) == later, "正常前进 → 用设备时间")
check(TrialPolicy.effectiveNow(deviceNow: start, lastSeen: nil) == start, "首次运行 → 用设备时间")
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: start,
                         now: TrialPolicy.effectiveNow(deviceNow: start.addingTimeInterval(day), lastSeen: later)) == .trialEnded,
      "回拨到试用期内也仍是 trialEnded")

print("TrialPolicy checks: \(passed) passed, \(failures) failed")
exit(failures == 0 ? 0 : 1)
