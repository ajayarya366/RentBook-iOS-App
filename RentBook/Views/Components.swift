import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct RentBookHeaderToolbar: ToolbarContent {
    @Environment(SyncCoordinator.self) private var sync
    let onTapSync: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [RentBookTheme.heroStart, RentBookTheme.heroEnd],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 28, height: 28)
                    Text("₹")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
                Text("RentBook")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(RentBookTheme.primaryEmerald)
            }
        }

        ToolbarItem(placement: .topBarTrailing) {
            Button(action: onTapSync) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(syncDotColor)
                        .frame(width: 7, height: 7)
                    Text(syncLabel)
                        .font(.caption.weight(.semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(RentBookTheme.secondaryMint.opacity(0.7))
                .foregroundStyle(RentBookTheme.secondaryInk)
                .clipShape(Capsule())
            }
        }
    }

    private var syncLabel: String {
        switch sync.syncState {
        case .synced: return "Synced"
        case .syncing: return "Syncing"
        case .error: return "Retry Sync"
        case .localOnly: return "Backup"
        }
    }

    private var syncDotColor: Color {
        switch sync.syncState {
        case .synced: return RentBookTheme.successGreen
        case .syncing: return RentBookTheme.primaryEmerald
        case .error: return RentBookTheme.destructiveRed
        case .localOnly: return RentBookTheme.accentAmber
        }
    }
}

struct TenantAvatarView: View {
    let name: String
    let photoData: Data?
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let photoData, let uiImg = UIImage(data: photoData) {
                Image(uiImage: uiImg)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [RentBookTheme.secondaryMint, RentBookTheme.softBlue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(Circle().stroke(RentBookTheme.softBlueBorder, lineWidth: 1))
                    Text(RBFormat.initials(name))
                        .font(.system(size: size * 0.36, weight: .bold, design: .rounded))
                        .foregroundStyle(RentBookTheme.secondaryInk)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

struct KPIStatCard: View {
    let title: String
    let value: String
    var valueColor: Color = RentBookTheme.ink
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(RentBookTheme.mutedInk)
            Text(value)
                .font(.title3.weight(.bold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(RentBookTheme.mutedInk)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(RentBookTheme.borderWarm, lineWidth: 1)
        )
        .shadow(color: RentBookTheme.primaryEmerald.opacity(0.06), radius: 8, y: 3)
    }
}

struct StatusPill: View {
    enum PillStyle {
        case green, red, amber, emerald, neutral
        static var blue: PillStyle { .emerald }
    }

    let text: String
    let style: PillStyle
    var onDarkHero: Bool = false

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
        if onDarkHero {
            return .white.opacity(0.94)
        }
        switch style {
        case .green: return RentBookTheme.paidGreenBg
        case .red: return RentBookTheme.unpaidRedBg
        case .amber: return RentBookTheme.partialAmberBg
        case .emerald: return RentBookTheme.secondaryMint
        case .neutral: return RentBookTheme.mutedBg
        }
    }

    private var fgColor: Color {
        switch style {
        case .green: return RentBookTheme.paidGreenText
        case .red: return RentBookTheme.unpaidRedText
        case .amber: return RentBookTheme.partialAmberText
        case .emerald: return RentBookTheme.secondaryInk
        case .neutral: return RentBookTheme.mutedInk
        }
    }
}

struct BuildingSelectionBar: View {
    let buildings: [RBBuilding]
    @Binding var selectedBuildingID: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Building")
                .font(.caption.weight(.semibold))
                .foregroundStyle(RentBookTheme.mutedInk)

            Menu {
                if buildings.isEmpty {
                    Text("No buildings added yet")
                } else {
                    ForEach(buildings) { b in
                        Button {
                            selectedBuildingID = b.id
                        } label: {
                            HStack {
                                Text(b.name)
                                if selectedBuildingID == b.id {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Image(systemName: "building.2")
                        .foregroundStyle(RentBookTheme.primaryEmerald)
                    Text(currentLabel)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selectedBuilding == nil ? RentBookTheme.mutedInk : RentBookTheme.ink)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(RentBookTheme.mutedInk)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(RentBookTheme.cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                )
            }
        }
    }

    private var selectedBuilding: RBBuilding? {
        buildings.first(where: { $0.id == selectedBuildingID })
    }

    private var currentLabel: String {
        if let b = selectedBuilding {
            return b.name
        }
        return buildings.isEmpty ? "Add a building first" : "Select building"
    }
}

struct EmptyPromptCard: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(RentBookTheme.mutedInk)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(RentBookTheme.ink)
            Text(message)
                .font(.caption)
                .foregroundStyle(RentBookTheme.mutedInk)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 18)
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
                .foregroundStyle(RentBookTheme.borderWarm)
        )
    }
}

struct PhotoViewerItem: Identifiable {
    let id = UUID()
    let image: UIImage
    let title: String
}

struct PhotoViewerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let item: PhotoViewerItem

    @State private var zoomed = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                GeometryReader { geo in
                    ScrollView([.horizontal, .vertical], showsIndicators: false) {
                        Image(uiImage: item.image)
                            .resizable()
                            .scaledToFit()
                            .frame(
                                width: zoomed ? geo.size.width * 1.85 : geo.size.width,
                                height: zoomed ? geo.size.height * 1.85 : geo.size.height
                            )
                            .onTapGesture {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    zoomed.toggle()
                                }
                            }
                    }
                }
                VStack {
                    Spacer()
                    Text("Tap photo to \(zoomed ? "fit" : "zoom")")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.72))
                        .padding(.bottom, 16)
                }
                .allowsHitTesting(false)
            }
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(.white)
                }
            }
        }
    }
}
