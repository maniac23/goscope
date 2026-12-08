// PROTOTYPE — standalone app shell for the three Models variations.
// Run `./build.sh`; switch A / B / C from the toolbar.

import AppKit
import SwiftUI

enum Variation: String, CaseIterable, Identifiable {
    case a
    case b
    case c

    var id: String { rawValue }

    var label: String {
        switch self {
        case .a: "A · Ledger"
        case .b: "B · Console"
        case .c: "C · Atlas"
        }
    }

    var caption: String {
        switch self {
        case .a: "Full-width ledger + persistent detail rail"
        case .b: "Grouped model list + profile console"
        case .c: "Token-share ribbon + inline detail lanes"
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

enum PrototypeDestination: String, CaseIterable, Identifiable {
    case overview
    case usageHistory
    case models
    case forecasts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Overview"
        case .usageHistory: "Usage history"
        case .models: "Models"
        case .forecasts: "Forecasts"
        }
    }

    var systemImage: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .usageHistory: "chart.bar.xaxis"
        case .models: "cpu"
        case .forecasts: "chart.line.uptrend.xyaxis"
        }
    }
}

@main
struct ModelsPrototypeApp: App {
    var body: some Scene {
        WindowGroup("GoScope") {
            RootView()
        }
        .defaultSize(width: 1240, height: 920)
        .windowResizability(.contentMinSize)
    }
}

struct RootView: View {
    private let usage = MockModels.usage

    @State private var destination: PrototypeDestination? = .models
    @State private var variation: Variation = .a
    @State private var range: PrototypeRange = .thirtyDays
    @State private var query = ""
    @State private var family: String?
    @State private var freeOnly = false
    @State private var grouping: ModelGrouping = .none
    @State private var selectedID: String? = "gpt-5.6-luna"
    @State private var appearance: PrototypeAppearance = .system

    var body: some View {
        NavigationSplitView {
            List(selection: $destination) {
                Section("Usage") {
                    ForEach(PrototypeDestination.allCases) { item in
                        Label(item.title, systemImage: item.systemImage)
                            .tag(item)
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 240)
        } detail: {
            VStack(spacing: 0) {
                if destination != .overview {
                    PrototypeMeterBand()
                    Hairline()
                }

                if destination == .models {
                    Group {
                        switch variation {
                        case .a:
                            VariationA(
                                usage: usage,
                                range: $range,
                                query: $query,
                                family: $family,
                                freeOnly: $freeOnly,
                                grouping: $grouping,
                                selectedID: $selectedID
                            )
                        case .b:
                            VariationB(
                                usage: usage,
                                range: $range,
                                query: $query,
                                family: $family,
                                freeOnly: $freeOnly,
                                grouping: $grouping,
                                selectedID: $selectedID
                            )
                        case .c:
                            VariationC(
                                usage: usage,
                                range: $range,
                                query: $query,
                                family: $family,
                                freeOnly: $freeOnly,
                                grouping: $grouping,
                                selectedID: $selectedID
                            )
                        }
                    }
                    .transition(.opacity)
                    .animation(.easeOut(duration: 0.12), value: variation)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else {
                    placeholder
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 980, minHeight: 700)
        .navigationTitle("GoScope")
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Variation", selection: $variation) {
                    ForEach(Variation.allCases) { value in
                        Text(value.label).tag(value)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 300)
                .help("Switch between the three Models layout explorations")
            }

            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker("Appearance", selection: $appearance) {
                        ForEach(PrototypeAppearance.allCases) { value in
                            Label(value.rawValue.capitalized, systemImage: value.icon)
                                .tag(value)
                        }
                    }
                    .pickerStyle(.inline)

                    Divider()

                    Text(variation.caption)
                } label: {
                    Image(systemName: appearance.icon)
                        .font(.gsIcon)
                }
                .help("Prototype appearance")
            }
        }
        .preferredColorScheme(appearance.colorScheme)
        .environment(\.locale, Locale(identifier: "en_US"))
    }

    private var placeholder: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.base) {
                Text(destination?.title ?? "Models")
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)
                Text("This isolated prototype only explores the Models screen. The production navigation and other destinations are unchanged.")
                    .font(.gsBody)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 520, alignment: .leading)
            .padding(Spacing.frame)
            .padding(.top, Spacing.section)
        }
    }
}
