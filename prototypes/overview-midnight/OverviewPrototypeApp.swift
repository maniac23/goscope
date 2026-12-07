// PROTOTYPE — standalone app shell for the three Overview variations.
// Run `./build.sh`; use the toolbar picker to switch A / B / C.

import AppKit
import SwiftUI

enum Variation: String, CaseIterable, Identifiable {
    case a
    case b
    case c

    var id: String { rawValue }

    var label: String {
        switch self {
        case .a: "A · Meterboard"
        case .b: "B · Console"
        case .c: "C · Horizon"
        }
    }

    var caption: String {
        switch self {
        case .a: "Three columns · contextual split · closest to today"
        case .b: "Operational rows · persistent right rail"
        case .c: "Typographic hero · calibration rails · destination cards"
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
struct OverviewPrototypeApp: App {
    var body: some Scene {
        WindowGroup("GoScope") {
            RootView()
        }
        .defaultSize(width: 1240, height: 920)
        .windowResizability(.contentMinSize)
    }
}

struct RootView: View {
    private let overview = MockOverview.live

    @State private var destination: PrototypeDestination? = .overview
    @State private var variation: Variation = .a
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
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
        } detail: {
            VStack(spacing: 0) {
                // The band repeats the three cards on Overview. Keep it for
                // destinations that do not carry their own meter reading.
                if destination != .overview {
                    PrototypeMeterBand(overview: overview)

                    Hairline()
                }

                ScrollView {
                    content
                        .padding(Spacing.frame)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 980, minHeight: 680)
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
                .frame(width: 340)
                .help("Switch between the three layout explorations")
            }

            ToolbarItem(placement: .primaryAction) {
                Button(action: {}) {
                    Image(systemName: "arrow.clockwise")
                        .font(.gsIcon)
                }
                .help("Refresh meter and history")
                .accessibilityHint("Prototype only. Refresh is not wired.")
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

    @ViewBuilder
    private var content: some View {
        if destination == .overview {
            Group {
                switch variation {
                case .a:
                    VariationA(overview: overview)
                case .b:
                    VariationB(overview: overview)
                case .c:
                    VariationC(overview: overview)
                }
            }
            .transition(.opacity)
            .animation(.easeOut(duration: 0.12), value: variation)
        } else {
            VStack(alignment: .leading, spacing: Spacing.base) {
                Text(destination?.title ?? "Overview")
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)

                Text("This isolated prototype only explores the Overview screen. The production navigation and other destinations are unchanged.")
                    .font(.gsBody)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 520, alignment: .leading)
            .padding(.top, Spacing.section)
        }
    }
}
