import ActivityKit
import SwiftUI
import WidgetKit

struct PetPalLiveActivityWidget: Widget {

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PetActivityAttributes.self) { context in
            LockScreenCard(state: context.state)
                .activityBackgroundTint(Color(red: 0.09, green: 0.07, blue: 0.06).opacity(0.9))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        PixelPetView(
                            species: context.state.species,
                            stage: context.state.stage,
                            mood: context.state.mood,
                            bob: 0,
                            blink: false,
                            sprite: context.state.sprite
                        )
                        .frame(width: 42, height: 42)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(context.state.name)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                            Text(context.state.stage.title)
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 1) {
                        HStack(spacing: 3) {
                            Image(systemName: context.state.weatherSymbol)
                                .font(.system(size: 10, weight: .semibold))
                            Text(context.state.temperatureText)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                        }
                        Text(context.state.weatherText)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.trailing, 2)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 7) {
                        HStack(spacing: 6) {
                            MiniBar(value: context.state.hunger, tint: .orange)
                            MiniBar(value: context.state.happiness, tint: .pink)
                            MiniBar(value: context.state.energy, tint: .blue)
                            MiniBar(value: context.state.hygiene, tint: .teal)
                        }

                        HStack(spacing: 8) {
                            Button(intent: FeedPetIntent()) {
                                Label("喂食", systemImage: "fork.knife")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)

                            Button(intent: PlayPetIntent()) {
                                Label("玩耍", systemImage: "gamecontroller.fill")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.pink)
                        }
                    }
                }
            } compactLeading: {
                PixelPetView(
                    species: context.state.species,
                    stage: context.state.stage,
                    mood: context.state.mood,
                    bob: 0,
                    blink: false,
                    sprite: context.state.sprite
                )
                .frame(width: 20, height: 20)
            } compactTrailing: {
                Text(context.state.temperatureText)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
            } minimal: {
                PixelPetView(
                    species: context.state.species,
                    stage: context.state.stage,
                    mood: context.state.mood,
                    bob: 0,
                    blink: false,
                    sprite: context.state.sprite
                )
                .frame(width: 17, height: 17)
            }
            .keylineTint(Color.orange)
        }
    }
}

// MARK: - 锁屏卡片

struct LockScreenCard: View {
    let state: PetActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 12) {
            PixelPetView(
                species: state.species,
                stage: state.stage,
                mood: state.mood,
                bob: 0,
                blink: false,
                sprite: state.sprite
            )
            .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(state.name)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(state.mood.caption)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 10) {
                    Label(state.temperatureText, systemImage: state.weatherSymbol)
                        .font(.system(size: 11, weight: .medium))
                    Text(state.line)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    MiniBar(value: state.hunger, tint: .orange).frame(width: 42)
                    MiniBar(value: state.happiness, tint: .pink).frame(width: 42)
                    MiniBar(value: state.energy, tint: .blue).frame(width: 42)
                    MiniBar(value: state.hygiene, tint: .teal).frame(width: 42)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
    }
}

// MARK: - 迷你数值条

struct MiniBar: View {
    let value: Double
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.16))
                Capsule()
                    .fill(tint)
                    .frame(width: max(2, geo.size.width * CGFloat(min(1, max(0, value)))))
            }
        }
        .frame(height: 4)
    }
}
