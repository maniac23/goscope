#!/usr/bin/env swift
import CoreGraphics
import Foundation

// Finds an on-screen window by owner and optional title and prints its
// CGWindowID. scripts/qa-window.sh passes that ID to `screencapture -l`.
//
// Usage: swift scripts/window-id.swift <owner> [title]

guard CommandLine.arguments.count >= 2 else {
    FileHandle.standardError.write(Data("usage: window-id.swift <owner> [title]\n".utf8))
    exit(2)
}

let owner = CommandLine.arguments[1]
let title = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : nil
let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
let windows = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []

var matches: [(number: Int, area: CGFloat)] = []
for window in windows {
    guard
        let ownerName = window[kCGWindowOwnerName as String] as? String,
        ownerName == owner,
        let layer = window[kCGWindowLayer as String] as? Int,
        layer == 0
    else {
        continue
    }

    let windowName = window[kCGWindowName as String] as? String
    if let title, windowName != title {
        continue
    }

    guard
        let number = window[kCGWindowNumber as String] as? Int,
        let bounds = window[kCGWindowBounds as String] as? [String: Any],
        let width = bounds["Width"] as? CGFloat,
        let height = bounds["Height"] as? CGFloat
    else {
        continue
    }

    matches.append((number, width * height))
}

guard let match = matches.max(by: { $0.area < $1.area }) else {
    FileHandle.standardError.write(Data("window-id: no on-screen window for \(owner)\n".utf8))
    exit(1)
}

print(match.number)
