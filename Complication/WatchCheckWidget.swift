import SwiftUI
import WidgetKit

struct CheckEntry: TimelineEntry {
    let date: Date
    let pet: PetSelection?
}

struct CheckTimeline: TimelineProvider {
    func placeholder(in context: Context) -> CheckEntry { CheckEntry(date: .now, pet: nil) }

    func getSnapshot(in context: Context, completion: @escaping (CheckEntry) -> Void) {
        completion(CheckEntry(date: .now, pet: PetSelection.loadShared()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CheckEntry>) -> Void) {
        let entry = CheckEntry(date: .now, pet: PetSelection.loadShared())
        completion(Timeline(entries: [entry], policy: .never))
    }
}

@main
struct WatchCheckWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: PetSelection.widgetKind, provider: CheckTimeline()) { entry in
            Group {
                if let pet = entry.pet, let image = pet.image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .padding(3)
                        .accessibilityLabel("開啟 AppleWatchGPT：\(pet.pet.name)")
                } else {
                    Image(systemName: "waveform")
                        .accessibilityLabel("開啟 AppleWatchGPT")
                }
            }
            .containerBackground(for: .widget) { AccessoryWidgetBackground() }
        }
        .configurationDisplayName("AppleWatchGPT 驗證")
        .description("從現有錶面開啟手錶驗證。")
        .supportedFamilies([.accessoryCircular])
    }
}
