// PROTOTYPE — standalone stage for the chosen C · Console menu bar popover.
// Run `./build.sh`; switch states from the capsule at the bottom.

import AppKit
import SwiftUI

enum PrototypeState: String, CaseIterable, Identifiable {
    case live
    case keyRejected
    case noAccess
    case noKey
    case checking
    case offline
    case nearLimit
    case atLimit

    var id: String { rawValue }

    var label: String {
        switch self {
        case .live: "Live"
        case .keyRejected: "Key rejected"
        case .noAccess: "No access"
        case .noKey: "No key"
        case .checking: "Checking"
        case .offline: "Offline"
        case .nearLimit: "Near limit"
        case .atLimit: "At limit"
        }
    }

    var icon: String {
        switch self {
        case .live: "checkmark.circle"
        case .keyRejected: "exclamationmark.triangle"
        case .noAccess: "lock"
        case .noKey: "key"
        case .checking: "arrow.triangle.2.circlepath"
        case .offline: "wifi.slash"
        case .nearLimit: "exclamationmark.circle"
        case .atLimit: "xmark.octagon"
        }
    }

    var caption: String {
        switch self {
        case .live: "Live reading · three cards"
        case .keyRejected: "Red notice above the last reading"
        case .noAccess: "Amber notice above the last reading"
        case .noKey: "Empty state with Add Key"
        case .checking: "Progress with Open Settings"
        case .offline: "Offline notice above the last reading"
        case .nearLimit: "Monthly card amber at 92%"
        case .atLimit: "Monthly card red at 100% · forecast hidden"
        }
    }

    var data: MockPopover {
        switch self {
        case .live: .live
        case .keyRejected: .keyRejected
        case .noAccess: .noAccess
        case .noKey: .noKey
        case .checking: .checking
        case .offline: .offline
        case .nearLimit: .nearLimit
        case .atLimit: .atLimit
        }
    }
}

enum PrototypeAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var icon: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }
}

@main
struct PopoverPrototypeApp: App {
    var body: some Scene {
        WindowGroup("GoScope") {
            RootView()
        }
        .defaultSize(width: 560, height: 760)
        .windowResizability(.contentMinSize)
    }
}

struct RootView: View {
    @State private var state: PrototypeState = .live
    @State private var appearance: PrototypeAppearance = .system

    private var data: MockPopover { state.data }

    var body: some View {
        VStack(spacing: 0) {
            StageMenuBar(statusTone: data.status.menuBarTone)

            ZStack(alignment: .topTrailing) {
                Color(nsColor: .underPageBackgroundColor)

                PopoverShell(
                    data: data,
                    openDashboard: {},
                    openSettings: {}
                ) {
                    ScenarioContent(data: data, handle: handle)
                }
                .padding(.top, Spacing.base)
                .padding(.trailing, Spacing.frame)
                .shadow(color: .black.opacity(0.20), radius: 22, y: 8)

                PrototypeSwitcher(
                    state: $state,
                    appearance: $appearance
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, Spacing.frame)
            }
        }
        .frame(minWidth: 520, minHeight: 700)
        .navigationTitle("GoScope")
        .preferredColorScheme(appearance.colorScheme)
        .environment(\.locale, Locale(identifier: "en_US"))
    }

    private func handle(_ action: MockActionKind) {
        switch action {
        case .settings, .console:
            break
        case .retry:
            state = .checking
        }
    }
}

struct PrototypeSwitcher: View {
    @Binding var state: PrototypeState
    @Binding var appearance: PrototypeAppearance

    var body: some View {
        HStack(spacing: Spacing.base) {
            VStack(alignment: .leading, spacing: 0) {
                Text("PROTOTYPE")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(0.9)
                    .foregroundStyle(Palette.inkTertiary)
                Text("C · Console")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }

            Menu {
                ForEach(PrototypeState.allCases) { value in
                    Button {
                        state = value
                    } label: {
                        Label(
                            value.label,
                            systemImage: state == value ? "checkmark" : value.icon
                        )
                    }
                }

                Divider()

                Text(state.caption)
            } label: {
                HStack(spacing: 5) {
                    Text(state.label)
                        .font(.gsBody.weight(.medium))
                        .foregroundStyle(Palette.ink)

                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(Palette.inkTertiary)
                }
                .padding(.horizontal, 10)
                .frame(height: 24)
                .background(Palette.inset, in: Capsule(style: .continuous))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
                }
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Switch popover state")
            .accessibilityLabel("Popover state")

            Rectangle()
                .fill(Palette.separator)
                .frame(width: SurfaceMetrics.borderWidth, height: 16)

            Menu {
                Picker("Appearance", selection: $appearance) {
                    ForEach(PrototypeAppearance.allCases) { value in
                        Label(value.rawValue.capitalized, systemImage: value.icon)
                            .tag(value)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Image(systemName: appearance.icon)
                    .font(.gsIcon)
                    .foregroundStyle(Palette.inkSecondary)
                    .frame(width: 24, height: 24)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Prototype appearance")
        }
        .padding(.horizontal, Spacing.inset)
        .padding(.vertical, Spacing.tight)
        .background(
            .regularMaterial,
            in: Capsule(style: .continuous)
        )
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
        }
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
    }
}
