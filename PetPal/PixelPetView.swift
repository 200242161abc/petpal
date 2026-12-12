import SwiftUI
import UIKit

// MARK: - 物种配色（奶油白身体 + 棕色头巾 + 深棕描边 + 墨蓝眼睛）

extension PetSpecies {

    var coatColor: Color { Color(red: 0.98, green: 0.97, blue: 0.94) }
    var coatShade: Color { Color(red: 0.89, green: 0.86, blue: 0.81) }
    var patchColor: Color { Color(red: 0.93, green: 0.71, blue: 0.36) }
    var patchDeep: Color { Color(red: 0.60, green: 0.40, blue: 0.24) }
    var lineColor: Color { Color(red: 0.24, green: 0.18, blue: 0.16) }
    var eyeColor: Color { Color(red: 0.17, green: 0.13, blue: 0.12) }
    var noseColor: Color { Color(red: 0.88, green: 0.57, blue: 0.56) }
    var blushColor: Color { Color(red: 0.96, green: 0.74, blue: 0.72) }
    var innerEarColor: Color { Color(red: 0.89, green: 0.75, blue: 0.66) }
    var shineColor: Color { Color(red: 1.0, green: 1.0, blue: 1.0) }
    /// 红项圈
    var collarColor: Color { Color(red: 0.80, green: 0.24, blue: 0.22) }
    /// 绿铃铛
    var bellColor: Color { Color(red: 0.49, green: 0.76, blue: 0.41) }
}

// MARK: - 色调

enum PetTone {
    case coat, shade, patch, line, eye, shine, nose, blush, innerEar, wrinkle, collar, bell
}

// MARK: - 40×40 点阵画布

/// 刻意做得像「一格一格摆出来的像素画」：所有形状先画进 40×40 的格子，
/// 最后统一描边——这样轮廓一定闭合，不会出现几何图形叠在一起时的毛边。
final class PetGrid {

    static let size = 40
    var cells: [[PetTone?]]

    init() {
        cells = Array(repeating: Array(repeating: nil, count: PetGrid.size), count: PetGrid.size)
    }

    func set(_ x: CGFloat, _ y: CGFloat, _ tone: PetTone?) {
        let c = Int(x)
        let r = Int(y)
        guard r >= 0, r < PetGrid.size, c >= 0, c < PetGrid.size else { return }
        cells[r][c] = tone
    }

    func tone(at x: CGFloat, _ y: CGFloat) -> PetTone? {
        let c = Int(x)
        let r = Int(y)
        guard r >= 0, r < PetGrid.size, c >= 0, c < PetGrid.size else { return nil }
        return cells[r][c]
    }

    func ellipse(_ ex: CGFloat, _ ey: CGFloat, _ rx: CGFloat, _ ry: CGFloat,
                 _ tone: PetTone?, onlyOver: Bool = false) {
        guard rx > 0, ry > 0 else { return }
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                let x = CGFloat(c) + 0.5
                let y = CGFloat(r) + 0.5
                let dx = (x - ex) / rx
                let dy = (y - ey) / ry
                if dx * dx + dy * dy <= 1 {
                    if onlyOver && cells[r][c] == nil { continue }
                    cells[r][c] = tone
                }
            }
        }
    }

    func rect(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat,
              _ tone: PetTone?, onlyOver: Bool = false) {
        guard x1 > x0, y1 > y0 else { return }
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                let x = CGFloat(c) + 0.5
                let y = CGFloat(r) + 0.5
                if x >= x0 && x <= x1 && y >= y0 && y <= y1 {
                    if onlyOver && cells[r][c] == nil { continue }
                    cells[r][c] = tone
                }
            }
        }
    }

    func triangle(_ p: [(CGFloat, CGFloat)], _ tone: PetTone?, onlyOver: Bool = false) {
        guard p.count == 3 else { return }
        func cross(_ ax: CGFloat, _ ay: CGFloat, _ bx: CGFloat, _ by: CGFloat,
                   _ cx: CGFloat, _ cy: CGFloat) -> CGFloat {
            (ax - cx) * (by - cy) - (bx - cx) * (ay - cy)
        }
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                let x = CGFloat(c) + 0.5
                let y = CGFloat(r) + 0.5
                let d1 = cross(x, y, p[0].0, p[0].1, p[1].0, p[1].1)
                let d2 = cross(x, y, p[1].0, p[1].1, p[2].0, p[2].1)
                let d3 = cross(x, y, p[2].0, p[2].1, p[0].0, p[0].1)
                let hasNeg = d1 < 0 || d2 < 0 || d3 < 0
                let hasPos = d1 > 0 || d2 > 0 || d3 > 0
                if !(hasNeg && hasPos) {
                    if onlyOver && cells[r][c] == nil { continue }
                    cells[r][c] = tone
                }
            }
        }
    }

    /// 把多边形按重心缩一圈，用来画内耳、脸这些内嵌色块
    static func shrink(_ p: [(CGFloat, CGFloat)], _ k: CGFloat) -> [(CGFloat, CGFloat)] {
        let gx = (p[0].0 + p[1].0 + p[2].0) / 3
        let gy = (p[0].1 + p[1].1 + p[2].1) / 3
        return p.map { (gx + ($0.0 - gx) * k, gy + ($0.1 - gy) * k) }
    }

    /// 统一描边：凡是挨着空格的实心格都变成深棕，卡通像就有了闭合轮廓
    func outline() {
        let snapshot = cells
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                guard let t = snapshot[r][c] else { continue }
                if t == .eye || t == .shine || t == .nose || t == .blush || t == .line || t == .wrinkle
                    || t == .collar || t == .bell {
                    continue
                }
                func solid(_ rr: Int, _ cc: Int) -> Bool {
                    guard rr >= 0, rr < PetGrid.size, cc >= 0, cc < PetGrid.size else { return false }
                    return snapshot[rr][cc] != nil
                }
                if !(solid(r - 1, c) && solid(r + 1, c) && solid(r, c - 1) && solid(r, c + 1)) {
                    cells[r][c] = .line
                }
            }
        }
    }
}

// MARK: - 内置猫 / 狗

import SwiftUI

enum PetArtBuilder {

    /// 参考图造型：白猫 + 深棕粗轮廓 + 红项圈绿铃铛 + 左侧橘白卷尾 + 爪部橘纹
    static func grid(species: PetSpecies,
                     stage: PetStage,
                     mood: PetMood,
                     energy: Double,
                     blink: Bool) -> PetGrid {

        let isDog = species == .dog
        let sleeping = mood == .sleeping
        let lift: CGFloat = sleeping ? 1.6 : 0.0
        let k: CGFloat = stage == .baby ? 0.86 : (stage == .child ? 0.94 : (stage == .elder ? 0.97 : 1.0))

        let g = PetGrid()
        let cx: CGFloat = 20.6
        let headCy: CGFloat = 12.0 + lift
        let headRx: CGFloat = 9.0 * k
        let headRy: CGFloat = 6.4 * k
        let headTop: CGFloat = headCy - headRy
        let bodyTop: CGFloat = headCy + 4.2
        let bodyBottom: CGFloat = 30.8

        // 尾巴：圆弧形的橘白条纹卷尾，贴在身体左下
        let tailUp = energy > 0.55 || mood == .happy
        var tailR: CGFloat = 2.6
        for i in 0..<10 {
            let ang = (98.0 + Double(i) * (tailUp ? 13.0 : 11.0)) * Double.pi / 180.0
            let ex = cx - 9.4 * k + 4.3 * k * CGFloat(cos(ang))
            let ey = 26.3 + 4.3 * k * CGFloat(sin(ang)) * 1.02
            g.ellipse(ex, ey, tailR * k, tailR * k, .coat)
            tailR -= 0.05
        }
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                guard let tone = g.cells[r][c], tone == .coat else { continue }
                if r % 4 <= 1 && CGFloat(c) + 0.5 < cx - 5 {
                    g.cells[r][c] = .patch
                }
            }
        }

        // 身体：下宽上窄的坐姿
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                let x = CGFloat(c) + 0.5
                let y = CGFloat(r) + 0.5
                guard y >= bodyTop - 0.5, y <= bodyBottom else { continue }
                let t = max(0, (y - bodyTop) / (bodyBottom - bodyTop))
                var half = (6.0 + 5.2 * pow(t, 0.7)) * k
                if y > bodyBottom - 2.0 {
                    let d = (y - (bodyBottom - 2.0)) / 2.0
                    half -= 1.6 * d * d
                }
                if abs(x - cx) <= half {
                    g.cells[r][c] = .coat
                }
            }
        }

        // 头
        g.ellipse(cx, headCy, headRx, headRy, .coat)
        g.rect(cx - headRx + 1.8, headTop + 0.8, cx + headRx - 1.8, headCy + headRy * 0.3, .coat)

        // 耳朵
        if isDog {
            for s in [-1.0, 1.0] {
                let ex = cx + CGFloat(s) * 8.2 * k
                g.ellipse(ex, headCy - 0.6, 2.8 * k, 4.6 * k, .coat)
                g.ellipse(ex, headCy - 0.2, 1.4 * k, 2.6 * k, .innerEar)
            }
        } else {
            for s in [-1.0, 1.0] {
                let a = (cx + CGFloat(s) * 6.6 * k, headTop + 2.2)
                let b = (cx + CGFloat(s) * 1.8 * k, headTop + 2.2)
                let tip = (cx + CGFloat(s) * 5.8 * k, headTop - 4.6 * k)
                let tri = [a, tip, b]
                g.triangle(tri, .coat)
                g.triangle(PetGrid.shrink(tri, 0.44), .innerEar)
            }
        }

        // 两耳之间的浅凹
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                guard g.cells[r][c] != nil else { continue }
                let x = CGFloat(c) + 0.5
                let y = CGFloat(r) + 0.5
                if abs(x - cx) <= 1.2 && y <= headTop - 1.2 {
                    g.cells[r][c] = nil
                }
            }
        }

        g.outline()

        // 眼睛
        let eyeY = headCy + 1.4
        let closed = blink || sleeping || mood == .sleepy
        for s in [-1.0, 1.0] {
            let ex = cx + CGFloat(s) * 3.6 * k
            if closed {
                for i in -1...1 {
                    g.set(ex + CGFloat(i), eyeY, .eye)
                }
            } else {
                for dx in 0...1 {
                    for dy in 0...1 {
                        g.set(ex + CGFloat(dx) - 0.5, eyeY + CGFloat(dy) - 0.5, .eye)
                    }
                }
            }
        }

        // 腮红
        if mood == .happy || mood == .content {
            for s in [-1.0, 1.0] {
                g.set(cx + CGFloat(s) * 6.2 * k, eyeY + 1.6, .blush)
            }
        }

        // 小鼻子
        let noseY = eyeY + 2.2
        g.set(cx, noseY, .nose)

        // 嘴：只在难过 / 生病时露出
        switch mood {
        case .sad, .sick, .dirty:
            g.set(cx - 1.4, noseY + 1.6, .nose)
            g.set(cx + 1.4, noseY + 1.6, .nose)
        case .hungry:
            g.set(cx - 0.6, noseY + 1.6, .nose)
            g.set(cx + 0.6, noseY + 1.6, .nose)
        default:
            break
        }

        // 红项圈 + 绿铃铛
        let collarY = headCy + headRy - 0.2
        g.rect(cx - 5.6 * k, collarY - 0.5, cx + 5.6 * k, collarY + 0.7, .collar)
        g.rect(cx - 1.3, collarY + 1.1, cx + 1.3, collarY + 2.7, .bell)

        // 前爪橘纹
        for s in [-1.0, 1.0] {
            let px = cx + CGFloat(s) * 3.6 * k
            g.rect(px - 1.3, bodyBottom - 2.0, px + 1.3, bodyBottom - 1.2, .patch)
        }

        // 老年抬头纹
        if stage == .elder {
            for s in [-1.0, 1.0] {
                for dx in -1...1 {
                    g.set(cx + CGFloat(s) * 3.0 + CGFloat(dx), eyeY - 2.6, .wrinkle)
                }
            }
        }

        return g
    }
}

// MARK: - 像素宠物

/// 40×40 点阵像素猫 / 狗，纯程序化绘制，无图片素材。
/// - 幼崽头大身小、成年标准、老年毛色偏灰并带抬头纹
/// - 精力高尾巴翘起、前爪抬起；睡觉时整体下沉、闭眼
/// - 有自绘精灵时优先画自绘
struct PixelPetView: View {

    let species: PetSpecies
    let stage: PetStage
    let mood: PetMood
    var bob: CGFloat = 0
    var blink: Bool = false
    /// 用户自绘的像素宠物，有值时优先绘制
    var sprite: PetSprite? = nil
    /// 精力 0...1，驱动动作活泼程度
    var energy: Double = 0.7

    var body: some View {
        Canvas { ctx, size in
            if let sprite = sprite, !sprite.isEmpty {
                drawSprite(&ctx, sprite: sprite, size: size)
                return
            }
            let n = CGFloat(PetGrid.size)
            let side = min(size.width, size.height)
            let cell = side / n
            let ox = (size.width - cell * n) / 2
            let oy = (size.height - cell * n) / 2 - bob * 1.8

            let grid = PetArtBuilder.grid(species: species, stage: stage,
                                          mood: mood, energy: energy, blink: blink)
            var paths: [PetTone: Path] = [:]
            for r in 0..<PetGrid.size {
                for c in 0..<PetGrid.size {
                    guard let tone = grid.cells[r][c] else { continue }
                    let rect = CGRect(x: ox + CGFloat(c) * cell,
                                      y: oy + CGFloat(r) * cell,
                                      width: cell + 0.6,
                                      height: cell + 0.6)
                    paths[tone, default: Path()].addRect(rect)
                }
            }
            let order: [PetTone] = [.coat, .shade, .patch, .innerEar, .wrinkle,
                                    .collar, .bell, .blush, .nose, .eye, .shine, .line]
            for tone in order {
                if let path = paths[tone] {
                    ctx.fill(path, with: .color(color(for: tone)))
                }
            }
        }
        .accessibilityLabel(species == .dog ? "像素小狗" : "像素小猫")
    }

    // MARK: 自绘宠物

    private func drawSprite(_ ctx: inout GraphicsContext, sprite: PetSprite, size: CGSize) {
        let n = PetSprite.gridSize
        let side = min(size.width, size.height)
        let cell = side / CGFloat(n)
        let ox = (size.width - cell * CGFloat(n)) / 2
        let oy = (size.height - cell * CGFloat(n)) / 2 - bob * 1.2

        for y in 0..<n {
            for x in 0..<n {
                guard let color = PetPalette.color(for: sprite[x, y]) else { continue }
                let rect = CGRect(x: ox + CGFloat(x) * cell,
                                  y: oy + CGFloat(y) * cell,
                                  width: cell + 0.5,
                                  height: cell + 0.5)
                ctx.fill(Path(rect), with: .color(color))
            }
        }

        let faceColor = PetPalette.color(for: 5) ?? Color.black
        for point in faceCells() {
            guard sprite[point.0, point.1] != 0 else { continue }
            let rect = CGRect(x: ox + CGFloat(point.0) * cell,
                              y: oy + CGFloat(point.1) * cell,
                              width: cell + 0.5,
                              height: cell + 0.5)
            ctx.fill(Path(rect), with: .color(faceColor))
        }
    }

    private func faceCells() -> [(Int, Int)] {
        let open = [(4, 6), (5, 6), (4, 7), (5, 7), (10, 6), (11, 6), (10, 7), (11, 7)]
        let closed = [(4, 7), (5, 7), (10, 7), (11, 7)]
        let happy = [(4, 7), (5, 6), (10, 6), (11, 7)]

        var points: [(Int, Int)] = []
        var mouth: [(Int, Int)] = [(7, 9), (8, 9)]

        if blink || mood == .sleeping || mood == .sleepy {
            points = closed
        } else {
            switch mood {
            case .happy:
                points = happy
                mouth = [(6, 9), (7, 10), (8, 10), (9, 9)]
            case .hungry:
                points = open
                mouth = [(7, 9), (8, 9), (7, 10), (8, 10)]
            case .sad, .sick, .dirty:
                points = open
                mouth = [(6, 10), (7, 9), (8, 9), (9, 10)]
            default:
                points = open
            }
        }
        points.append(contentsOf: mouth)
        return points
    }

    // MARK: 配色

    private func color(for tone: PetTone) -> Color {
        let aging: Double = (stage == .elder ? 0.18 : (stage == .senior ? 0.06 : 0.0))
        switch tone {
        case .coat:
            return mix(species.coatColor, Color(white: 0.74), aging)
        case .shade:
            return mix(species.coatShade, Color(white: 0.68), aging)
        case .patch:
            return mix(species.patchColor, Color(white: 0.64), aging * 0.7)
        case .line:
            return species.lineColor
        case .eye:
            return species.eyeColor
        case .shine:
            return species.shineColor
        case .nose:
            return species.noseColor
        case .blush:
            return species.blushColor
        case .innerEar:
            return species.innerEarColor
        case .collar:
            return species.collarColor
        case .bell:
            return species.bellColor
        case .wrinkle:
            return species.lineColor.opacity(0.6)
        }
    }

    private func mix(_ a: Color, _ b: Color, _ amount: Double) -> Color {
        guard amount > 0 else { return a }
        let uiA = UIColor(a)
        let uiB = UIColor(b)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        uiA.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        uiB.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(min(1, max(0, amount)))
        return Color(red: Double(r1 + (r2 - r1) * t),
                     green: Double(g1 + (g2 - g1) * t),
                     blue: Double(b1 + (b2 - b1) * t))
    }
}




