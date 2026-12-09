-- Drives the GoScope AppKit shell through System Events and asserts the
-- behaviours that unit tests cannot reach. Run it through scripts/qa-ui.sh,
-- which builds and relaunches the app first.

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

    on selectSettingsTab(root, identifier)
        set tabElement to my waitForIdentifier(root, identifier, 30)
        if tabElement is missing value then error "Settings tab " & identifier & " not found"
        set rowElement to tabElement
        repeat 6 times
            try
                set rowElement to value of attribute "AXParent" of rowElement
                if (value of attribute "AXRole" of rowElement) is "AXRow" then exit repeat
            end try
        end repeat
        try
            set value of attribute "AXSelected" of rowElement to true
        on error
            click tabElement
        end try
        return tabElement
    end selectSettingsTab
end using terms from

using terms from application "System Events"
    on accessibleText(element)
        set resultText to ""
        try
            set resultText to value of attribute "AXDescription" of element
        end try
        if resultText is "" then
            try
                set resultText to value of attribute "AXAttributedDescription" of element
            end try
        end if
        if resultText is "" then
            try
                set resultText to value of attribute "AXValue" of element
            end try
        end if
        if resultText is "" then
            try
                set resultText to value of attribute "AXTitle" of element
            end try
        end if
        return resultText
    end accessibleText

    on findButton(root, buttonTitle)
        try
            if role of root is "AXButton" and my accessibleText(root) is buttonTitle then
                return root
            end if
        end try

        try
            repeat with child in UI elements of root
                set found to my findButton(child, buttonTitle)
                if found is not missing value then return found
            end repeat
        end try

        return missing value
    end findButton

    on collectText(root)
        set resultText to ""
        try
            set resultText to my accessibleText(root)
        end try

        try
            repeat with child in UI elements of root
                set childText to my collectText(child)
                if childText is not "" then
                    set resultText to resultText & " " & childText
                end if
            end repeat
        end try

        return resultText
    end collectText
end using terms from

on hasDigit(theText)
    if theText is missing value then return false
    set s to theText as text
    repeat with d in {"0", "1", "2", "3", "4", "5", "6", "7", "8", "9"}
        if s contains (contents of d) then return true
    end repeat
    return false
end hasDigit

set statusItem to missing value
set popoverWindow to missing value
set settingsWindow to missing value
set keyField to missing value
set trigger to missing value
set offlineButton to missing value
set dashboardWindow to missing value
set forecastCheck to "no forecast displayed"
set dataCheck to "no data deletion check"
set oldClipboard to the clipboard

tell application "System Events"
    tell process "GoScope"
        set frontmost to true
        delay 0.3

        set menuBarCount to 0
        repeat 40 times
            set menuBarCount to count of menu bars
            if menuBarCount >= 2 then exit repeat
            delay 0.25
        end repeat
        if menuBarCount < 2 then error "GoScope status menu bar not found"

        repeat with itemRef in menu bar items of menu bar 2
            try
                if (value of attribute "AXIdentifier" of itemRef) is "status-item" then
                    set statusItem to contents of itemRef
                    exit repeat
                end if
            end try
        end repeat
        if statusItem is missing value then error "status item with AXIdentifier status-item not found"

        set statusTitle to ""
        try
            set statusTitle to value of attribute "AXTitle" of statusItem
        end try
        if statusTitle is not "" then error "status item title is not empty: " & statusTitle

        set statusDescription to ""
        try
            set statusDescription to value of attribute "AXDescription" of statusItem
        end try
        if my hasDigit(statusDescription) then error "status item accessibility label contains a number: " & statusDescription

        -- Reuse an open popover, otherwise open it from the status item.
        repeat with candidate in windows
            try
                if (value of attribute "AXIdentifier" of candidate) is "popover" then
                    set popoverWindow to window 1
                    exit repeat
                end if
            end try
        end repeat

        if popoverWindow is missing value then
            click statusItem
            repeat 20 times
                delay 0.2
                repeat with candidate in windows
                    try
                        if (value of attribute "AXIdentifier" of candidate) is "popover" then
                            set popoverWindow to window 1
                            exit repeat
                        end if
                    end try
                end repeat
                if popoverWindow is not missing value then exit repeat
            end repeat
        end if
        if popoverWindow is missing value then error "popover window with AXIdentifier popover did not open"

        -- The panel window is the 360 pt glass plus a 20 pt transparent shadow
        -- margin at the sides and bottom.
        set popoverSize to value of attribute "AXSize" of popoverWindow
        set popoverWidth to item 1 of popoverSize
        set expectedPopoverWidth to 360 + 2 * 20
        if popoverWidth is not expectedPopoverWidth then error "popover window width is " & popoverWidth & ", expected " & expectedPopoverWidth

        -- A forecast is present only when the stored readings are warm. When it
        -- is, the cells must not be colour-only: the combined element carries the
        -- range or the named warm-up/waiting state.
        set forecastElement to my findByIdentifier(popoverWindow, "popover-monthly-forecast")
        if forecastElement is not missing value then
            set forecastLabel to my accessibleText(forecastElement)
            if forecastLabel is "" then error "forecast accessibility label is empty"
            if forecastLabel does not contain "confidence" and forecastLabel does not contain "history" and forecastLabel does not contain "Waiting" and forecastLabel does not contain "paused" then
                error "forecast accessibility label does not name its state: " & forecastLabel
            end if
            set forecastCheck to "forecast label named its state"
        end if

        set settingsButton to my waitForIdentifier(popoverWindow, "popover-settings", 30)
        if settingsButton is missing value then error "popover Settings button not found"
        click settingsButton

        repeat 30 times
            delay 0.2
            repeat with candidate in windows
                try
                    if (value of attribute "AXIdentifier" of candidate) is "settings-window" then
                        set settingsWindow to contents of candidate
                        exit repeat
                    end if
                end try
            end repeat
            if settingsWindow is not missing value then exit repeat
        end repeat
        if settingsWindow is missing value then error "Settings window did not open"

        if (value of attribute "AXMain" of settingsWindow) is not true then error "Settings window is not the main window"

        set menuNames to name of every menu bar item of menu bar 1
        if menuNames does not contain "Edit" then error "Edit menu missing from menu bar 1"

        set appInfo to do shell script "lsappinfo info -app GoScope"
        if appInfo does not contain "type=\"UIElement\"" then error "GoScope is not UIElement while Settings is open"

        -- The Data pane owns the one destructive action. Exercise the alert
        -- without confirming: Cancel is the default, so Return must dismiss it
        -- and leave the stored key in place.
        my selectSettingsTab(settingsWindow, "settings-tab-data")

        set deleteButton to my waitForIdentifier(settingsWindow, "delete-local-data", 30)
        if deleteButton is missing value then error "Settings delete button not found"

        click deleteButton

        set deletionSheet to missing value
        repeat 30 times
            delay 0.2
            try
                if (count of sheets of settingsWindow) > 0 then
                    set deletionSheet to sheet 1 of settingsWindow
                    exit repeat
                end if
            end try
        end repeat
        if deletionSheet is missing value then error "delete confirmation sheet did not open"

        set sheetText to my collectText(deletionSheet)
        if sheetText does not contain "delete all local data" then
            error "delete confirmation title missing: " & sheetText
        end if
        if sheetText does not contain "account and preferences are unchanged" then
            error "delete confirmation message is missing the account/preferences note: " & sheetText
        end if
        if sheetText does not contain "undone" then
            error "delete confirmation message is missing irreversibility: " & sheetText
        end if

        set expectedDeletionAction to "Sign Out and Delete"
        if sheetText contains "No API key is stored" then set expectedDeletionAction to "Delete All Local Data"

        set defaultButton to missing value
        try
            set defaultButton to value of attribute "AXDefaultButton" of deletionSheet
        end try
        if defaultButton is missing value then error "delete confirmation has no default button"
        set defaultButtonText to my accessibleText(defaultButton)
        if defaultButtonText is not "Cancel" then
            error "delete confirmation default button is " & defaultButtonText
        end if

        set cancelButton to my findByIdentifier(deletionSheet, "delete-confirmation-cancel")
        if cancelButton is missing value then
            error "delete confirmation Cancel button has no stable identifier"
        end if
        set actionButton to my findByIdentifier(deletionSheet, "delete-confirmation-confirm")
        if actionButton is missing value then
            error "delete confirmation action button has no stable identifier"
        end if
        if my findButton(deletionSheet, "Cancel") is missing value then
            error "delete confirmation Cancel button not found"
        end if
        if my findButton(deletionSheet, expectedDeletionAction) is missing value then
            error "delete confirmation action button is not " & expectedDeletionAction
        end if

        keystroke return
        repeat 30 times
            delay 0.1
            if (count of sheets of settingsWindow) is 0 then exit repeat
        end repeat
        if (count of sheets of settingsWindow) > 0 then
            error "delete confirmation did not dismiss on Return"
        end if

        set dataCheck to "Data delete confirmation exposes copy and dismisses with default Cancel"
        my selectSettingsTab(settingsWindow, "settings-tab-connection")
        delay 0.5

        -- Wait for the connection state to expose key entry, or reuse it if it
        -- is already open from an earlier failed attempt.
        repeat 40 times
            set keyField to my findByIdentifier(settingsWindow, "key-field")
            if keyField is not missing value then exit repeat

            set trigger to my findByIdentifier(settingsWindow, "replace-key")
            if trigger is missing value then set trigger to my findByIdentifier(settingsWindow, "add-key")
            if trigger is not missing value then exit repeat

            delay 0.25
        end repeat

        if keyField is missing value and trigger is not missing value then
            click trigger
            set keyField to my waitForIdentifier(settingsWindow, "key-field", 30)
        end if

        if keyField is missing value then
            set offlineButton to my findByIdentifier(settingsWindow, "try-again")
            if offlineButton is not missing value then
                return "SKIP key entry: GoScope is offline (Try Again present). Status item, popover glass width 360, Settings, Edit menu, and UIElement checks passed."
            end if
            error "no key field, Add Key, or Replace Key control found"
        end if

        repeat 20 times
            if (value of attribute "AXFocused" of keyField) is true then exit repeat
            delay 0.1
        end repeat
        if (value of attribute "AXFocused" of keyField) is not true then error "key field is not focused"

        try
            set the clipboard to "sk-goscope-qa-paste"
            delay 0.2
            keystroke "v" using command down
            delay 0.7

            set submitButton to missing value
            repeat 20 times
                set submitButton to my findByIdentifier(settingsWindow, "submit-key")
                if submitButton is not missing value and enabled of submitButton is true then exit repeat
                delay 0.1
            end repeat
            if submitButton is missing value then error "Add button not found"
            if enabled of submitButton is not true then error "Add button stayed disabled after paste"

            set cancelButton to my findByIdentifier(settingsWindow, "cancel-key")
            if cancelButton is missing value then error "Cancel button not found"
            click cancelButton
            set the clipboard to oldClipboard
            delay 0.5

            if my findByIdentifier(settingsWindow, "key-field") is not missing value then error "key entry did not close after Cancel"
        on error errMsg number errNum
            set the clipboard to oldClipboard
            error errMsg number errNum
        end try

        -- Close Settings, then open the dashboard from the popover footer.
        set settingsCloseButton to my waitForIdentifier(settingsWindow, "settings-close", 30)
        if settingsCloseButton is missing value then error "Settings close button not found"
        click settingsCloseButton
        delay 0.5
        set settingsWindow to missing value
        repeat 20 times
            repeat with candidate in windows
                try
                    if (value of attribute "AXIdentifier" of candidate) is "settings-window" then
                        set settingsWindow to contents of candidate
                        exit repeat
                    end if
                end try
            end repeat
            if settingsWindow is missing value then exit repeat
            delay 0.2
        end repeat
        if settingsWindow is not missing value then error "Settings window did not close"

        set popoverWindow to missing value
        click statusItem
        repeat 30 times
            delay 0.2
            repeat with candidate in windows
                try
                    if (value of attribute "AXIdentifier" of candidate) is "popover" then
                        set popoverWindow to contents of candidate
                        exit repeat
                    end if
                end try
            end repeat
            if popoverWindow is not missing value then exit repeat
        end repeat
        if popoverWindow is missing value then error "popover did not reopen for the dashboard check"

        set dashboardButton to my waitForIdentifier(popoverWindow, "popover-dashboard", 30)
        if dashboardButton is missing value then error "popover Dashboard button not found"
        click dashboardButton

        repeat 40 times
            delay 0.2
            repeat with candidate in windows
                try
                    if (value of attribute "AXIdentifier" of candidate) is "dashboard-window" then
                        set dashboardWindow to contents of candidate
                        exit repeat
                    end if
                end try
            end repeat
            if dashboardWindow is not missing value then exit repeat
        end repeat
        if dashboardWindow is missing value then error "dashboard window did not open"
        if (value of attribute "AXMain" of dashboardWindow) is not true then error "dashboard window is not the main window"

        set isRegular to false
        repeat 20 times
            set appInfo to do shell script "lsappinfo info -app GoScope"
            if appInfo does not contain "type=\"UIElement\"" then
                set isRegular to true
                exit repeat
            end if
            delay 0.1
        end repeat
        if not isRegular then error "dashboard did not switch GoScope to a regular app"

        if my waitForIdentifier(dashboardWindow, "dashboard-destination-overview", 30) is missing value then error "dashboard sidebar Overview not found"
        if my waitForIdentifier(dashboardWindow, "dashboard-destination-usageHistory", 30) is missing value then error "dashboard sidebar Usage history not found"
        if my waitForIdentifier(dashboardWindow, "dashboard-destination-models", 30) is missing value then error "dashboard sidebar Models not found"
        if my waitForIdentifier(dashboardWindow, "dashboard-destination-forecasts", 30) is missing value then error "dashboard sidebar Forecasts not found"

        -- The native sidebar toggle must actually collapse and restore the sidebar.
        set hideSidebarButton to missing value
        repeat with candidate in buttons of toolbar 1 of dashboardWindow
            try
                if (value of attribute "AXDescription" of candidate) is "Hide Sidebar" then
                    set hideSidebarButton to contents of candidate
                    exit repeat
                end if
            end try
        end repeat
        if hideSidebarButton is missing value then error "sidebar collapse button not found"
        click hideSidebarButton

        set showSidebarButton to missing value
        repeat 20 times
            delay 0.2
            repeat with candidate in buttons of toolbar 1 of dashboardWindow
                try
                    if (value of attribute "AXDescription" of candidate) is "Show Sidebar" then
                        set showSidebarButton to contents of candidate
                        exit repeat
                    end if
                end try
            end repeat
            if showSidebarButton is not missing value then exit repeat
        end repeat
        if showSidebarButton is missing value then error "sidebar did not collapse"
        click showSidebarButton
        if my waitForIdentifier(dashboardWindow, "dashboard-destination-overview", 30) is missing value then error "sidebar did not expand"

        set dashboardCloseButton to my waitForIdentifier(dashboardWindow, "dashboard-close", 30)
        if dashboardCloseButton is missing value then error "dashboard close button not found"
        click dashboardCloseButton
        set isAccessory to false
        repeat 30 times
            set appInfo to do shell script "lsappinfo info -app GoScope"
            if appInfo contains "type=\"UIElement\"" then
                set isAccessory to true
                exit repeat
            end if
            delay 0.1
        end repeat
        if not isAccessory then error "closing the dashboard did not return GoScope to UIElement"

        set statusStillThere to false
        repeat 50 times
            repeat with itemRef in menu bar items of menu bar 2
                try
                    if (value of attribute "AXIdentifier" of itemRef) is "status-item" then
                        set statusStillThere to true
                        exit repeat
                    end if
                end try
            end repeat
            if statusStillThere then exit repeat
            delay 0.1
        end repeat
        if not statusStillThere then error "status item disappeared after closing the dashboard"

        return "PASS status item, popover glass width 360, " & forecastCheck & ", Settings main window, Edit menu, UIElement, " & dataCheck & ", key field focus, paste enables Add, Cancel closes, dashboard main window, regular activation round trip, sidebar destinations, sidebar collapse and restore. No key submitted."
    end tell
end tell
