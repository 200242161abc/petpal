import Foundation
import UserNotifications

final class PetNotifier {

    static let shared = PetNotifier()
    private init() {}

    private static let dailyID = "petpal.daily"

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    /// 每晚 20:00 提醒来看看宠物
    func scheduleDailyReminder() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [PetNotifier.dailyID])

        let content = UNMutableNotificationContent()
        content.title = "小家伙在等你"
        content.body = "今天也来喂喂它、陪它走走吧"
        content.sound = .default

        var components = DateComponents()
        components.hour = 20
        components.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: PetNotifier.dailyID, content: content, trigger: trigger))
    }
}
