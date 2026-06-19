import Foundation
import Observation

/// 앱 내 화면 이동 요청을 모으는 공유 라우터.
/// OpenIntent(openAppWhenRun)가 앱을 띄운 뒤 `request(_:)`로 목적지를 남기면,
/// MatrixView가 이를 관찰해 기존 딥링크 처리와 동일한 경로로 이동한다.
/// 인텐트와 앱은 같은 프로세스에서 실행되므로 싱글턴 공유가 안전하다.
@MainActor
@Observable
public final class AppNavigator {
    public static let shared = AppNavigator()

    /// 아직 처리되지 않은 이동 요청. 뷰가 소비한 뒤 nil로 되돌린다.
    public var pendingLink: DeepLink?

    private init() {}

    public func request(_ link: DeepLink) {
        pendingLink = link
    }

    /// 뷰가 요청을 소비할 때 호출 — 같은 목적지를 중복 처리하지 않도록 비운다.
    public func consume() -> DeepLink? {
        defer { pendingLink = nil }
        return pendingLink
    }
}
