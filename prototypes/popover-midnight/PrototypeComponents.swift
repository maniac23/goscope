// PROTOTYPE — shared popover chrome, C · Console cards, and state surfaces.
// Tokens live in PrototypeTheme.swift; nothing here is imported by the app.

import AppKit
import SwiftUI

// MARK: - State colour

extension MockStatusTone {
    var color: Color {
        switch self {
        case .green: Palette.green
        case .amber: Palette.amber
        case .red: Palette.red
        case .grey: Palette.grey
        }
    }
}

extension MockNoticeTone {
    var background: Color {
        switch self {
        case .amber: Palette.noticeAmberBackground
        case .red: Palette.noticeRedBackground
        case .grey: Palette.inset
        }
    }

    var ink: Color {
        switch self {
        case .amber: Palette.noticeAmberInk
        case .red: Palette.noticeRedInk
        case .grey: Palette.inkSecondary
        }
    }
}

// MARK: - Meter scale

struct MeterTrack: View {
    let cells: [Double]
    var height: CGFloat = 8
    var spacing: CGFloat = 2
    var tone: Color = Palette.meterBlue
    var outlinedCells: [Int] = []

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(cells.indices, id: \.self) { index in
                MeterCell(
                    fraction: cells[index],
                    tone: tone,
                    isOutlined: outlinedCells.contains(index)
                )
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

private struct MeterCell: View {
    let fraction: Double
    let tone: Color
    let isOutlined: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                    .fill(Palette.cellEmpty)

                RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tone.opacity(0.66), tone],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: proxy.size.width * fraction)

                if isOutlined {
                    RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                        .fill(Palette.amber.opacity(0.20))
                    RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                        .strokeBorder(Palette.amber, lineWidth: 1)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Card

/// Prototype-only surface. The popover is the one glass plane; these cards are
/// tonal insets with a restrained Meter Blue wash, not nested glass.
struct MeterCardSurface: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
            .fill(Palette.inset)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Palette.meterBlue.opacity(colorScheme == .dark ? 0.16 : 0.07),
                                Palette.meterFill.opacity(colorScheme == .dark ? 0.045 : 0.02),
                                .clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Palette.meterBlue.opacity(colorScheme == .dark ? 0.30 : 0.18),
                                Palette.separator
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: SurfaceMetrics.borderWidth
                    )
            }
    }
}

/// C · Console: the chosen production direction. A horizontal card with the
/// reading on the left and one full 20-cell track on the right.
struct MeterCard: View {
    let meter: MockMeterWindow
    var forecastCells: [Int] = []

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(alignment: .center, spacing: Spacing.inset) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(meter.window.label)
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)

                    HStack(alignment: .firstTextBaseline, spacing: 1) {
                        Text("\(meter.percent)")
                            .font(.gsNumber(30))
                            .foregroundStyle(valueColor)
                        Text("%")
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                }
                .frame(width: 82, alignment: .leading)

                MeterTrack(
                    cells: meter.cells,
                    height: 8,
                    tone: fillColor,
                    outlinedCells: forecastCells
                )
            }

            HStack(spacing: Spacing.micro) {
                if let attention = meter.attention {
                    Text(attention.rawValue)
                        .font(.gsLabel)
                        .foregroundStyle(valueColor)
                    Text("·")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                }

                Text(meter.resetText)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.88)
            }
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MeterCardSurface())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(meter.accessibilityLabel)
    }

    private var attentionColor: Color? {
        switch meter.attention {
        case .near: Palette.amber
        case .at: Palette.red
        case .none: nil
        }
    }

    private var valueColor: Color { attentionColor ?? Palette.ink }
    private var fillColor: Color { attentionColor ?? Palette.meterBlue }
}

// MARK: - Forecast

struct ForecastStrip: View {
    let forecast: MockForecast

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            Hairline()

            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                Text(forecast.title)
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
                    .lineLimit(1)

                Text(forecast.headline)
                    .font(.gsBody)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)

                Spacer(minLength: 0)

                Text(forecast.annotation)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(forecast.title), \(forecast.headline), \(forecast.annotation)")
    }
}

// MARK: - Notices and messages

struct PopoverPrimaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(.gsBody)
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.roundedRectangle(radius: Radius.control))
            .tint(Palette.meterFill)
    }
}

struct PopoverNoticeView: View {
    let notice: MockNotice
    let handle: (MockActionKind) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            VStack(alignment: .leading, spacing: Spacing.gap) {
                Text(notice.title)
                    .font(.gsMicro)
                    .foregroundStyle(ink)
                Text(notice.detail)
                    .font(.gsLabel)
                    .foregroundStyle(ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let ending = notice.keyEnding {
                    Text(ending)
                        .font(.gsLabel)
                        .foregroundStyle(ink.opacity(0.8))
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                [notice.title, notice.keyEnding, notice.detail]
                    .compactMap { $0 }
                    .joined(separator: ". ")
            )

            if !notice.actions.isEmpty {
                HStack(spacing: Spacing.base) {
                    ForEach(notice.actions) { action in
                        if action.isPrimary {
                            PopoverPrimaryButton(title: action.title) {
                                handle(action.kind)
                            }
                        } else {
                            Button(action.title) {
                                handle(action.kind)
                            }
                            .buttonStyle(.plain)
                            .font(.gsBody)
                            .foregroundStyle(Palette.link)
                        }
                    }
                }
                .padding(.top, Spacing.gap)
            }
        }
        .padding(.horizontal, Spacing.base)
        .padding(.vertical, Spacing.tight)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            notice.tone.background,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
    }

    private var ink: Color { notice.tone.ink }
}

struct PopoverMessageView: View {
    let message: MockMessage
    let handle: (MockActionKind) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(alignment: .top, spacing: Spacing.base) {
                if message.isChecking {
                    ProgressView()
                        .controlSize(.small)
                        .padding(.top, 1)
                }

                VStack(alignment: .leading, spacing: Spacing.gap) {
                    Text(message.title)
                        .font(message.isChecking ? .gsTitle : .gsHeadline)
                        .foregroundStyle(Palette.ink)
                    Text(message.detail)
                        .font(message.isChecking ? .gsLabel : .gsBody)
                        .foregroundStyle(Palette.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(message.title). \(message.detail)")
            }

            PopoverPrimaryButton(title: message.actionTitle) {
                handle(message.actionKind)
            }
            .padding(.top, Spacing.gap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Popover shell

struct PopoverShell<Content: View>: View {
    let data: MockPopover
    let openDashboard: () -> Void
    let openSettings: () -> Void
    @ViewBuilder let content: Content

    @State private var isRefreshing = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.inset) {
            header
            content
            footer
        }
        .padding(Spacing.frame)
        .frame(width: 360)
        .panelSurface()
    }

    private var header: some View {
        HStack(alignment: .center, spacing: Spacing.base) {
            Text("GoScope")
                .font(.gsTitle)
                .foregroundStyle(Palette.ink)

            Spacer(minLength: Spacing.base)

            HStack(spacing: Spacing.micro) {
                if isRefreshing || data.status.isChecking {
                    ProgressView()
                        .controlSize(.mini)
                        .frame(width: 8, height: 8)
                } else {
                    Circle()
                        .fill(data.status.tone?.color ?? Palette.inkTertiary)
                        .frame(width: 6, height: 6)
                }

                Text(isRefreshing ? "Refreshing…" : data.status.text)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                isRefreshing ? "Refreshing" : data.status.accessibilityLabel
            )

            Button(action: refresh) {
                Image(systemName: "arrow.clockwise")
                    .font(.gsIcon)
                    .foregroundStyle(Palette.inkSecondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .disabled(isRefreshing)
            .accessibilityLabel(isRefreshing ? "Refreshing" : "Refresh now")
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            Hairline()

            HStack(spacing: Spacing.base) {
                Button(action: openDashboard) {
                    HStack(spacing: 5) {
                        Image(systemName: "rectangle.grid.2x2")
                            .font(.gsIcon)
                        Text("Dashboard")
                            .font(.gsBody)
                    }
                    .foregroundStyle(Palette.link)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open Dashboard")

                Spacer()

                Button(action: openSettings) {
                    Image(systemName: "gearshape")
                        .font(.gsIcon)
                        .foregroundStyle(Palette.inkSecondary)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .help("Settings…")
                .accessibilityLabel("Open Settings")

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                        .font(.gsIcon)
                        .foregroundStyle(Palette.inkSecondary)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Quit GoScope")
            }
        }
    }

    private func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true

        Task {
            try? await Task.sleep(for: .milliseconds(900))
            isRefreshing = false
        }
    }
}

private struct PanelSurface: ViewModifier {
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .clipShape(shape)
            .glassEffect(.regular, in: shape)
            .overlay {
                shape.strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
            }
    }
}

extension View {
    func panelSurface() -> some View {
        modifier(PanelSurface())
    }
}

// MARK: - Prototype stage

struct StageMenuBar: View {
    var statusTone: MockStatusTone?

    var body: some View {
        HStack(spacing: Spacing.inset) {
            Image(systemName: "apple.logo")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.inkSecondary)

            Text("GoScope")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.ink)

            Text("File")
            Text("Edit")
            Text("View")
            Text("Window")
            Text("Help")

            Spacer(minLength: Spacing.base)

            HStack(spacing: 4) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 12, weight: .medium))

                if let statusTone {
                    Circle()
                        .fill(statusTone.color)
                        .frame(width: 4, height: 4)
                }
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(
                Palette.meterBlue.opacity(0.14),
                in: RoundedRectangle(cornerRadius: 5, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(Palette.meterBlue.opacity(0.35), lineWidth: SurfaceMetrics.borderWidth)
            }

            Text("Tue 9:41")
                .font(.system(size: 12))
                .monospacedDigit()
                .foregroundStyle(Palette.inkSecondary)
        }
        .font(.system(size: 12))
        .foregroundStyle(Palette.inkSecondary)
        .padding(.horizontal, Spacing.inset)
        .frame(height: 28)
        .background(.ultraThinMaterial)
        .overlay(alignment: .bottom) {
            Hairline()
        }
    }
}
