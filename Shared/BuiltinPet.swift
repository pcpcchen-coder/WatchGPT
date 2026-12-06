import CoreGraphics
import Foundation
import ImageIO
#if os(watchOS)
import Security
#endif

enum BuiltinPet: String, CaseIterable, Codable, Identifiable {
    case codex, dewey, fireball, rocky, seedy, stacky, bsod
    case nullSignal = "null-signal"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .bsod: "BSOD"
        case .nullSignal: "Null Signal"
        default: rawValue.capitalized
        }
    }

    var spritesheet: URL {
        URL(string: "https://persistent.oaistatic.com/codex/pets/v1")!
            .appendingPathComponent("\(rawValue)-spritesheet-v4.webp")
    }
}

struct PetSelection: Codable, Equatable {
    static let contextKey = "builtinPet"
    static let widgetKind = "AppleWatchGPT.Check"
    private static let maxPayloadSize = 48 * 1024

    let pet: BuiltinPet
    let frame: Data

    var image: CGImage? { Self.decodeFrame(frame) }

    func encoded() throws -> Data {
        let data = try JSONEncoder().encode(self)
        guard data.count <= Self.maxPayloadSize else { throw PetAssetError.invalidFrame }
        return data
    }

    static func decode(_ data: Data?) -> Self? {
        guard let data, data.count <= maxPayloadSize,
              let selection = try? JSONDecoder().decode(Self.self, from: data),
              selection.image != nil else { return nil }
        return selection
    }

    #if os(watchOS)
    private static var sharedItem: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.georgechen.applewatchgpt.pet",
            kSecAttrAccount as String: "current"
        ]
    }

    static func loadShared() -> Self? {
        var query = sharedItem
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return decode(result as? Data)
    }

    func saveShared() throws {
        let data = try encoded()
        let value = [kSecValueData as String: data]
        let query = Self.sharedItem
        var status = SecItemUpdate(query as CFDictionary, value as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw PetAssetError.sharedStorageUnavailable }
    }
    #endif

    private static func decodeFrame(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width == 192, image.height == 208 else { return nil }
        return image
    }
}

enum PetAssetError: LocalizedError {
    case unavailable, invalidFrame, sharedStorageUnavailable

    var errorDescription: String? {
        switch self {
        case .unavailable: "無法下載 OpenAI 寵物圖集。"
        case .invalidFrame: "寵物圖集格式不符，請稍後再試。"
        case .sharedStorageUnavailable: "手錶小工具的共享空間無法使用。"
        }
    }
}
