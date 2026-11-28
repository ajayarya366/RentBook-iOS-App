import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class SyncCoordinator {
    enum SyncState: Equatable {
        case localOnly
        case syncing
        case synced
        case error(String)
    }

    let auth = GoogleAuthService()
    private let cloud = GoogleDriveSheetsService()

    var syncState: SyncState = .localOnly
    var statusText: String = "Saved on this iPhone"
    var linkedSpreadsheetId: String = ""
    var lastToastMessage: String?

    private var debounceTask: Task<Void, Never>?
    private var inFlight = false

    func bootstrap(context: ModelContext) async {
        _ = RentBookStoreHelper.ensureSettings(context: context)
        linkedSpreadsheetId = await cloud.savedSpreadsheetId
        let restored = await auth.restoreSessionIfPossible()
        if restored {
            await syncNow(context: context, restoreOnly: false, silent: true)
        } else {
            syncState = .localOnly
            statusText = auth.isConfiguredForOAuth ? "Tap Link Gmail to back up" : "Saved offline on iPhone"
        }
    }

    func scheduleSyncAfterLocalEdit(context: ModelContext) {
        try? context.save()
        guard auth.isSignedIn else { return }
        debounceTask?.cancel()
        debounceTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard !Task.isCancelled else { return }
            await self?.syncNow(context: context, restoreOnly: false, silent: true)
        }
    }

    func linkGmailAndSync(context: ModelContext) async {
        do {
            let (_, switchedAccount) = try await auth.signIn()
            if switchedAccount {
                await cloud.clearCachedFileIDs()
            }
            await syncNow(context: context, restoreOnly: false, silent: false)
        } catch {
            let msg = error.localizedDescription
            syncState = .error(msg)
            statusText = msg
            lastToastMessage = msg
        }
    }

    func syncNow(context: ModelContext, restoreOnly: Bool, silent: Bool = false) async {
        guard !inFlight else { return }
        inFlight = true
        defer { inFlight = false }

        syncState = .syncing
        statusText = restoreOnly ? "Restoring from Gmail Drive…" : "Backing up to Google Drive & Sheets…"

        do {
            let token = try await auth.validAccessToken()
            let local = RentBookStoreHelper.exportSnapshot(context: context)
            let result = try await cloud.sync(local: local, accessToken: token, restoreOnly: restoreOnly)

            RentBookStoreHelper.applySnapshot(result.snapshot, to: context, clearFirst: true)
            linkedSpreadsheetId = result.spreadsheetId
            syncState = .synced
            statusText = "Backed up to \(auth.userEmail)"

            if !silent {
                if restoreOnly || result.recoveredExisting {
                    lastToastMessage = "Restored data from your Personal Gmail Drive!"
                } else if result.createdNew {
                    lastToastMessage = "Created RentBook Data / RentBook Database in your Drive!"
                } else {
                    lastToastMessage = "Backed up to Personal Gmail Drive & Sheets!"
                }
            }
        } catch {
            let msg = error.localizedDescription
            syncState = .error(msg)
            statusText = msg
            if !silent { lastToastMessage = msg }
        }
    }

    func unlinkGmail() {
        debounceTask?.cancel()
        auth.signOut()
        syncState = .localOnly
        statusText = "Unlinked (data still saved on iPhone)"
        lastToastMessage = "Unlinked Personal Gmail"
    }

    func switchActiveUserSlot(to slotId: String, context: ModelContext) {
        let settings = RentBookStoreHelper.ensureSettings(context: context)
        settings.activeUserSlotId = slotId
        settings.updatedAt = RBFormat.nowMs()
        scheduleSyncAfterLocalEdit(context: context)
    }

    func activeActorLabel(context: ModelContext) -> String {
        let st = RentBookStoreHelper.ensureSettings(context: context)
        let users = RBSettingsDTO.decodeUsers(st.usersJson)
        let slot = users.first(where: { $0.id == st.activeUserSlotId }) ?? users[0]
        if auth.isSignedIn, let first = auth.userName.split(separator: " ").first {
            return "\(slot.name) (\(first))"
        }
        return slot.name
    }

    func currentSettingsDTO(context: ModelContext) -> RBSettingsDTO {
        let st = RentBookStoreHelper.ensureSettings(context: context)
        return RBSettingsDTO(
            users: RBSettingsDTO.decodeUsers(st.usersJson),
            activeUserSlotId: st.activeUserSlotId,
            landlordName: st.landlordName,
            landlordPhone: st.landlordPhone,
            upiId: st.upiId,
            receiptPrefix: st.receiptPrefix,
            nextReceiptSeq: st.nextReceiptSeq,
            defaultElecRate: st.defaultElecRate,
            updatedAt: st.updatedAt
        )
    }
}
