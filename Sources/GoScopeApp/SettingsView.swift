import SwiftUI
import GoScopeCore

enum SettingsTab: Hashable {
    case connection
    case general
    case data
    case about
}

@MainActor
@Observable
final class SettingsNavigation {
    var tab: SettingsTab = .connection
}

struct SettingsView: View {
    let store: GoScopeStore
    @Bindable var navigation: SettingsNavigation

    @State private var keyDraft = ""
    @State private var showDeleteConfirmation = false
    @FocusState private var keyFieldFocused: Bool

    var body: some View {
        TabView(selection: $navigation.tab) {
            connectionPane
                .tabItem { Label("Connection", systemImage: "key") }
                .tag(SettingsTab.connection)

            generalPane
                .tabItem { Label("General", systemImage: "gearshape") }
                .tag(SettingsTab.general)

            dataPane
                .tabItem { Label("Data", systemImage: "externaldrive") }
                .tag(SettingsTab.data)

            aboutPane
                .tabItem { Label("About", systemImage: "info.circle") }
                .tag(SettingsTab.about)
        }
        .frame(width: 580, height: 540)
        .onAppear {
            if store.isKeyEntryOpen {
                focusKeyField()
            }
        }
        .onChange(of: store.isKeyEntryOpen) { _, isOpen in
            if isOpen {
                focusKeyField()
            }
        }
        .alert(deleteTitle, isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task { await store.signOutAndDelete() }
            }
        } message: {
            Text("The key and history are removed from this Mac. Your OpenCode account and preferences are unchanged. This can’t be undone.")
        }
    }

    // MARK: Connection

    private var connectionPane: some View {
        VStack(alignment: .leading, spacing: Spacing.frame) {
            paneHeader(
                "Connection",
                subtitle: "Read-only access to your OpenCode Go allowance."
            )

            VStack(alignment: .leading, spacing: Spacing.inset) {
                statusRow

                if store.isKeyEntryOpen {
                    keyEntry
                } else if let note = stateNote {
                    Text(note)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(Spacing.inset)
            .background(Palette.inset, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))

            Link(destination: AppIdentity.consoleURL) {
                HStack(spacing: Spacing.micro) {
                    Image(systemName: "key")
                    Text("Create a Read only key in the OpenCode Console")
                    Image(systemName: "arrow.up.right")
                }
                .font(.gsBody)
                .foregroundStyle(Palette.link)
            }

            Text("GoScope uses the key only to read your allowance. It never changes your plan, sends inference requests, or sees your prompts.")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(Spacing.frame)
    }

    private var statusRow: some View {
        HStack(alignment: .center, spacing: Spacing.base) {
            statusIndicator

            VStack(alignment: .leading, spacing: Spacing.micro) {
                Text(statusName)
                    .font(.gsTitle)
                    .foregroundStyle(Palette.ink)
                Text(statusMeta)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }

            Spacer()

            if !store.isKeyEntryOpen && !isChecking {
                statusActions
            }
        }
    }

    private var isChecking: Bool {
        store.isValidatingKey || store.isRefreshing || store.connection == .checking
    }

    @ViewBuilder
    private var statusIndicator: some View {
        if isChecking {
            ProgressView()
                .controlSize(.small)
                .frame(width: 10, height: 10)
        } else {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
        }
    }

    private var statusName: String {
        if isChecking {
            return "Checking…"
        }
        switch store.connection {
        case .notConnected: return "Not connected"
        case .checking: return "Checking…"
        case .connected: return "Connected"
        case .rejected: return "Key rejected"
        case .noUsageAccess: return "Can’t read Go usage"
        case .offline: return "Offline"
        }
    }

    private var statusMeta: String {
        if isChecking {
            if let lastCheckAt = store.lastCheckAt {
                return "Trying OpenCode Go · \(Formatting.lastChecked(lastCheckAt))"
            }
            return "Trying OpenCode Go"
        }

        let ending = store.keyEndingText
        let checked = Formatting.lastChecked(store.lastCheckAt)

        switch store.connection {
        case .notConnected:
            return "Add a read-only key to see your allowance."
        case .checking:
            return "Trying OpenCode Go"
        case .connected:
            return [ending, checked].compactMap { $0 }.joined(separator: " · ")
        case .rejected:
            return [ending, checked, "OpenCode Go didn’t accept it"].compactMap { $0 }.joined(separator: " · ")
        case .noUsageAccess:
            return [ending, checked, "Valid, but no usage access"].compactMap { $0 }.joined(separator: " · ")
        case .offline:
            return [ending, checked, "Showing the last reading"].compactMap { $0 }.joined(separator: " · ")
        }
    }

    private var statusColor: Color {
        switch store.connection {
        case .notConnected, .checking: Palette.inkTertiary
        case .connected: Palette.green
        case .rejected: Palette.red
        case .noUsageAccess: Palette.amber
        case .offline: Palette.grey
        }
    }

    @ViewBuilder
    private var statusActions: some View {
        switch store.connection {
        case .notConnected:
            PrimaryActionButton(title: "Add Key") {
                store.beginKeyEntry()
            }
            .accessibilityIdentifier("add-key")
        case .checking:
            EmptyView()
        case .connected, .rejected:
            Button("Replace Key…") {
                store.beginKeyEntry()
            }
            .controlSize(.small)
            .accessibilityIdentifier("replace-key")
        case .noUsageAccess:
            HStack(spacing: Spacing.tight) {
                Button("Replace Key…") {
                    store.beginKeyEntry()
                }
                .controlSize(.small)
                .accessibilityIdentifier("replace-key")
                Link("Open Console", destination: AppIdentity.consoleURL)
                    .font(.gsBody)
            }
        case .offline:
            Button("Try Again") {
                Task { await store.checkAgain() }
            }
            .controlSize(.small)
            .accessibilityIdentifier("try-again")
        }
    }

    private var stateNote: String? {
        switch store.connection {
        case .notConnected:
            return "GoScope never sees your prompts or sends requests to a model."
        case .rejected:
            return "The key is still on this Mac. Add a new read-only key to reconnect. Your history is kept."
        case .noUsageAccess:
            return "This key is valid, but it lacks Go usage access. Use a key with usage access, or check the key’s permissions in the OpenCode Console."
        case .offline:
            return "GoScope couldn’t reach OpenCode Go. Last check time is kept, and history stays readable."
        case .checking:
            return nil
        case .connected:
            return nil
        }
    }

    private var keyEntry: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            Text(store.keySuffix == nil ? "Read-only key" : "New read-only key")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)

            HStack(spacing: Spacing.tight) {
                SecureField("Paste your read-only key", text: $keyDraft)
                    .textFieldStyle(.roundedBorder)
                    .font(.gsBody)
                    .focused($keyFieldFocused)
                    .onSubmit(submitKey)
                    .disabled(store.isValidatingKey)
                    .accessibilityIdentifier("key-field")

                Button(action: submitKey) {
                    if store.isValidatingKey {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Text("Add")
                    }
                }
                .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.isValidatingKey)
                .controlSize(.small)
                .accessibilityIdentifier("submit-key")

                Button("Cancel") {
                    keyDraft = ""
                    store.cancelKeyEntry()
                }
                .controlSize(.small)
                .disabled(store.isValidatingKey)
                .accessibilityIdentifier("cancel-key")
            }

            if let message = store.keyValidationMessage {
                Text(message)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.red)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Use a Read only key. GoScope never shows it again.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }
        }
    }

    private func focusKeyField() {
        Task { @MainActor in
            keyFieldFocused = true
        }
    }

    private func submitKey() {
        let key = keyDraft
        Task { @MainActor in
            let stored = await store.addKey(key)
            if stored {
                keyDraft = ""
            }
        }
    }

    // MARK: General

    private var generalPane: some View {
        VStack(alignment: .leading, spacing: Spacing.frame) {
            paneHeader("General", subtitle: "How often GoScope checks, and how it looks.")

            VStack(spacing: Spacing.none) {
                settingRow(
                    name: "Allowance",
                    note: "The live meter.",
                    value: "about every 5 minutes"
                )
                Divider().overlay(Palette.separator)
                HStack {
                    VStack(alignment: .leading, spacing: Spacing.gap) {
                        Text("Refresh now")
                            .font(.gsBody)
                        Text("Check the meter immediately.")
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                    Spacer()
                    Button("Refresh Now") {
                        Task { await store.checkAgain() }
                    }
                    .controlSize(.small)
                }
                .padding(.vertical, Spacing.base)
            }
            .padding(.horizontal, Spacing.inset)
            .background(Palette.inset, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))

            VStack(alignment: .leading, spacing: Spacing.tight) {
                Text("Appearance")
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
                Picker("Appearance", selection: Binding(
                    get: { store.appearance },
                    set: { store.setAppearance($0) }
                )) {
                    ForEach(AppearancePreference.allCases, id: \.self) { appearance in
                        Text(appearance.label).tag(appearance)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Text("The menu bar icon always follows the system appearance.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }

            Spacer()
        }
        .padding(Spacing.frame)
    }

    private func settingRow(name: String, note: String, value: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: Spacing.gap) {
                Text(name)
                    .font(.gsBody)
                Text(note)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }
            Spacer()
            Text(value)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
        }
        .padding(.vertical, Spacing.base)
    }

    // MARK: Data

    private var dataPane: some View {
        VStack(alignment: .leading, spacing: Spacing.frame) {
            paneHeader("Data", subtitle: "What stays on this Mac.")

            VStack(spacing: Spacing.none) {
                settingRow(
                    name: "Retention",
                    note: "Meter readings older than this are pruned.",
                    value: "30 days"
                )
                Divider().overlay(Palette.separator)
                settingRow(
                    name: "Storage",
                    note: "The key is in the macOS Keychain; readings are in GoScope’s sandbox.",
                    value: "This Mac only"
                )
                Divider().overlay(Palette.separator)
                settingRow(
                    name: "Usage history",
                    note: "Daily requests, tokens, and list prices.",
                    value: "Not connected yet"
                )
            }
            .padding(.horizontal, Spacing.inset)
            .background(Palette.inset, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))

            VStack(alignment: .leading, spacing: Spacing.micro) {
                Button(deleteButtonTitle) {
                    showDeleteConfirmation = true
                }
                .buttonStyle(.plain)
                .font(.gsBody)
                .foregroundStyle(Palette.red)

                Text(store.keySuffix == nil
                     ? "Removes all local history from this Mac. No key is stored."
                     : "Removes the key and all history from this Mac.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }

            Spacer()
        }
        .padding(Spacing.frame)
    }

    private var deleteTitle: String {
        store.keySuffix == nil ? "Delete all local data?" : "Sign out and delete local data?"
    }

    private var deleteButtonTitle: String {
        store.keySuffix == nil ? "Delete All Local Data…" : "Sign Out and Delete Local Data…"
    }

    // MARK: About

    private var aboutPane: some View {
        VStack(alignment: .leading, spacing: Spacing.frame) {
            paneHeader("About", subtitle: "Read-only by design.")

            VStack(alignment: .leading, spacing: Spacing.tight) {
                Text("GoScope")
                    .font(.gsHeadline)
                Text("Version \(AppIdentity.version) (\(AppIdentity.build))")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }

            VStack(alignment: .leading, spacing: Spacing.tight) {
                aboutLine("Read-only key", "GoScope can read your allowance, never change your plan.")
                aboutLine("No inference", "GoScope never sends prompts or test requests.")
                aboutLine("Local first", "Meter readings stay in GoScope’s sandbox and are pruned after 30 days.")
                aboutLine("No telemetry", "No analytics, crash reporting, or update checks.")
            }

            Link("GoScope documentation", destination: AppIdentity.documentationURL)
                .font(.gsBody)
                .foregroundStyle(Palette.link)

            Spacer()
        }
        .padding(Spacing.frame)
    }

    private func aboutLine(_ name: String, _ note: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.tight) {
            Text(name)
                .font(.gsMicro)
                .foregroundStyle(Palette.ink)
                .frame(width: 100, alignment: .leading)
            Text(note)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Shared

    private func paneHeader(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            Text(title)
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)
            Text(subtitle)
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
        }
    }
}
