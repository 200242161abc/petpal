import Foundation
import SwiftUI

// MARK: - 调色板（App、扩展、编辑器共用）

enum PetPalette {
    /// 值 1...10 对应这里 0...9
    static let hex: [String] = [
        "F6EFE2", // 0 奶油白
        "B98A5C", // 1 棕
        "4A2E1E", // 2 深棕
        "FFFFFF", // 3 白
        "1B1210", // 4 黑
        "E8908F", // 5 粉
        "4C7EA8", // 6 蓝
        "7FA86B", // 7 绿
        "E39B4E", // 8 橙
        "9A9A9A"  // 9 灰
    ]

    static let colors: [Color] = hex.map { Color(hex: $0) }

    static func color(for value: UInt8) -> Color? {
        guard value > 0, Int(value) <= colors.count else { return nil }
        return colors[Int(value) - 1]
    }
}

extension Color {
    init(hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - 像素画

struct PetSprite: Codable, Hashable {
    static let gridSize = 16

    /// 0 = 透明；1...10 = 调色板下标 + 1
    var cells: [UInt8]

    init(cells: [UInt8]? = nil) {
        if let cells = cells, cells.count == PetSprite.gridSize * PetSprite.gridSize {
            self.cells = cells
        } else {
            self.cells = Array(repeating: 0, count: PetSprite.gridSize * PetSprite.gridSize)
        }
    }

    subscript(x: Int, y: Int) -> UInt8 {
        get {
            guard x >= 0, x < PetSprite.gridSize, y >= 0, y < PetSprite.gridSize else { return 0 }
            return cells[y * PetSprite.gridSize + x]
        }
        set {
            guard x >= 0, x < PetSprite.gridSize, y >= 0, y < PetSprite.gridSize else { return }
            cells[y * PetSprite.gridSize + x] = newValue
        }
    }

    var isEmpty: Bool {
        !cells.contains { $0 != 0 }
    }

    /// 新建时给一个圆形轮廓，方便用户直接改
    static func starter() -> PetSprite {
        var sprite = PetSprite()
        let n = gridSize
        for y in 0..<n {
            for x in 0..<n {
                let dx = (Double(x) + 0.5 - 8) / 5.6
                let dy = (Double(y) + 0.5 - 9) / 5.8
                if dx * dx + dy * dy <= 1 {
                    sprite[x, y] = 1
                }
            }
        }
        // 头顶一撮棕色
        for y in 3..<6 {
            for x in 5..<11 {
                if sprite[x, y] != 0 { sprite[x, y] = 2 }
            }
        }
        return sprite
    }
}

// MARK: - 用户保存的宠物

struct CustomPet: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    var sprite: PetSprite
    var createdAt: Date = Date()
}
