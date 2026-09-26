import Foundation

enum AppGroupStore {
    static let suiteName = "group.my.luvu.shared"

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: suiteName)
    }

    static var householdID: UUID? {
        get {
            defaults?.string(forKey: "household_id").flatMap(UUID.init(uuidString:))
        }
        set {
            defaults?.set(newValue?.uuidString, forKey: "household_id")
        }
    }

    static var partnerName: String? {
        get { defaults?.string(forKey: "partner_name") }
        set { defaults?.set(newValue, forKey: "partner_name") }
    }

    static var isAuthenticated: Bool {
        get { defaults?.bool(forKey: "is_authenticated") ?? false }
        set { defaults?.set(newValue, forKey: "is_authenticated") }
    }

    static func clear() {
        defaults?.removeObject(forKey: "household_id")
        defaults?.removeObject(forKey: "partner_name")
        defaults?.set(false, forKey: "is_authenticated")
    }
}
