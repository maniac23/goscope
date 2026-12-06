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

    private let api: any GoAPIClient
    private let credentials: any CredentialStore
    private let history: any MeterReadingStore
    private let preferences: any PreferenceStore
    private let clock: any Clock
    private let log: any LogSink

    private var sessionKey: String?
    private var refreshTask: Task<Void, Never>?
    private var stateGeneration = 0

    public init(
        api: any GoAPIClient,
        credentials: any CredentialStore,
        history: any MeterReadingStore,
        preferences: any PreferenceStore,
        clock: any Clock,
        log: any LogSink = NoopLogSink()
    ) {
        self.api = api
        self.credentials = credentials
        self.history = history
        self.preferences = preferences
        self.clock = clock
        self.log = log
        self.appearance = preferences.appearance
    }

    // MARK: Derived state

    public var meterFreshness: MeterFreshness {
        StatusDerivation.freshness(reading: currentReading, now: clock.now())
    }

    public var statusItemState: StatusItemState {
        StatusDerivation.statusItem(
            connection: connection,
            reading: currentReading,
            now: clock.now()
        )
    }

    public var statusWord: String {
        StatusDerivation.statusWord(
            connection: connection,
            reading: currentReading,
            now: clock.now()
        )
    }

    /// The status item's VoiceOver label. Every state is a word, never a colour.
    public var statusItemAccessibilityLabel: String {
        StatusDerivation.statusItemAccessibilityLabel(
            connection: connection,
            reading: currentReading,
            now: clock.now()
        )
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
        canRefresh && !isRefreshing && !isAsleep && isMeterTickDue
    }

    /// Wake refreshes only when the last success is older than the meter cadence.
    public var shouldRefreshOnWake: Bool {
        canRefresh && isMeterDue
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

    // MARK: Intents

    /// Launch entry point. A missing key makes no network call.
    public func start() async {
        appearance = preferences.appearance
        lastCheckAt = preferences.lastCheckAt
        lastSuccessAt = preferences.lastSuccessAt
        isAsleep = false
        let cutoff = clock.now().addingTimeInterval(-RetentionPolicy.interval)
        try? await history.prune(before: cutoff)
        recentReadings = (try? await history.readings(since: cutoff)) ?? []

        let key: String?
        do {
            key = try credentials.readKey()?
                .trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            connection = .notConnected
            return
        }

        guard let key, !key.isEmpty else {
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
            return
        }

        connection = .checking
        await refresh()
    }

    /// Refreshes the meter. Concurrent calls join the in-flight request.
    public func refresh() async {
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

    /// Requests a read unless there is no key or automatic refresh is paused.
    public func refreshUnlessPaused() async {
        guard sessionKey != nil, !isPaused else { return }
        await refresh()
    }

    /// Called by the cadence timer. Refreshes only when the meter is due.
    public func handleTick() async {
        guard shouldAutoRefresh else { return }
        await refresh()
    }

    /// Stops automatic cadence work while the Mac is asleep.
    public func systemWillSleep() {
        isAsleep = true
    }

    /// Resumes automatic cadence work and catches up once when the meter is due.
    public func systemDidWake() async {
        isAsleep = false
        guard shouldRefreshOnWake else { return }
        await refresh()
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
            await applyConnected(payload: payload, at: clock.now())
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

    /// Removes the key, readings, and stored check timestamps. Preferences stay.
    public func signOutAndDelete() async {
        refreshTask?.cancel()
        refreshTask = nil
        stateGeneration += 1

        try? credentials.deleteKey()
        try? await history.deleteAll()

        preferences.lastCheckAt = nil
        preferences.lastCheckOutcome = nil
        preferences.lastSuccessAt = nil

        sessionKey = nil
        keySuffix = nil
        currentReading = nil
        recentReadings = []
        lastCheckAt = nil
        lastSuccessAt = nil
        isAsleep = false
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
    }

    private func applyConnected(payload: MeterPayload, at now: Date) async {
        let reading = MeterReading(observedAt: now, payload: payload)
        currentReading = reading
        connection = .connected
        refreshFailure = nil
        log.log(.info, source: "meter", message: "200")
        recordSuccess(at: now)
        await persist(reading, at: now)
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
            guard generation == stateGeneration else { return }
            await applyConnected(payload: payload, at: clock.now())
        } catch let error as APIError {
            guard generation == stateGeneration else { return }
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
            guard generation == stateGeneration else { return }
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

    private func recordCheck(at date: Date, outcome: ConnectionOutcome) {
        lastCheckAt = date
        preferences.lastCheckAt = date
        preferences.lastCheckOutcome = outcome
    }

    private func logFailure(_ error: APIError) {
        let message: String
        switch error {
        case .unauthorized: message = "401"
        case .forbidden: message = "403"
        case .rateLimited: message = "429"
        case .badRequest: message = "400"
        case .serviceUnavailable: message = "503"
        case .transport: message = "transport"
        case .decoding: message = "decoding"
        }
        log.log(.error, source: "meter", message: message)
    }
}
