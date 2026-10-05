import SwiftUI
import StoreKit

struct PhotoshopProView: View {
    @ObservedObject var storeManager: StoreManager

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Label("PHOTOSHOP · PRO", systemImage: "lock.fill")
                .font(.caption.monospaced().bold())
                .foregroundStyle(.cyan)
            Text("Unlock Photoshop Pro")
                .font(.largeTitle.bold())
                .foregroundStyle(.white)
            Text("Master Photoshop with the complete shortcut library.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 12) {
                feature("Complete Photoshop shortcut library")
                feature("Mac & Windows shortcuts")
                feature("All Photoshop categories")
                feature("Photoshop Practice mode")
                feature("Search every shortcut")
            }
            Text("One-time purchase. No subscription.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            if !storeManager.hasCheckedPurchases {
                ProgressView("Checking purchases…")
            } else if storeManager.isLoadingProduct {
                ProgressView("Loading price…")
            } else if let product = storeManager.product {
                Button {
                    Task { await storeManager.purchase() }
                } label: {
                    HStack {
                        if storeManager.isPurchasing { ProgressView().tint(.black) }
                        Text("Unlock Photoshop Pro — \(product.displayPrice)")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 14))
                .disabled(storeManager.isBusy)
            } else {
                Button("Try Again") {
                    Task { await storeManager.loadProduct() }
                }
                .buttonStyle(.bordered)
                .disabled(storeManager.isBusy)
            }

            Button {
                Task { await storeManager.restorePurchases() }
            } label: {
                HStack {
                    if storeManager.isRestoring { ProgressView() }
                    Text("Restore Purchases")
                }
                .frame(maxWidth: .infinity)
            }
            .disabled(storeManager.isBusy || !storeManager.hasCheckedPurchases)

            if let message = storeManager.statusMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(message)
            }
        }
        .padding(24)
        .frame(maxWidth: 560, alignment: .leading)
        .background(Color.cardBackground, in: .rect(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).stroke(.cyan.opacity(0.2)) }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .tint(.cyan)
    }

    private func feature(_ title: String) -> some View {
        Label(title, systemImage: "checkmark.circle.fill")
            .font(.subheadline)
            .foregroundStyle(.white)
            .symbolRenderingMode(.palette)
            .foregroundStyle(.cyan, .white)
    }
}
