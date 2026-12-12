import SwiftUI

struct PetEditorView: View {

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = PetStore.shared
    @ObservedObject private var library = CustomPetLibrary.shared

    @State private var sprite: PetSprite
    @State private var name: String
    @State private var editingID: UUID?
    @State private var colorValue: UInt8 = 1
    @State private var tool: Tool = .pen
    @State private var undoStack: [PetSprite] = []
    @State private var lastCell: String?

    enum Tool: String, CaseIterable {
        case pen
        case fill
        case eraser

        var title: String {
            switch self {
            case .pen: return "画笔"
            case .fill: return "填色"
            case .eraser: return "橡皮"
            }
        }

        var icon: String {
            switch self {
            case .pen: return "pencil.tip"
            case .fill: return "drop.fill"
            case .eraser: return "eraser.fill"
            }
        }
    }

    init(initial: CustomPet? = nil) {
        _sprite = State(initialValue: initial?.sprite ?? PetSprite.starter())
        _name = State(initialValue: initial?.name ?? "我的宠物")
        _editingID = State(initialValue: initial?.id)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    previewCard
                    paletteRow
                    toolRow
                    canvasCard
                    libraryStrip
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationTitle("像素宠物工坊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存并使用") { saveAndUse() }
                        .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: 预览 + 命名

    private var previewCard: some View {
        HStack(spacing: 14) {
            PixelPetView(
                species: store.pet.species,
                stage: store.pet.stage,
                mood: store.pet.mood,
                bob: 0,
                blink: false,
                sprite: sprite
            )
            .frame(width: 92, height: 92)

            VStack(alignment: .leading, spacing: 8) {
                TextField("宠物名字", text: $name)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                    )

                Text("点亮格子画身体，眼睛和嘴巴会跟着心情自动变化")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .glassCard(radius: 20)
    }

    // MARK: 调色板

    private var paletteRow: some View {
        HStack(spacing: 7) {
            ForEach(0..<PetPalette.colors.count, id: \.self) { index in
                let value = UInt8(index + 1)
                let isPicked = colorValue == value && tool != .eraser

                Button {
                    colorValue = value
                    if tool == .eraser { tool = .pen }
                } label: {
                    Circle()
                        .fill(PetPalette.colors[index])
                        .frame(width: 25, height: 25)
                        .overlay(
                            Circle().stroke(
                                Color.white.opacity(isPicked ? 0.95 : 0.16),
                                lineWidth: isPicked ? 2 : 1
                            )
                        )
                        .scaleEffect(isPicked ? 1.08 : 1)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: 工具

    private var toolRow: some View {
        HStack(spacing: 8) {
            ForEach(Tool.allCases, id: \.self) { item in
                Button {
                    tool = item
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: item.icon)
                            .font(.system(size: 12, weight: .semibold))
                        Text(item.title)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(tool == item ? Palette.hunger.opacity(0.28) : Color.white.opacity(0.06))
                    )
                    .foregroundColor(tool == item ? Palette.hunger : Palette.sub)
                }
                .buttonStyle(.plain)
            }

            Button {
                undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 40, height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                    )
                    .foregroundColor(Palette.sub)
            }
            .buttonStyle(.plain)

            Button {
                pushUndo()
                sprite = PetSprite()
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 40, height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                    )
                    .foregroundColor(Palette.sub)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: 画布

    private var canvasCard: some View {
        GeometryReader { geo in
            let cell = geo.size.width / CGFloat(PetSprite.gridSize)

            Canvas { ctx, size in
                let n = PetSprite.gridSize
                for y in 0..<n {
                    for x in 0..<n {
                        let rect = CGRect(
                            x: CGFloat(x) * cell,
                            y: CGFloat(y) * cell,
                            width: cell + 0.4,
                            height: cell + 0.4
                        )
                        let base: Color = (x + y) % 2 == 0
                            ? Color.white.opacity(0.05)
                            : Color.white.opacity(0.02)
                        ctx.fill(Path(rect), with: .color(base))

                        if let color = PetPalette.color(for: sprite[x, y]) {
                            ctx.fill(Path(rect), with: .color(color))
                        }
                    }
                }

                var lines = Path()
                for i in 0...n {
                    let p = CGFloat(i) * cell
                    lines.move(to: CGPoint(x: p, y: 0))
                    lines.addLine(to: CGPoint(x: p, y: size.height))
                    lines.move(to: CGPoint(x: 0, y: p))
                    lines.addLine(to: CGPoint(x: size.width, y: p))
                }
                ctx.stroke(lines, with: .color(Color.white.opacity(0.06)), lineWidth: 0.5)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        paint(at: value.location, cell: cell)
                    }
                    .onEnded { _ in
                        lastCell = nil
                    }
            )
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
    }

    // MARK: 我的宠物

    private var libraryStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("我保存的像素宠物 · \(library.pets.count)")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.sub)

            if library.pets.isEmpty {
                Text("画好之后点右上角「保存并使用」，之后可随时切换")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.sub.opacity(0.75))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(library.pets) { pet in
                            libraryCell(pet)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func libraryCell(_ pet: CustomPet) -> some View {
        Button {
            sprite = pet.sprite
            name = pet.name
            editingID = pet.id
            undoStack.removeAll()
        } label: {
            VStack(spacing: 5) {
                SpriteThumbnail(sprite: pet.sprite)
                    .frame(width: 52, height: 52)
                Text(pet.name)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.sub)
                    .lineLimit(1)
                    .frame(width: 56)
            }
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.05))
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                store.useCustom(sprite: pet.sprite, name: pet.name)
                dismiss()
            } label: {
                Label("直接使用", systemImage: "checkmark.circle")
            }
            Button(role: .destructive) {
                library.remove(pet)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    // MARK: 绘制逻辑

    private func paint(at point: CGPoint, cell: CGFloat) {
        guard cell > 0 else { return }
        let x = Int(point.x / cell)
        let y = Int(point.y / cell)
        guard x >= 0, x < PetSprite.gridSize, y >= 0, y < PetSprite.gridSize else { return }

        let key = "\(x)-\(y)"
        if lastCell == key { return }
        if lastCell == nil { pushUndo() }
        lastCell = key

        switch tool {
        case .pen:
            sprite[x, y] = colorValue
        case .eraser:
            sprite[x, y] = 0
        case .fill:
            floodFill(x: x, y: y, value: colorValue)
            lastCell = nil
        }
    }

    private func floodFill(x: Int, y: Int, value: UInt8) {
        let target = sprite[x, y]
        guard target != value else { return }

        var stack: [(Int, Int)] = [(x, y)]
        while let item = stack.popLast() {
            let cx = item.0
            let cy = item.1
            guard cx >= 0, cx < PetSprite.gridSize, cy >= 0, cy < PetSprite.gridSize else { continue }
            guard sprite[cx, cy] == target else { continue }
            sprite[cx, cy] = value
            stack.append((cx + 1, cy))
            stack.append((cx - 1, cy))
            stack.append((cx, cy + 1))
            stack.append((cx, cy - 1))
        }
    }

    private func pushUndo() {
        undoStack.append(sprite)
        if undoStack.count > 30 {
            undoStack.removeFirst()
        }
    }

    private func undo() {
        guard let last = undoStack.popLast() else { return }
        sprite = last
    }

    private func saveAndUse() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let pet = CustomPet(
            id: editingID ?? UUID(),
            name: trimmed.isEmpty ? "我的宠物" : trimmed,
            sprite: sprite
        )
        library.add(pet)
        store.useCustom(sprite: sprite, name: pet.name)
        dismiss()
    }
}

// MARK: - 缩略图

struct SpriteThumbnail: View {
    let sprite: PetSprite

    var body: some View {
        Canvas { ctx, size in
            let n = PetSprite.gridSize
            let cell = min(size.width, size.height) / CGFloat(n)
            let ox = (size.width - cell * CGFloat(n)) / 2
            let oy = (size.height - cell * CGFloat(n)) / 2

            for y in 0..<n {
                for x in 0..<n {
                    guard let color = PetPalette.color(for: sprite[x, y]) else { continue }
                    let rect = CGRect(
                        x: ox + CGFloat(x) * cell,
                        y: oy + CGFloat(y) * cell,
                        width: cell + 0.4,
                        height: cell + 0.4
                    )
                    ctx.fill(Path(rect), with: .color(color))
                }
            }
        }
    }
}
