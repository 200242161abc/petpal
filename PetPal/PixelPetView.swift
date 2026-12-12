import SwiftUI
import UIKit

// MARK: - 物种配色（奶油白身体 + 棕色头巾 + 深棕描边 + 墨蓝眼睛）

extension PetSpecies {

    var coatColor: Color { Color(red: 0.97, green: 0.94, blue: 0.88) }
    var coatShade: Color { Color(red: 0.84, green: 0.75, blue: 0.64) }
    var patchColor: Color { Color(red: 0.72, green: 0.51, blue: 0.32) }
    var patchDeep: Color { Color(red: 0.60, green: 0.40, blue: 0.24) }
    var lineColor: Color { Color(red: 0.20, green: 0.12, blue: 0.08) }
    var eyeColor: Color { Color(red: 0.09, green: 0.27, blue: 0.40) }
    var noseColor: Color { Color(red: 0.51, green: 0.29, blue: 0.23) }
    var blushColor: Color { Color(red: 0.95, green: 0.67, blue: 0.64) }
    var innerEarColor: Color { Color(red: 0.89, green: 0.60, blue: 0.54) }
    var shineColor: Color { Color(red: 1.0, green: 1.0, blue: 1.0) }
}

// MARK: - 色调

enum PetTone {
    case coat, shade, patch, line, eye, shine, nose, blush, innerEar, wrinkle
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
                if t == .eye || t == .shine || t == .nose || t == .blush || t == .line || t == .wrinkle {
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

enum PetArtBuilder {

    static func grid(species: PetSpecies,
                     stage: PetStage,
                     mood: PetMood,
                     energy: Double,
                     blink: Bool) -> PetGrid {

        let isDog = species == .dog
        let sleeping = mood == .sleeping
        let lift: CGFloat = sleeping ? 2.4 : 0.0

        let hs: CGFloat = stage == .baby ? 1.12 : (stage == .child ? 1.03 : (stage == .elder ? 0.97 : 1.0))
        let bs: CGFloat = stage == .baby ? 0.86 : (stage == .child ? 0.94 : 1.0)

        let g = PetGrid()
        let cx: CGFloat = 19.5
        let headCy: CGFloat = 13.0 + lift
        let headRx: CGFloat = 9.0 * hs
        let headRy: CGFloat = 6.6 * hs
        let headTop: CGFloat = headCy - headRy
        let headBottom: CGFloat = headCy + headRy
        let bodyTop: CGFloat = headCy + 3.0
        let bodyBottom: CGFloat = 30.8 + (sleeping ? 1.0 : 0.0)

        // 尾巴（先画，压在身体后面）
        let tailUp = energy > 0.55 || mood == .happy
        let tail: [(CGFloat, CGFloat, CGFloat)] = [
            (cx + 9.6 * bs, 28.6, 2.5),
            (cx + 11.8 * bs, 26.6, 2.3),
            (cx + 12.6 * bs, tailUp ? 23.8 : 24.8, 2.0),
            (cx + 11.4 * bs, tailUp ? 21.0 : 22.8, 1.7),
            (cx + 9.8 * bs, tailUp ? 19.6 : 21.6, 1.5)
        ]
        for t in tail {
            g.ellipse(t.0, t.1, t.2, t.2, .patch)
        }

        // 身体
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                let x = CGFloat(c) + 0.5
                let y = CGFloat(r) + 0.5
                guard y >= bodyTop, y <= bodyBottom else { continue }
                let t = (y - bodyTop) / max(1.0, bodyBottom - bodyTop)
                var half = (6.2 + 2.6 * t) * bs
                if y > bodyBottom - 1.4 { half -= 0.7 }
                if abs(x - cx) <= half {
                    g.cells[r][c] = .coat
                }
            }
        }

        // 头
        g.ellipse(cx, headCy, headRx, headRy, .coat)
        g.rect(cx - headRx + 2.8, headTop + 0.8, cx + headRx - 2.8, headCy + headRy * 0.2, .coat)
        g.rect(cx - headRx * 0.8, headCy - 0.4, cx + headRx * 0.8, headBottom - 0.6, .coat)

        // 耳朵
        if isDog {
            for s in [-1.0, 1.0] {
                let ex = cx + CGFloat(s) * 8.8 * hs
                g.ellipse(ex, headCy + 0.8, 3.0 * hs, 5.4 * hs, .patch)
                g.ellipse(ex, headCy + 1.2, 1.3 * hs, 3.0 * hs, .innerEar)
            }
        } else {
            for s in [-1.0, 1.0] {
                let a = (cx + CGFloat(s) * 9.2 * hs, headCy - 2.0 * hs)
                let top = (cx + CGFloat(s) * 8.2 * hs, headTop - 6.6 * hs)
                let b = (cx + CGFloat(s) * 2.4 * hs, headCy - 5.2 * hs)
                let tri = [a, top, b]
                g.triangle(tri, .patch)
                g.triangle(PetGrid.shrink(tri, 0.30), .innerEar)
            }
        }

        // 两耳之间挖出 M 形缺口——这是「像不像猫」的关键
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                guard g.cells[r][c] != nil else { continue }
                let x = CGFloat(c) + 0.5
                let y = CGFloat(r) + 0.5
                if abs(x - cx) <= 3.4 && y <= headTop + 2.6 {
                    g.cells[r][c] = nil
                }
            }
        }

        // 头顶棕色小帽
        if !isDog {
            for r in 0..<PetGrid.size {
                for c in 0..<PetGrid.size {
                    guard g.cells[r][c] == .coat else { continue }
                    if CGFloat(r) + 0.5 <= headCy - 3.7 {
                        g.cells[r][c] = .patch
                    }
                }
            }
        }

        // 脸
        let faceCy = headCy + 2.0
        g.ellipse(cx, faceCy, 6.9 * hs, 5.6 * hs, .coat)

        // 帽檐与脸之间压一条深色分界，轮廓更清楚
        let snapshot = g.cells
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                guard snapshot[r][c] == .patch else { continue }
                for d in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                    let rr = r + d.0
                    let cc = c + d.1
                    guard rr >= 0, rr < PetGrid.size, cc >= 0, cc < PetGrid.size else { continue }
                    if snapshot[rr][cc] == .coat {
                        g.cells[r][c] = .line
                        break
                    }
                }
            }
        }

        // 前爪
        let pawUp = mood == .happy && energy > 0.5
        let pawY = pawUp ? bodyBottom - 5.0 : bodyBottom - 1.4
        for s in [-1.0, 1.0] {
            g.ellipse(cx + CGFloat(s) * 3.3, pawY, 2.7, 2.0, .line)
        }
        for s in [-1.0, 1.0] {
            g.ellipse(cx + CGFloat(s) * 3.3, pawY, 1.9, 1.3, .shade)
        }
        // 两腿之间的缝
        for r in 0..<PetGrid.size {
            for c in 0..<PetGrid.size {
                let x = CGFloat(c) + 0.5
                let y = CGFloat(r) + 0.5
                if y > bodyBottom - 3.0 && abs(x - cx) <= 0.9 {
                    g.cells[r][c] = nil
                }
            }
        }

        // 眼睛
        let eyeY = faceCy - 1.2
        let closed = blink || sleeping || mood == .sleepy || mood == .sleeping
        for s in [-1.0, 1.0] {
            let ex = cx + CGFloat(s) * 4.3 * hs
            if closed {
                for i in -1...1 {
                    g.set(ex + CGFloat(i), eyeY, .eye)
                }
            } else {
                for dx in -1...1 {
                    for dy in -1...1 {
                        g.set(ex + CGFloat(dx), eyeY + CGFloat(dy), .eye)
                    }
                }
                g.set(ex - 1, eyeY - 1, .shine)
            }
        }

        // 鼻子
        let noseY = faceCy + 1.4
        g.set(cx, noseY, .nose)
        g.set(cx + 1, noseY, .nose)

        // 嘴
        switch mood {
        case .sad, .sick, .dirty:
            g.set(cx - 1.5, noseY + 2, .nose)
            g.set(cx + 2.5, noseY + 2, .nose)
        case .hungry:
            g.set(cx - 0.5, noseY + 2, .nose)
            g.set(cx + 1.5, noseY + 2, .nose)
        default:
            g.set(cx - 1.5, noseY + 1, .nose)
            g.set(cx - 0.5, noseY + 2, .nose)
            g.set(cx + 1.5, noseY + 2, .nose)
            g.set(cx + 2.5, noseY + 1, .nose)
        }

        // 腮红
        if mood == .happy || mood == .content {
            for dx in [-5.6, -4.6, 4.6, 5.6] {
                g.set(cx + CGFloat(dx), eyeY + 1.5, .blush)
            }
        }

        // 老年抬头纹
        if stage == .elder {
            for s in [-1.0, 1.0] {
                for dx in -1...1 {
                    g.set(cx + CGFloat(s) * 3.0 + CGFloat(dx), eyeY - 2.4, .wrinkle)
                }
            }
        }

        g.outline()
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
                                    .blush, .nose, .eye, .shine, .line]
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

