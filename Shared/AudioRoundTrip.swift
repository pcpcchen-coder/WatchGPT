import Foundation

struct AudioRoundTrip {
    static let maxBytes = 48 * 1024

    enum PhoneState: UInt8 {
        case foreground = 1
        case background = 2
        case inactive = 3

        var label: String {
            switch self {
            case .foreground: "iPhone App 在前景"
            case .background: "iPhone App 在背景"
            case .inactive: "iPhone App 暫非作用中"
            }
        }
    }

    let audio: Data
    let phoneState: PhoneState

    static func accepts(_ audio: Data) -> Bool {
        !audio.isEmpty && audio.count <= maxBytes
    }

    var reply: Data {
        Data([phoneState.rawValue]) + audio
    }

    init(audio: Data, phoneState: PhoneState) {
        self.audio = audio
        self.phoneState = phoneState
    }

    init?(reply: Data, matching sentAudio: Data) {
        guard let byte = reply.first, let state = PhoneState(rawValue: byte),
              reply.count == sentAudio.count + 1,
              reply.dropFirst() == sentAudio else { return nil }

        audio = Data(reply.dropFirst())
        phoneState = state
    }
}
