import Foundation
import SwiftUI
import Combine

struct PetFeedback: Identifiable, Equatable {
    let id = UUID()
    let text: String
}

final class PetStore: ObservableObject {

    static let shared = PetStore()

    @Published private(set) var pet: PetState
    @Published private(set) var feedback: PetFeedback?
    @Published private(set) var adoptionNeeded: Bool
    @Published private(set) var stepsToday: Int = 0

    private var lastSave = Date.distantPast
    private var lastSync = Date.distantPast
    private var lastStepQuery = Date.distantPast
    private var currentToken: UUID?

    private static let onboardedKey = "petpal.onboarded.v1"

    private init() {
        let onboarded = UserDefaults.standard.bool(forKey: PetStore.onboardedKey)

        if var loaded = PetState.load() {
            loaded.advance(to: Date())
            pet = loaded
        } else {
            pet = PetState.newborn(species: .cat, name: "团子", sprite: nil, generation: 1)
        }

        adoptionNeeded = !onboarded
        stepsToday = pet.stepsToday
    }

    // MARK: - 心跳

    func tick() {
        pet.advance(to: Date())

        if pet.isAlive && pet.isSleeping && pet.energy >= 0.99 {
            pet.isSleeping = false
            say("睡饱啦，精神满满！")
        }

        let now = Date()
        if now.timeIntervalSince(lastSave) > 10 {
            saveNow()
        }
        if now.timeIntervalSince(lastStepQuery) > 15 {
            lastStepQuery = now
            refreshSteps()
        }
        if now.timeIntervalSince(lastSync) > 20 {
            lastSync = now
            PetInterop.refresh?()
        }
    }

    // MARK: - 计步成长

    func refreshSteps() {
        guard pet.isAlive else { return }
        StepService.shared.refresh()
        let steps = StepService.shared.todaySteps
        guard steps > 0 else { return }

        stepsToday = steps
        if pet.applySteps(steps) {
            saveNow()
            PetInterop.refresh?()
        }
    }

    // MARK: - 互动

    func feed() {
        guard pet.isAlive else { return }
        guard !pet.isSleeping else { return say("嘘…它正在睡觉") }
        guard pet.hunger < 0.98 else { return say("已经吃撑啦") }
        pet.feed()
        Haptics.soft()
        say("好吃！")
        changed()
    }

    func play() {
        guard pet.isAlive else { return }
        guard !pet.isSleeping else { return say("嘘…它正在睡觉") }
        guard pet.energy > 0.12 else {
            Haptics.warn()
            return say("太累了，先睡一会儿吧")
        }
        pet.play()
        Haptics.tap()
        say(pet.happiness > 0.9 ? "玩得超开心！" : "再来一次！")
        changed()
    }

    func clean() {
        guard pet.isAlive else { return }
        guard pet.hygiene < 0.96 else { return say("已经很干净啦") }
        pet.clean()
        Haptics.success()
        say("清爽多了")
        changed()
    }

    func treat() {
        guard pet.isAlive else { return }
        guard pet.isSick else { return say("它很健康，不用吃药") }
        pet.treat()
        Haptics.success()
        say(pet.isSick ? "好像好一点了…" : "精神多了！")
        changed()
    }

    func toggleSleep() {
        guard pet.isAlive else { return }
        pet.toggleSleep()
        Haptics.soft()
        say(pet.isSleeping ? "晚安…" : "唔…还想睡")
        changed()
    }

    func pat() {
        guard pet.isAlive else { return }
        guard !pet.isSleeping else { return }
        pet.pat()
        Haptics.soft()
        if pet.happiness > 0.95 {
            say("最喜欢你了")
        }
        changed()
    }

    // MARK: - 领养

    func adopt(species: PetSpecies, name: String, sprite: PetSprite?, generation: Int = 1) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        pet = PetState.newborn(
            species: species,
            name: trimmed.isEmpty ? species.defaultName : trimmed,
            sprite: sprite,
            generation: generation
        )
        UserDefaults.standard.set(true, forKey: PetStore.onboardedKey)
        adoptionNeeded = false
        stepsToday = 0
        Haptics.success()
        say("欢迎回家！")
        changed()
        PetNotifier.shared.scheduleDailyReminder()
    }

    func adoptFromFamily(_ member: FamilyMember) {
        if pet.isAlive {
            let record = FamilyMember(
                kind: .retired,
                name: pet.name,
                species: pet.species,
                sprite: pet.customSprite,
                generation: pet.generation,
                bornAt: pet.bornAt,
                companionDays: pet.companionDays,
                note: "\(pet.stage.title)时退居家庭"
            )
            FamilyStore.shared.add(record)
        }
        FamilyStore.shared.remove(member)
        adopt(species: member.species, name: member.name, sprite: member.sprite, generation: member.generation)
    }

    // MARK: - 繁育

    func breed() -> FamilyMember? {
        guard pet.canBreed else {
            say(pet.breedBlockReason ?? "现在还不能繁育")
            return nil
        }

        let partnerNames = ["小白", "布丁", "奶糖", "阿黄", "雪球", "土豆", "糯米"]
        let partnerName = partnerNames.randomElement() ?? "小伙伴"
        let partnerSpecies = PetSpecies.allCases.randomElement() ?? .dog
        let partnerSprite = CustomPetLibrary.shared.pets.randomElement()?.sprite

        let babySprite = PetSprite.mix(pet.customSprite, partnerSprite)
        let babyNames = ["小不点", "团子", "芝麻", "年糕", "小满", "花卷", "豆沙"]
        let baby = FamilyMember(
            kind: .offspring,
            name: babyNames.randomElement() ?? "宝宝",
            species: Bool.random() ? pet.species : partnerSpecies,
            sprite: babySprite,
            generation: pet.generation + 1,
            bornAt: Date(),
            companionDays: 0,
            note: "父母：\(pet.name) × \(partnerName)"
        )

        FamilyStore.shared.add(baby)
        pet.partnerName = partnerName
        pet.lastBreedAt = Date()
        pet.happiness = min(1, pet.happiness + 0.06)
        pet.careCount += 1
        Haptics.success()
        say("有了一个宝宝！")
        changed()
        return baby
    }

    // MARK: - 生死

    /// 主动重新领养：当前宠物退居家庭，重新走领养流程
    func beginAdoption() {
        if pet.isAlive {
            let record = FamilyMember(
                kind: .retired,
                name: pet.name,
                species: pet.species,
                sprite: pet.customSprite,
                generation: pet.generation,
                bornAt: pet.bornAt,
                companionDays: pet.companionDays,
                note: "\(pet.stage.title)时退居家庭"
            )
            FamilyStore.shared.add(record)
        }
        saveNow()
        adoptionNeeded = true
    }

    func farewell() {
        guard !pet.isAlive else { return }
        let record = FamilyMember(
            kind: .memorial,
            name: pet.name,
            species: pet.species,
            sprite: pet.customSprite,
            generation: pet.generation,
            bornAt: pet.bornAt,
            companionDays: pet.companionDays,
            note: pet.deathCause
        )
        FamilyStore.shared.add(record)
        pet = PetState.newborn(species: .cat, name: "团子", sprite: nil, generation: 1)
        adoptionNeeded = true
        changed()
    }

    // MARK: - 形象

    func useBuiltIn(_ species: PetSpecies) {
        let wasDefault = pet.name == pet.species.defaultName || pet.name == "团子" || pet.name == "豆豆"
        pet.customSprite = nil
        pet.species = species
        if wasDefault {
            pet.name = species.defaultName
        }
        Haptics.tap()
        say("换成了\(species.title)")
        changed()
    }

    func useCustom(sprite: PetSprite, name: String) {
        pet.customSprite = sprite
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            pet.name = String(trimmed.prefix(8))
        }
        Haptics.success()
        say("自定义宠物上线啦")
        changed()
    }

    func rename(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        pet.name = String(trimmed.prefix(8))
        changed()
    }

    /// 调试用：快进一天，方便看到成长 / 老年 / 离世
    func fastForwardDay() {
        pet.bornAt = pet.bornAt.addingTimeInterval(-86400)
        pet.advance(to: Date())
        Haptics.tap()
        say("时间快进了一天")
        changed()
    }

    // MARK: - 文案

    func moodLine(weather: WeatherSnapshot?) -> String {
        guard pet.isAlive else { return "它已经离开了" }

        if pet.isSick {
            return "身体不舒服，需要照顾"
        }
        if pet.isSleeping {
            return "呼呼大睡中"
        }
        if stepsToday >= 5000 {
            return "一起走了 \(stepsToday) 步，超有活力"
        }
        guard let weather = weather else { return pet.mood.caption }

        switch weather.code {
        case 61, 63, 65, 80, 81, 82, 95, 96, 99:
            return "外面在下雨，想窝在你身边"
        case 71, 73, 75, 77, 85, 86:
            return "下雪了！想出去踩一踩"
        case 45, 48:
            return "起雾了，有点看不清路"
        case 0, 1:
            return pet.mood == .happy ? "阳光很好，心情也亮起来" : "有太阳，暖洋洋的"
        default:
            return pet.mood.caption
        }
    }

    // MARK: - 气泡

    private func say(_ text: String) {
        let item = PetFeedback(text: text)
        currentToken = item.id
        feedback = item

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in
            guard let self = self else { return }
            if self.currentToken == item.id {
                self.feedback = nil
            }
        }
    }

    // MARK: - 存档

    private func changed() {
        lastSync = Date()
        saveNow()
        PetInterop.refresh?()
    }

    func saveNow() {
        lastSave = Date()
        pet.save()
    }
}
