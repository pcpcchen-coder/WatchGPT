import SwiftUI
import WidgetKit

struct CheckEntry: TimelineEntry {
    let date: Date
}

struct CheckTimeline: TimelineProvider {
    func placeholder(in context: Context) -> CheckEntry { CheckEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (CheckEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CheckEntry>) -> Void) {
        completion(Timeline(entries: [placeholder(in: context)], policy: .never))
    }
}

@main
struct WatchCheckWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AppleWatchGPT.Check", provider: CheckTimeline()) { _ in
            Label("驗證", systemImage: "waveform")
                .labelStyle(.iconOnly)
                .accessibilityLabel("開啟 AppleWatchGPT 驗證")
                .containerBackground(for: .widget) { AccessoryWidgetBackground() }
        }
        .configurationDisplayName("AppleWatchGPT 驗證")
        .description("從現有錶面開啟手錶驗證。")
        .supportedFamilies([.accessoryCircular])
    }
}
