import Foundation

enum AppIdentity {
    static let bundleID = "io.github.maniac23.goscope"
    static let keychainService = bundleID
    static let keychainAccount = "opencode-go-api-key"
    static let displayName = "GoScope"
    static let version = "1.0.0"
    static let build = "1"
    static let author = "Mikhail Tukai"
    static let consoleURL = URL(string: "https://opencode.ai/console")!
    static let documentationURL = URL(string: "https://github.com/maniac23/goscope")!
}
