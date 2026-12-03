import Foundation

public struct CollectibleGift: Codable, Equatable {
    public let id: String
    public var title: String
    public var model: String

    public init(id: String = UUID().uuidString, title: String, model: String) {
        self.id = id
        self.title = title
        self.model = model
    }
}

public extension Notification.Name {
    static let customVisualSettingsChanged = Notification.Name("CustomVisualSettingsChanged")
}

public final class CustomVisualManager {
    public static let shared = CustomVisualManager()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let isFakePremium = "cvm_is_fake_premium"
        static let customBalance = "cvm_custom_balance"
        static let virtualNumber = "cvm_virtual_number"
        static let collectibleGifts = "cvm_collectible_gifts"
    }

    private init() {}

    public var isFakePremiumEnabled: Bool {
        get { defaults.bool(forKey: Keys.isFakePremium) }
        set {
            defaults.set(newValue, forKey: Keys.isFakePremium)
            notifyChanged()
        }
    }

    public var customBalance: String {
        get { defaults.string(forKey: Keys.customBalance) ?? "0" }
        set {
            defaults.set(newValue, forKey: Keys.customBalance)
            notifyChanged()
        }
    }

    public var virtualNumber: String {
        get { defaults.string(forKey: Keys.virtualNumber) ?? "+888 0000 0000" }
        set {
            defaults.set(newValue, forKey: Keys.virtualNumber)
            notifyChanged()
        }
    }

    public var collectibleGifts: [CollectibleGift] {
        get {
            guard let data = defaults.data(forKey: Keys.collectibleGifts),
                  let decoded = try? JSONDecoder().decode([CollectibleGift].self, from: data) else {
                return []
            }
            return decoded
        }
        set {
            if let encoded = try? JSONEncoder().encode(newValue) {
                defaults.set(encoded, forKey: Keys.collectibleGifts)
                notifyChanged()
            }
        }
    }

    public func addGift(title: String, model: String) {
        var current = collectibleGifts
        current.append(CollectibleGift(title: title, model: model))
        collectibleGifts = current
    }

    public func removeGift(at index: Int) {
        var current = collectibleGifts
        guard current.indices.contains(index) else { return }
        current.remove(at: index)
        collectibleGifts = current
    }

    public func resetAll() {
        defaults.removeObject(forKey: Keys.isFakePremium)
        defaults.removeObject(forKey: Keys.customBalance)
        defaults.removeObject(forKey: Keys.virtualNumber)
        defaults.removeObject(forKey: Keys.collectibleGifts)
        notifyChanged()
    }

    private func notifyChanged() {
        NotificationCenter.default.post(name: .customVisualSettingsChanged, object: nil)
    }
}
