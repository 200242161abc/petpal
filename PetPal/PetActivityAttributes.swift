import Foundation
import ActivityKit

/// App 与灵动岛共用的实时活动数据
struct PetActivityAttributes: ActivityAttributes {

    struct ContentState: Codable, Hashable {
        var name: String
        var species: PetSpecies
        var stage: PetStage
        var mood: PetMood

        var hunger: Double
        var happiness: Double
        var energy: Double
        var hygiene: Double

        /// 天气：温度文字（如 "18°"）与图标
        var temperatureText: String
        var weatherSymbol: String
        var weatherText: String

        /// 宠物当前想说的话
        var line: String

        /// 自定义像素宠物（为空则用内置小猫 / 小狗）
        var sprite: PetSprite?

        var updatedAt: Date
    }

    var petID: String
}
