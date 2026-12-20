import Foundation

struct BundleLaunchOutcome {
    let accepted: Bool
    let message: String
}

enum BundleLaunchService {
    static func open(
        bundleIdentifier rawValue: String,
        completion: @escaping (BundleLaunchOutcome) -> Void
    ) {
        let bundleIdentifier = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)

        guard isPlausibleBundleIdentifier(bundleIdentifier) else {
            completion(
                BundleLaunchOutcome(
                    accepted: false,
                    message: "Invalid bundle identifier format. Use a reverse-DNS identifier, for example com.apple.Preferences."
                )
            )
            return
        }

        BLRequestLaunch(bundleIdentifier) { result in
            let accepted = (result["accepted"] as? NSNumber)?.boolValue ?? false
            let message = result["message"] as? String ?? "The runtime helper returned no details."
            let outcome = BundleLaunchOutcome(accepted: accepted, message: message)

            DispatchQueue.main.async {
                completion(outcome)
            }
        }
    }

    private static func isPlausibleBundleIdentifier(_ value: String) -> Bool {
        guard value.count <= 255 else { return false }
        let pattern = #"^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$"#
        return value.range(of: pattern, options: .regularExpression) != nil
    }
}
