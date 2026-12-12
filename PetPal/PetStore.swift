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
    /// 最近一次抚摸的局部坐标（0...1），用于爱心动画
    @Published var strokePoint: CGPoint?
    @Published var strokeTick: Int = 0
    /// 今日陪伴分：抚摸、喂饭、洗澡、铲砂、出门走路都会累积，跨天结算成成长
    @Published private(set) var companionToday: Double = 0
    /// 互动特效：kind 决定粒子样式，tick 自增让界面喷一批
    @Published private(set) var fxKind: PetFxKind = .heart
    @Published private(set) var fxTick: Int = 0
    /// 宠物弹跳动画的触发器
    @Published private(set) var reactionTick: Int = 0

    private var lastFxAt = Date.distantPast

    private var lastSave = Date.distantPast
    private var lastSync = Date.distantPast
    private var lastStepQuery = Date.distantPast
    private var currentToken: UUID?
    private var lastStrokeSay = Date.distantPast
    private var lastLitterPing = Date.distantPast

    private static let onboardedKey = "petpal.onboarded.v1"
    private static let backgroundAtKey = "petpal.backgroundat.v1"
    private static let companionDayKey = "petpal.companion.day"
    private static let companionScoreKey = "petpal.companion.score"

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
        loadCompanion()

        PetNotifier.shared.requestPermission()
        PetNotifier.shared.scheduleReminders()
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
        settleCompanionIfNeeded()
        if now.timeIntervalSince(lastLitterPing) > 600 {
            lastLitterPing = now
            PetNotifier.shared.pingLitterIfNeeded(dirty: pet.litterDirty)
        }
    }

    // MARK: - 陪伴值 → 成长

    private func loadCompanion() {
        if let stored = UserDefaults.standard.object(forKey: PetStore.companionDayKey) as? Date,
           Calendar.current.isDateInToday(stored) {
            companionToday = UserDefaults.standard.double(forKey: PetStore.companionScoreKey)
        } else {
            companionToday = 0
        }
        settleCompanionIfNeeded()
    }

    /// 记录今天的陪伴分（抚摸、喂饭、洗澡、铲砂、出门）
    func addCompanion(_ value: Double) {
        let now = Date()
        if let stored = UserDefaults.standard.object(forKey: PetStore.companionDayKey) as? Date,
           !Calendar.current.isDate(stored, inSameDayAs: now) {
            settleCompanionIfNeeded()
        }
        UserDefaults.standard.set(now, forKey: PetStore.companionDayKey)
        companionToday = min(12, companionToday + value)
        UserDefaults.standard.set(companionToday, forKey: PetStore.companionScoreKey)
    }

    /// 跨天时把昨天攒的陪伴分结算成成长天：每 1 分 ≈ 0.05 天，一天最多 +0.6 天
    func settleCompanionIfNeeded() {
        guard let stored = UserDefaults.standard.object(forKey: PetStore.companionDayKey) as? Date else { return }
        guard !Calendar.current.isDateInToday(stored) else { return }

        let score = UserDefaults.standard.double(forKey: PetStore.companionScoreKey)
        let bonus = min(0.6, score * 0.05)
        if bonus > 0.005 && pet.isAlive {
            pet.growthBoost += bonus
            say(String(format: "昨天陪了它 %.1f 分，长大了一点点", score))
        }
        UserDefaults.standard.set(0.0, forKey: PetStore.companionScoreKey)
        UserDefaults.standard.set(Date(), forKey: PetStore.companionDayKey)
        companionToday = 0
        saveNow()
    }

    // MARK: - 计步成长

    func refreshSteps() {
        guard pet.isAlive else { return }
        StepService.shared.refresh()
        let steps = StepService.shared.todaySteps
        guard steps > 0 else { return }

        let gained = max(0, steps - stepsToday)
        stepsToday = steps
        if gained > 0 {
            addCompanion(Double(gained) / 400.0)
            let goal = pet.walkGoal
            if goal > 0, steps >= goal, steps - gained < goal {
                // 刚踩到今天的出门目标：跳一下 + 撒星星
                Haptics.success()
                playFx(.star, force: true)
                say("今天走够啦，尾巴翘得老高")
            }
        }
        if pet.applySteps(steps) {
            saveNow()
            PetInterop.refresh?()
        }
    }

    // MARK: - 食物商店

    @discardableResult
    func buy(_ item: FoodItem, count: Int = 1) -> Bool {
        guard pet.buy(item, count: count) else {
            Haptics.warn()
            say("积分不够，多走几步吧")
            return false
        }
        Haptics.success()
        say("买到\(item.name)啦")
        changed()
        return true
    }

    /// 喂食：必须消耗库存
    func feed(_ item: FoodItem) {
        guard pet.isAlive else { return }
        guard !pet.isSleeping else { return say("嘘…它正在睡觉") }
        guard pet.stock(of: item.id) > 0 else {
            Haptics.warn()
            return say("没有\(item.name)了，先去换一份")
        }
        guard pet.hunger < 0.98 else { return say("已经吃撑啦") }

        pet.eat(item)
        addCompanion(0.05)
        Haptics.soft()
        playFx(.crumb, force: true)
        say(item.vitality > 0.05 ? "吃得干干净净，身体也好了些" : "好吃！")
        changed()
    }

    /// 兼容旧接口：优先吃现有库存里最便宜的一份
    func feed() {
        guard pet.isAlive else { return }
        guard !pet.isSleeping else { return say("嘘…它正在睡觉") }
        guard let item = FoodItem.all.first(where: { pet.stock(of: $0.id) > 0 }) else {
            Haptics.warn()
            return say("家里没吃的了，先用积分换点")
        }
        pet.eat(item)
        Haptics.soft()
        playFx(.crumb, force: true)
        say("好吃！")
        changed()
    }

    // MARK: - 抚摸 / 玩耍

    /// 手指划过宠物身上时调用
    func stroke(at point: CGPoint) {
        guard pet.isAlive else { return }
        guard !pet.isSleeping else { return }
        pet.petStroke(0.02)
        addCompanion(0.03)
        strokePoint = point
        strokeTick &+= 1
        playFx(.heart)

        let now = Date()
        if now.timeIntervalSince(lastStrokeSay) > 3.2 {
            lastStrokeSay = now
            Haptics.soft()
            switch pet.mood {
            case .hungry: say("呼噜…但是肚子饿")
            case .sick: say("轻轻摸会舒服一点")
            default: say(["呼噜呼噜…", "蹭蹭你的手", "眯起眼睛了", "翻了个身"].randomElement() ?? "呼噜…")
            }
        }
        if pet.totalPetted % 12 == 0 { changed() }
    }

    func endStroke() {
        strokePoint = nil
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
        addCompanion(0.15)
        Haptics.tap()
        say(pet.happiness > 0.9 ? "玩得超开心！" : "再来一次！")
        changed()
    }

    // MARK: - 洗澡

    /// 一张洗澡券的积分价格
    static let bathCost = 3

    /// 拖动花洒时不断增加进度，返回是否洗完
    @discardableResult
    func scrub(_ amount: Double) -> Bool {
        guard pet.isAlive else { return false }
        let done = pet.addBath(amount)
        if done {
            // 洗澡要花积分：够就扣，不够就白洗一次（不扣成负数）
            if pet.coins >= PetStore.bathCost {
                pet.coins -= PetStore.bathCost
            }
            addCompanion(0.12)
            Haptics.success()
            playFx(.bubble, force: true)
            say("洗得香喷喷的！")
            changed()
        } else {
            objectWillChange.send()
        }
        return done
    }

    func scoopLitter() {
        guard pet.isAlive else { return }
        pet.scoopLitter()
        addCompanion(0.04)
        Haptics.success()
        playFx(.star, force: true)
        say("猫砂干净了")
        changed()
    }

    // MARK: - 睡觉

    func toggleSleep() {
        guard pet.isAlive else { return }
        pet.toggleSleep()
        Haptics.soft()
        say(pet.isSleeping ? "晚安…" : "唔…还想睡")
        changed()
    }

    /// 进入后台时记录时间
    func markBackground() {
        UserDefaults.standard.set(Date(), forKey: PetStore.backgroundAtKey)
        saveNow()
    }

    /// 回到前台时结算“睡眠”（用后台时长近似手机息屏）
    func markForeground() {
        defer { UserDefaults.standard.removeObject(forKey: PetStore.backgroundAtKey) }
        guard let last = UserDefaults.standard.object(forKey: PetStore.backgroundAtKey) as? Date else { return }
        let gap = Date().timeIntervalSince(last)
        guard gap > 40 * 60 else { return }

        let hours = gap / 3600
        pet.addSleep(hours: hours * 0.85)
        if pet.energy > 0.85 {
            pet.isSleeping = false
        }
        Haptics.success()
        say(String(format: "睡了 %.1f 小时，精力回来了", min(hours, 10)))
        changed()
    }

    // MARK: - 天气

    func registerWeather(_ snapshot: WeatherSnapshot) {
        let before = pet.growthBoost
        pet.applyWeatherBonus(code: snapshot.code)
        if pet.growthBoost > before {
            saveNow()
            PetInterop.refresh?()
        }
    }

    func treat() {
        guard pet.isAlive else { return }
        guard pet.isSick else { return say("它很健康，不用吃药") }
        pet.treat()
        Haptics.success()
        say(pet.isSick ? "好像好一点了…" : "精神多了！")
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
        PetNotifier.shared.scheduleReminders()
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
        if pet.energy > 0.85 {
            return "精神特别好，在屋里蹦来蹦去"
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

    // MARK: - 互动特效

    /// 喷一小把粒子，并让宠物弹一下；0.3 秒内的连续调用会合并
    func playFx(_ kind: PetFxKind, force: Bool = false) {
        if !Thread.isMainThread {
            DispatchQueue.main.async { self.playFx(kind, force: force) }
            return
        }
        let now = Date()
        if !force && now.timeIntervalSince(lastFxAt) < 0.3 { return }
        lastFxAt = now
        fxKind = kind
        fxTick &+= 1
        reactionTick &+= 1
    }

    // MARK: - 存档

    private func changed() {
        lastSync = Date()
        saveNow()
        PetInterop.refresh?()
        LiveActivityManager.shared.sync(force: true)
    }

    func saveNow() {
        lastSave = Date()
        pet.save()
        PetWidgetBridge.save(pet)
    }
}


