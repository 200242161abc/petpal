import SwiftUI

// MARK: - 物种配色（奶油白身体 + 棕色头套 + 深棕描边）

extension PetSpecies {

    /// 身体主色：奶油白
    var coatColor: Color { Color(red: 0.96, green: 0.94, blue: 0.89) }

    /// 头套 / 耳朵 / 尾巴：棕色
    var patchColor: Color { Color(red: 0.73, green: 0.54, blue: 0.36) }

    /// 描边：深棕
    var lineColor: Color { Color(red: 0.28, green: 0.17, blue: 0.11) }

    /// 眼睛：墨蓝
    var eyeColor: Color { Color(red: 0.16, green: 0.40, blue: 0.52) }

    /// 鼻子 / 嘴
    var noseColor: Color { Color(red: 0.36, green: 0.22, blue: 0.15) }

    /// 前爪阴影
    var pawColor: Color { Color(red: 0.89, green: 0.85, blue: 0.78) }
}

// MARK: - 像素宠物

struct PixelPetView: View {
    let species: PetSpecies
    let stage: PetStage
    let mood: PetMood
    /// 0...1，用于上下轻轻起伏
    let bob: CGFloat
    let blink: Bool
    /// 用户自定义像素宠物，有值时优先绘制
    var sprite: PetSprite? = nil

    private let grid = 40

    private enum Tone: Int {
        case coat
        case patch
        case line
        case eye
        case shine
        case nose
        case mouth
        case paw
    }

    var body: some View {
        Canvas { context, size in
            if let sprite = sprite, !sprite.isEmpty {
                drawSprite(&context, sprite: sprite, size: size)
            } else {
                let cell = min(size.width, size.height) / CGFloat(grid)
                let ox = (size.width - cell * CGFloat(grid)) / 2
                let oy = (size.height - cell * CGFloat(grid)) / 2
                draw(&context, cell: cell, ox: ox, oy: oy)
            }
        }
    }

    // MARK: - 自定义像素宠物

    private func drawSprite(_ ctx: inout GraphicsContext, sprite: PetSprite, size: CGSize) {
        let n = PetSprite.gridSize
        let side = min(size.width, size.height)
        let cell = side / CGFloat(n)
        let ox = (size.width - cell * CGFloat(n)) / 2
        let oy = (size.height - cell * CGFloat(n)) / 2 - bob * 1.2

        for y in 0..<n {
            for x in 0..<n {
                guard let color = PetPalette.color(for: sprite[x, y]) else { continue }
                let rect = CGRect(
                    x: ox + CGFloat(x) * cell,
                    y: oy + CGFloat(y) * cell,
                    width: cell + 0.5,
                    height: cell + 0.5
                )
                ctx.fill(Path(rect), with: .color(color))
            }
        }

        // 表情覆盖：只画在用户画过的像素上，保证所有自定义宠物都有情绪
        let faceColor = PetPalette.colors.count > 4 ? PetPalette.colors[4] : Color.black
        for point in faceCells() {
            guard sprite[point.0, point.1] != 0 else { continue }
            let rect = CGRect(
                x: ox + CGFloat(point.0) * cell,
                y: oy + CGFloat(point.1) * cell,
                width: cell + 0.5,
                height: cell + 0.5
            )
            ctx.fill(Path(rect), with: .color(faceColor))
        }
    }

    private func faceCells() -> [(Int, Int)] {
        let openEyes = [(4, 6), (5, 6), (4, 7), (5, 7), (10, 6), (11, 6), (10, 7), (11, 7)]
        let closedEyes = [(4, 7), (5, 7), (10, 7), (11, 7)]
        let happyEyes = [(4, 7), (5, 6), (10, 6), (11, 7)]

        var points: [(Int, Int)] = []
        var mouth: [(Int, Int)] = [(7, 9), (8, 9)]

        if blink && mood != .sleeping {
            points = closedEyes
        } else {
            switch mood {
            case .sleeping, .sleepy:
                points = closedEyes
            case .happy:
                points = happyEyes
                mouth = [(6, 9), (7, 10), (8, 10), (9, 9)]
            case .hungry:
                points = openEyes
                mouth = [(7, 9), (8, 9), (7, 10), (8, 10)]
            case .sad:
                points = openEyes
                mouth = [(6, 10), (7, 9), (8, 9), (9, 10)]
            default:
                points = openEyes
            }
        }

        points.append(contentsOf: mouth)
        return points
    }

    // MARK: 绘制

    private func draw(_ ctx: inout GraphicsContext, cell: CGFloat, ox: CGFloat, oy: CGFloat) {
        let k = CGFloat(stage.scale)
        let bobShift = -bob * 1.8

        let bottomY: CGFloat = 38 + bobShift
        let headCx: CGFloat = 20
        let headCy = bottomY - 23 * k
        let headRx = 9.5 * k
        let headRy = 8.5 * k

        let bodyCy = bottomY - 10 * k
        let bodyRx = 9.2 * k
        let bodyRy = 10.2 * k

        // 光晕
        var glow = ctx
        glow.addFilter(.blur(radius: cell * 6))
        let glowRect = CGRect(
            x: ox + (headCx - headRx * 1.2) * cell,
            y: oy + (headCy - headRy * 1.1) * cell,
            width: headRx * 2.4 * cell,
            height: (bottomY - headCy + headRy * 1.1) * cell
        )
        glow.fill(Path(ellipseIn: glowRect), with: .color(species.patchColor.opacity(0.20)))

        // MARK: 轮廓判定

        func inHead(_ x: CGFloat, _ y: CGFloat) -> Bool {
            let dx = (x - headCx) / headRx
            let dy = (y - headCy) / headRy
            return dx * dx + dy * dy <= 1
        }

        func inBody(_ x: CGFloat, _ y: CGFloat) -> Bool {
            let dx = (x - headCx) / bodyRx
            let dy = (y - bodyCy) / bodyRy
            return dx * dx + dy * dy <= 1
        }

        // 猫：尖耳；狗：垂耳
        let earCenters: [CGPoint] = [
            CGPoint(x: headCx - 9.4 * k, y: headCy + 1.0 * k),
            CGPoint(x: headCx + 9.4 * k, y: headCy + 1.0 * k)
        ]
        let earRx = 3.4 * k
        let earRy = 5.4 * k

        func inEar(_ x: CGFloat, _ y: CGFloat) -> Bool {
            if species == .cat {
                let triangles: [[CGPoint]] = [
                    [CGPoint(x: headCx - 6.4 * k, y: headCy - headRy * 1.50),
                     CGPoint(x: headCx - 9.8 * k, y: headCy - headRy * 0.28),
                     CGPoint(x: headCx - 2.4 * k, y: headCy - headRy * 0.46)],
                    [CGPoint(x: headCx + 6.4 * k, y: headCy - headRy * 1.50),
                     CGPoint(x: headCx + 9.8 * k, y: headCy - headRy * 0.28),
                     CGPoint(x: headCx + 2.4 * k, y: headCy - headRy * 0.46)]
                ]
                for t in triangles {
                    if inTriangle(CGPoint(x: x, y: y), t[0], t[1], t[2]) { return true }
                }
                return false
            } else {
                for c in earCenters {
                    let dx = (x - c.x) / earRx
                    let dy = (y - c.y) / earRy
                    if dx * dx + dy * dy <= 1 { return true }
                }
                return false
            }
        }

        // 小尾巴（右下）
        let tailCenter = CGPoint(x: headCx + 8.4 * k, y: bodyCy + 4.2 * k)
        let tailRx = 3.6 * k
        let tailRy = 2.8 * k

        func inTail(_ x: CGFloat, _ y: CGFloat) -> Bool {
            let dx = (x - tailCenter.x) / tailRx
            let dy = (y - tailCenter.y) / tailRy
            return dx * dx + dy * dy <= 1
        }

        func inPet(_ x: CGFloat, _ y: CGFloat) -> Bool {
            inBody(x, y) || inHead(x, y) || inEar(x, y) || inTail(x, y)
        }

        // 棕色头套：头顶往下约三成，边缘做两级台阶
        func inCap(_ x: CGFloat, _ y: CGFloat) -> Bool {
            guard inHead(x, y) else { return false }
            let dx = abs(x - headCx)
            let step: CGFloat = dx > headRx * 0.58 ? headRy * 0.14 : 0
            return y <= headCy - headRy * 0.26 + step
        }

        // 前爪
        func inPaw(_ x: CGFloat, _ y: CGFloat) -> Bool {
            let paws = [
                CGPoint(x: headCx - 3.2 * k, y: bottomY - 2.2 * k),
                CGPoint(x: headCx + 3.2 * k, y: bottomY - 2.2 * k)
            ]
            for p in paws {
                let dx = (x - p.x) / (2.2 * k)
                let dy = (y - p.y) / (1.8 * k)
                if dx * dx + dy * dy <= 1 { return true }
            }
            return false
        }

        // MARK: 五官点阵

        var eyePattern: [String]
        switch mood {
        case .sleeping, .sleepy:
            eyePattern = ["..", "..", "##", ".."]
        case .sick:
            eyePattern = ["..", "##", "..", ".."]
        case .sad:
            eyePattern = ["..", "##", "##", ".."]
        case .dirty:
            eyePattern = ["##", "#o", "##", "#."]
        default:
            eyePattern = ["#o", "##", "##", "#."]
        }
        if blink && mood != .sleeping {
            eyePattern = ["..", "..", "##", ".."]
        }

        var mouthPattern: [String]
        switch mood {
        case .happy:
            mouthPattern = ["#...#", ".###."]
        case .hungry:
            mouthPattern = [".##.", "####", ".##."]
        case .sad:
            mouthPattern = [".###.", "#...#"]
        case .sleeping:
            mouthPattern = [".#."]
        default:
            mouthPattern = ["..#.."]
        }

        let eyeTop = Int((headCy - 1.2 * k).rounded())
        let eyeLeftCol = Int(headCx.rounded()) - 4
        let eyeRightCol = Int(headCx.rounded()) + 2
        let noseRow = eyeTop + 5
        let mouthRow = noseRow + 2
        let mouthCol = Int(headCx.rounded()) - (mouthPattern.first?.count ?? 1) / 2

        func patternTone(_ pattern: [String], col: Int, row: Int, x0: Int, y0: Int, dark: Tone, light: Tone?) -> Tone? {
            let pc = col - x0
            let pr = row - y0
            guard pr >= 0, pr < pattern.count else { return nil }
            let line = Array(pattern[pr])
            guard pc >= 0, pc < line.count else { return nil }
            switch line[pc] {
            case "#": return dark
            case "o": return light ?? dark
            default: return nil
            }
        }

        func inPatched(_ x: CGFloat, _ y: CGFloat) -> Bool {
            if inCap(x, y) { return true }
            if inEar(x, y) { return true }
            if inTail(x, y) { return true }
            return false
        }

        func tone(col: Int, row: Int) -> Tone? {
            let x = CGFloat(col) + 0.5
            let y = CGFloat(row) + 0.5

            guard inPet(x, y) else { return nil }

            if let t = patternTone(eyePattern, col: col, row: row, x0: eyeLeftCol, y0: eyeTop, dark: .eye, light: .shine) { return t }
            if let t = patternTone(eyePattern, col: col, row: row, x0: eyeRightCol, y0: eyeTop, dark: .eye, light: .shine) { return t }
            if let t = patternTone(mouthPattern, col: col, row: row, x0: mouthCol, y0: mouthRow, dark: .mouth, light: nil) { return t }

            let noseCol = Int(headCx.rounded())
            if row == noseRow && (col == noseCol - 1 || col == noseCol) { return .nose }

            let edge = !inPet(x - 1, y) || !inPet(x + 1, y) || !inPet(x, y - 1) || !inPet(x, y + 1)
            if edge { return .line }

            if inPaw(x, y) { return .paw }
            if inPatched(x, y) { return .patch }

            return .coat
        }

        // MARK: 上色

        var paths: [Tone: Path] = [:]
        for row in 0..<grid {
            for col in 0..<grid {
                guard let t = tone(col: col, row: row) else { continue }
                let rect = CGRect(
                    x: ox + CGFloat(col) * cell,
                    y: oy + CGFloat(row) * cell,
                    width: cell + 0.6,
                    height: cell + 0.6
                )
                paths[t, default: Path()].addRect(rect)
            }
        }

        let order: [Tone] = [.coat, .paw, .patch, .nose, .mouth, .eye, .shine, .line]
        for t in order {
            if let path = paths[t] {
                ctx.fill(path, with: .color(color(for: t)))
            }
        }
    }

    private func color(for tone: Tone) -> Color {
        switch tone {
        case .coat: return species.coatColor
        case .patch: return species.patchColor
        case .line: return species.lineColor
        case .eye: return species.eyeColor
        case .shine: return Color.white
        case .nose: return species.noseColor
        case .mouth: return species.noseColor
        case .paw: return species.pawColor
        }
    }

    private func inTriangle(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> Bool {
        func cross(_ p1: CGPoint, _ p2: CGPoint, _ p3: CGPoint) -> CGFloat {
            (p1.x - p3.x) * (p2.y - p3.y) - (p2.x - p3.x) * (p1.y - p3.y)
        }
        let d1 = cross(p, a, b)
        let d2 = cross(p, b, c)
        let d3 = cross(p, c, a)
        let hasNegative = d1 < 0 || d2 < 0 || d3 < 0
        let hasPositive = d1 > 0 || d2 > 0 || d3 > 0
        return !(hasNegative && hasPositive)
    }
}
