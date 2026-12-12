import Foundation
import UserNotifications

/// 本地通知：喂食、铲猫砂、每日陪伴提醒
final class PetNotifier {

    static let shared = PetNotifier()

    private let center = UNUserNotificationCenter.current()
    private let litterKey = "petpal.litter.pinged"

    private init() {}

    // MARK: 权限

    func requestPermission() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func authorizationStatus(_ completion: @escaping (String) -> Void) {
        center.getNotificationSettings { settings in
            let text: String
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral: text = "通知已开启"
            case .denied: text = "通知被关闭，去设置里打开"
            case .notDetermined: text = "还没允许通知"
            @unknown default: text = "通知状态未知"
            }
            DispatchQueue.main.async { completion(text) }
        }
    }

    // MARK: 每日提醒组

    func scheduleDailyReminder() {
        scheduleReminders()
    }

    func scheduleReminders() {
        center.removePendingNotificationRequests(withIdentifiers: [
            "petpal.daily", "petpal.feed.morning", "petpal.feed.evening",
            "petpal.litter", "petpal.walk", "petpal.sleep"
        ])

        add(id: "petpal.feed.morning", hour: 8, minute: 30,
            title: "该喂早饭啦",
            body: "小家伙的碗空了，用步数积分换点吃的吧")

        add(id: "petpal.walk", hour: 12, minute: 30,
            title: "带你和小猫出去走两步",
            body: "今天还差一些步数，走够 2000 步它就开心又长个儿")

        add(id: "petpal.feed.evening", hour: 19, minute: 30,
            title: "晚饭时间到了",
            body: "记得喂它，饿太久体质会变差")

        add(id: "petpal.litter", hour: 21, minute: 0,
            title: "铲猫砂时间",
            body: "猫砂该铲了，不然它会不开心")

        add(id: "petpal.sleep", hour: 22, minute: 40,
            title: "该睡了，它也困了",
            body: "放下手机、把屏幕熄掉，这段不用的时间会换成它的精力")
    }

    private func add(id: String, hour: Int, minute: Int, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    // MARK: 猫砂应急提醒（脏到 0.75 以上，每天最多一次）

    func pingLitterIfNeeded(dirty: Double) {
        guard dirty >= 0.75 else { return }
        let today = Calendar.current.startOfDay(for: Date())
        if let last = UserDefaults.standard.object(forKey: litterKey) as? Date,
           Calendar.current.isDate(last, inSameDayAs: today) {
            return
        }
        UserDefaults.standard.set(Date(), forKey: litterKey)

        let content = UNMutableNotificationContent()
        content.title = "猫砂太脏了"
        content.body = "\(Int(dirty * 100))% 脏了，快铲一下吧"
        content.sound = .default

        center.add(UNNotificationRequest(
            identifier: "petpal.litter.now.\(Int(Date().timeIntervalSince1970))",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        ))
    }
}

