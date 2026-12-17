import Foundation
import Security
import StoreKit

/// 7 天试用（从首次打开起算，记录在钥匙串）+ 一次性买断（非消耗型内购）。
/// 注意本文件不 import SwiftUI——SwiftUI 也有一个 `Transaction` 类型，同时导入会重名。
@MainActor
final class PurchaseStore: ObservableObject {
    /// 必须与 App Store Connect 里建的内购产品 ID 完全一致。
    static let unlockProductID = "com.bluebay33.volumestopwatch.unlock"

    @Published private(set) var access: ProAccess
    /// 第一次读完 App Store 权益前为 false；在此之前不要据 `access` 拦截用户（例如 Siri 冷启动），
    /// 因为试用已过期但买断过的用户，此时还会被误判为 trialEnded。
    @Published private(set) var hasLoadedEntitlements = false
    @Published private(set) var isBusy = false
    /// 买断价格，取自 App Store 的本地化价格字符串（如 "$2.99"）；产品没加载到时为 nil。
    @Published private(set) var unlockPrice: String?
    @Published var errorMessage: String?

    private var unlockProduct: Product?
    private var ownsUnlock = false
    private var updatesTask: Task<Void, Never>?

    init() {
        // 钥匙串是同步读的，启动瞬间就能算出试用状态，试用用户不用等 App Store。
        access = TrialPolicy.access(ownsUnlock: false,
                                    trialStartedAt: TrialClock.trialStart(),
                                    now: TrialClock.effectiveNow())

        // 监听购买/退款/家庭共享等在 App 外发生的交易变化。
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                }
                await self?.refresh()
            }
        }
        Task { [weak self] in
            await self?.refresh()
            await self?.loadProducts()
        }
    }

    func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.unlockProductID])
            if let product = products.first(where: { $0.id == Self.unlockProductID }) {
                unlockProduct = product
                unlockPrice = product.displayPrice
            }
        } catch {
            // 加载失败不打扰用户；真正点按钮时再提示。
        }
    }

    /// 从本机权益与钥匙串重新计算资格。App 回到前台时也应调用，以便试用到期后及时生效。
    func refresh() async {
        var owns = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            if transaction.productID == Self.unlockProductID {
                owns = true
            }
        }
        ownsUnlock = owns
        access = TrialPolicy.access(ownsUnlock: owns,
                                    trialStartedAt: TrialClock.trialStart(),
                                    now: TrialClock.effectiveNow())
        hasLoadedEntitlements = true
    }

    func unlock() async {
        // 启动时可能因网络没加载到产品，点按钮时再试一次。
        if unlockProduct == nil { await loadProducts() }
        guard let product = unlockProduct else {
            errorMessage = "The App Store isn't available right now. Please try again in a moment."
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                } else {
                    errorMessage = "The purchase couldn't be verified."
                }
                await refresh()
            case .pending:
                errorMessage = "Your purchase is waiting for approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func restore() async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync()
        } catch {
            errorMessage = "Couldn't restore purchases. Please check your connection and try again."
            return
        }
        await refresh()
        if !ownsUnlock {
            errorMessage = "No MarkLap Pro purchase was found for this Apple ID."
        }
    }
}

/// 试用相关的两个时间点，存在钥匙串里。
/// 钥匙串项在删除 App 后通常仍保留，所以删了重装不会重新开始试用；换新设备会重新计算（可接受）。
enum TrialClock {
    private static let service = "com.bluebay33.volumestopwatch.trial"
    private static let startAccount = "trialStart"
    private static let lastSeenAccount = "lastSeen"

    /// 试用起点：首次调用时记下当前时间，之后一直沿用（见 `TrialPolicy.resolveTrialStart`）。
    static func trialStart() -> Date {
        let stored = readDate(startAccount)
        let start = TrialPolicy.resolveTrialStart(stored: stored, deviceNow: Date())
        if stored != start { writeDate(start, account: startAccount) }
        return start
    }

    /// 修正后的"现在"：设备时间与曾见过最晚时间取较晚者，并更新记录。
    static func effectiveNow() -> Date {
        let lastSeen = readDate(lastSeenAccount)
        let now = TrialPolicy.effectiveNow(deviceNow: Date(), lastSeen: lastSeen)
        if lastSeen != now { writeDate(now, account: lastSeenAccount) }
        return now
    }

    private static func readDate(_ account: String) -> Date? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let text = String(data: data, encoding: .utf8),
              let seconds = TimeInterval(text) else { return nil }
        return Date(timeIntervalSince1970: seconds)
    }

    private static func writeDate(_ date: Date, account: String) {
        let data = Data(String(date.timeIntervalSince1970).utf8)
        let match: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let update: [String: Any] = [kSecValueData as String: data]
        if SecItemUpdate(match as CFDictionary, update as CFDictionary) == errSecItemNotFound {
            var add = match
            add[kSecValueData as String] = data
            // 解锁过一次后即可读取；不随 iCloud 同步（换设备重新试用是可接受的设计取舍）。
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(add as CFDictionary, nil)
        }
    }
}
