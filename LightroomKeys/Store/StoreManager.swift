import Combine
import StoreKit

@MainActor
final class StoreManager: ObservableObject {
    // Set this to the exact non-consumable Product ID in App Store Connect.
    static let photoshopProductID = "com.mattpinner.LightroomKeys"

    @Published private(set) var photoshopUnlocked = false
    @Published private(set) var hasCheckedPurchases = false
    @Published private(set) var product: Product?
    @Published private(set) var isLoadingProduct = false
    @Published private(set) var isPurchasing = false
    @Published private(set) var isRestoring = false
    @Published private(set) var statusMessage: String?

    private var updatesTask: Task<Void, Never>?
    private var hasStarted = false
    var isBusy: Bool { isPurchasing || isRestoring }

    deinit { updatesTask?.cancel() }

    func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        // Subscribe before checking ownership so transactions cannot be missed.
        updatesTask = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                guard !Task.isCancelled else { break }
                guard let self else { break }
                guard case .verified(let transaction) = result,
                      transaction.productID == Self.photoshopProductID else { continue }
                await self.checkPurchases()
                await transaction.finish()
            }
        }
        await checkPurchases()
        await loadProduct()
    }

    func checkPurchases() async {
        var unlocked = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.photoshopProductID,
               transaction.productType == .nonConsumable,
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        // Reset to false when ownership has been refunded or revoked.
        photoshopUnlocked = unlocked
        hasCheckedPurchases = true
    }

    func loadProduct() async {
        guard !isLoadingProduct else { return }
        isLoadingProduct = true
        defer { isLoadingProduct = false }
        do {
            let products = try await Product.products(for: [Self.photoshopProductID])
            product = products.first { $0.id == Self.photoshopProductID && $0.type == .nonConsumable }
            statusMessage = product == nil
                ? "Photoshop Pro is currently unavailable. Please try again later."
                : nil
        } catch {
            statusMessage = "Couldn’t load Photoshop Pro. Please check your connection and try again."
        }
    }

    func purchase() async {
        guard !isBusy, !photoshopUnlocked, let product else { return }
        isPurchasing = true
        statusMessage = nil
        defer { isPurchasing = false }
        do {
            switch try await product.purchase() {
            case .success(let result):
                guard case .verified(let transaction) = result,
                      transaction.productID == Self.photoshopProductID,
                      transaction.productType == .nonConsumable else {
                    statusMessage = "Apple couldn’t verify this purchase. Please try Restore Purchases."
                    return
                }
                await checkPurchases()
                await transaction.finish()
            case .pending:
                statusMessage = "Your purchase is awaiting approval. Photoshop will unlock once Apple confirms it."
            case .userCancelled:
                break
            @unknown default:
                statusMessage = "The purchase couldn’t be completed. Please try again."
            }
        } catch {
            statusMessage = "The purchase couldn’t be completed. Please check your connection and try again."
        }
    }

    func restorePurchases() async {
        guard !isBusy else { return }
        isRestoring = true
        statusMessage = nil
        defer { isRestoring = false }
        do {
            // Only sync after an explicit Restore action; Apple may request sign-in.
            try await AppStore.sync()
            await checkPurchases()
            statusMessage = photoshopUnlocked
                ? "Photoshop Pro has been restored."
                : "No Photoshop Pro purchase was found for your Apple Account."
        } catch {
            statusMessage = "Couldn’t restore purchases. Please check your connection and try again."
        }
    }
}
