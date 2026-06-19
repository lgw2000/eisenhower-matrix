import Foundation

/// SettingsView의 @AppStorage와 키를 공유한다.
public enum SettingsKeys {
    public static let llmModeEnabled = "llmModeEnabled"
    public static let ollamaBaseURL = "ollamaBaseURL"
    public static let ollamaModel = "ollamaModel"
    public static let morningSummaryEnabled = "morningSummaryEnabled"
    public static let morningSummaryHour = "morningSummaryHour"
    public static let weeklyReviewEnabled = "weeklyReviewEnabled"
    public static let onboardingDone = "onboardingDone"
    public static let autoPromoteEnabled = "autoPromoteEnabled"
    public static let autoArchiveEnabled = "autoArchiveEnabled"
}

public struct AppSettings {
    public static let defaultBaseURL = "http://localhost:11434"

    /// App Group 공유 스토리지. 시뮬레이터/실기기 공통.
    public static var shared: AppSettings {
        AppSettings(defaults: UserDefaults(suiteName: AppGroup.id) ?? .standard)
    }

    public let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public var llmModeEnabled: Bool {
        get { defaults.bool(forKey: SettingsKeys.llmModeEnabled) }
        nonmutating set { defaults.set(newValue, forKey: SettingsKeys.llmModeEnabled) }
    }

    public var ollamaBaseURL: String {
        get {
            let raw = defaults.string(forKey: SettingsKeys.ollamaBaseURL)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return raw.isEmpty ? Self.defaultBaseURL : raw
        }
        nonmutating set { defaults.set(newValue, forKey: SettingsKeys.ollamaBaseURL) }
    }

    public var ollamaModel: String {
        get { defaults.string(forKey: SettingsKeys.ollamaModel) ?? "" }
        nonmutating set { defaults.set(newValue, forKey: SettingsKeys.ollamaModel) }
    }

    /// 매일 아침 요약 알림 사용 여부.
    public var morningSummaryEnabled: Bool {
        get { defaults.bool(forKey: SettingsKeys.morningSummaryEnabled) }
        nonmutating set { defaults.set(newValue, forKey: SettingsKeys.morningSummaryEnabled) }
    }

    /// 아침 요약 시각(시). 미설정이면 오전 8시.
    public var morningSummaryHour: Int {
        get {
            let h = defaults.integer(forKey: SettingsKeys.morningSummaryHour)
            return (6...11).contains(h) ? h : 8
        }
        nonmutating set { defaults.set(newValue, forKey: SettingsKeys.morningSummaryHour) }
    }
}
