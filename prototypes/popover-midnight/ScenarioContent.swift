// PROTOTYPE — content for the chosen C · Console layout and every state.
// A/B layout experiments were removed after C was selected.

import SwiftUI

struct ScenarioContent: View {
    let data: MockPopover
    let handle: (MockActionKind) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.inset) {
            if let notice = data.notice {
                PopoverNoticeView(notice: notice, handle: handle)
            }

            if data.showsMeters {
                VStack(alignment: .leading, spacing: Spacing.base) {
                    ForEach(data.windows) { meter in
                        MeterCard(
                            meter: meter,
                            forecastCells: meter.window == .monthly
                                ? (data.forecast?.outlinedCells ?? [])
                                : []
                        )
                    }

                    if let forecast = data.forecast {
                        ForecastStrip(forecast: forecast)
                    }
                }
            } else if let message = data.message {
                PopoverMessageView(message: message, handle: handle)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
