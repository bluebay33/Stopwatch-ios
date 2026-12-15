# MarkLap 上架清单（App Store Connect）

> 盘点时间：2026-12-14 晚（多伦多）。App Apple ID `6825050064`，Bundle `com.bluebay33.volumestopwatch`，SKU `marklap-ios-001`，主要语言 英语（美国）。
> 流程和踩坑沿用 `E:\CWORK\worldcup-ios\docs\appstore.md`（那个 App 一次过审）。

## 1. 现状（ASC 实际页面读出来的）

| 位置 | 项 | 现状 | 谁来做 |
|---|---|---|---|
| TestFlight | 构建版本 | 已有 build 10~20（最新 20 = 2026-10-29，含 iPad 支持），内部测试组 "MarkLap test" | — |
| 代码 | 只支持 iPhone | 已推送（`ea84fdc`） | — |
| 代码 | 15 天试用 + 买断（StoreKit 2） | 已写完（2026-12-14），**本机无 Mac 没编译过**；推送后 Codemagic 出新 build 才算验证 | 你：Codemagic 手动 Start new build |
| 内购 | 两个非消耗型内购 | 未建 | 见第 5 节配置表 |
| 1.0 版本页 | 截图 | 空 | 你截图，Claude 放大到规定尺寸 |
| 1.0 版本页 | 推广文本/描述/关键词 | 空 | 文案见第 2 节，直接贴 |
| 1.0 版本页 | 技术支持网址 | 空 | Claude 建静态页部署到 Cloudflare Pages |
| 1.0 版本页 | 版权 | 空 | 你定署名 |
| 1.0 版本页 | 构建版本 | 未选 | 选带内购代码的新 build（**别选 20 及以前**：支持 iPad、也没有内购） |
| 1.0 版本页 | App 内购买项目 | 未选 | 首次带内购提交，要在版本页把两个内购勾进来一起审 |
| 1.0 版本页 | App 审核信息 | 空 | 联系人姓名/电话/邮箱你填；备注见第 2 节；"需要登录"取消勾选 |
| App 信息 | 名称 | `MarkLap` | 可选改名，见第 2 节 |
| App 信息 | 副标题 | 空 | 见第 2 节 |
| App 信息 | 类别 | 未选 | 建议 主要=体育，次要=工具（推测：工具类秒表竞品更多） |
| App 信息 | 内容版权 | 未设置 | 选"不包含第三方内容" |
| App 信息 | 年龄分级 | 未确认 | 问卷全选 None → 4+ |
| App 隐私 | 隐私政策网址 | 空 | 和技术支持页一起部署 |
| App 隐私 | 数据收集问卷 | 未开始 | 选"不收集数据（Data Not Collected）" |
| 价格与销售范围 | App 价格 | 未设 | **免费**（收费走内购，见第 5 节） |
| 商务 | 开发者许可协议 | **已更新、待接受**——不接受就不能提交任何新 App（免费也一样） | 你（账户持有人）登录接受 |
| 商务 | 付费 App 协议 | "等待用户信息"：缺银行账户、美国税表、加拿大 GST/HST 表 506 | 你填。**有内购就必须生效**，否则 App 里读不到内购产品，TestFlight 沙盒也测不了购买 |
| 价格与销售范围 | 供应国家/地区 | 未设 | 全部 |
| 价格与销售范围 | Mac / Vision Pro | — | 不勾，保持默认 |

## 2. 商店文案（英语，美国）

App 只认英文语音口令（`en-US`），所以商店先只做英文，跟功能保持一致。

**名称（≤30，可选改）**：`MarkLap: Voice Stopwatch`（24 字符）。名称里带关键词对搜索帮助最大；不改就保持 `MarkLap`。

**副标题（≤30）**
```
Hands-free lap timer
```

**推广文本（≤170）**
```
Time your sets without touching the screen. Say "Go" to start and "Stop" to reset, hear your time called out, and keep your eyes on the workout.
```

**描述（≤4000）**
```
MarkLap is a precision stopwatch built for training, where your hands are busy and your eyes should stay up.

HANDS-FREE VOICE CONTROL
• Say "Start" or "Go" to begin timing.
• Say "Stop" or "Reset" to stop and clear.
• Speech is recognized on your iPhone when the device supports it.

SPOKEN TIME CALLS
• MarkLap calls out your elapsed time: every 10 seconds for the first minute, then every 30 seconds.
• A soft tick marks each second in between, so you never need to look down.

SIRI AND SHORTCUTS
• "Hey Siri, Start MarkLap" / "Hey Siri, Stop MarkLap".
• Works from the Shortcuts app and the Action button.

PRECISE LAPS
• Hundredth-of-a-second display.
• Tap Lap to record splits; the newest split is always on top.
• Haptic feedback confirms every start, pause, lap and reset.

BUILT TO STAY OUT OF THE WAY
• The screen stays awake while the stopwatch is running.
• No account, no ads, no tracking. Nothing you do leaves your phone through MarkLap.

Great for running intervals, swimming, rowing, strength sets, coaching, and any drill where you'd rather not touch your phone.

FREE TO DOWNLOAD
The stopwatch and laps are free forever. Voice control, spoken time calls and Siri are part of MarkLap Pro: try them free for 15 days, then unlock them with a single one-time purchase. No subscription.
```

**关键词（≤100，逗号分隔不留空格）**
```
stopwatch,timer,lap,split,voice,hands free,interval,training,workout,running,swim,coach,siri,chrono
```
（共 99 字符。名称/副标题里已有的词不必再重复，若名称改成带 Voice Stopwatch，可把 `stopwatch,voice` 换成 `track,rowing`。）

**App 审核备注（Notes）**
```
MarkLap does not require an account or login.

Microphone and Speech Recognition are used only to listen for the voice commands "Start", "Go", "Stop" and "Reset" while the app is open. Audio is not recorded, stored, or sent to us. Recognition runs on-device when supported; otherwise it is handled by Apple's Speech framework.

In-app purchases (both non-consumable):
- "15-Day Trial" (free): starts a 15-day trial of the Pro features, following guideline 3.1.1 for time-based trials.
- "MarkLap Pro": one-time unlock of the Pro features.
Pro features are voice commands, spoken time calls and Siri shortcuts. The stopwatch and laps are always free. The paywall states the trial length, what stops working afterwards, and the price before the trial starts. "Restore Purchases" is on the same screen.

How to test:
1. Launch the app. The MarkLap Pro screen appears once; tap "Start 15-Day Free Trial".
2. Allow Microphone and Speech Recognition.
3. Say "Go" - the stopwatch starts and the elapsed time is announced aloud.
4. Tap "Lap" to record splits.
5. Say "Stop" - the stopwatch stops and resets.
Siri: say "Start MarkLap" or "Stop MarkLap".
The Pro screen can be reopened from the badge in the top-right corner.
```

## 3. 截图

- 只支持 iPhone，所以只需 iPhone 一套。传 **6.9 吋（1320×2868）** 或 **6.5 吋（1284×2778）** 其中一种，3~5 张。
- 手机竖屏直接截；截完把原图发给 Claude，按比例放大到规定尺寸（不要自己拉伸）。
- 建议这几张：① 运行中大数字+几条分段 ② 语音已开启的状态条（"VOICE ON: SAY START, GO, OR STOP"）③ 空分段的初始界面 ④ Siri/快捷指令里出现 MarkLap 的画面（可选）。

## 4. 提交顺序

0. 前提（你做）：接受新版开发者许可协议；填银行账户 + 两张税表，让付费 App 协议生效
1. ASC 建两个内购（第 5 节配置表）
2. Codemagic：Start new build → 等 TestFlight 出现新 build → 手机装上，按第 5 节"TestFlight 测试清单"过一遍
3. Claude：部署技术支持页 + 隐私政策页，给出两个网址
4. App 信息：副标题、类别、内容版权、年龄分级 → 保存
5. App 隐私：填隐私政策网址 → 开始问卷 → 不收集数据 → 发布
6. 价格与销售范围：免费、全部国家/地区 → 保存
7. 两个内购各传一张审核截图（付费墙截图即可），状态变成"准备提交"
8. 1.0 版本页：截图 → 推广文本/描述/关键词 → 技术支持网址 → 版权 → 构建版本选新 build → App 内购买项目勾两个 → 审核信息（联系人+备注，取消"需要登录"）→ 发布方式（建议"手动发布"，过审后自己点）→ 保存 → 添加以供审核 → 提交

## 5. 收费方式

**已定（2026-12-14）：免费下载 + 15 天试用 + $2.99 一次性买断。** 基础秒表永久免费，只锁语音口令、报时（含节拍音）、Siri。

### 内购配置（ASC → MarkLap → 分发 → App 内购买项目 → 创建）

产品 ID 已写死在 `VolumeStopwatch/PurchaseStore.swift`，必须一字不差。

| 字段 | 试用 | 买断 |
|---|---|---|
| 类型 | 非消耗型 | 非消耗型 |
| 参考名称（只后台可见） | 15-Day Trial | MarkLap Pro |
| 产品 ID | `com.bluebay33.volumestopwatch.trial15` | `com.bluebay33.volumestopwatch.unlock` |
| 价格 | 免费（$0） | $2.99（美国基准，其他地区让苹果自动换算） |
| 显示名称（英语，用户可见） | **15-Day Trial**（指南 3.1.1 规定的命名格式） | MarkLap Pro |
| 描述（英语，≤55 字符） | Try voice control, time calls and Siri free | Unlock voice control, time calls and Siri |
| 家庭共享 | 关 | 可开（开了不能再关） |
| 审核截图 | 付费墙截图 | 付费墙截图 |

### 代码里怎么实现的

| 文件 | 作用 |
|---|---|
| `TrialPolicy.swift` | 纯逻辑：资格判断（买断 / 试用中 / 可试用 / 已到期）、剩余天数、防回拨时钟。Codemagic 构建第一步跑 `Tests/TrialPolicyChecks` 的 21 项检查 |
| `PurchaseStore.swift` | StoreKit 2：加载产品、读 `Transaction.currentEntitlements`、购买、恢复、监听 `Transaction.updates` |
| `PaywallView.swift` | 付费墙：功能列表、开始试用、买断（价格取自 App Store）、恢复购买、试用说明 |
| `StopwatchView.swift` | 右上角状态标记（TRY PRO FREE / TRIAL · 12D / GET PRO / PRO）；首次启动弹一次付费墙；免费用户锁麦克风按钮、不申请麦克风权限；Siri 动作在没 Pro 时改为弹付费墙 |

- 试用起点 = $0 内购的原始交易时间，跟 Apple ID 走，删 App 重装、换手机都不会重新试用。
- 15 天 = 从那一刻起满 15×24 小时，与时区无关。
- 防回拨：记录见过的最晚时间，取它和设备时间中较晚者。

### TestFlight 测试清单（拿到新 build 后）

TestFlight 里的购买走沙盒，不真扣钱。前提是付费 App 协议已生效，否则付费墙会提示"App Store isn't available"。

1. 首次打开 → 自动弹付费墙；关掉 → 右上角显示 TRY PRO FREE、麦克风按钮是锁，**不弹**麦克风权限
2. 免费状态下：开始/暂停/分段/清零都正常，计时没声音
3. 点 Start 15-Day Free Trial → 系统购买确认（$0）→ 付费墙自动关闭 → 弹麦克风/语音识别权限 → 标记变 TRIAL · 15D
4. 语音 "Go"/"Stop"、报时、节拍音、Siri "Start MarkLap" 都能用
5. 点标记 → Unlock Forever · $2.99 → 沙盒购买 → 标记变 PRO
6. 删掉 App 重装 → Restore Purchases → 回到 PRO
7. 试用到期没法快进，靠 Codemagic 里跑的 `TrialPolicyChecks` 覆盖（边界：满 15 天整、最后 1 秒、回拨时钟）

### 当时的对比（留档）

| | A. 直接付费 $2.99 | B. 免费下载 + 15 天试用 + $2.99 解锁 |
|---|---|---|
| App Store 机制 | 设价格即可 | 付费 App 本身**不支持试用**；苹果认可的做法（审核指南 3.1.1）是免费下载，加一个 $0 的非消耗型内购，名字必须叫 "15-Day Trial"，再加一个 $2.99 的非消耗型"解锁"内购 |
| 代码改动 | 无 | StoreKit 2：两个内购、试用倒计时（从 $0 内购的交易日期算起，跟 Apple ID 走，删了重装也重置不了）、付费墙、"恢复购买"按钮 |
| 验证 | 无 | 本机没 Mac，只能在 TestFlight 里用沙盒账号测购买 |
| 上线时间 | 现在就能走 | 多一轮开发+测试，推测约一周 |
| 下载转化（推测） | 零评价、要先付钱的秒表很难有人下：系统自带"时钟"就有秒表，同类免费 App 也很多 | 先免费下载，用户体验到语音免手持这个卖点后再决定 |
| 审核 | 简单 | 内购要跟版本一起审；文案要写清楚试用期满后什么功能会锁 |
| 以后能不能改 | 付费改成免费+内购可以，用 `AppTransaction.originalAppVersion` 让老用户免费保留 | — |

两种方式都要先签好付费 App 协议（银行+税表）。

**Claude 的建议：B，再改进一点：试用期满后基础秒表（开始/暂停/分段）永久免费，只锁语音口令、报时、Siri 这三项。**
原因：卖点就是免手持，用户不试用就体会不到；期满后整个 App 都不能用，容易招来一星差评，留着基础功能能攒到评分。转化率高低是推测，没有数据支撑。

## 6. 风险

- **4.3 重复 App / 4.2 功能过少**：秒表 App 很多，这是最可能的拒因（推测）。文案和截图把"免手持语音 + 报时 + Siri"放在最前；被拒时申诉就讲这三点是同类里少见的。
- **审核快不等于上线快**：worldcup-ios 过审当天，但商店能搜到拖了 8 天。过审后每天去商店实测能不能搜到。
- **TestFlight 有效期**：build 20 还剩约 43 天过期，提交用新 build 21，不受影响。
