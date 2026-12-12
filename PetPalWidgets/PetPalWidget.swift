import WidgetKit
import SwiftUI

// MARK: - 桌面小组件数据

struct PetEntry: TimelineEntry {
    let date: Date
    let pet: PetState
    let isPlaceholder: Bool
}

struct PetProvider: TimelineProvider {

    func placeholder(in context: Context) -> PetEntry {
        PetEntry(date: Date(), pet: .newborn(species: .cat, name: "团子", sprite: nil, generation: 1), isPlaceholder: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (PetEntry) -> Void) {
        let pet = PetWidgetBridge.load() ?? .newborn(species: .cat, name: "团子", sprite: nil, generation: 1)
        completion(PetEntry(date: Date(), pet: pet, isPlaceholder: context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PetEntry>) -> Void) {
        let pet = PetWidgetBridge.load() ?? .newborn(species: .cat, name: "团子", sprite: nil, generation: 1)
        let entry = PetEntry(date: Date(), pet: pet, isPlaceholder: false)
        let next = Calendar.current.date(byAdding: .minute, value: 20, to: Date()) ?? Date().addingTimeInterval(1200)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - 小组件配色

private enum WidgetPalette {
    static let bg = Color(red: 0.11, green: 0.09, blue: 0.08)
    static let text = Color(red: 0.97, green: 0.95, blue: 0.91)
    static let sub = Color(red: 0.97, green: 0.95, blue: 0.91).opacity(0.55)
    static let hunger = Color(red: 0.95, green: 0.65, blue: 0.30)
    static let mood = Color(red: 0.92, green: 0.48, blue: 0.44)
    static let energy = Color(red: 0.47, green: 0.66, blue: 0.86)
    static let clean = Color(red: 0.52, green: 0.79, blue: 0.78)
}

// MARK: - 小组件视图

struct PetPalWidgetView: View {

    var entry: PetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        ZStack {
            WidgetPalette.bg

            switch family {
            case .systemSmall:
                smallLayout
            default:
                mediumLayout
            }
        }
        .widgetContainer()
    }

    private var smallLayout: some View {
        VStack(spacing: 4) {
            PixelPetView(
                species: entry.pet.species,
                stage: entry.pet.stage,
                mood: entry.pet.mood,
                sprite: entry.pet.customSprite,
                energy: entry.pet.energy
            )
            .frame(width: 74, height: 74)

            Text(entry.pet.name)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(WidgetPalette.text)

            Text("\(entry.pet.stage.title) · 第 \(entry.pet.companionDays) 天")
                .font(.system(size: 9, weight: .medium, design: .rounded))
                .foregroundColor(WidgetPalette.sub)
        }
        .padding(8)
    }

    private var mediumLayout: some View {
        HStack(spacing: 12) {
            VStack(spacing: 3) {
                PixelPetView(
                    species: entry.pet.species,
                    stage: entry.pet.stage,
                    mood: entry.pet.mood,
                    sprite: entry.pet.customSprite,
                    energy: entry.pet.energy
                )
                .frame(width: 92, height: 92)

                Text("第 \(entry.pet.companionDays) 天")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundColor(WidgetPalette.sub)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Text(entry.pet.name)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(WidgetPalette.text)
                    Text(entry.pet.stage.title)
                        .font(.system(size: 8.5, weight: .bold, design: .rounded))
                        .foregroundColor(WidgetPalette.bg)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(entry.pet.species.patchColor, in: Capsule())
                }

                bar("饱食", entry.pet.hunger, WidgetPalette.hunger)
                bar("心情", entry.pet.happiness, WidgetPalette.mood)
                bar("精力", entry.pet.energy, WidgetPalette.energy)
                bar("清洁", entry.pet.hygiene, WidgetPalette.clean)

                HStack(spacing: 6) {
                    Label("\(entry.pet.coins)", systemImage: "circle.hexagongrid.fill")
                    Label("\(entry.pet.foodCount)", systemImage: "fork.knife")
                }
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundColor(WidgetPalette.sub)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
    }

    private func bar(_ title: String, _ value: Double, _ tint: Color) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundColor(WidgetPalette.sub)
                .frame(width: 24, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule()
                        .fill(tint)
                        .frame(width: max(4, geo.size.width * CGFloat(min(1, max(0, value)))))
                }
            }
            .frame(height: 5)
        }
    }
}

private extension View {
    @ViewBuilder
    func widgetContainer() -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(for: .widget) {
                WidgetPalette.bg
            }
        } else {
            self
        }
    }
}

// MARK: - Widget 定义

struct PetPalHomeWidget: Widget {
    let kind: String = "PetPalHomeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PetProvider()) { entry in
            PetPalWidgetView(entry: entry)
        }
        .configurationDisplayName("电子宠物")
        .description("在桌面看看它今天怎么样，顺手喂一口。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
