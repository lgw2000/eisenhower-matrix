import Foundation
import Testing
@testable import MatrixCore

@Suite("AppSettings", .serialized)
struct AppSettingsTests {
    private func makeSettings() -> AppSettings {
        let defaults = UserDefaults(suiteName: "AppSettingsTests")!
        defaults.removePersistentDomain(forName: "AppSettingsTests")
        return AppSettings(defaults: defaults)
    }

    @Test func defaults() {
        let s = makeSettings()
        #expect(s.llmModeEnabled == false)
        #expect(s.ollamaBaseURL == "http://localhost:11434")
        #expect(s.ollamaModel == "")
    }

    @Test func roundTrip() {
        let s = makeSettings()
        s.llmModeEnabled = true
        s.ollamaBaseURL = "http://192.168.0.10:11434"
        s.ollamaModel = "llama3.1"
        #expect(s.llmModeEnabled == true)
        #expect(s.ollamaBaseURL == "http://192.168.0.10:11434")
        #expect(s.ollamaModel == "llama3.1")
    }

    @Test func emptyBaseURLFallsBackToDefault() {
        let s = makeSettings()
        s.ollamaBaseURL = "   "
        #expect(s.ollamaBaseURL == "http://localhost:11434")
    }
}
