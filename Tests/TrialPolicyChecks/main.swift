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
let end = start.addingTimeInterval(7 * day)

// 试用长度
check(TrialPolicy.trialDays == 7, "试用 7 天")

// 买断优先于一切
check(TrialPolicy.access(ownsUnlock: true, trialStartedAt: start, now: start) == .unlocked, "买断、试用中 → unlocked")
check(TrialPolicy.access(ownsUnlock: true, trialStartedAt: start, now: start.addingTimeInterval(100 * day)) == .unlocked, "买断、试用早已过期 → unlocked")

// 试用中 / 边界
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: start, now: start) == .trial(endsAt: end), "刚开始 → trial")
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: start, now: end.addingTimeInterval(-1)) == .trial(endsAt: end), "结束前 1 秒 → 仍是 trial")
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: start, now: end) == .trialEnded, "正好满 7 天 → trialEnded")
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: start, now: end.addingTimeInterval(30 * day)) == .trialEnded, "过期很久 → trialEnded")

// includesPro
check(ProAccess.unlocked.includesPro, "unlocked 有 Pro")
check(ProAccess.trial(endsAt: end).includesPro, "trial 有 Pro")
check(!ProAccess.trialEnded.includesPro, "trialEnded 没有 Pro")

// 试用起点
check(TrialPolicy.resolveTrialStart(stored: nil, deviceNow: start) == start, "首次打开 → 起点就是现在")
check(TrialPolicy.resolveTrialStart(stored: start, deviceNow: start.addingTimeInterval(3 * day)) == start, "再次打开 → 沿用记录的起点")
check(TrialPolicy.resolveTrialStart(stored: start.addingTimeInterval(365 * day), deviceNow: start) == start,
      "记录的起点在未来（拨快时钟首次打开）→ 夹到当前时间")

// 剩余天数
check(TrialPolicy.daysLeft(until: end, now: start) == 7, "刚开始剩 7 天")
check(TrialPolicy.daysLeft(until: end, now: start.addingTimeInterval(1)) == 7, "过了 1 秒仍显示 7 天")
check(TrialPolicy.daysLeft(until: end, now: start.addingTimeInterval(6 * day)) == 1, "第 6 天整剩 1 天")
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

// 拨快时钟首次打开再拨回：起点被夹到真实时间，而"见过的最晚时间"留在未来 → 直接判到期
let future = start.addingTimeInterval(365 * day)
let cheatStart = TrialPolicy.resolveTrialStart(stored: future, deviceNow: start)
check(TrialPolicy.access(ownsUnlock: false, trialStartedAt: cheatStart,
                         now: TrialPolicy.effectiveNow(deviceNow: start, lastSeen: future)) == .trialEnded,
      "拨快时钟首次打开后拨回 → 拿不到长期试用")

print("TrialPolicy checks: \(passed) passed, \(failures) failed")
exit(failures == 0 ? 0 : 1)
