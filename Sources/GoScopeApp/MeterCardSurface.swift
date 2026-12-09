import SwiftUI

/// The one tonal card surface shared by the Overview allowance cards and the
/// popover meter cards: an inset fill with a single-hue Meter Blue wash and a
/// matching hairline border. It adds no elevation; each screen stays its own
/// plane.
struct MeterCardSurface: View {
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
    }

    var body: some View {
        shape
            .fill(Palette.inset)
            .overlay {
                shape.fill(
                    LinearGradient(
                        colors: [
                            Palette.allowanceWashTop,
                            Palette.allowanceWashMid,
                            .clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Palette.allowanceBorderTop, Palette.separator],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: SurfaceMetrics.borderWidth
                )
            }
    }
}
