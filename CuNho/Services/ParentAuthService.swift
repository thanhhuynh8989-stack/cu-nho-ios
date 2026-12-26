import Foundation
import LocalAuthentication

@MainActor
public final class ParentAuthService {
    public static let shared = ParentAuthService()
    private init() {}

    public var biometricType: LABiometryType {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .none
        }
        return context.biometryType
    }

    public var biometricDisplayName: String {
        switch biometricType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return "Sinh trắc học"
        }
    }

    public var biometricIconName: String {
        switch biometricType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        default: return "lock.shield.fill"
        }
    }

    public var canUseBiometrics: Bool {
        biometricType != .none
    }

    public func authenticateWithBiometrics(reason: String = "Xác nhận phụ huynh để tiếp tục") async -> Bool {
        let context = LAContext()
        context.localizedFallbackTitle = "Dùng mã PIN"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }
        do {
            return try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
        } catch {
            return false
        }
    }
}
