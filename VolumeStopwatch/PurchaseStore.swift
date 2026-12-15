import Foundation
import StoreKit

/// StoreKit 2：15 天试用（$0 非消耗型内购）+ 一次性买断（非消耗型内购）。
/// 注意本文件不 import SwiftUI——SwiftUI 也有一个 `Transaction` 类型，同时导入会重名。
@MainActor
final class PurchaseStore: ObservableObject {
    /// 必须与 App Store Connect 里建的内购产品 ID 完全一致。
    static let trialProductID = "com.bluebay33.volumestopwatch.trial15"
    static let unlockProductID = "com.bluebay33.volumestopwatch.unlock"

    @Published private(set) var access: ProAccess = .trialAvailable
    /// 第一次读完本机权益前为 false；在此之前不要据 `access` 拦截用户（例如 Siri 冷启动）。
    @Published private(set) var hasLoadedEntitlements = false
    @Published private(set) var isBusy = false
    /// 买断价格，取自 App Store 的本地化价格字符串（如 "$2.99"）；产品没加载到时为 nil。
    @Published private(set) var unlockPrice: String?
    @Published var errorMessage: String?

    private var trialProduct: Product?
    private var unlockProduct: Product?
    private var updatesTask: Task<Void, Never>?
    private let lastSeenKey = "trialLastSeenDate"

    init() {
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
            await self?.loadProducts()
            await self?.refresh()
        }
    }

    func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.trialProductID, Self.unlockProductID])
            for product in products {
                switch product.id {
                case Self.trialProductID: trialProduct = product
                case Self.unlockProductID:
                    unlockProduct = product
                    unlockPrice = product.displayPrice
                default: break
                }
            }
        } catch {
            // 加载失败不打扰用户；真正点按钮时再提示。
        }
    }

    /// 从本机权益重新计算资格。App 回到前台时也应调用，以便试用到期后及时生效。
    func refresh() async {
        var ownsUnlock = false
        var trialStartedAt: Date?

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            switch transaction.productID {
            case Self.unlockProductID:
                ownsUnlock = true
            case Self.trialProductID:
                trialStartedAt = transaction.originalPurchaseDate
            default:
                break
            }
        }

        access = TrialPolicy.access(ownsUnlock: ownsUnlock, trialStartedAt: trialStartedAt, now: effectiveNow())
        hasLoadedEntitlements = true
    }

    func startTrial() async {
        await purchase(productID: Self.trialProductID)
    }

    func unlock() async {
        await purchase(productID: Self.unlockProductID)
    }

    private func cachedProduct(for id: String) -> Product? {
        id == Self.trialProductID ? trialProduct : unlockProduct
    }

    func restore() async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync()
        } catch {
            errorMessage = "Couldn't restore purchases. Please check your connection and try again."
        }
        await refresh()
        // 试用中的人点恢复，只是没找到买断，不必提示。
        if errorMessage == nil, !access.includesPro {
            errorMessage = "No MarkLap Pro purchase was found for this Apple ID."
        }
    }

    private func purchase(productID: String) async {
        // 启动时可能因网络没加载到产品，点按钮时再试一次。
        if cachedProduct(for: productID) == nil { await loadProducts() }
        guard let product = cachedProduct(for: productID) else {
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

    /// 修正后的"现在"：设备时间与曾见过最晚时间取较晚者，并更新记录。
    private func effectiveNow() -> Date {
        let defaults = UserDefaults.standard
        let lastSeen = defaults.object(forKey: lastSeenKey) as? Date
        let now = TrialPolicy.effectiveNow(deviceNow: Date(), lastSeen: lastSeen)
        defaults.set(now, forKey: lastSeenKey)
        return now
    }
}
