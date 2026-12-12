import Foundation
import SwiftUI

final class CustomPetLibrary: ObservableObject {

    static let shared = CustomPetLibrary()
    private static let storageKey = "petpal.library.v1"

    @Published private(set) var pets: [CustomPet] = []

    private init() {
        load()
    }

    func add(_ pet: CustomPet) {
        if let index = pets.firstIndex(where: { $0.id == pet.id }) {
            pets[index] = pet
        } else {
            pets.insert(pet, at: 0)
        }
        persist()
    }

    func remove(_ pet: CustomPet) {
        pets.removeAll { $0.id == pet.id }
        persist()
    }

    func rename(_ pet: CustomPet, to name: String) {
        guard let index = pets.firstIndex(where: { $0.id == pet.id }) else { return }
        pets[index].name = name
        persist()
    }

    // MARK: 存储

    private func persist() {
        guard let data = try? JSONEncoder().encode(pets) else { return }
        UserDefaults.standard.set(data, forKey: CustomPetLibrary.storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: CustomPetLibrary.storageKey),
              let stored = try? JSONDecoder().decode([CustomPet].self, from: data) else {
            return
        }
        pets = stored
    }
}
