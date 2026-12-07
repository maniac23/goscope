-- Opens the GoScope dashboard for a window-scoped capture, or closes it again.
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

on openDashboard()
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
    return my openDashboard()
end run
