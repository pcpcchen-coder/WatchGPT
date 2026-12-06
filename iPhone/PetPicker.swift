import ImageIO
import SwiftUI
import UniformTypeIdentifiers

struct PetPicker: View {
    @ObservedObject var connection: PhoneConnection
    @State private var requestedPet: BuiltinPet?
    @State private var isLoading = false
    @State private var error: String?
    @State private var retryCount = 0

    var body: some View {
        Section("官方內建寵物") {
            Picker("寵物", selection: $requestedPet) {
                if requestedPet == nil {
                    Text("尚未選擇").tag(nil as BuiltinPet?)
                }
                ForEach(BuiltinPet.allCases) { pet in
                    Text(pet.name).tag(Optional(pet))
                }
            }

            if let selection = connection.selection, let image = selection.image {
                HStack {
                    Spacer()
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .frame(height: 72)
                        .accessibilityLabel(selection.pet.name)
                    Spacer()
                }
            }

            if isLoading {
                ProgressView("正在下載寵物…")
            }
            if let error {
                Text(error).foregroundStyle(.secondary)
                Button("重試") { retryCount += 1 }
            }
        }
        .onAppear { requestedPet = connection.selection?.pet }
        .task(id: "\(requestedPet?.id ?? "")-\(retryCount)") { await loadSelection() }
    }

    private func loadSelection() async {
        guard let pet = requestedPet, connection.selection?.pet != pet else {
            isLoading = false
            error = nil
            return
        }
        isLoading = true
        error = nil
        defer {
            if requestedPet == pet { isLoading = false }
        }
        do {
            let selection = try await PetFrameDownload.selection(for: pet)
            try Task.checkCancellation()
            guard requestedPet == pet else { return }
            try connection.select(selection)
        } catch {
            if !Task.isCancelled { self.error = error.localizedDescription }
        }
    }
}

private enum PetFrameDownload {
    static func selection(for pet: BuiltinPet) async throws -> PetSelection {
        let (data, response) = try await URLSession.shared.data(from: pet.spritesheet)
        guard let response = response as? HTTPURLResponse, response.statusCode == 200,
              response.url?.host == "persistent.oaistatic.com", data.count <= 20 * 1024 * 1024 else {
            throw PetAssetError.unavailable
        }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil),
              sheet.width == 1536, sheet.height == 1872,
              let frame = sheet.cropping(to: CGRect(x: 0, y: 0, width: 192, height: 208)),
              let png = CFDataCreateMutable(nil, 0),
              let destination = CGImageDestinationCreateWithData(png, UTType.png.identifier as CFString, 1, nil) else {
            throw PetAssetError.invalidFrame
        }
        CGImageDestinationAddImage(destination, frame, nil)
        guard CGImageDestinationFinalize(destination) else { throw PetAssetError.invalidFrame }
        return PetSelection(pet: pet, frame: png as Data)
    }
}
