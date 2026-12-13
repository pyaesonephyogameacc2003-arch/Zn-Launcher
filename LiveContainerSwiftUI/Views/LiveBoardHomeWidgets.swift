import SwiftUI
import UIKit
import ImageIO
import Combine

/// Widget photos are owned copies, not links into the user's Photos library.
@MainActor final class LiveBoardWidgetPhotos: ObservableObject {
    static let shared = LiveBoardWidgetPhotos()
    private let cache = NSCache<NSString, UIImage>()
    init() { cache.countLimit = 12; cache.totalCostLimit = 32 * 1024 * 1024 }
    var directory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Strata/Widgets", isDirectory: true)
    }
    private func url(_ name: String) -> URL? {
        guard name.hasSuffix(".jpg"), UUID(uuidString: String(name.dropLast(4))) != nil else { return nil }
        return directory.appendingPathComponent(name)
    }
    func image(_ name: String?) -> UIImage? {
        guard let name, let file = url(name) else { return nil }
        if let image = cache.object(forKey: name as NSString) { return image }
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1024] as CFDictionary) else { return nil }
        let image = UIImage(cgImage: cg)
        cache.setObject(image, forKey: name as NSString, cost: cg.bytesPerRow * cg.height)
        return image
    }
    func save(_ image: UIImage) throws -> String {
        guard image.size.width > 0, image.size.height > 0 else { throw CocoaError(.fileReadCorruptFile) }
        let factor = min(1, 2000 / max(image.size.width, image.size.height))
        let size = CGSize(width: max(1, image.size.width * factor), height: max(1, image.size.height * factor))
        let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true
        let copy = UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        guard let data = copy.jpegData(compressionQuality: 0.9) else { throw CocoaError(.fileWriteUnknown) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let name = UUID().uuidString + ".jpg"
        try data.write(to: directory.appendingPathComponent(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        // Decode only a display-sized thumbnail when this photo first appears.
        cache.removeObject(forKey: name as NSString)
        return name
    }
    func remove(_ name: String?) {
        guard let name, let file = url(name) else { return }
        try? FileManager.default.removeItem(at: file); cache.removeObject(forKey: name as NSString)
    }
}

extension LiveBoardHomeLayout.Widget.Kind {
    var title: String {
        switch self { case .photo: return "Photos"; case .clock: return "Clock"; case .calendar: return "Calendar"; case .battery: return "Batteries"; case .worldClock: return "World Clock"; case .weather: return "Weather"; case .notes: return "Notes"; case .reminders: return "Reminders" }
    }
    var symbol: String {
        switch self { case .photo: return "photo.on.rectangle"; case .clock: return "clock"; case .calendar: return "calendar"; case .battery: return "battery.100percent"; case .worldClock: return "globe"; case .weather: return "cloud.sun.fill"; case .notes: return "note.text"; case .reminders: return "checklist" }
    }
}

struct LiveBoardHomeWidgetCard: View {
    let widget: LiveBoardHomeLayout.Widget
    var photo: UIImage?
    @State private var batteryLevel: Float = -1
    @State private var batteryCharging = false
    @State private var weatherTemperature: Double?
    @State private var weatherCode: Int?
    @State private var weatherUnavailable = false
    @AppStorage private var completedReminderIndexes: String

    init(widget: LiveBoardHomeLayout.Widget, photo: UIImage?) {
        self.widget = widget
        self.photo = photo
        _completedReminderIndexes = AppStorage(wrappedValue: "[]", "ZNWidgetReminders-" + widget.id, store: LCUtils.appGroupUserDefault)
    }

    private var reminderLines: [String] {
        (widget.remindersText ?? "").components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }.prefix(5).map { $0 }
    }
    private var completedSet: Set<Int> {
        Set((try? JSONDecoder().decode([Int].self, from: Data(completedReminderIndexes.utf8))) ?? [])
    }
    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            GeometryReader { geometry in
                Group {
                    if widget.kind == .photo {
                        if let photo {
                            Image(uiImage: photo).resizable().scaledToFill().frame(width: geometry.size.width, height: geometry.size.height).clipped()
                        } else {
                            VStack(spacing: 12) { Image(systemName: "photo").font(.largeTitle); Text("Choose Photo").font(.caption) }.frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    } else if widget.kind == .clock {
                        HStack(spacing: 14) {
                            analogClock(timeline.date).frame(width: min(geometry.size.height - 28, geometry.size.width - 28), height: min(geometry.size.height - 28, geometry.size.width - 28))
                            if widget.size != .small {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(timeline.date, style: .time).font(.system(size: 30, weight: .light, design: .rounded)).minimumScaleFactor(0.7)
                                    Text(timeline.date, format: .dateTime.weekday(.wide)).font(.subheadline).foregroundStyle(.white.opacity(0.7))
                                }.frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }.padding(14)
                    } else if widget.kind == .calendar {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(timeline.date, format: .dateTime.weekday(.wide)).textCase(.uppercase).font(.system(size: 12, weight: .semibold)).foregroundStyle(.red)
                                Text(timeline.date, format: .dateTime.day()).font(.system(size: 58, weight: .light, design: .rounded))
                                Text(timeline.date, format: .dateTime.month(.wide)).font(.system(size: 14, weight: .medium))
                            }
                            if widget.size != .small {
                                Spacer(minLength: 16)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(timeline.date, format: .dateTime.year()).font(.headline)
                                    Text(timeline.date, format: .dateTime.month(.wide).day()).font(.subheadline)
                                    Text("Today").font(.caption).foregroundStyle(.white.opacity(0.65))
                                }
                            }
                            Spacer(minLength: 0)
                        }.padding(18)
                    } else if widget.kind == .worldClock {
                        VStack(alignment: .leading, spacing: 9) {
                            Text("WORLD CLOCK").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.65))
                            worldClockRow("Tokyo", zone: "Asia/Tokyo", date: timeline.date)
                            worldClockRow("Yangon", zone: "Asia/Yangon", date: timeline.date)
                            worldClockRow("New York", zone: "America/New_York", date: timeline.date)
                            Spacer(minLength: 0)
                        }.padding(16)
                    } else if widget.kind == .weather {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("YANGON").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.65))
                            Spacer(minLength: 0)
                            HStack(alignment: .center, spacing: 10) {
                                Image(systemName: weatherSymbol).font(.system(size: 34, weight: .light))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(weatherTemperature.map { "\(Int($0.rounded()))°" } ?? (weatherUnavailable ? "Unavailable" : "—"))
                                        .font(.system(size: 34, weight: .light, design: .rounded)).minimumScaleFactor(0.65)
                                    Text(weatherSummary).font(.caption).foregroundStyle(.white.opacity(0.75)).lineLimit(1)
                                }
                            }
                            Spacer(minLength: 0)
                            Text("Live weather · Open-Meteo").font(.system(size: 9)).foregroundStyle(.white.opacity(0.5))
                        }.padding(16)
                    } else if widget.kind == .notes {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("NOTES", systemImage: "note.text").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.7))
                            Text((widget.noteText ?? "").isEmpty ? "Tap to add a note" : (widget.noteText ?? ""))
                                .font(.system(size: 15, weight: .medium)).lineLimit(widget.size == .large ? 9 : 4)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        }.padding(16)
                    } else if widget.kind == .reminders {
                        VStack(alignment: .leading, spacing: 7) {
                            Label("REMINDERS", systemImage: "checklist").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.7))
                            if reminderLines.isEmpty {
                                Text("Tap to add reminders").font(.caption).foregroundStyle(.white.opacity(0.7))
                            } else {
                                ForEach(Array(reminderLines.enumerated()), id: \.offset) { index, item in
                                    Button { toggleReminder(index) } label: {
                                        HStack(spacing: 7) {
                                            Image(systemName: completedSet.contains(index) ? "checkmark.circle.fill" : "circle")
                                                .foregroundStyle(completedSet.contains(index) ? .green : .white.opacity(0.7))
                                            Text(item).lineLimit(1).foregroundStyle(.white).overlay(alignment: .center) { if completedSet.contains(index) { Rectangle().fill(.white.opacity(0.8)).frame(height: 1) } }
                                            Spacer(minLength: 0)
                                        }.font(.system(size: 12, weight: .medium))
                                    }.buttonStyle(.plain)
                                }
                            }
                            Spacer(minLength: 0)
                        }.padding(16)
                    } else {
                        battery
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
        }
        .modifier(LiveBoardWidgetBackground(appearance: widget.appearance))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .onAppear {
            if widget.kind == .battery { UIDevice.current.isBatteryMonitoringEnabled = true; refreshBattery() }
            if widget.kind == .weather { Task { await refreshWeather() } }
        }
        .onReceive(Timer.publish(every: 900, on: .main, in: .common).autoconnect()) { _ in
            if widget.kind == .weather { Task { await refreshWeather() } }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)) { _ in refreshBattery() }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)) { _ in refreshBattery() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(widget.kind.title + " widget")
    }
    private func analogClock(_ date: Date) -> some View {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minute = Double(components.minute ?? 0), hour = Double((components.hour ?? 0) % 12)
        return GeometryReader { g in
            let radius = g.size.width / 2
            ZStack {
                Circle().fill(.white)
                ForEach(1...12, id: \.self) { n in
                    Text("\(n)").font(.system(size: max(9, radius * 0.23), weight: .medium, design: .rounded)).foregroundStyle(.black)
                        .position(x: radius + sin(Double(n) * .pi / 6) * radius * 0.78,
                                  y: radius - cos(Double(n) * .pi / 6) * radius * 0.78)
                }
                Capsule().fill(.black).frame(width: 4, height: radius * 0.46).offset(y: -radius * 0.23).rotationEffect(.degrees(hour * 30 + minute * 0.5))
                Capsule().fill(.black).frame(width: 3, height: radius * 0.66).offset(y: -radius * 0.33).rotationEffect(.degrees(minute * 6))
                Circle().fill(.black).frame(width: 7, height: 7)
            }
        }
    }
    private func worldClockRow(_ city: String, zone: String, date: Date) -> some View {
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(identifier: zone) ?? (TimeZone(abbreviation: "GMT") ?? TimeZone.current)
        formatter.dateFormat = "h:mm a"
        return HStack {
            Text(city).font(.system(size: 14, weight: .medium))
            Spacer()
            Text(formatter.string(from: date)).font(.system(size: 16, weight: .semibold, design: .rounded)).monospacedDigit()
        }
    }
    private var weatherSummary: String {
        guard let code = weatherCode else { return weatherUnavailable ? "Weather unavailable" : "Loading weather" }
        switch code {
        case 0: return "Clear"
        case 1, 2: return "Partly cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Fog"
        case 51...57: return "Drizzle"
        case 61...67: return "Rain"
        case 71...77: return "Snow"
        case 80...82: return "Rain showers"
        case 85, 86: return "Snow showers"
        case 95...99: return "Thunderstorm"
        default: return "Current conditions"
        }
    }
    private var weatherSymbol: String {
        guard let code = weatherCode else { return "cloud" }
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...67, 80...82: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud"
        }
    }
    @MainActor private func refreshWeather() async {
        guard let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=16.8409&longitude=96.1735&current=temperature_2m,weather_code&timezone=Asia%2FYangon") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let current = root["current"] as? [String: Any],
                  let temperature = current["temperature_2m"] as? Double,
                  let code = current["weather_code"] as? Int else {
                weatherUnavailable = true
                return
            }
            weatherTemperature = temperature
            weatherCode = code
            weatherUnavailable = false
        } catch {
            weatherUnavailable = true
        }
    }
    private func toggleReminder(_ index: Int) {
        var done = completedSet
        if done.contains(index) { done.remove(index) } else { done.insert(index) }
        completedReminderIndexes = (try? JSONEncoder().encode(done.sorted())).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    }
    private func refreshBattery() {
        guard widget.kind == .battery else { return }
        batteryLevel = UIDevice.current.batteryLevel
        batteryCharging = UIDevice.current.batteryState == .charging || UIDevice.current.batteryState == .full
    }
    private var battery: some View {
        let level = batteryLevel
        let charging = batteryCharging
        return VStack(alignment: .leading, spacing: 10) {
            HStack { Image(systemName: "iphone").font(.system(size: 24)); Spacer(); if charging { Image(systemName: "bolt.fill").foregroundStyle(.green) } }
            Spacer(minLength: 0)
            Text(level < 0 ? "—" : "\(Int((level * 100).rounded()))%")
                .font(.system(size: 36, weight: .medium, design: .rounded))
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.2))
                    Capsule().fill(level >= 0 && level < 0.2 ? Color.red : Color.green).frame(width: geometry.size.width * CGFloat(max(0, level)))
                }
            }.frame(height: 6)
        }.padding(18)
    }
}

private struct LiveBoardWidgetBackground: ViewModifier {
    let appearance: LiveBoardHomeLayout.Widget.Appearance
    func body(content: Content) -> some View {
        if appearance == .glass {
            content.liveBoardGlass(radius: 26)
        } else {
            content.background(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.035)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
        }
    }
}
