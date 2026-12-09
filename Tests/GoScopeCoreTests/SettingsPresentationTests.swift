import AppKit
import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Settings presentation")
struct SettingsPresentationTests {
    @Test("refresh targets list the meter, history, and models in order")
    func refreshTargets() {
        #expect(SettingsRefreshTarget.allCases == [.allowance, .usageHistory, .models])

        #expect(SettingsRefreshTarget.allowance.name == "Allowance")
        #expect(SettingsRefreshTarget.allowance.detail == "The live meter.")
        #expect(SettingsRefreshTarget.usageHistory.name == "Usage history")
        #expect(SettingsRefreshTarget.usageHistory.detail == "Daily requests and tokens.")
        #expect(SettingsRefreshTarget.models.name == "Models")
        #expect(SettingsRefreshTarget.models.detail == "Names, families, and prices from the catalog.")
    }

    @Test("cadence copy follows the Core cadence constants")
    func cadenceFollowsConstants() {
        #expect(SettingsRefreshTarget.allowance.cadence == "about every 5 minutes")
        #expect(SettingsRefreshTarget.usageHistory.cadence == "about every 30 minutes")
        #expect(SettingsRefreshTarget.models.cadence == "about once a day")

        #expect(MeterCadence.interval == 5 * 60)
        #expect(ExportCadence.interval == 30 * 60)
        #expect(ModelCatalogCadence.interval == 24 * 60 * 60)
    }

    @Test("retention and storage copy follow the Core retention constant")
    func dataValues() {
        #expect(UsageRetention.days == 30)
        #expect(SettingsPresentation.retentionValue == "Keep 30 days")
        #expect(SettingsPresentation.storageValue == "This Mac only")
        #expect(SettingsPresentation.historyNotFetchedValue == "Not fetched yet")
    }
}

@MainActor
@Suite("Appearance preference")
struct AppearancePreferenceTests {
    @Test("each preference maps to the matching AppKit appearance name")
    func appKitNames() {
        #expect(AppearancePreference.system.appearanceName == nil)
        #expect(AppearancePreference.light.appearanceName == NSAppearance.Name.aqua.rawValue)
        #expect(AppearancePreference.dark.appearanceName == NSAppearance.Name.darkAqua.rawValue)
    }

    @Test("appearance persists through the preference store across launch")
    func appearancePersistsAcrossLaunch() {
        let preferences = FakePreferenceStore()
        let transport = StubHTTPTransport(status: 200, data: Data())

        let first = StoreFactory.make(
            transport: transport,
            preferences: preferences
        )
        first.setAppearance(.dark)

        #expect(preferences.appearance == .dark)
        #expect(first.appearance == .dark)

        let relaunched = StoreFactory.make(
            transport: transport,
            preferences: preferences
        )
        #expect(relaunched.appearance == .dark)
    }
}
