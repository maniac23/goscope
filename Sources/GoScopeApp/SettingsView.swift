import SwiftUI
import GoScopeCore

enum SettingsTab: String, CaseIterable, Identifiable {
    case connection
    case general
    case data
    case about

    var id: Self { self }

    var title: String {
        switch self {
        case .connection: "Connection"
        case .general: "General"
        case .data: "Data"
        case .about: "About"
        }
    }

    var systemImage: String {
        switch self {
        case .connection: "key"
        case .general: "gearshape"
        case .data: "externaldrive"
        case .about: "info.circle"
        }
    }
}

@MainActor
@Observable
final class SettingsNavigation {
    var tab: SettingsTab = .connection
}

struct SettingsView: View {
    let store: GoScopeStore
    let loginItem: LoginItemController
    @Bindable var navigation: SettingsNavigation

    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var navigationHistory: [SettingsTab] = []
    @State private var historyIndex = 0
    @State private var isHistoryNavigation = false

    private var selectedTab: Binding<SettingsTab?> {
        Binding(
            get: { navigation.tab },
            set: { tab in
                if let tab {
                    navigation.tab = tab
                }
            }
        )
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SettingsSidebarView(selectedTab: selectedTab)
                .frame(minWidth: 220, idealWidth: 220, maxWidth: 260)
                .navigationSplitViewColumnWidth(min: 220, ideal: 220, max: 260)
                .toolbar(removing: .sidebarToggle)
        } detail: {
            SettingsDetailView(tab: navigation.tab, store: store, loginItem: loginItem)
        }
        .navigationTitle("Settings")
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 620, minHeight: 460)
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button {
                    goBack()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(!canGoBack)
                .accessibilityLabel("Back")

                Button {
                    goForward()
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(!canGoForward)
                .accessibilityLabel("Forward")
            }
        }
        .onAppear {
            if navigationHistory.isEmpty {
                navigationHistory = [navigation.tab]
                historyIndex = 0
            }
        }
        .onChange(of: navigation.tab) { _, _ in
            recordNavigation()
        }
    }

    // MARK: Navigation history

    private var canGoBack: Bool {
        historyIndex > 0
    }

    private var canGoForward: Bool {
        historyIndex < navigationHistory.count - 1
    }

    private func goBack() {
        guard canGoBack else { return }
        isHistoryNavigation = true
        historyIndex -= 1
        navigation.tab = navigationHistory[historyIndex]
        DispatchQueue.main.async { isHistoryNavigation = false }
    }

    private func goForward() {
        guard canGoForward else { return }
        isHistoryNavigation = true
        historyIndex += 1
        navigation.tab = navigationHistory[historyIndex]
        DispatchQueue.main.async { isHistoryNavigation = false }
    }

    private func recordNavigation() {
        guard !isHistoryNavigation else { return }
        let tab = navigation.tab
        if navigationHistory.last == tab { return }
        if historyIndex < navigationHistory.count - 1 {
            navigationHistory = Array(navigationHistory.prefix(historyIndex + 1))
        }
        navigationHistory.append(tab)
        historyIndex = navigationHistory.count - 1
    }
}

// MARK: - Sidebar

private struct SettingsSidebarView: View {
    @Binding var selectedTab: SettingsTab?

    var body: some View {
        VStack(spacing: Spacing.none) {
            List(selection: $selectedTab) {
                ForEach(SettingsTab.allCases) { tab in
                    Label(tab.title, systemImage: tab.systemImage)
                        .padding(.vertical, Spacing.micro)
                        .tag(tab)
                        .accessibilityIdentifier("settings-tab-\(tab.rawValue)")
                }
            }
            .listStyle(.sidebar)
            .scrollEdgeEffectStyle(.soft, for: .all)
            .navigationTitle("Settings")

            SettingsSidebarFooter()
                .padding(.horizontal, Spacing.inset)
                .padding(.bottom, Spacing.inset)
        }
    }
}

private struct SettingsSidebarFooter: View {
    var body: some View {
        Text("Version \(AppIdentity.version) (\(AppIdentity.build))")
            .font(.gsLabel)
            .foregroundStyle(Palette.inkTertiary)
            .monospacedDigit()
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Detail

private struct SettingsDetailView: View {
    let tab: SettingsTab
    let store: GoScopeStore
    let loginItem: LoginItemController

    var body: some View {
        Group {
            switch tab {
            case .connection:
                ConnectionSettingsPane(store: store)
            case .general:
                GeneralSettingsPane(store: store, loginItem: loginItem)
            case .data:
                DataSettingsPane(store: store)
            case .about:
                AboutSettingsPane()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
