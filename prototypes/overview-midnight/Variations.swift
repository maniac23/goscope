// PROTOTYPE — three structurally different Overview layouts.
// A · Meterboard, B · Console, C · Horizon.

import SwiftUI

// MARK: - A · Meterboard

struct VariationA: View {
    let overview: MockOverview

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.section) {
            PageHeader(overview: overview)

            VStack(alignment: .leading, spacing: Spacing.base) {
                SectionHeading(title: "Live allowance")
                MeterCards(overview: overview)
            }

            HStack(alignment: .top, spacing: Spacing.section) {
                ForecastPanel(overview: overview, style: .card)

                DestinationLedger(destinations: overview.destinations)
                    .frame(width: 300)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - B · Console

struct VariationB: View {
    let overview: MockOverview

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.section) {
            PageHeader(overview: overview)

            HStack(alignment: .top, spacing: Spacing.section) {
                VStack(alignment: .leading, spacing: Spacing.base) {
                    SectionHeading(title: "Live allowance")
                    MeterChannelCards(overview: overview)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)

                Rectangle()
                    .fill(Palette.separator)
                    .frame(width: SurfaceMetrics.borderWidth)
                    .frame(maxHeight: .infinity)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.section) {
                    ForecastPanel(overview: overview, style: .card)
                    DestinationLedger(destinations: overview.destinations)
                }
                .frame(width: 300, alignment: .topLeading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - C · Horizon

struct VariationC: View {
    let overview: MockOverview

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.section) {
            PageHeader(overview: overview)

            VStack(alignment: .leading, spacing: Spacing.base) {
                SectionHeading(title: "Live allowance")
                MeterCards(
                    overview: overview,
                    numberSize: 52,
                    trackHeight: 10,
                    minHeight: 174
                )
            }

            ForecastPanel(overview: overview, style: .shelf)

            DestinationCards(destinations: overview.destinations)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
