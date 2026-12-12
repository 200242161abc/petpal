import Foundation
import Combine

// MARK: - 家庭成员记录

struct FamilyMember: Codable, Identifiable, Hashable {

    enum Kind: String, Codable {
        case offspring   // 还没被收养的宝宝
        case retired     // 退居二线的老宠物
        case memorial    // 已经离开的纪念
    }

    var id: UUID = UUID()
    var kind: Kind
    var name: String
    var species: PetSpecies
    var sprite: PetSprite?
    var generation: Int
    var bornAt: Date
    var companionDays: Int
    var note: String?
}

// MARK: - 家庭存档

final class FamilyStore: ObservableObject {

    static let shared = FamilyStore()
    private static let storageKey = "petpal.family.v1"

    @Published private(set) var members: [FamilyMember] = []

    private init() {
        load()
    }

    var offspring: [FamilyMember] {
        members.filter { $0.kind == .offspring }
    }

    var retired: [FamilyMember] {
        members.filter { $0.kind == .retired }
    }

    var memorial: [FamilyMember] {
        members.filter { $0.kind == .memorial }
    }

    func add(_ member: FamilyMember) {
        members.insert(member, at: 0)
        persist()
    }

    func remove(_ member: FamilyMember) {
        members.removeAll { $0.id == member.id }
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(members) else { return }
        UserDefaults.standard.set(data, forKey: FamilyStore.storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: FamilyStore.storageKey),
              let stored = try? JSONDecoder().decode([FamilyMember].self, from: data) else {
            return
        }
        members = stored
    }
}

// MARK: - 遗传：两套像素画混色

extension PetSprite {

    static func mix(_ a: PetSprite?, _ b: PetSprite?) -> PetSprite? {
        switch (a, b) {
        case (nil, nil):
            return nil
        case (let only?, nil):
            return only
        case (nil, let only?):
            return only
        case (let first?, let second?):
            var baby = PetSprite()
            let maxValue = UInt8(PetPalette.colors.count)
            for index in 0..<(PetSprite.gridSize * PetSprite.gridSize) {
                var value = Bool.random() ? first.cells[index] : second.cells[index]
                // 小概率变异出新颜色
                if Int.random(in: 0..<100) < 6 {
                    value = UInt8.random(in: 1...maxValue)
                }
                baby.cells[index] = value
            }
            return baby
        }
    }
}
