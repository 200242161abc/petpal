import Foundation

/// App 与 Widget 扩展共享的轻量桥接。
/// 灵动岛上的按钮点按后，系统会在 App 进程内执行意图，
/// 这里把「真正改状态」的动作注入进来，扩展侧只负责调用。
enum PetInterop {

    /// 用内存里的 PetStore 喂食（App 已启动时使用）
    static var feed: (() -> Void)?

    /// 用内存里的 PetStore 玩耍
    static var play: (() -> Void)?

    /// 状态变化后刷新灵动岛
    static var refresh: (() -> Void)?
}
