import SwiftUI

/// 家庭：繁育、收养宝宝、查看历代宠物
struct FamilyView: View {

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = PetStore.shared
    @ObservedObject private var family = FamilyStore.shared

    @State private var banner: String?

    init() {}

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    breedCard

                    if let banner = banner {
                        Text(banner)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(Palette.hunger)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)
                    }

                    if !family.offspring.isEmpty {
                        section(title: "宝宝（可收养）") {
                            ForEach(family.offspring) { member in
                                memberRow(member, actionTitle: "收养") {
                                    store.adoptFromFamily(member)
                                    dismiss()
                                }
                            }
                        }
                    }

                    if !family.retired.isEmpty {
                        section(title: "家庭里的老宠物") {
                            ForEach(family.retired) { member in
                                memberRow(member, actionTitle: nil, action: nil)
                            }
                        }
                    }

                    if !family.memorial.isEmpty {
                        section(title: "纪念") {
                            ForEach(family.memorial) { member in
                                memberRow(member, actionTitle: nil, action: nil)
                            }
                        }
                    }

                    if family.members.isEmpty {
                        Text("还没有家庭成员。让你的宠物成年（第 3 天）后，就可以繁育下一代了。")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(Palette.sub)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                            .padding(.top, 10)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationTitle("家庭与繁育")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: 繁育卡

    private var breedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "heart.circle.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Palette.mood)
                Text("繁育下一代")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.text)
                Spacer()
                Text("第 \(store.pet.generation) 代")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.sub)
            }

            Text(store.pet.canBreed
                 ? "成年、心情不错，可以找一位伴侣啦。宝宝会继承你们的像素花纹。"
                 : (store.pet.breedBlockReason ?? ""))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(store.pet.canBreed ? Palette.sub : Palette.hunger.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)

            Button {
                if let baby = store.breed() {
                    banner = "出生了：\(baby.name) · 第 \(baby.generation) 代"
                }
            } label: {
                Text("寻找伴侣并繁育")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(store.pet.canBreed ? Color(red: 0.12, green: 0.08, blue: 0.05) : Palette.sub)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        breedButtonBackground,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(!store.pet.canBreed)
        }
        .padding(14)
        .glassCard(radius: 20)
    }

    private var breedButtonBackground: AnyShapeStyle {
        if store.pet.canBreed {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [Palette.mood, Palette.hunger],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
        }
        return AnyShapeStyle(Color.white.opacity(0.08))
    }

    // MARK: 列表

    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.sub)
                .padding(.horizontal, 4)

            VStack(spacing: 8) {
                content()
            }
        }
    }

    private func memberRow(_ member: FamilyMember, actionTitle: String?, action: (() -> Void)?) -> some View {
        HStack(spacing: 12) {
            PixelPetView(
                species: member.species,
                stage: member.kind == .offspring ? .baby : .adult,
                mood: member.kind == .memorial ? .sleeping : .content,
                bob: 0,
                blink: false,
                sprite: member.sprite
            )
            .frame(width: 46, height: 46)
            .opacity(member.kind == .memorial ? 0.55 : 1)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(member.name) · \(member.species.title)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.text)
                Text(subtitle(for: member))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.sub)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            if let title = actionTitle, let action = action {
                Button(action: action) {
                    Text(title)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.hunger)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Palette.hunger.opacity(0.18)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
    }

    private func subtitle(for member: FamilyMember) -> String {
        var parts: [String] = ["第 \(member.generation) 代"]
        if member.kind == .memorial {
            parts.append("陪伴 \(member.companionDays) 天")
        }
        if let note = member.note, !note.isEmpty {
            parts.append(note)
        }
        return parts.joined(separator: " · ")
    }
}
