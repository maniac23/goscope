import Foundation
import Observation

/// The single source of app state. Views call intents; they never touch the API,
/// Keychain, or persistence directly.
@MainActor
@Observable
public final class GoScopeStore {
    public private(set) var connection: ConnectionState = .notConnected
    public private(set) var currentReading: MeterReading?
    public private(set) var recentReadings: [MeterReading] = []
    public private(set) var keySuffix: String?
    public private(set) var lastCheckAt: Date?
    public private(set) var lastSuccessAt: Date?
    public private(set) var isRefreshing = false
    public private(set) var isAsleep = false
    public private(set) var refreshFailure: RefreshFailure?
    public private(set) var isValidatingKey = false
    public private(set) var isKeyEntryOpen = false
    public private(set) var keyValidationMessage: String?
    public private(set) var appearance: AppearancePreference
    public private(set) var usageRecords: [UsageRecord] = []
    public private(set) var lastExportAt: Date?
    public private(set) var exportFailure: ExportFailure?
    public private(set) var exportPausedUntil: Date?
    public private(set) var isRefreshingExport = false
    /// Public catalog metadata, kept in memory only. Nil means the page falls
    /// back to export-only data rather than inventing metadata.
    public private(set) var modelCatalog: ModelCatalog?
    public private(set) var isRefreshingModelCatalog = false
    public private(set) var deletionFailure: DataDeletionFailure?

    private let api: any GoAPIClient
    private let credentials: any CredentialStore
    private let history: any MeterReadingStore
    private let usageHistory: any UsageRecordStore
    private let preferences: any PreferenceStore
    private let clock: any Clock
    private let log: any LogSink
    private let loginItem: LoginItemController

    private var sessionKey: String?
    private var refreshTask: Task<Void, Never>?
    private var exportRefreshTask: Task<Void, Never>?
    private var catalogRefreshTask: Task<Void, Never>?
    private var modelCatalogLastAttemptAt: Date?
    private var isRefreshAllInFlight = false
    private var stateGeneration = 0
    private var isDeletingLocalData = false
    public private(set) var keyReadFailed = false

    public init(
        api: any GoAPIClient,
        credentials: any CredentialStore,
        history: any MeterReadingStore,
        usageHistory: any UsageRecordStore,
        preferences: any PreferenceStore,
        clock: any Clock,
        loginItem: any LoginItemService,
        bundlePath: String,
        homeDirectory: String,
        log: any LogSink = NoopLogSink()
    ) {
        self.api = api
        self.credentials = credentials
        self.history = history
        self.usageHistory = usageHistory
        self.preferences = preferences
        self.clock = clock
        self.log = log
        self.loginItem = LoginItemController(
            service: loginItem,
            bundlePath: bundlePath,
            homeDirectory: homeDirectory,
            log: log
        )
        self.appearance = preferences.appearance
        self.lastExportAt = preferences.lastExportAt
        self.exportPausedUntil = preferences.exportPausedUntil
    }

    // MARK: Launch at login

    /// The General Startup row. Views render this shape rather than reading
    /// the login item or the install location themselves.
    public var launchAtLogin: LoginItemSettingsPresentation {
        loginItem.presentation
    }

    public func refreshLaunchAtLoginStatus() {
        loginItem.refreshStatus()
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        loginItem.setEnabled(enabled)
    }

    public func openLoginItemsSettings() {
        loginItem.openSystemSettings()
    }

    // MARK: Derived state

    public var meterFreshness: MeterFreshness {
        StatusDerivation.freshness(reading: currentReading, now: clock.now())
    }

    public var statusItemPresentation: StatusItemPresentation {
        StatusDerivation.statusItemPresentation(
            connection: connection,
            reading: currentReading,
            now: clock.now()
        )
    }

    public var statusItemState: StatusItemState {
        statusItemPresentation.state
    }

    /// The monthly forecast for the glance surfaces. It reads stored monthly
    /// percentages only and recomputes when the readings or the clock change.
    public func monthlyForecast(
        now: Date,
        timeZone: TimeZone = .current
    ) -> MonthlyForecastState {
        MonthlyForecastEngine.evaluate(
            readings: forecastReadings,
            now: now,
            timeZone: timeZone,
            periodAnchor: preferences.forecastPeriodAnchor
        )
    }

    /// The Forecasts page. It reads the same stored readings and the same
    /// glance forecast state as the popover, band, and Overview.
    public func forecastPage(
        now: Date,
        timeZone: TimeZone = .current
    ) -> ForecastPagePresentation {
        ForecastPagePresentation.derive(
            connection: connection,
            reading: currentReading,
            readings: recentReadings,
            forecastState: glanceForecastState(now: now, timeZone: timeZone),
            now: now
        )
    }

    private var forecastReadings: [MeterReading] {
        var readings = recentReadings
        if let currentReading,
           !readings.contains(where: { $0.observedAt == currentReading.observedAt })
        {
            readings.append(currentReading)
        }
        return readings
    }

    /// The forecast state shown by the glance surfaces. Like the popover's
    /// limit notice, it suppresses the forecast when any window is at a limit.
    public func glanceForecastState(
        now: Date,
        timeZone: TimeZone = .current
    ) -> MonthlyForecastState {
        guard let currentReading else { return .notEnoughHistory }
        if currentReading.windowAtLimit != nil { return .atLimit }
        return monthlyForecast(now: now, timeZone: timeZone)
    }

    /// The band and Overview forecast display, or nil when a limit notice owns
    /// the surface and there is no forecast to show.
    public func glanceMonthlyForecast(
        now: Date,
        timeZone: TimeZone = .current
    ) -> MonthlyForecastDisplay? {
        guard let currentReading, currentReading.windowAtLimit == nil else {
            return nil
        }
        return MonthlyForecastDisplay.derive(
            glanceForecastState(now: now, timeZone: timeZone),
            now: now
        )
    }

    public var statusWord: String {
        statusItemPresentation.word
    }

    /// The status item's VoiceOver label. Every state is a word, never a colour.
    public var statusItemAccessibilityLabel: String {
        statusItemPresentation.accessibilityLabel
    }

    public var isPaused: Bool {
        connection == .rejected || connection == .noUsageAccess
    }

    /// True once the last success is older than the target interval. Launch and wake
    /// catch-up use this exact target so a recent reading is not fetched again.
    public var isMeterDue: Bool {
        guard let lastSuccessAt else { return true }
        return clock.now().timeIntervalSince(lastSuccessAt) >= MeterCadence.interval
    }

    /// A cadence tick refreshes only with a key, while awake and unpaused, and only when the
    /// tick's tolerance makes it due. The tolerance absorbs response latency from the prior tick.
    public var shouldAutoRefresh: Bool {
        canRefresh && !isDeletingLocalData && !isRefreshing && !isAsleep && isMeterTickDue
    }

    /// Wake refreshes only when the last success is older than the meter cadence.
    public var shouldRefreshOnWake: Bool {
        canRefresh && isMeterDue
    }

    /// The export is due after its thirty-minute cadence, or at launch when no
    /// export has succeeded yet.
    public var isExportDue: Bool {
        guard let lastExportAt else { return true }
        return clock.now().timeIntervalSince(lastExportAt) >= ExportCadence.interval
    }

    public var shouldAutoRefreshExport: Bool {
        canRefreshExport && !isDeletingLocalData && !isRefreshingExport && !isAsleep && isExportTickDue
    }

    public var shouldRefreshExportOnWake: Bool {
        canRefreshExport && isExportDue
    }

    /// The public catalog is due once a day and is skipped while asleep or
    /// signed out. It still makes a network request, so a missing key must stay
    /// silent. A failed attempt waits for the next cadence rather than retrying
    /// on every tick.
    public var isModelCatalogDue: Bool {
        guard let modelCatalogLastAttemptAt else { return true }
        return clock.now().timeIntervalSince(modelCatalogLastAttemptAt)
            >= ModelCatalogCadence.interval - ModelCatalogCadence.tolerance
    }

    public var shouldAutoRefreshModelCatalog: Bool {
        isSignedIn && !isDeletingLocalData && !isAsleep && !isRefreshingModelCatalog && isModelCatalogDue
    }

    public var exportStatus: HistoryStatus {
        HistoryPresentation.status(
            lastExportAt: lastExportAt,
            failure: exportFailure,
            now: clock.now()
        )
    }

    /// True while automatic export retries have stopped: a rate limit, a
    /// rejected key, or a missing permission.
    public var isHistoryPaused: Bool {
        exportStatus.isPaused
    }

    /// True when the last export attempt failed. Settings warns and offers a
    /// manual retry in these states, including a transient outage.
    public var isHistoryFailure: Bool {
        exportStatus.isFailure
    }

    /// True while Settings' Refresh Now is between its meter and export checks,
    /// or while either check is in flight.
    public var isRefreshingAll: Bool {
        isRefreshAllInFlight || isRefreshing || isRefreshingExport
    }

    /// The History page's refresh label, help, and action, derived with the clock.
    public var historyRefreshControl: HistoryRefreshControl {
        HistoryRefreshControl.derive(
            status: exportStatus,
            isRefreshing: isRefreshingExport,
            now: clock.now()
        )
    }

    /// The manual retry Settings offers after a failed export. `nil` when the
    /// export is healthy, still waiting for its first check, or disabled (for
    /// example, while a key rejection needs Settings instead).
    public var historyRetryControl: HistoryRefreshControl? {
        let control = historyRefreshControl
        return isHistoryFailure && control.isEnabled ? control : nil
    }

    /// History freshness for status surfaces such as the band. `nil` until the first export.
    public var historyFreshnessText: String? {
        HistoryPresentation.exportFreshnessText(lastExportAt: lastExportAt, now: clock.now())
    }

    /// A short status for surfaces outside the History page. Paused sources name
    /// the reason, and a rate limit names its retry time. Once an export has
    /// succeeded, its last-success freshness stays visible.
    public var historyStatusText: String? {
        let freshness = historyFreshnessText
        switch exportStatus {
        case .waitingForFirstExport:
            return nil
        case .fresh, .stale:
            return freshness
        case .rateLimited(_, let retryAt):
            let retry = HistoryPresentation.retryDescription(
                retryAt: retryAt,
                now: clock.now()
            )
            let retryPhrase = lowercasedFirst(retry).trimmingCharacters(
                in: CharacterSet(charactersIn: ".")
            )
            return pausedStatus(retryPhrase, freshness: freshness)
        case .unauthorized:
            return pausedStatus("key rejected", freshness: freshness)
        case .forbidden:
            return pausedStatus("usage access needed", freshness: freshness)
        case .unavailable:
            return failedStatus("export unavailable", freshness: freshness)
        }
    }

    private func pausedStatus(_ reason: String, freshness: String?) -> String {
        statusText(prefix: "History paused", reason: reason, freshness: freshness)
    }

    private func failedStatus(_ reason: String, freshness: String?) -> String {
        statusText(prefix: "History couldn’t update", reason: reason, freshness: freshness)
    }

    private func statusText(prefix: String, reason: String, freshness: String?) -> String {
        var parts = [prefix, reason]
        if let core = freshnessCore(freshness) {
            parts.append(core)
        }
        return parts.joined(separator: " · ")
    }

    private func freshnessCore(_ freshness: String?) -> String? {
        guard let freshness else { return nil }
        if freshness.hasPrefix("History updated ") {
            return String(freshness.dropFirst("History updated ".count))
        }
        if freshness.hasPrefix("History · ") {
            return String(freshness.dropFirst("History · ".count))
        }
        return freshness
    }

    private func lowercasedFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.lowercased() + text.dropFirst()
    }

    public func historyPresentation(for range: HistoryRange) -> HistoryPresentation {
        HistoryPresentation.derive(
            records: usageRecords,
            range: range,
            now: clock.now(),
            lastExportAt: lastExportAt,
            failure: exportFailure
        )
    }

    public func modelsPresentation(
        range: ModelRange,
        query: String = "",
        family: String? = nil,
        freeOnly: Bool = false,
        grouping: ModelGrouping = .none,
        selectedID: String? = nil,
        timeZone: TimeZone = .current
    ) -> ModelsPresentation {
        ModelsPresentation.derive(
            records: usageRecords,
            catalog: modelCatalog,
            range: range,
            now: clock.now(),
            query: query,
            family: family,
            freeOnly: freeOnly,
            grouping: grouping,
            selectedID: selectedID,
            timeZone: timeZone
        )
    }

    private var isExportTickDue: Bool {
        guard let lastExportAt else { return true }
        return clock.now().timeIntervalSince(lastExportAt)
            >= ExportCadence.interval - ExportCadence.tolerance
    }

    private var canRefreshExport: Bool {
        guard sessionKey != nil else { return false }
        switch exportFailure {
        case .unauthorized, .forbidden:
            return false
        default:
            break
        }
        if let exportPausedUntil, exportPausedUntil > clock.now() {
            return false
        }
        return true
    }

    private var canRefresh: Bool {
        sessionKey != nil && !isPaused
    }

    private var isMeterTickDue: Bool {
        guard let lastSuccessAt else { return true }
        return clock.now().timeIntervalSince(lastSuccessAt) >= MeterCadence.interval - MeterCadence.tolerance
    }

    public var keyEndingText: String? {
        keySuffix.map { "Key ending \($0)" }
    }

    /// Whether a key may be stored. A Keychain read failure still offers the
    /// keyed deletion action so the user can remove an item GoScope could not
    /// read; only an explicit missing value means no key is stored.
    public var hasStoredKey: Bool {
        sessionKey != nil || keyReadFailed
    }

    /// Whether the store has a usable session key for network work.
    public var isSignedIn: Bool {
        sessionKey != nil
    }

    /// The app's cadence timer runs only while signed in and awake. The app
    /// delegates the decision so the timer policy stays testable in Core.
    public var shouldRunMeterTimer: Bool {
        isSignedIn && !isAsleep && !isDeletingLocalData
    }

    // MARK: Intents

    /// Launch entry point. A missing key makes no network call.
    public func start() async {
        appearance = preferences.appearance
        lastCheckAt = preferences.lastCheckAt
        lastSuccessAt = preferences.lastSuccessAt
        lastExportAt = preferences.lastExportAt
        exportPausedUntil = preferences.exportPausedUntil
        if let exportPausedUntil, exportPausedUntil <= clock.now() {
            self.exportPausedUntil = nil
            preferences.exportPausedUntil = nil
        }
        isAsleep = false
        let cutoff = clock.now().addingTimeInterval(-RetentionPolicy.interval)
        try? await history.prune(before: cutoff)
        recentReadings = (try? await history.readings(since: cutoff)) ?? []

        let usageCutoff = UsageRetention.cutoff(now: clock.now())
        try? await usageHistory.prune(before: usageCutoff)
        usageRecords = (try? await usageHistory.records(
            from: usageCutoff,
            through: .distantFuture
        )) ?? []

        let key: String?
        do {
            key = try credentials.readKey()?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            keyReadFailed = false
        } catch {
            keyReadFailed = true
            connection = .notConnected
            return
        }

        guard let key, !key.isEmpty else {
            keyReadFailed = false
            connection = .notConnected
            return
        }

        sessionKey = key
        keySuffix = String(key.suffix(4))

        if let reading = try? await history.latest() {
            currentReading = reading
            // Preferences are authoritative; a newer stored reading repairs a missed write
            // and gives installations from before the timestamp a migration value.
            if lastSuccessAt == nil || reading.observedAt > (lastSuccessAt ?? .distantPast) {
                lastSuccessAt = reading.observedAt
                preferences.lastSuccessAt = reading.observedAt
            }
        }

        switch preferences.lastCheckOutcome {
        case .rejected:
            connection = .rejected
            return
        case .noUsageAccess:
            connection = .noUsageAccess
            return
        default:
            break
        }

        if currentReading != nil, !isMeterDue {
            connection = preferences.lastCheckOutcome == .offline ? .offline : .connected
            await refreshExportIfNeeded()
            return
        }

        connection = .checking
        await refresh()
        await refreshExportIfNeeded()
    }

    /// Refreshes the meter. Concurrent calls join the in-flight request.
    public func refresh() async {
        guard !isDeletingLocalData else { return }
        if let refreshTask {
            await refreshTask.value
            return
        }

        let task = Task { @MainActor [weak self] in
            await self?.performRefresh()
            self?.refreshTask = nil
        }
        refreshTask = task
        await task.value
    }

    /// Manual check used while automatic refresh is paused.
    public func checkAgain() async {
        await refresh()
    }

    /// The Settings Refresh Now action: the meter and usage history, now.
    /// Automatic pause rules still apply, so a rejected key or a rate-limited
    /// export is not retried behind the user's back.
    public func refreshAll() async {
        guard !isRefreshAllInFlight else { return }
        isRefreshAllInFlight = true
        defer { isRefreshAllInFlight = false }
        await refresh()
        await refreshExport()
    }

    /// Manual history check after a 401 or 403. Automatic retries stay paused,
    /// but this one attempt checks whether the key or its permissions changed.
    public func checkHistoryAgain() async {
        switch exportFailure {
        case .unauthorized, .forbidden:
            exportFailure = nil
        default:
            break
        }
        await refresh()
        guard sessionKey != nil else { return }
        exportFailure = nil
        await refreshExport()
    }

    /// Requests a read unless there is no key or automatic refresh is paused.
    public func refreshUnlessPaused() async {
        guard sessionKey != nil, !isPaused else { return }
        await refresh()
    }

    /// Fetches the usage export. Concurrent calls join the in-flight request.
    /// A failed export never deletes or replaces stored records.
    public func refreshExport() async {
        guard !isDeletingLocalData else { return }
        if let exportRefreshTask {
            await exportRefreshTask.value
            return
        }

        guard canRefreshExport else { return }

        let task = Task { @MainActor [weak self] in
            await self?.performExportRefresh()
            self?.exportRefreshTask = nil
        }
        exportRefreshTask = task
        await task.value
    }

    /// Launch, wake, and cadence entry point. Fetches only when due.
    public func refreshExportIfNeeded() async {
        guard shouldAutoRefreshExport else { return }
        await refreshExport()
    }

    /// Runs the action the History refresh control currently offers. Shared by
    /// the History page and Settings so the retry policy lives in one place.
    public func runHistoryRefresh() async {
        switch historyRefreshControl.action {
        case .checkAgain:
            await checkHistoryAgain()
        case .refreshExport:
            await refreshExport()
        case nil:
            break
        }
    }

    /// Fetches the public model catalog while a key is stored. The result is
    /// kept in memory; a failure leaves any previous catalog in place.
    public func refreshModelCatalog() async {
        guard !isDeletingLocalData else { return }
        if let catalogRefreshTask {
            await catalogRefreshTask.value
            return
        }

        guard sessionKey != nil, !isAsleep, !isRefreshingModelCatalog else { return }

        let task = Task { @MainActor [weak self] in
            await self?.performModelCatalogRefresh()
            self?.catalogRefreshTask = nil
        }
        catalogRefreshTask = task
        await task.value
    }

    /// Launch and cadence entry point for the catalog.
    public func refreshModelCatalogIfNeeded() async {
        guard shouldAutoRefreshModelCatalog else { return }
        await refreshModelCatalog()
    }

    /// Called by the cadence timer. Refreshes the meter and export when due.
    public func handleTick() async {
        if shouldAutoRefresh {
            await refresh()
        }
        if shouldAutoRefreshExport {
            await refreshExport()
        }
    }

    /// Stops automatic cadence work while the Mac is asleep.
    public func systemWillSleep() {
        isAsleep = true
    }

    /// Resumes automatic cadence work and catches up once when each source is due.
    public func systemDidWake() async {
        isAsleep = false
        if shouldRefreshOnWake {
            await refresh()
        }
        if shouldRefreshExportOnWake {
            await refreshExport()
        }
    }

    /// Validates a pasted key with one meter request before storing it.
    /// Returns true when the key was stored (200 or 403).
    @discardableResult
    public func addKey(_ rawKey: String) async -> Bool {
        let key = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            isKeyEntryOpen = true
            keyValidationMessage = "Paste a Read only key first."
            return false
        }

        stateGeneration += 1
        let generation = stateGeneration
        isValidatingKey = true
        defer { isValidatingKey = false }

        do {
            let payload = try await api.usage(key: key)
            guard generation == stateGeneration else { return false }
            guard saveKeyToKeychain(key) else { return false }

            markKeyStored(key)
            isKeyEntryOpen = false
            keyValidationMessage = nil
            log.log(.info, source: "key", message: "stored after validation")
            exportFailure = nil
            exportPausedUntil = nil
            preferences.exportPausedUntil = nil
            await applyConnected(payload: payload, at: clock.now())
            await refreshExportIfNeeded()
            return true
        } catch let error as APIError {
            guard generation == stateGeneration else { return false }
            logFailure(error)

            switch error {
            case .forbidden:
                guard saveKeyToKeychain(key) else { return false }

                isKeyEntryOpen = false
                keyValidationMessage = nil
                log.log(.info, source: "key", message: "stored with no usage access")
                applyNoUsageAccess(key: key, at: clock.now())
                return true

            case .unauthorized:
                keyValidationMessage = "OpenCode Go didn’t accept this key. Check that it’s a Read only key and try again."
            case .transport:
                keyValidationMessage = "Couldn’t reach OpenCode Go. Check your connection and try again."
            case .rateLimited, .badRequest, .serviceUnavailable, .decoding:
                keyValidationMessage = "OpenCode Go couldn’t check that key right now. Try again in a moment."
            }
            isKeyEntryOpen = true
            return false
        } catch {
            log.log(.error, source: "key", message: "transport")
            keyValidationMessage = "Couldn’t reach OpenCode Go. Check your connection and try again."
            isKeyEntryOpen = true
            return false
        }
    }

    public func beginKeyEntry() {
        isKeyEntryOpen = true
        keyValidationMessage = nil
    }

    public func cancelKeyEntry() {
        isKeyEntryOpen = false
        keyValidationMessage = nil
    }

    /// Signs out by removing the key, meter readings, usage records, and stored
    /// refresh timestamps. Retained preferences (appearance, launch at login,
    /// window frame, and selected destination) live outside this method's scope
    /// and stay untouched.
    ///
    /// Histories are deleted before the key so a failed delete cannot strand
    /// local data behind a Keychain item that is already gone. Any failure
    /// leaves the signed-in state and retained data in place, sets
    /// `deletionFailure` for Settings to retry, and keeps the app usable.
    public func signOutAndDelete() async {
        deletionFailure = nil
        isDeletingLocalData = true
        defer { isDeletingLocalData = false }

        refreshTask?.cancel()
        exportRefreshTask?.cancel()
        catalogRefreshTask?.cancel()

        do {
            try await history.deleteAll()
        } catch {
            log.log(.error, source: "history", message: "delete failed")
            deletionFailure = .meterHistory
            return
        }

        do {
            try await usageHistory.deleteAll()
        } catch {
            log.log(.error, source: "usage", message: "delete failed")
            deletionFailure = .usageHistory
            return
        }

        do {
            try credentials.deleteKey()
        } catch {
            log.log(.error, source: "keychain", message: "delete failed")
            deletionFailure = .keychain
            return
        }

        stateGeneration += 1
        refreshTask = nil
        exportRefreshTask = nil
        catalogRefreshTask = nil
        keyReadFailed = false
        preferences.lastCheckAt = nil
        preferences.lastCheckOutcome = nil
        preferences.lastSuccessAt = nil
        preferences.lastExportAt = nil
        preferences.exportPausedUntil = nil
        preferences.forecastPeriodAnchor = nil

        sessionKey = nil
        keySuffix = nil
        currentReading = nil
        recentReadings = []
        lastCheckAt = nil
        lastSuccessAt = nil
        lastExportAt = nil
        exportFailure = nil
        exportPausedUntil = nil
        usageRecords = []
        modelCatalog = nil
        modelCatalogLastAttemptAt = nil
        isAsleep = false
        isRefreshing = false
        isRefreshingExport = false
        isRefreshingModelCatalog = false
        isRefreshAllInFlight = false
        refreshFailure = nil
        connection = .notConnected
        isKeyEntryOpen = false
        keyValidationMessage = nil
        isValidatingKey = false
    }

    public func setAppearance(_ appearance: AppearancePreference) {
        self.appearance = appearance
        preferences.appearance = appearance
    }

    // MARK: Refresh helpers

    private func saveKeyToKeychain(_ key: String) -> Bool {
        do {
            try credentials.saveKey(key)
            return true
        } catch {
            log.log(.error, source: "keychain", message: "save failed")
            keyValidationMessage = "GoScope couldn’t save the key to the Keychain. Try again."
            return false
        }
    }

    private func markKeyStored(_ key: String) {
        sessionKey = key
        keySuffix = String(key.suffix(4))
        keyReadFailed = false
        deletionFailure = nil
    }

    private func applyConnected(payload: MeterPayload, at now: Date) async {
        let reading = MeterReading(observedAt: now, payload: payload)
        captureForecastPeriodAnchor(
            previous: currentReading ?? recentReadings.last,
            next: reading
        )
        currentReading = reading
        connection = .connected
        refreshFailure = nil
        log.log(.info, source: "meter", message: "200")
        recordSuccess(at: now)
        await persist(reading, at: now)
    }

    /// A changed monthly reset means a new period began at the old window's
    /// reset instant. Capture it outside the 30-day history so pruning the last
    /// reading of the previous segment cannot move the Average.
    private func captureForecastPeriodAnchor(previous: MeterReading?, next: MeterReading) {
        guard
            let previous,
            previous.monthly.resetsAt != next.monthly.resetsAt,
            previous.observedAt < previous.monthly.resetsAt,
            previous.monthly.resetsAt <= next.observedAt
        else { return }

        preferences.forecastPeriodAnchor = ForecastPeriodAnchor(
            start: previous.monthly.resetsAt,
            resetsAt: next.monthly.resetsAt
        )
    }

    private func persist(_ reading: MeterReading, at now: Date) async {
        do {
            try await history.save(reading)
        } catch {
            log.log(.error, source: "history", message: "save failed")
            return
        }

        let cutoff = now.addingTimeInterval(-RetentionPolicy.interval)
        do {
            try await history.prune(before: cutoff)
        } catch {
            log.log(.error, source: "history", message: "prune failed")
        }

        recentReadings = (try? await history.readings(since: cutoff)) ?? recentReadings
    }

    private func applyNoUsageAccess(key: String, at now: Date) {
        markKeyStored(key)
        currentReading = nil
        connection = .noUsageAccess
        refreshFailure = nil
        recordCheck(at: now, outcome: .noUsageAccess)
    }

    // MARK: Refresh

    private func performRefresh() async {
        guard let key = sessionKey else {
            connection = .notConnected
            return
        }

        let generation = stateGeneration
        log.log(.info, source: "meter", message: "refresh started")
        if currentReading == nil {
            connection = .checking
        }
        refreshFailure = nil
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let payload = try await api.usage(key: key)
            guard generation == stateGeneration, !isDeletingLocalData else { return }
            await applyConnected(payload: payload, at: clock.now())
        } catch let error as APIError {
            guard generation == stateGeneration, !isDeletingLocalData else { return }
            logFailure(error)
            let now = clock.now()

            switch error {
            case .unauthorized:
                connection = .rejected
                recordCheck(at: now, outcome: .rejected)
            case .forbidden:
                connection = .noUsageAccess
                recordCheck(at: now, outcome: .noUsageAccess)
            case .transport:
                refreshFailure = .unreachable
                connection = .offline
                recordCheck(at: now, outcome: .offline)
            case .rateLimited, .badRequest, .serviceUnavailable, .decoding:
                refreshFailure = .unusableResponse
                if currentReading == nil {
                    connection = .offline
                    recordCheck(at: now, outcome: .offline)
                } else {
                    lastCheckAt = now
                    preferences.lastCheckAt = now
                }
            }
        } catch {
            guard generation == stateGeneration, !isDeletingLocalData else { return }
            log.log(.error, source: "meter", message: "transport")
            refreshFailure = .unreachable
            let now = clock.now()
            if currentReading == nil {
                connection = .offline
                recordCheck(at: now, outcome: .offline)
            } else {
                lastCheckAt = now
                preferences.lastCheckAt = now
            }
        }
    }

    private func recordSuccess(at date: Date) {
        lastSuccessAt = date
        preferences.lastSuccessAt = date
        recordCheck(at: date, outcome: .connected)
    }

    // MARK: Export refresh

    private func performModelCatalogRefresh() async {
        guard sessionKey != nil else { return }

        let generation = stateGeneration
        isRefreshingModelCatalog = true
        modelCatalogLastAttemptAt = clock.now()
        defer { isRefreshingModelCatalog = false }
        log.log(.info, source: "catalog", message: "refresh started")

        do {
            let catalog = try await api.modelCatalog()
            guard generation == stateGeneration, !isDeletingLocalData else { return }
            modelCatalog = catalog
            log.log(.info, source: "catalog", message: "200, \(catalog.entries.count) models")
        } catch let error as APIError {
            guard generation == stateGeneration, !isDeletingLocalData else { return }
            log.log(.error, source: "catalog", message: Self.code(for: error))
        } catch {
            guard generation == stateGeneration, !isDeletingLocalData else { return }
            log.log(.error, source: "catalog", message: "transport")
        }
    }

    private func performExportRefresh() async {
        guard let key = sessionKey else { return }

        let generation = stateGeneration
        exportFailure = nil
        isRefreshingExport = true
        defer { isRefreshingExport = false }
        log.log(.info, source: "export", message: "refresh started")

        do {
            let export = try await api.usageExport(key: key)
            guard generation == stateGeneration, !isDeletingLocalData else { return }

            let now = clock.now()
            let range = UsageRetention.fetchedRange(now: now)

            do {
                try await usageHistory.replace(
                    with: export.records,
                    from: range.lowerBound,
                    through: range.upperBound
                )
                let cutoff = UsageRetention.cutoff(now: now)
                try? await usageHistory.prune(before: cutoff)
                usageRecords = (try? await usageHistory.records(
                    from: cutoff,
                    through: .distantFuture
                )) ?? usageRecords
            } catch {
                log.log(.error, source: "usage history", message: "write failed")
                exportFailure = .unusableResponse
                return
            }

            guard generation == stateGeneration, !isDeletingLocalData else { return }
            lastExportAt = now
            preferences.lastExportAt = now
            exportPausedUntil = nil
            preferences.exportPausedUntil = nil
            log.log(
                .info,
                source: "export",
                message: "200, \(export.byteCount) bytes, \(export.sourceRows) source rows, "
                    + "\(export.records.count) records, \(export.skippedRows) skipped"
            )
        } catch let error as APIError {
            guard generation == stateGeneration, !isDeletingLocalData else { return }
            logExportFailure(error)
            let now = clock.now()

            switch error {
            case .rateLimited(let retryAfter):
                let retryAt = now.addingTimeInterval(retryAfter ?? ExportCadence.interval)
                exportPausedUntil = retryAt
                preferences.exportPausedUntil = retryAt
                exportFailure = .rateLimited(retryAt: retryAt)
            case .unauthorized:
                exportFailure = .unauthorized
            case .forbidden:
                exportFailure = .forbidden
            case .transport:
                exportFailure = .unreachable
            case .badRequest, .serviceUnavailable, .decoding:
                exportFailure = .unusableResponse
            }
        } catch {
            guard generation == stateGeneration, !isDeletingLocalData else { return }
            log.log(.error, source: "export", message: "transport")
            exportFailure = .unreachable
        }
    }

    private func logExportFailure(_ error: APIError) {
        log.log(.error, source: "export", message: Self.code(for: error))
    }

    private func recordCheck(at date: Date, outcome: ConnectionOutcome) {
        lastCheckAt = date
        preferences.lastCheckAt = date
        preferences.lastCheckOutcome = outcome
    }

    private func logFailure(_ error: APIError) {
        log.log(.error, source: "meter", message: Self.code(for: error))
    }

    private static func code(for error: APIError) -> String {
        switch error {
        case .unauthorized: "401"
        case .forbidden: "403"
        case .rateLimited: "429"
        case .badRequest: "400"
        case .serviceUnavailable: "503"
        case .transport: "transport"
        case .decoding: "decoding"
        }
    }
}
