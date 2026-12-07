// PROTOTYPE — shared Overview pieces. Not production code.

import SwiftUI

// MARK: - Page chrome

struct PageHeader: View {
    let overview: MockOverview

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.inset) {
            VStack(alignment: .leading, spacing: Spacing.tight) {
                Text("Overview")
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)

                Text("Live from the meter. History comes from your daily OpenCode export.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }

            Spacer(minLength: Spacing.inset)

            LiveStatus(overview: overview)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

struct LiveStatus: View {
    let overview: MockOverview

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(Palette.green)
                .frame(width: 6, height: 6)

            Text(overview.statusText)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)

            Text("·")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)

            Text(overview.liveFreshnessText)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
        }
        .accessibilityElement(children: .combine)
    }
}

struct SectionHeading: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.gsMicro)
            .foregroundStyle(Palette.inkSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Meter scale

struct CellTrack: View {
    let cells: [Double]
    var height: CGFloat = 14
    var tone: Color = Palette.meterBlue

    var body: some View {
        HStack(spacing: 2) {
            ForEach(cells.indices, id: \.self) { index in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                        .fill(Palette.cellEmpty)

                    GeometryReader { proxy in
                        RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [tone.opacity(0.68), tone],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: proxy.size.width * cells[index])
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: - Meter cards

/// Prototype-only tinted surface. DESIGN.md currently forbids gradients; this
/// tests a restrained meter-blue wash rather than introducing a new hue.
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
                                Palette.meterBlue.opacity(colorScheme == .dark ? 0.20 : 0.09),
                                Palette.meterFill.opacity(colorScheme == .dark ? 0.06 : 0.025),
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
                                Palette.meterBlue.opacity(colorScheme == .dark ? 0.34 : 0.22),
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

struct MeterCard: View {
    let window: MockMeterWindow
    var numberSize: CGFloat = 44
    var trackHeight: CGFloat = 14
    var minHeight: CGFloat = 158

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(spacing: 5) {
                Text(window.window.label)
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)

                if let attention = window.attentionWord {
                    Text(attention)
                        .font(.gsMicro)
                        .foregroundStyle(Palette.amber)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(window.percent)")
                    .font(.gsNumber(numberSize))
                    .foregroundStyle(Palette.ink)

                Text("%")
                    .font(.gsTitle)
                    .foregroundStyle(Palette.inkSecondary)
            }

            CellTrack(cells: window.cells, height: trackHeight)
                .padding(.top, 1)

            Text(window.resetText)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        .background(MeterCardSurface())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(window.accessibilityLabel)
    }
}

struct MeterCards: View {
    let overview: MockOverview
    var numberSize: CGFloat = 44
    var trackHeight: CGFloat = 14
    var minHeight: CGFloat = 158

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.base) {
            ForEach(overview.windows) { window in
                MeterCard(
                    window: window,
                    numberSize: numberSize,
                    trackHeight: trackHeight,
                    minHeight: minHeight
                )
            }
        }
    }
}

// MARK: - B: meter channels

struct MeterChannelCard: View {
    let window: MockMeterWindow

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(alignment: .center, spacing: Spacing.inset) {
                HStack(spacing: 5) {
                    Text(window.window.label)
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)

                    if let attention = window.attentionWord {
                        Text(attention)
                            .font(.gsMicro)
                            .foregroundStyle(Palette.amber)
                    }
                }
                .frame(width: 110, alignment: .leading)

                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(window.percent)")
                        .font(.gsNumber(34))
                        .foregroundStyle(Palette.ink)

                    Text("%")
                        .font(.gsBody)
                        .foregroundStyle(Palette.inkSecondary)
                }
                .frame(width: 74, alignment: .leading)

                CellTrack(cells: window.cells, height: 12)
            }

            Text(window.resetText)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(MeterCardSurface())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(window.accessibilityLabel)
    }
}

struct MeterChannelCards: View {
    let overview: MockOverview

    var body: some View {
        VStack(spacing: Spacing.base) {
            ForEach(overview.windows) { window in
                MeterChannelCard(window: window)
            }
        }
    }
}

// MARK: - Forecast

enum ForecastStyle {
    case card
    case shelf
}

struct ForecastPanel: View {
    let overview: MockOverview
    var style: ForecastStyle = .card

    var body: some View {
        Group {
            switch style {
            case .card:
                VStack(alignment: .leading, spacing: Spacing.tight) {
                    forecastTitle
                    forecastCopy
                    forecastAction
                        .padding(.top, 1)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)

            case .shelf:
                HStack(alignment: .top, spacing: Spacing.section) {
                    VStack(alignment: .leading, spacing: Spacing.tight) {
                        forecastTitle
                        forecastCopy
                    }

                    Spacer(minLength: Spacing.section)

                    forecastAction
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .padding(Spacing.inset)
        .background(Palette.inset, in: RoundedRectangle(cornerRadius: Radius.panel, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
        }
    }

    private var forecastTitle: some View {
        HStack(spacing: 5) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.gsIcon)
                .foregroundStyle(Palette.meterBlue)

            Text(overview.forecastTitle)
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var forecastCopy: some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            Text(overview.forecastHeadline)
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)

            Text(overview.forecastDetail)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var forecastAction: some View {
        Button(action: {}) {
            HStack(spacing: 3) {
                Text(overview.forecastActionTitle)
                    .font(.gsLabel)

                Image(systemName: "chevron.right")
                    .font(.system(size: 8, weight: .semibold))
            }
            .foregroundStyle(Palette.link)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Prototype only. Production navigation is unchanged.")
    }
}

// MARK: - Destinations

struct DestinationLedger: View {
    let destinations: [MockDestination]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Go deeper")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
                .padding(.bottom, Spacing.tight)

            ForEach(Array(destinations.enumerated()), id: \.element.id) { index, destination in
                Button(action: {}) {
                    HStack(alignment: .top, spacing: Spacing.tight) {
                        Image(systemName: destination.systemImage)
                            .font(.gsIcon)
                            .foregroundStyle(Palette.meterBlue)
                            .frame(width: 14, height: 14)
                            .padding(.top, 1)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(destination.title)
                                .font(.gsBody)
                                .foregroundStyle(Palette.ink)

                            Text(destination.summary)
                                .font(.gsLabel)
                                .foregroundStyle(Palette.inkSecondary)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: Spacing.tight)

                        Image(systemName: "chevron.right")
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(Palette.inkTertiary)
                            .padding(.top, 4)
                    }
                    .padding(.vertical, Spacing.base)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Prototype only. Production navigation is unchanged.")

                if index < destinations.count - 1 {
                    Hairline()
                }
            }
        }
    }
}

struct DestinationCards: View {
    let destinations: [MockDestination]

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.base) {
            ForEach(destinations) { destination in
                Button(action: {}) {
                    VStack(alignment: .leading, spacing: Spacing.tight) {
                        HStack {
                            Image(systemName: destination.systemImage)
                                .font(.gsIcon)
                                .foregroundStyle(Palette.meterBlue)
                                .frame(width: 24, height: 24)
                                .background(
                                    Palette.meterBlue.opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: 5, style: .continuous)
                                )

                            Spacer(minLength: Spacing.tight)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundStyle(Palette.inkTertiary)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(destination.title)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.ink)

                            Text(destination.summary)
                                .font(.gsLabel)
                                .foregroundStyle(Palette.inkSecondary)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(Spacing.inset)
                    .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
                    .background(
                        Palette.inset,
                        in: RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                            .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Prototype only. Production navigation is unchanged.")
            }
        }
    }
}

// MARK: - Shell band

struct PrototypeMeterBand: View {
    let overview: MockOverview

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            HStack(spacing: Spacing.inset) {
                ForEach(overview.windows) { window in
                    HStack(spacing: Spacing.tight) {
                        Text(window.window.shortLabel)
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                            .frame(width: 42, alignment: .leading)

                        HStack(alignment: .firstTextBaseline, spacing: 1) {
                            Text("\(window.percent)")
                                .font(.gsNumber(13, weight: .semibold))
                                .foregroundStyle(Palette.ink)

                            Text("%")
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.inkSecondary)
                        }
                        .frame(width: 44, alignment: .leading)

                        CellTrack(cells: window.cells, height: 4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(window.accessibilityLabel)
                }
            }

            HStack(spacing: 5) {
                Circle()
                    .fill(Palette.green)
                    .frame(width: 5, height: 5)

                Text(overview.statusText)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)

                Text("·")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)

                Text(overview.liveFreshnessText)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }
            .frame(minHeight: 16)
        }
        .padding(.horizontal, Spacing.frame)
        .padding(.vertical, Spacing.base)
        .background(Palette.inset)
    }
}
