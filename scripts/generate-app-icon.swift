#!/usr/bin/env swift
// Draw the Two Windows app-icon layers as SVG outlines.
//
// The source of truth is prototypes/app-icon-gallery (issue #48). The prototype
// draws an 824 pt squircle at (100, 100) on a 1024 canvas; production art is
// full-bleed, so coordinates below subtract 100 and scale by 1024/824.
//
// Layers are flat white artwork; Resources/AppIcon.icon/icon.json recolours each
// one per appearance. The 5H and 7D labels become CoreText outlines so no live
// text ships in the icon.
//
// Run from anywhere: swift scripts/generate-app-icon.swift
// Writes Resources/AppIcon.icon/Assets/{accent,empty,labels}.svg.

import AppKit
import CoreText
import Foundation

private let scale = 1024.0 / 824.0
private let prototypeCell = 76.0
private let cell = prototypeCell * scale
private let gap = 14.0 * scale

/// Maps prototype coordinates (824 pt tile at 100,100) into the 1024 canvas.
private func art(_ value: Double) -> Double { (value - 100) * scale }

private struct Row {
    let top: Double
    let cells: Int
    let filled: Int
    let label: String

    /// The prototype puts the baseline at the cell centre plus 20 pt.
    var baseline: Double { top + prototypeCell / 2 + 20 }
}

private let rows = [
    Row(top: 410, cells: 5, filled: 3, label: "5H"),
    Row(top: 542, cells: 7, filled: 3, label: "7D"),
]

private func rect(column: Int, top: Double) -> CGRect {
    CGRect(
        x: art(260) + Double(column) * (cell + gap),
        y: art(top),
        width: cell,
        height: cell
    )
}

private func cellRects(_ columns: (Row) -> Range<Int>) -> String {
    rows.flatMap { row in
        columns(row).map { column in
            let rect = rect(column: column, top: row.top)
            return String(
                format: "<rect x=\"%.3f\" y=\"%.3f\" width=\"%.3f\" height=\"%.3f\" fill=\"#FFFFFF\"/>",
                rect.minX, rect.minY, rect.width, rect.height
            )
        }
    }.joined(separator: "\n  ")
}

private func svg(_ body: String) -> String {
    """
    <svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
      \(body)
    </svg>

    """
}

private func labelPaths() -> String {
    let font = NSFont.monospacedSystemFont(ofSize: 58 * scale, weight: .bold)
    var out: [String] = []

    for row in rows {
        let attributed = NSAttributedString(string: row.label, attributes: [.font: font, .kern: 2 * scale])
        let line = CTLineCreateWithAttributedString(attributed)
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        let originX = art(240) - width
        let baseline = art(row.baseline)

        guard let runs = CTLineGetGlyphRuns(line) as? [CTRun] else { continue }
        for run in runs {
            let count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(location: 0, length: count), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: count), &positions)

            let attributes = CTRunGetAttributes(run) as NSDictionary
            let runFont = attributes[kCTFontAttributeName] as! CTFont

            for index in 0..<count {
                guard let path = CTFontCreatePathForGlyph(runFont, glyphs[index], nil) else { continue }
                let transformed = CGMutablePath()
                var translation = CGAffineTransform(
                    translationX: originX + positions[index].x,
                    y: baseline + positions[index].y
                )
                translation = translation.scaledBy(x: 1, y: -1)
                transformed.addPath(path, transform: translation)
                out.append(String(format: "<path d=\"%@\" fill=\"#FFFFFF\"/>", svgPath(transformed)))
            }
        }
    }
    return out.joined(separator: "\n  ")
}

private func svgPath(_ path: CGPath) -> String {
    var commands: [String] = []
    path.applyWithBlock { element in
        let points = element.pointee.points
        switch element.pointee.type {
        case .moveToPoint:
            commands.append(String(format: "M%.3f %.3f", points[0].x, points[0].y))
        case .addLineToPoint:
            commands.append(String(format: "L%.3f %.3f", points[0].x, points[0].y))
        case .addQuadCurveToPoint:
            commands.append(String(format: "Q%.3f %.3f %.3f %.3f", points[0].x, points[0].y, points[1].x, points[1].y))
        case .addCurveToPoint:
            commands.append(
                String(
                    format: "C%.3f %.3f %.3f %.3f %.3f %.3f",
                    points[0].x, points[0].y, points[1].x, points[1].y, points[2].x, points[2].y
                )
            )
        case .closeSubpath:
            commands.append("Z")
        @unknown default:
            break
        }
    }
    return commands.joined(separator: " ")
}

private let root = URL(fileURLWithPath: #filePath)
    .standardizedFileURL
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appendingPathComponent("Resources/AppIcon.icon/Assets", isDirectory: true)

try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
try svg(cellRects { 0..<$0.filled })
    .write(to: root.appendingPathComponent("accent.svg"), atomically: true, encoding: .utf8)
try svg(cellRects { $0.filled..<$0.cells })
    .write(to: root.appendingPathComponent("empty.svg"), atomically: true, encoding: .utf8)
try svg(labelPaths())
    .write(to: root.appendingPathComponent("labels.svg"), atomically: true, encoding: .utf8)
print("Wrote \(root.path)")
