import Foundation

// MARK: - 物种

enum PetSpecies: String, Codable, CaseIterable {
    case cat
    case dog

    var title: String {
        switch self {
        case .cat: return "小猫"
        case .dog: return "小狗"
        }
    }

    var defaultName: String {
        switch self {
        case .cat: return "团子"
        case .dog: return "豆豆"
        }
    }
}

// MARK: - 成长阶段（按陪伴天数）

enum PetStage: String, Codable, CaseIterable {
    case baby
    case child
    case adult
    case senior
    case elder

    var title: String {
        switch self {
        case .baby: return "幼崽"
        case .child: return "少年"
        case .adult: return "成年"
        case .senior: return "中年"
        case .elder: return "老年"
        }
    }

    var scale: Double {
        switch self {
        case .baby: return 0.78
        case .child: return 0.90
        case .adult: return 1.00
        case .senior: return 0.97
        case .elder: return 0.93
        }
    }

    /// 该阶段的起始天数
    var startDay: Double {
        switch self {
        case .baby: return 0
        case .child: return 1
        case .adult: return 3
        case .senior: return 15
        case .elder: return 24
        }
    }

    static func stage(forDays days: Double) -> PetStage {
        if days < 1 { return .baby }
        if days < 3 { return .child }
        if days < 15 { return .adult }
        if days < 24 { return .senior }
        return .elder
    }
}

// MARK: - 心情

enum PetMood: String, Codable {
    case happy
    case content
    case hungry
    case sleepy
    case dirty
    case sad
    case sick
    case sleeping

    var caption: String {
        switch self {
        case .happy: return "心情超好"
        case .content: return "在你身边很安心"
        case .hungry: return "肚子咕咕叫…"
        case .sleepy: return "眼皮好重…"
        case .dirty: return "身上脏兮兮的"
        case .sad: return "有点无聊…"
        case .sick: return "生病了，好难受"
        case .sleeping: return "呼呼大睡中"
        }
    }
}

// MARK: - 宠物状态

struct PetState: Codable {

    static let storageKey = "petpal.state.v1"

    var species: PetSpecies = .cat
    var name: String = "团子"

    /// 0...1，1 表示满
    var hunger: Double = 0.75
    var happiness: Double = 0.80
    var energy: Double = 0.85
    var hygiene: Double = 0.90

    /// 体质：长期照顾不周会掉，掉到 0 就是离开
    var vitality: Double = 1.0

    /// 寿命（天），领养时随机
    var lifespanDays: Double = 30

    var weight: Double = 3.2
    var bornAt: Date = Date()
    var lastTick: Date = Date()
    var isSleeping: Bool = false

    var isAlive: Bool = true
    var diedAt: Date?
    var deathCause: String?

    var generation: Int = 1
    var partnerName: String?
    var lastBreedAt: Date?

    var careCount: Int = 0

    /// 今日步数 / 步数统计（运动成长）
    var stepsToday: Int = 0
    var stepsDay: Date?
    var stepsRewardedTiers: Int = 0
    var totalSteps: Int = 0

    /// 用户自己画的像素宠物；有值时优先于内置款式
    var customSprite: PetSprite?
}

// MARK: - 新建

extension PetState {

    static func newborn(species: PetSpecies,
                        name: String,
                        sprite: PetSprite?,
                        generation: Int) -> PetState {
        var pet = PetState()
        pet.species = species
        pet.name = name
        pet.customSprite = sprite
        pet.generation = generation
        pet.lifespanDays = Double.random(in: 28...38)
        pet.bornAt = Date()
        pet.lastTick = Date()
        return pet
    }
}

// MARK: - 计算属性

extension PetState {

    var age: TimeInterval {
        max(0, Date().timeIntervalSince(bornAt))
    }

    var ageDays: Double {
        age / 86400
    }

    /// 陪伴天数，收养当天算第 1 天
    var companionDays: Int {
        Int(ageDays) + 1
    }

    var ageText: String {
        let minutes = Int(age / 60)
        if minutes < 60 { return "第 \(max(1, minutes)) 分钟" }
        let hours = minutes / 60
        if hours < 24 { return "第 \(hours) 小时" }
        return "第 \(companionDays) 天"
    }

    var stage: PetStage {
        PetStage.stage(forDays: growthDays)
    }

    /// 成长天数 = 陪伴天数 + 步数加成（4000 步 ≈ 1 天，最多加成 20 天）
    var growthDays: Double {
        ageDays + min(20, Double(totalSteps) / 4000.0)
    }

    var stepBonusDays: Double {
        min(20, Double(totalSteps) / 4000.0)
    }

    /// 距离下一阶段还差多少成长天
    var daysToNextStage: Double? {
        let thresholds: [Double] = [1, 3, 15, 24]
        guard let next = thresholds.first(where: { $0 > growthDays }) else { return nil }
        return next - growthDays
    }

    var isSick: Bool {
        isAlive && vitality < 0.40
    }

    var wellbeing: Double {
        (hunger + happiness + energy + hygiene) / 4
    }

    var mood: PetMood {
        if !isAlive { return .sad }
        if isSleeping { return .sleeping }
        if isSick { return .sick }
        if hunger < 0.25 { return .hungry }
        if hygiene < 0.30 { return .dirty }
        if energy < 0.25 { return .sleepy }
        if happiness < 0.35 { return .sad }
        if happiness > 0.72 && hunger > 0.45 { return .happy }
        return .content
    }

    var hasCustomLook: Bool {
        !(customSprite?.isEmpty ?? true)
    }

    var lookTitle: String {
        hasCustomLook ? "自定义" : species.title
    }

    var remainingDays: Int {
        max(0, Int(lifespanDays - ageDays))
    }

    // MARK: 时间流逝

    mutating func advance(to now: Date) {
        let delta = now.timeIntervalSince(lastTick)
        lastTick = now
        guard delta > 0 else { return }
        guard isAlive else { return }

        let hours = min(delta, 7 * 24 * 3600) / 3600
        let sleepFactor = isSleeping ? 0.40 : 1.00
        let ageFactor = stage == .elder ? 1.25 : 1.0

        hunger -= 0.13 * hours * sleepFactor * ageFactor
        happiness -= 0.10 * hours * sleepFactor
        hygiene -= 0.085 * hours * sleepFactor

        if isSleeping {
            energy += 0.32 * hours
        } else {
            energy -= 0.075 * hours
        }

        clamp()
        updateVitality(hours: hours)
        evaluateLife(now: now)
    }

    mutating func updateVitality(hours: Double) {
        let care = wellbeing

        if care < 0.35 {
            vitality -= (0.35 - care) * 0.45 * hours
        } else if care > 0.70 {
            vitality += (care - 0.70) * 0.30 * hours
        }

        if stage == .elder {
            vitality -= 0.025 * hours
        } else if stage == .senior {
            vitality -= 0.008 * hours
        }

        vitality = min(1, max(0, vitality))
    }

    mutating func evaluateLife(now: Date) {
        guard isAlive else { return }

        if vitality <= 0.001 {
            isAlive = false
            diedAt = now
            deathCause = "身体太虚弱，撑不住了"
            isSleeping = false
            return
        }

        if ageDays >= lifespanDays {
            isAlive = false
            diedAt = now
            deathCause = "走完了一生，安静地睡着了"
            isSleeping = false
        }
    }

    // MARK: 互动

    mutating func feed() {
        hunger = min(1, hunger + 0.28)
        happiness = min(1, happiness + 0.04)
        hygiene = max(0, hygiene - 0.03)
        weight = min(30, weight + 0.15)
        careCount += 1
    }

    mutating func play() {
        happiness = min(1, happiness + 0.22)
        energy = max(0, energy - 0.12)
        hunger = max(0, hunger - 0.06)
        weight = max(1.0, weight - 0.04)
        careCount += 1
    }

    mutating func clean() {
        hygiene = min(1, hygiene + 0.45)
        happiness = min(1, happiness + 0.02)
        careCount += 1
    }

    mutating func pat() {
        happiness = min(1, happiness + 0.05)
        careCount += 1
    }

    mutating func treat() {
        vitality = min(1, vitality + 0.32)
        happiness = min(1, happiness + 0.06)
        careCount += 1
    }

    mutating func toggleSleep() {
        isSleeping.toggle()
        if !isSleeping {
            energy = min(1, energy + 0.10)
        }
    }

    mutating func clamp() {
        hunger = min(1, max(0, hunger))
        happiness = min(1, max(0, happiness))
        energy = min(1, max(0, energy))
        hygiene = min(1, max(0, hygiene))
    }

    // MARK: 繁育

    var breedCooldownPassed: Bool {
        guard let last = lastBreedAt else { return true }
        return Date().timeIntervalSince(last) > 3 * 86400
    }

    var canBreed: Bool {
        isAlive && !isSick && stage == .adult && happiness >= 0.6 && breedCooldownPassed
    }

    var breedBlockReason: String? {
        if !isAlive { return "已经离开了" }
        if isSick { return "生病时不适合繁育" }
        if stage != .adult { return "要成年（第 3 天）才能繁育" }
        if happiness < 0.6 { return "心情不够好，先陪它玩一会儿" }
        if !breedCooldownPassed { return "刚繁育过，需要休息 3 天" }
        return nil
    }

    // MARK: 步数成长

    @discardableResult
    mutating func applySteps(_ steps: Int) -> Bool {
        guard isAlive, steps >= 0 else { return false }
        let today = Calendar.current.startOfDay(for: Date())
        var changed = false

        if stepsDay == nil || !Calendar.current.isDate(stepsDay!, inSameDayAs: today) {
            stepsDay = today
            stepsToday = 0
            stepsRewardedTiers = 0
            changed = true
        }

        if steps > stepsToday {
            let delta = steps - stepsToday
            totalSteps += delta
            stepsToday = steps
            changed = true

            // 每 1000 步给一次小奖励，每天最多 3 次
            let tiers = steps / 1000
            if tiers > stepsRewardedTiers {
                let gain = min(tiers - stepsRewardedTiers, 3)
                happiness = min(1, happiness + 0.05 * Double(gain))
                energy = min(1, energy + 0.04 * Double(gain))
                vitality = min(1, vitality + 0.02 * Double(gain))
                stepsRewardedTiers = tiers
            }
        }

        return changed
    }

    // MARK: 存档

    static func load() -> PetState? {
        guard let data = UserDefaults.standard.data(forKey: PetState.storageKey),
              let state = try? JSONDecoder().decode(PetState.self, from: data) else {
            return nil
        }
        return state
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: PetState.storageKey)
    }
}
