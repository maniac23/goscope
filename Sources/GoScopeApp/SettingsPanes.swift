import AppKit
import Combine
import SwiftUI
import GoScopeCore

// MARK: - Connection

struct ConnectionSettingsPane: View {
    let store: GoScopeStore

    @State private var keyDraft = ""
    @FocusState private var keyFieldFocused: Bool

    var body: some View {
        Form {
            Section {
                statusRow

                if store.isKeyEntryOpen {
                    keyEntry
                } else if let note = stateNote {
                    Text(note)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text("Connection")
            } footer: {
                Text("Read-only access to your OpenCode Go allowance.")
            }

            Section {
                Link(destination: AppIdentity.consoleURL) {
                    HStack(spacing: Spacing.micro) {
                        Image(systemName: "key")
                        Text("Create a Read only key in the OpenCode Console")
                        Image(systemName: "arrow.up.right")
                    }
                    .font(.gsBody)
                    .foregroundStyle(Palette.link)
                }
            } footer: {
                Text("GoScope uses the key only to read your allowance. It never changes your plan, sends inference requests, or sees your prompts.")
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 8, for: .scrollContent)
        .onAppear(perform: focusKeyFieldIfNeeded)
        .onChange(of: store.isKeyEntryOpen) { _, isOpen in
            if isOpen {
                focusKeyField()
            }
        }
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

            Spacer(minLength: Spacing.base)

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
        case .notConnected: return store.keyReadFailed ? "Key unavailable" : "Not connected"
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
            return store.keyReadFailed
                ? "Couldn’t read the key from the Keychain."
                : "Add a read-only key to see your allowance."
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
        case .notConnected: store.keyReadFailed ? Palette.amber : Palette.inkTertiary
        case .checking: Palette.inkTertiary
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
            if store.keyReadFailed {
                HStack(spacing: Spacing.tight) {
                    PrimaryActionButton(title: "Try Again") {
                        Task { await store.start() }
                    }
                    .accessibilityIdentifier("try-again")

                    Button("Replace Key…") {
                        store.beginKeyEntry()
                    }
                    .controlSize(.small)
                    .accessibilityIdentifier("replace-key")
                }
            } else {
                PrimaryActionButton(title: "Add Key") {
                    store.beginKeyEntry()
                }
                .accessibilityIdentifier("add-key")
            }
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
            return store.keyReadFailed
                ? "The key is still in the Keychain. Try again, or remove it from Data."
                : "GoScope never sees your prompts or sends requests to a model."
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

    private func focusKeyFieldIfNeeded() {
        guard store.isKeyEntryOpen else { return }
        focusKeyField()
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
}

// MARK: - General

struct GeneralSettingsPane: View {
    let store: GoScopeStore

    var body: some View {
        Form {
            Section {
                ForEach(SettingsRefreshTarget.allCases) { target in
                    LabeledContent {
                        Text(target.cadence)
                            .font(.gsBody)
                            .foregroundStyle(Palette.inkSecondary)
                    } label: {
                        VStack(alignment: .leading, spacing: Spacing.gap) {
                            Text(target.name)
                                .font(.gsBody)
                            Text(target.detail)
                                .font(.gsLabel)
                                .foregroundStyle(Palette.inkSecondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("settings-target-\(target.rawValue)")
                }

                HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                    VStack(alignment: .leading, spacing: Spacing.gap) {
                        Text("Refresh now")
                            .font(.gsBody)
                        Text("Check the meter and history now.")
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                    }

                    Spacer(minLength: Spacing.base)

                    Button("Refresh Now") {
                        Task { await store.refreshAll() }
                    }
                    .controlSize(.small)
                    .disabled(store.isRefreshingAll)
                    .accessibilityLabel("Refresh allowance and usage history now")
                    .accessibilityIdentifier("settings-refresh-now")
                }
            } header: {
                Text("Checking")
            } footer: {
                Text(SettingsPresentation.refreshTargetsNote)
            }

            Section {
                Picker("Appearance", selection: Binding(
                    get: { store.appearance },
                    set: { store.setAppearance($0) }
                )) {
                    ForEach(AppearancePreference.allCases, id: \.self) { appearance in
                        Text(appearance.label)
                            .tag(appearance)
                            .accessibilityLabel(appearance.label)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("Appearance")
                .accessibilityIdentifier("settings-appearance")
            } header: {
                Text("Appearance")
            } footer: {
                Text("The status item always follows the system appearance.")
            }

            Section {
                Toggle(isOn: launchAtLoginBinding) {
                    VStack(alignment: .leading, spacing: Spacing.gap) {
                        Text(LoginItemPresentation.title)
                            .font(.gsBody)
                        Text(LoginItemPresentation.detail)
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                }
                .toggleStyle(.switch)
                .disabled(!store.launchAtLogin.isToggleEnabled)
                .accessibilityIdentifier("settings-launch-at-login")

                if let note = store.launchAtLogin.note {
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                        Text(note)
                            .font(.gsLabel)
                            .foregroundStyle(
                                store.launchAtLogin.showsOpenSystemSettings
                                    ? Palette.amber
                                    : Palette.inkSecondary
                            )
                            .fixedSize(horizontal: false, vertical: true)

                        Spacer(minLength: Spacing.base)

                        if store.launchAtLogin.showsOpenSystemSettings {
                            Button("Open System Settings") {
                                store.openLoginItemsSettings()
                            }
                            .controlSize(.small)
                            .accessibilityIdentifier("settings-open-login-items")
                        }
                    }
                }
            } header: {
                Text("Startup")
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 8, for: .scrollContent)
        .onAppear {
            store.refreshLaunchAtLoginStatus()
        }
        .onReceive(NotificationCenter.default.publisher(
            for: NSApplication.didBecomeActiveNotification
        )) { _ in
            store.refreshLaunchAtLoginStatus()
        }
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { store.launchAtLogin.isOn },
            set: { store.setLaunchAtLogin($0) }
        )
    }
}

// MARK: - Data

struct DataSettingsPane: View {
    let store: GoScopeStore

    @State private var showDeleteConfirmation = false

    var body: some View {
        Form {
            Section {
                dataRow(
                    name: "Usage history",
                    note: "Older readings are deleted automatically.",
                    value: SettingsPresentation.retentionValue
                )
                dataRow(
                    name: "Storage",
                    note: "Nothing is synced or uploaded.",
                    value: SettingsPresentation.storageValue
                )
                exportRow
            } header: {
                Text("On this Mac")
            } footer: {
                Text(SettingsPresentation.dataNote)
            }

            Section {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Text(deleteButtonTitle)
                        .foregroundStyle(Palette.red)
                }
                .accessibilityLabel(deleteButtonTitle)
                .accessibilityIdentifier("delete-local-data")
            } footer: {
                VStack(alignment: .leading, spacing: Spacing.micro) {
                    Text(deletion.footer)

                    if let failure = store.deletionFailure {
                        NoticeView(
                            tone: .red,
                            title: "Couldn’t remove all local data",
                            text: failure.message
                        )
                        .accessibilityIdentifier("delete-local-data-failure")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 8, for: .scrollContent)
        .alert(deleteTitle, isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
                .keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("delete-confirmation-cancel")
            Button(deletion.confirmationActionTitle, role: .destructive) {
                Task { await store.signOutAndDelete() }
            }
            .accessibilityIdentifier("delete-confirmation-confirm")
        } message: {
            Text(deletion.message)
        }
    }

    private var exportRow: some View {
        let retry = store.historyRetryControl
        return LabeledContent {
            HStack(spacing: Spacing.tight) {
                Text(store.historyStatusText ?? SettingsPresentation.historyNotFetchedValue)
                    .font(.gsBody)
                    .foregroundStyle(store.isHistoryFailure ? Palette.amber : Palette.inkSecondary)
                    .multilineTextAlignment(.trailing)

                if let retry {
                    Button(retry.title) {
                        Task { await store.runHistoryRefresh() }
                    }
                    .controlSize(.small)
                    .help(retry.help)
                    .accessibilityLabel(retry.title)
                    .accessibilityIdentifier("settings-retry-history")
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: Spacing.gap) {
                Text("Usage export")
                    .font(.gsBody)
                Text("Daily usage and model detail.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }
        }
    }

    private func dataRow(name: String, note: String, value: String) -> some View {
        LabeledContent {
            Text(value)
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
        } label: {
            VStack(alignment: .leading, spacing: Spacing.gap) {
                Text(name)
                    .font(.gsBody)
                Text(note)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var deletion: DataDeletionPresentation {
        DataDeletionPresentation(hasKey: store.hasStoredKey)
    }

    private var deleteTitle: String {
        deletion.confirmationTitle
    }

    private var deleteButtonTitle: String {
        deletion.actionTitle
    }
}

// MARK: - About

struct AboutSettingsPane: View {
    var body: some View {
        Form {
            Section {
                HStack(alignment: .center, spacing: Spacing.frame) {
                    appMark

                    VStack(alignment: .leading, spacing: Spacing.gap) {
                        Text(AppIdentity.displayName)
                            .font(.gsHeadline)
                        Text("Version \(AppIdentity.version) (\(AppIdentity.build))")
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                }
                .padding(.vertical, Spacing.micro)
            }

            Section {
                aboutRow("Local first", "Meter readings stay in GoScope’s sandbox and are pruned after \(UsageRetention.days) days.")
                aboutRow("No telemetry", "No analytics, crash reporting, or update checks.")
            } header: {
                Text("Privacy")
            } footer: {
                Text("Your key stays on this Mac. Nothing is sent anywhere except OpenCode Go.")
            }

            Section {
                aboutRow("Read-only key", "GoScope can read your allowance, never change your plan.")
                aboutRow("No inference", "GoScope never sends prompts or test requests.")
            } header: {
                Text("Read-only by design")
            }

            Section {
                Link("GoScope documentation", destination: AppIdentity.documentationURL)
                    .font(.gsBody)
                    .foregroundStyle(Palette.link)
                    .accessibilityLabel("Open the GoScope documentation")
                    .accessibilityIdentifier("settings-documentation")
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 8, for: .scrollContent)
    }

    private var appMark: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                .fill(Palette.inset)

            Image(systemName: "chart.bar.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Palette.meterFill)
                .padding(Spacing.inset)
        }
        .frame(width: 72, height: 72)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
        }
    }

    private func aboutRow(_ name: String, _ note: String) -> some View {
        LabeledContent {
            Text(note)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
        } label: {
            Text(name)
                .font(.gsMicro)
                .foregroundStyle(Palette.ink)
        }
    }
}
