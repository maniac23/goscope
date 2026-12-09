-- Opens or closes the GoScope popover for a region-scoped capture.
-- Run it through scripts/qa-popover.sh. Prints "x,y,width,height" on open.
--
-- The popover is a child window, so the window server does not list it like a
-- normal dashboard window. Its AX position and size give the capture rectangle.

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

on openPopover()
    tell application "System Events"
        tell process "GoScope"
            set frontmost to true
            delay 0.2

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

            -- The panel window is the 360 pt glass plus a 28 pt transparent
            -- shadow margin at the sides and bottom; the capture keeps it.
            set popoverSize to value of attribute "AXSize" of popoverWindow
            set popoverWidth to item 1 of popoverSize as integer
            set expectedPopoverWidth to 360 + 2 * 28
            if popoverWidth is not expectedPopoverWidth then error "popover window width is " & popoverWidth & ", expected " & expectedPopoverWidth

            set popoverPosition to value of attribute "AXPosition" of popoverWindow
            set popoverX to item 1 of popoverPosition as integer
            set popoverY to item 2 of popoverPosition as integer
            set popoverHeight to item 2 of popoverSize as integer

            return (popoverX as text) & "," & (popoverY as text) & "," & (popoverWidth as text) & "," & (popoverHeight as text)
        end tell
    end tell
end openPopover

on closePopover()
    tell application "System Events"
        tell process "GoScope"
            set popoverWindow to my findWindowByIdentifier("popover")
            if popoverWindow is missing value then return "closed"

            set statusItem to my findStatusItem()
            if statusItem is missing value then error "status item with AXIdentifier status-item not found"
            click statusItem

            repeat 30 times
                delay 0.2
                if my findWindowByIdentifier("popover") is missing value then return "closed"
            end repeat

            error "popover did not close"
        end tell
    end tell
end closePopover

on run argv
    set action to "open"
    if (count of argv) > 0 then set action to item 1 of argv

    if action is "close" then return my closePopover()
    return my openPopover()
end run
