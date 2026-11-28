import SwiftUI
import UIKit

// MARK: - Native UIKit Share Sheet Wrapper

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Brand Logo & Sync Header Pill

struct RentBookHeaderToolbar: ToolbarContent {
    @Environment(SyncCoordinator.self) private var sync
    let onTapAccount: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [RentBookTheme.primaryBlue, RentBookTheme.indigoAccent],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 28, height: 28)
                    Text("₹")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                }
                Text("RentBook")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(RentBookTheme.darkBlue)
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: onTapAccount) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(sync.auth.isSignedIn ? RentBookTheme.paidGreenText : syncDotColor)
                        .frame(width: 8, height: 8)
                    Text(sync.auth.isSignedIn ? "Gmail Sync" : "Backup")
                        .font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(RentBookTheme.softBlueTint)
                .foregroundStyle(RentBookTheme.darkBlue)
                .clipShape(Capsule())
            }
        }
    }

    private var syncDotColor: Color {
        switch sync.syncState {
        case .syncing: return RentBookTheme.primaryBlue
        case .synced: return RentBookTheme.paidGreenText
        case .error: return RentBookTheme.unpaidRedText
        case .localOnly: return .gray
        }
    }
}

// MARK: - Reusable Cards & Status Pills

struct KPIStatCard: View {
    let icon: String
    let value: String
    let label: String
    var valueColor: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(RentBookTheme.softBlueTint)
                    .frame(width: 30, height: 30)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(RentBookTheme.primaryBlue)
            }
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct StatusPill: View {
    let text: String
    let style: PillStyle

    enum PillStyle {
        case green, red, amber, blue, neutral
    }

    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(bgColor)
            .foregroundStyle(fgColor)
            .clipShape(Capsule())
    }

    private var bgColor: Color {
        switch style {
        case .green: return RentBookTheme.paidGreenBg
        case .red: return RentBookTheme.unpaidRedBg
        case .amber: return RentBookTheme.partialAmberBg
        case .blue: return RentBookTheme.softBlueTint
        case .neutral: return Color(UIColor.tertiarySystemFill)
        }
    }

    private var fgColor: Color {
        switch style {
        case .green: return RentBookTheme.paidGreenText
        case .red: return RentBookTheme.unpaidRedText
        case .amber: return RentBookTheme.partialAmberText
        case .blue: return RentBookTheme.darkBlue
        case .neutral: return .secondary
        }
    }
}

struct TenantAvatarView: View {
    let name: String
    let photoData: Data?
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let data = photoData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Text(RBFormat.initials(name))
                    .font(.system(size: size * 0.34, weight: .bold, design: .rounded))
                    .foregroundStyle(RentBookTheme.darkBlue)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RentBookTheme.softBlueTint)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}
