import Foundation

struct BundleLaunchOutcome {
    let accepted: Bool
    let message: String
}

enum BundleLaunchService {
    static func open(bundleIdentifier rawValue: String) -> BundleLaunchOutcome {
        let bundleIdentifier = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)

        guard isPlausibleBundleIdentifier(bundleIdentifier) else {
            return BundleLaunchOutcome(
                accepted: false,
                message: "Invalid bundle identifier format. Use a reverse-DNS identifier, for example com.apple.Preferences."
            )
        }

        guard let result = BLRequestLaunch(bundleIdentifier) as? [String: Any] else {
            return BundleLaunchOutcome(
                accepted: false,
                message: "The LaunchServices runtime helper returned no result."
            )
        }

        let accepted = (result["accepted"] as? NSNumber)?.boolValue ?? false
        let message = result["message"] as? String ?? "LaunchServices returned an unknown result."
        return BundleLaunchOutcome(accepted: accepted, message: message)
    }

    private static func isPlausibleBundleIdentifier(_ value: String) -> Bool {
        guard value.count <= 255 else { return false }
        let pattern = #"^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$"#
        return value.range(of: pattern, options: .regularExpression) != nil
    }
}
