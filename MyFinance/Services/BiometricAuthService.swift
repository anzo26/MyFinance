import Foundation
import LocalAuthentication

struct BiometricAuthService {
    func canAuthenticate() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)
    }

    func authenticate(reason: String = "Odkleni My Finance") async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Prekliči"

        do {
            return try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: reason
            )
        } catch {
            return false
        }
    }
}
