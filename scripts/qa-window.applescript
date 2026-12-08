-- Opens the GoScope dashboard for a window-scoped capture, selects a
-- destination, applies a deterministic frame, or closes it again.
-- Run it through scripts/qa-window.sh. Pass "close" to dismiss the dashboard.
--
-- The dashboard window is found by its stable accessibility identifier, so this
-- script does not depend on the window title or on where the dashboard is
-- restored across displays.

using terms from application "System Events"
    on findByIdentifier(root, identifier)
        try
            if (value of attribute "AXIdentifier" of root) is identifier then return root
        end try

        try
            repeat with child in UI elements of root
                set found to my findByIdentifier(child, identifier)
                if found is not missing value then return found
            end repeat
        end try

        return missing value
    end findByIdentifier

    on waitForIdentifier(root, identifier, attempts)
        repeat attempts times
            set found to my findByIdentifier(root, identifier)
            if found is not missing value then return found
            delay 0.2
        end repeat
        return missing value
    end waitForIdentifier
end using terms from

on findWindowByIdentifier(identifier)
    tell application "System Events"
        tell process "GoScope"
            repeat with candidate in windows
                try
                    if (value of attribute "AXIdentifier" of candidate) is identifier then
                        return contents of candidate
                    end if
                end try
            end repeat
        end tell
    end tell
    return missing value
end findWindowByIdentifier

on findStatusItem()
    tell application "System Events"
        tell process "GoScope"
            repeat 40 times
                try
                    repeat with menuBar in menu bars
                        repeat with itemRef in menu bar items of menuBar
                            try
                                if (value of attribute "AXIdentifier" of itemRef) is "status-item" then
                                    return contents of itemRef
                                end if
                            end try
                        end repeat
                    end repeat
                end try
                delay 0.25
            end repeat
        end tell
    end tell
    return missing value
end findStatusItem

on integerOrMissing(theText)
    if theText is missing value then return missing value
    if theText is "" then return missing value

    try
        return theText as integer
    on error
        return missing value
    end try
end integerOrMissing

on applyFrame(dashboardWindow, widthText, heightText, xText, yText)
    set windowWidth to my integerOrMissing(widthText)
    set windowHeight to my integerOrMissing(heightText)
    set windowX to my integerOrMissing(xText)
    set windowY to my integerOrMissing(yText)

    tell application "System Events"
        if windowX is not missing value and windowY is not missing value then
            set value of attribute "AXPosition" of dashboardWindow to {windowX, windowY}
        end if

        if windowWidth is not missing value and windowHeight is not missing value then
            set value of attribute "AXSize" of dashboardWindow to {windowWidth, windowHeight}
        end if
    end tell

    delay 0.3
end applyFrame

on ensureSidebar(dashboardWindow)
    tell application "System Events"
        tell process "GoScope"
            if my waitForIdentifier(dashboardWindow, "dashboard-destination-overview", 2) is not missing value then return

            repeat with candidate in buttons of toolbar 1 of dashboardWindow
                try
                    if (value of attribute "AXDescription" of candidate) is "Show Sidebar" then
                        click candidate
                        delay 0.5
                        return
                    end if
                end try
            end repeat
        end tell
    end tell
end ensureSidebar

on selectDestination(dashboardWindow, destinationID)
    if destinationID is "" then return ""

    my ensureSidebar(dashboardWindow)

    set rowIdentifier to "dashboard-destination-" & destinationID
    set rowItem to my waitForIdentifier(dashboardWindow, rowIdentifier, 30)
    if rowItem is missing value then error "dashboard destination " & destinationID & " not found"

    -- The identifier is on the label inside the sidebar row. Clicking the label
    -- does not select a SwiftUI List row, so walk up to the AXRow and click it.
    set clickTarget to rowItem
    repeat 5 times
        try
            tell application "System Events"
                set clickTarget to value of attribute "AXParent" of clickTarget
                set clickTargetRole to value of attribute "AXRole" of clickTarget
            end tell
            if clickTargetRole is "AXRow" then exit repeat
        end try
    end repeat

    -- Clicking an AXRow does not select a SwiftUI List row reliably. Setting
    -- AXSelected is the action the sidebar observes; click is a fallback for a
    -- row that does not expose the setter.
    tell application "System Events"
        try
            set value of attribute "AXSelected" of clickTarget to true
        on error
            click clickTarget
        end try
        delay 0.1
        if (value of attribute "AXSelected" of clickTarget) is not true then
            error "dashboard destination " & destinationID & " did not become selected"
        end if
    end tell

    -- Do not walk the destination's AX tree to confirm the page. Usage history
    -- and Overview can contain hundreds of rows, and a full traversal costs
    -- more than the capture. The selected sidebar row is the confirmation.
    delay 0.8

    return destinationID
end selectDestination

on openDashboard(destinationName, widthText, heightText, xText, yText)
    tell application "System Events"
        tell process "GoScope"
            set frontmost to true

            set dashboardWindow to my findWindowByIdentifier("dashboard-window")
            if dashboardWindow is missing value then
                set popoverWindow to my findWindowByIdentifier("popover")

                if popoverWindow is missing value then
                    set statusItem to my findStatusItem()
                    if statusItem is missing value then error "status item with AXIdentifier status-item not found"
                    click statusItem

                    repeat 30 times
                        delay 0.2
                        set popoverWindow to my findWindowByIdentifier("popover")
                        if popoverWindow is not missing value then exit repeat
                    end repeat
                end if

                if popoverWindow is missing value then error "popover window with AXIdentifier popover did not open"

                set dashboardButton to my waitForIdentifier(popoverWindow, "popover-dashboard", 30)
                if dashboardButton is missing value then error "popover Dashboard button not found"
                click dashboardButton

                repeat 40 times
                    delay 0.2
                    set dashboardWindow to my findWindowByIdentifier("dashboard-window")
                    if dashboardWindow is not missing value then exit repeat
                end repeat
            end if

            if dashboardWindow is missing value then error "dashboard window with AXIdentifier dashboard-window did not open"

            try
                perform action "AXRaise" of dashboardWindow
            end try
            delay 0.2

            my applyFrame(dashboardWindow, widthText, heightText, xText, yText)

            set selectedDestination to my selectDestination(dashboardWindow, destinationName)
            if selectedDestination is not "" then
                return "open " & selectedDestination
            end if

            return "open"
        end tell
    end tell
end openDashboard

on closeDashboard()
    tell application "System Events"
        tell process "GoScope"
            set dashboardWindow to my findWindowByIdentifier("dashboard-window")
            if dashboardWindow is missing value then return "not open"

            set closeButton to my waitForIdentifier(dashboardWindow, "dashboard-close", 10)
            if closeButton is missing value then error "dashboard close button not found"
            click closeButton

            repeat 30 times
                delay 0.1
                if my findWindowByIdentifier("dashboard-window") is missing value then return "closed"
            end repeat

            error "dashboard window did not close"
        end tell
    end tell
end closeDashboard

on run argv
    if (count of argv) > 0 and (item 1 of argv) is "close" then
        return my closeDashboard()
    end if

    set destinationName to ""
    set widthText to ""
    set heightText to ""
    set xText to ""
    set yText to ""

    if (count of argv) > 1 then set destinationName to item 2 of argv as text
    if (count of argv) > 2 then set widthText to item 3 of argv as text
    if (count of argv) > 3 then set heightText to item 4 of argv as text
    if (count of argv) > 4 then set xText to item 5 of argv as text
    if (count of argv) > 5 then set yText to item 6 of argv as text

    return my openDashboard(destinationName, widthText, heightText, xText, yText)
end run
