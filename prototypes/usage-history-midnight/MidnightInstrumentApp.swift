// PROTOTYPE — standalone app shell for the three Usage History variations.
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
        case .a: "A · Ledger"
        case .b: "B · Console"
        case .c: "C · Signal"
        }
    }

    var caption: String {
        switch self {
        case .a: "Flat ledger · one column · inline drill-down"
        case .b: "Workspace · analysis + day inspector"
        case .c: "Chart-first · compact summary · scope strip"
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
struct MidnightInstrumentApp: App {
    var body: some Scene {
        WindowGroup("Usage history — Midnight Instrument") {
            RootView()
        }
        .defaultSize(width: 1240, height: 920)
        .windowResizability(.contentMinSize)
    }
}

struct RootView: View {
    private let usage = MockUsageFactory.usage

    @State private var destination: PrototypeDestination? = .usageHistory
    @State private var variation: Variation = .a
    @State private var range: PrototypeRange = .thirtyDays
    @State private var metric: ChartMetric = .requests
    @State private var selectedDate: Date? = MockUsageFactory.usage.defaultSelectedDate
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
            ScrollView {
                content
                    .padding(Spacing.frame)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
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
                .frame(width: 300)
                .help("Switch between the three layout explorations")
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
        .onChange(of: range) { _, newValue in
            selectedDate = usage.days(in: newValue).last(where: \.isRecorded)?.date
        }
    }

    @ViewBuilder
    private var content: some View {
        if destination == .usageHistory {
            Group {
                switch variation {
                case .a:
                    VariationA(
                        usage: usage,
                        range: $range,
                        selectedDate: $selectedDate,
                        metric: $metric
                    )
                case .b:
                    VariationB(
                        usage: usage,
                        range: $range,
                        selectedDate: $selectedDate,
                        metric: $metric
                    )
                case .c:
                    VariationC(
                        usage: usage,
                        range: $range,
                        selectedDate: $selectedDate,
                        metric: $metric
                    )
                }
            }
            .transition(.opacity)
            .animation(.easeOut(duration: 0.12), value: variation)
        } else {
            VStack(alignment: .leading, spacing: Spacing.base) {
                Text(destination?.title ?? "Usage history")
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)
                Text("This isolated prototype only explores the Usage history screen. The production navigation is unchanged.")
                    .font(.gsBody)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 520, alignment: .leading)
            .padding(.top, Spacing.section)
        }
    }
}
