import Foundation
import WidgetKit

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

    // MARK: v2 照料系统

    /// 步数兑换的积分，用来买食物
    var coins: Int = 0
    /// 食物库存：FoodItem.id -> 数量
    var foodStock: [String: Int] = [:]
    /// 天气 / 照料带来的额外成长天
    var growthBoost: Double = 0
    /// 最近一次领到天气成长加成的日期
    var boostDay: Date?
    /// 猫砂脏度 0...1
    var litterDirty: Double = 0.30
    /// 身上脏度累积（步数驱动）
    var dirtAccum: Double = 0
    /// 洗澡进度 0...1（拖动淋浴时累加）
    var bathProgress: Double = 0

    var lastFedAt: Date?
    var lastBathAt: Date?
    var totalFed: Int = 0
    var totalPetted: Int = 0
    /// 累计睡着的时长（小时），用于精力恢复
    var sleepHours: Double = 0
    /// 最近一次结算睡眠的时间
    var lastSleepAt: Date?
}

// MARK: - 别名

extension PetState {

    /// 旧代码沿用的名字，统一指向 customSprite
    var sprite: PetSprite? {
        get { customSprite }
        set { customSprite = newValue }
    }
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

    /// 成长天数 = 陪伴天数 + 步数加成（4000 步 ≈ 1 天，最多加成 20 天）+ 天气/照料加成
    var growthDays: Double {
        ageDays + min(20, Double(totalSteps) / 4000.0) + growthBoost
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

    // MARK: 出门与睡觉（用真实行为驱动，不靠按钮）

    /// 今天该出门的目标步数
    var walkGoal: Int { 2000 }

    var walkProgress: Double {
        min(1, Double(stepsToday) / Double(max(1, walkGoal)))
    }

    var walkRemaining: Int {
        max(0, walkGoal - stepsToday)
    }

    var walkedToday: Bool {
        stepsToday >= walkGoal
    }

    /// 精力见底，该让手机息屏让它睡了
    var needsSleep: Bool {
        isAlive && !isSleeping && energy < 0.35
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

        // 猫砂没铲会加速变脏、掉心情
        let litterFactor = litterDirty > 0.72 ? 1.45 : 1.0

        hunger -= 0.13 * hours * sleepFactor * ageFactor
        happiness -= 0.10 * hours * sleepFactor * litterFactor
        hygiene -= 0.085 * hours * sleepFactor * litterFactor

        litterDirty = min(1, litterDirty + 0.045 * hours * litterFactor)
        dirtAccum += 0.05 * hours

        if hunger <= 0.02 {
            // 饿肚子会伤体质
            vitality -= 0.035 * hours
        }

        if isSleeping {
            energy += 0.30 * hours
            sleepHours += hours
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
            deathCause = hunger < 0.12 ? "太久没吃东西，饿坏了" : "身体太虚弱，撑不住了"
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

            // 步数换积分（每 250 步 1 分）
            let earned = delta / 250
            if earned > 0 {
                coins += earned
            }

            // 走动会产生脏污
            dirtAccum += Double(delta) / 900.0
            let dirtPenalty = min(0.10, Double(delta) / 40000.0)
            hygiene = max(0, hygiene - dirtPenalty)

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

// MARK: - 食物图鉴

struct FoodItem: Identifiable, Hashable {
    let id: String
    let name: String
    let icon: String
    let price: Int
    let hunger: Double
    let happiness: Double
    let vitality: Double

    static let all: [FoodItem] = [
        FoodItem(id: "kibble", name: "猫粮", icon: "takeoutbag.and.cup.and.straw.fill", price: 8, hunger: 0.16, happiness: 0.01, vitality: 0.0),
        FoodItem(id: "can", name: "罐头", icon: "cylinder.fill", price: 20, hunger: 0.30, happiness: 0.07, vitality: 0.01),
        FoodItem(id: "fish", name: "小鱼干", icon: "fish.fill", price: 14, hunger: 0.22, happiness: 0.09, vitality: 0.0),
        FoodItem(id: "milk", name: "羊奶", icon: "cup.and.saucer.fill", price: 12, hunger: 0.14, happiness: 0.05, vitality: 0.01),
        FoodItem(id: "paste", name: "营养膏", icon: "cross.vial.fill", price: 32, hunger: 0.10, happiness: 0.04, vitality: 0.12)
    ]

    static func find(_ id: String) -> FoodItem? {
        all.first { $0.id == id }
    }
}

// MARK: - v2 照料与成长

extension PetState {

    /// 当前阶段的进度 0...1（用于成长进度条）
    var stageProgress: Double {
        let starts: [Double] = [0, 1, 3, 15, 24]
        let index = PetStage.allCases.firstIndex(of: stage) ?? 0
        let start = starts[min(index, starts.count - 1)]
        let end = index + 1 < starts.count ? starts[index + 1] : lifespanDays
        guard end > start else { return 1 }
        return min(1, max(0, (growthDays - start) / (end - start)))
    }

    var stageProgressText: String {
        guard let next = daysToNextStage else { return "已经是最后的阶段" }
        return "距离下一阶段还差 \(String(format: "%.1f", next)) 成长天"
    }

    /// 库存总数
    var foodCount: Int {
        foodStock.values.reduce(0, +)
    }

    func stock(of id: String) -> Int {
        foodStock[id] ?? 0
    }

    // MARK: 商店

    @discardableResult
    mutating func buy(_ item: FoodItem, count: Int = 1) -> Bool {
        let cost = item.price * count
        guard coins >= cost else { return false }
        coins -= cost
        foodStock[item.id, default: 0] += count
        return true
    }

    // MARK: 喂食（要消耗库存）

    /// 返回是否真的吃到东西
    @discardableResult
    mutating func eat(_ item: FoodItem) -> Bool {
        guard stock(of: item.id) > 0 else { return false }
        foodStock[item.id] = max(0, stock(of: item.id) - 1)
        hunger = min(1, hunger + item.hunger)
        happiness = min(1, happiness + item.happiness)
        vitality = min(1, vitality + item.vitality)
        hygiene = max(0, hygiene - 0.02)
        weight = min(30, weight + 0.12)
        careCount += 1
        totalFed += 1
        lastFedAt = Date()
        return true
    }

    // MARK: 抚摸

    mutating func petStroke(_ amount: Double = 0.02) {
        happiness = min(1, happiness + amount)
        energy = max(0, energy - amount * 0.15)
        totalPetted += 1
        if totalPetted % 10 == 0 {
            careCount += 1
        }
    }

    // MARK: 洗澡

    mutating func addBath(_ amount: Double) -> Bool {
        bathProgress = min(1, bathProgress + amount)
        if bathProgress >= 1 {
            bathProgress = 0
            hygiene = 1
            dirtAccum = 0
            happiness = min(1, happiness + 0.18)
            vitality = min(1, vitality + 0.02)
            // 洗完顺带长一点成长值（0.12 天），看得见的变化
            growthBoost = min(2.0, growthBoost + 0.12)
            lastBathAt = Date()
            careCount += 1
            return true
        }
        return false
    }

    // MARK: 猫砂

    mutating func scoopLitter() {
        litterDirty = 0
        happiness = min(1, happiness + 0.06)
        careCount += 1
    }

    // MARK: 睡眠结算（用夜间未使用 App 的时长近似）

    mutating func addSleep(hours: Double) {
        guard hours > 0 else { return }
        let capped = min(hours, 10)
        sleepHours += capped
        energy = min(1, energy + capped * 0.11)
        vitality = min(1, vitality + capped * 0.004)
        hunger = max(0, hunger - capped * 0.02)
    }

    // MARK: 天气带来成长加成（每天一次）

    mutating func applyWeatherBonus(code: Int, now: Date = Date()) {
        let calendar = Calendar.current
        if let last = boostDay, calendar.isDate(last, inSameDayAs: now) { return }
        boostDay = now

        switch code {
        case 0, 1:
            growthBoost += 0.06          // 晴天：晒太阳能长大
            happiness = min(1, happiness + 0.03)
        case 2, 3:
            growthBoost += 0.04
        case 51, 53, 55, 61, 63, 65, 80, 81, 82:
            growthBoost += 0.02
        case 71, 73, 75, 77, 85, 86:
            growthBoost += 0.02
            happiness = min(1, happiness + 0.02)
        default:
            growthBoost += 0.02
        }
    }

    /// 身上脏不脏（0 干净 ... 1 很脏）
    var dirtLevel: Double {
        min(1, max(1 - hygiene, dirtAccum * 0.5))
    }

    /// 灵动岛「快捷喂食」：吃掉库存里最便宜的一份
    @discardableResult
    mutating func quickFeed() -> Bool {
        guard let item = FoodItem.all.first(where: { stock(of: $0.id) > 0 }) else { return false }
        return eat(item)
    }
}

// MARK: - 与桌面小组件共享数据（需要 App Group；没有时自动降级）

enum PetWidgetBridge {

    static let suiteName = "group.com.example.petpal"
    static let key = "petpal.widget.snapshot"

    /// 免费个人签名没有 App Group，这里先判断容器是否存在，避免无效写入
    static var isAvailable: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suiteName) != nil
    }

    static func save(_ pet: PetState) {
        guard isAvailable, let data = try? JSONEncoder().encode(pet) else { return }
        if let suite = UserDefaults(suiteName: suiteName) {
            suite.set(data, forKey: key)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func load() -> PetState? {
        guard isAvailable,
              let suite = UserDefaults(suiteName: suiteName),
              let data = suite.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(PetState.self, from: data)
    }
}

