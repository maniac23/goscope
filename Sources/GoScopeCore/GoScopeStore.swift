import Foundation
import Observation

/// The single source of app state. Views call intents; they never touch the API,
/// Keychain, or persistence directly.
@MainActor
@Observable
public final class GoScopeStore {
    public private(set) var connection: ConnectionState = .notConnected
    public private(set) var currentReading: MeterReading?
    public private(set) var keySuffix: String?
    public private(set) var lastCheckAt: Date?
    public private(set) var isRefreshing = false
    public private(set) var isValidatingKey = false
    public private(set) var isKeyEntryOpen = false
    public private(set) var keyValidationMessage: String?
    public private(set) var appearance: AppearancePreference

    private let api: any GoAPIClient
    private let credentials: any CredentialStore
    private let history: any MeterReadingStore
    private let preferences: any PreferenceStore
    private let clock: any Clock

    private var sessionKey: String?
    private var refreshTask: Task<Void, Never>?
    private var stateGeneration = 0

    public init(
        api: any GoAPIClient,
        credentials: any CredentialStore,
        history: any MeterReadingStore,
        preferences: any PreferenceStore,
        clock: any Clock
    ) {
        self.api = api
        self.credentials = credentials
        self.history = history
        self.preferences = preferences
        self.clock = clock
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

    public var isPaused: Bool {
        connection == .rejected || connection == .noUsageAccess
    }

    public var shouldAutoRefresh: Bool {
        sessionKey != nil && !isRefreshing && !isPaused
    }

    public var keyEndingText: String? {
        keySuffix.map { "Key ending \($0)" }
    }

    // MARK: Intents

    /// Launch entry point. A missing key makes no network call.
    public func start() async {
        appearance = preferences.appearance
        lastCheckAt = preferences.lastCheckAt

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
        }
        try? await history.prune(before: clock.now().addingTimeInterval(-30 * 86_400))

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
            let payload = try await api.fetchMeter(key: key)
            guard generation == stateGeneration else { return false }

            do {
                try credentials.saveKey(key)
            } catch {
                keyValidationMessage = "GoScope couldn’t save the key to the Keychain. Try again."
                return false
            }

            let now = clock.now()
            let reading = MeterReading(observedAt: now, payload: payload)
            sessionKey = key
            keySuffix = String(key.suffix(4))
            currentReading = reading
            connection = .connected
            lastCheckAt = now
            isKeyEntryOpen = false
            keyValidationMessage = nil
            preferences.lastCheckAt = now
            preferences.lastCheckOutcome = .connected

            try? await history.save(reading)
            try? await history.prune(before: now.addingTimeInterval(-30 * 86_400))
            return true
        } catch let error as APIError {
            guard generation == stateGeneration else { return false }

            switch error {
            case .forbidden:
                do {
                    try credentials.saveKey(key)
                } catch {
                    keyValidationMessage = "GoScope couldn’t save the key to the Keychain. Try again."
                    return false
                }

                let now = clock.now()
                sessionKey = key
                keySuffix = String(key.suffix(4))
                currentReading = nil
                connection = .noUsageAccess
                lastCheckAt = now
                isKeyEntryOpen = false
                keyValidationMessage = nil
                preferences.lastCheckAt = now
                preferences.lastCheckOutcome = .noUsageAccess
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

        sessionKey = nil
        keySuffix = nil
        currentReading = nil
        lastCheckAt = nil
        connection = .notConnected
        isKeyEntryOpen = false
        keyValidationMessage = nil
        isValidatingKey = false
    }

    public func setAppearance(_ appearance: AppearancePreference) {
        self.appearance = appearance
        preferences.appearance = appearance
    }

    // MARK: Refresh

    private func performRefresh() async {
        guard let key = sessionKey else {
            connection = .notConnected
            return
        }

        let generation = stateGeneration
        if currentReading == nil {
            connection = .checking
        }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let payload = try await api.fetchMeter(key: key)
            guard generation == stateGeneration else { return }

            let now = clock.now()
            let reading = MeterReading(observedAt: now, payload: payload)
            currentReading = reading
            connection = .connected
            recordCheck(at: now, outcome: .connected)

            try? await history.save(reading)
            try? await history.prune(before: now.addingTimeInterval(-30 * 86_400))
        } catch let error as APIError {
            guard generation == stateGeneration else { return }
            let now = clock.now()

            switch error {
            case .unauthorized:
                connection = .rejected
                recordCheck(at: now, outcome: .rejected)
            case .forbidden:
                connection = .noUsageAccess
                recordCheck(at: now, outcome: .noUsageAccess)
            case .transport:
                connection = .offline
                recordCheck(at: now, outcome: .offline)
            case .rateLimited, .badRequest, .serviceUnavailable, .decoding:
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

    private func recordCheck(at date: Date, outcome: ConnectionOutcome) {
        lastCheckAt = date
        preferences.lastCheckAt = date
        preferences.lastCheckOutcome = outcome
    }
}
