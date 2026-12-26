import Foundation
import LocalAuthentication
import Combine

/// 隐私空间解锁。原版用 LocalAuthentication（`PrivateLockView` / `PrivateSpaceModule`）；
/// iOS 版用设备生物识别或设备密码。
protocol PasscodeAuthenticating {
    func canAuthenticate() -> Bool
    func authenticate(reason: String) async -> Bool
}

final class DeviceAuthenticator: PasscodeAuthenticating {
    func canAuthenticate() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)
    }

    func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else { return false }
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        } catch {
            return false
        }
    }
}

/// 自动化测试用实现，永远通过，不触碰系统认证。
final class StubAuthenticator: PasscodeAuthenticating {
    var result: Bool
    init(result: Bool = true) { self.result = result }
    func canAuthenticate() -> Bool { true }
    func authenticate(reason: String) async -> Bool { result }
}

@MainActor
final class PrivacyLock: ObservableObject {
    @Published private(set) var isUnlocked = false
    @Published private(set) var lastError: String?

    private let authenticator: PasscodeAuthenticating

    init(authenticator: PasscodeAuthenticating = DeviceAuthenticator()) {
        self.authenticator = authenticator
    }

    var canAuthenticate: Bool { authenticator.canAuthenticate() }

    func unlock() async {
        if isUnlocked { return }
        guard authenticator.canAuthenticate() else {
            lastError = L("lock.unavailable")
            return
        }
        let ok = await authenticator.authenticate(reason: L("lock.reason"))
        isUnlocked = ok
        lastError = ok ? nil : L("lock.failed")
    }

    func lock() {
        isUnlocked = false
    }
}
