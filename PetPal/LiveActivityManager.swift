import Foundation
import ActivityKit

/// 管理灵动岛 / 锁屏实时活动
final class LiveActivityManager {

    static let shared = LiveActivityManager()

    private static let enabledKey = "petpal.liveactivity.enabled"

    private var activity: Activity<PetActivityAttributes>?
    private var lastPush = Date.distantPast

    private init() {}

    var isRunning: Bool {
        activity != nil
    }

    var userEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: LiveActivityManager.enabledKey) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: LiveActivityManager.enabledKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: LiveActivityManager.enabledKey)
        }
    }

    var systemAllows: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    // MARK: 开关

    func setEnabled(_ enabled: Bool) {
        userEnabled = enabled
        if enabled {
            startIfNeeded()
        } else {
            end()
        }
    }

    // MARK: 启动 / 更新 / 结束

    func startIfNeeded() {
        guard userEnabled, systemAllows else { return }

        if activity == nil {
            activity = Activity<PetActivityAttributes>.activities.first
        }

        let state = makeState()

        if let current = activity {
            Task {
                await current.update(ActivityContent(state: state, staleDate: Date().addingTimeInterval(3600)))
            }
        } else {
            do {
                activity = try Activity.request(
                    attributes: PetActivityAttributes(petID: UUID().uuidString),
                    content: ActivityContent(state: state, staleDate: Date().addingTimeInterval(3600)),
                    pushType: nil
                )
            } catch {
                print("Live Activity 启动失败：\(error)")
            }
        }
    }

    func sync(force: Bool = false) {
        guard userEnabled, let current = activity else { return }
        let now = Date()
        guard force || now.timeIntervalSince(lastPush) > 4 else { return }
        lastPush = now
        let state = makeState()
        Task {
            await current.update(ActivityContent(state: state, staleDate: now.addingTimeInterval(3600)))
        }
    }

    func end() {
        guard let current = activity else { return }
        activity = nil
        Task {
            await current.end(nil, dismissalPolicy: .immediate)
        }
    }

    // MARK: 组装数据

    private func makeState() -> PetActivityAttributes.ContentState {
        let store = PetStore.shared
        let pet = store.pet
        let weather = WeatherService.shared.snapshot

        return PetActivityAttributes.ContentState(
            name: pet.name,
            species: pet.species,
            stage: pet.stage,
            mood: pet.mood,
            hunger: pet.hunger,
            happiness: pet.happiness,
            energy: pet.energy,
            hygiene: pet.hygiene,
            temperatureText: weather?.temperatureText ?? "--°",
            weatherSymbol: weather?.symbol ?? "cloud.fill",
            weatherText: weather?.text ?? "天气未知",
            line: store.moodLine(weather: weather),
            sprite: pet.customSprite,
            updatedAt: Date()
        )
    }
}
