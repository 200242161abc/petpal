import AppIntents
import Foundation

/// 灵动岛上的「喂食」按钮：iOS 17 起会在 App 进程内执行
struct FeedPetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "喂食"
    static var description: IntentDescription? = IntentDescription("给电子宠物喂食")
    static var openAppWhenRun: Bool = false

    init() {}

    func perform() async throws -> some IntentResult {
        await MainActor.run {
            if let feed = PetInterop.feed {
                feed()
            } else if var state = PetState.load() {
                state.advance(to: Date())
                _ = state.quickFeed()
                state.save()
            }
            PetInterop.refresh?()
        }
        return .result()
    }
}

/// 灵动岛上的「玩耍」按钮
struct PlayPetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "玩耍"
    static var description: IntentDescription? = IntentDescription("陪电子宠物玩一会儿")
    static var openAppWhenRun: Bool = false

    init() {}

    func perform() async throws -> some IntentResult {
        await MainActor.run {
            if let play = PetInterop.play {
                play()
            } else if var state = PetState.load() {
                state.advance(to: Date())
                state.play()
                state.save()
            }
            PetInterop.refresh?()
        }
        return .result()
    }
}
