import SwiftUI
import GoScopeCore

struct PopoverView: View {
    let store: GoScopeStore
    let openSettings: (SettingsTab) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            statusSection
            if let reading = store.currentReading {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(UsageWindow.allCases, id: \.self) { window in
                        MeterRowView(window: window, usage: reading[window])
                    }
                }
                forecastPlaceholder
            }
            footer
        }
        .padding(16)
        .frame(width: 360)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: 0.5)
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 9) {
            Text("GoScope")
                .font(.gsTitle)
                .foregroundStyle(Palette.ink)

            Spacer(minLength: 9)

            HStack(spacing: 4) {
                Circle()
                    .fill(freshnessColor)
                    .frame(width: 6, height: 6)
                Text(freshnessText)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }
            .accessibilityElement(children: .combine)

            Button {
                Task { await store.refresh() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.inkSecondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .disabled(store.connection == .checking || store.isRefreshing)
            .accessibilityLabel("Refresh now")
        }
    }

    private var freshnessColor: Color {
        switch store.connection {
        case .notConnected, .checking:
            Palette.inkTertiary
        case .connected:
            store.meterFreshness.isStale ? Palette.amber : Palette.green
        case .rejected:
            Palette.red
        case .noUsageAccess:
            Palette.amber
        case .offline:
            Palette.grey
        }
    }

    private var freshnessText: String {
        switch store.connection {
        case .notConnected: "Not connected"
        case .checking: "Checking…"
        case .rejected: "Key rejected"
        case .noUsageAccess: "No usage access"
        case .offline: "Offline"
        case .connected:
            if let date = store.currentReading?.observedAt {
                Formatting.freshness(date)
            } else {
                "No readings yet"
            }
        }
    }

    // MARK: State

    @ViewBuilder
    private var statusSection: some View {
        switch store.connection {
        case .notConnected:
            VStack(alignment: .leading, spacing: 7) {
                Text("No key")
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)
                Text("Add a read-only key to see your allowance. It stays in the macOS Keychain.")
                    .font(.gsBody)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryActionButton(title: "Add Key") {
                    store.beginKeyEntry()
                    openSettings(.connection)
                }
            }

        case .checking:
            HStack(spacing: 9) {
                ProgressView()
                    .controlSize(.small)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Checking…")
                        .font(.gsTitle)
                        .foregroundStyle(Palette.ink)
                    Text("Trying OpenCode Go.")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }

        case .rejected:
            VStack(alignment: .leading, spacing: 9) {
                NoticeView(
                    tone: .red,
                    title: "Key rejected",
                    text: "OpenCode Go didn’t accept the stored key. Your history is still here."
                )
                PrimaryActionButton(title: "Open Settings") {
                    openSettings(.connection)
                }
            }

        case .noUsageAccess:
            VStack(alignment: .leading, spacing: 7) {
                NoticeView(
                    tone: .amber,
                    title: "Can’t read Go usage",
                    text: "The key is valid, but it doesn’t have access to Go usage."
                )
                Link("Open Console", destination: AppIdentity.consoleURL)
                    .font(.gsBody)
                    .foregroundStyle(Palette.link)
            }

        case .offline:
            VStack(alignment: .leading, spacing: 7) {
                NoticeView(
                    tone: .grey,
                    title: "Offline",
                    text: offlineDetail
                )
                PrimaryActionButton(title: "Try Again") {
                    Task { await store.checkAgain() }
                }
            }

        case .connected:
            EmptyView()
        }
    }

    private var offlineDetail: String {
        guard let date = store.currentReading?.observedAt else {
            return "Couldn’t reach OpenCode Go. Check your connection and try again."
        }
        return "Showing the last reading from \(Formatting.dayAndTime(date))."
    }

    // MARK: Forecast

    private var forecastPlaceholder: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Monthly forecast")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
            HStack {
                Text("Not enough history yet")
                    .font(.gsBody)
                    .foregroundStyle(Palette.ink)
                Spacer()
            }
            Text("GoScope needs a few meter readings before it can project the end of the monthly window.")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(9)
        .background(Palette.inset, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    // MARK: Footer

    private var footer: some View {
        VStack(alignment: .leading, spacing: 9) {
            Rectangle()
                .fill(Palette.separator)
                .frame(height: 0.5)
            HStack {
                Button("Settings…") {
                    openSettings(.connection)
                }
                .buttonStyle(.plain)
                .font(.gsBody)
                .foregroundStyle(Palette.link)
                .accessibilityIdentifier("popover-settings")

                Spacer()

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.inkSecondary)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Quit GoScope")
            }
        }
    }
}

// MARK: - Meter row

struct MeterRowView: View {
    let window: UsageWindow
    let usage: WindowUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(window.label)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text("\(usage.displayedPercent)")
                        .font(.gsDisplay)
                        .monospacedDigit()
                        .foregroundStyle(valueColor)
                    Text("%")
                        .font(.gsBody)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }

            CellTrack(percent: usage.displayedPercent, color: fillColor)

            Text(Formatting.reset(usage.resetsAt, window: window))
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .padding(.top, 2)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(window.accessibleLabel), \(usage.displayedPercent) percent used. \(Formatting.reset(usage.resetsAt, window: window)).")
    }

    private var fillColor: Color {
        guard window == .monthly else { return Palette.meterBlue }
        if usage.isAtLimit { return Palette.red }
        if usage.isNearLimit { return Palette.amber }
        return Palette.meterBlue
    }

    private var valueColor: Color {
        guard window == .monthly else { return Palette.ink }
        if usage.isAtLimit { return Palette.red }
        if usage.isNearLimit { return Palette.amber }
        return Palette.ink
    }
}

struct CellTrack: View {
    let percent: Int
    let color: Color

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<20, id: \.self) { index in
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 1, style: .continuous)
                            .fill(Palette.cellEmpty)
                        RoundedRectangle(cornerRadius: 1, style: .continuous)
                            .fill(color)
                            .frame(width: geometry.size.width * fillFraction(index))
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 4)
    }

    private func fillFraction(_ index: Int) -> CGFloat {
        let lower = CGFloat(index * 5)
        let filled = CGFloat(percent) - lower
        return min(max(filled / 5, 0), 1)
    }
}

// MARK: - Small controls

struct PrimaryActionButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.gsBody)
                .foregroundStyle(.white)
                .padding(.vertical, 6)
                .padding(.horizontal, 14)
                .background(Palette.meterFill, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct NoticeView: View {
    enum Tone {
        case amber
        case red
        case grey
    }

    let tone: Tone
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.gsMicro)
            Text(text)
                .font(.gsLabel)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(inkColor)
        .padding(.vertical, 6)
        .padding(.horizontal, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundColor, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    private var backgroundColor: Color {
        switch tone {
        case .amber: Palette.noticeAmberBackground
        case .red: Palette.noticeRedBackground
        case .grey: Palette.inset
        }
    }

    private var inkColor: Color {
        switch tone {
        case .amber: Palette.noticeAmberInk
        case .red: Palette.noticeRedInk
        case .grey: Palette.inkSecondary
        }
    }
}
