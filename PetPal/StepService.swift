import Foundation
import CoreMotion

/// 读取当天步数（CoreMotion 运动与健身权限，无需 HealthKit 资质）
final class StepService: ObservableObject {

    static let shared = StepService()

    @Published private(set) var todaySteps: Int = 0
    @Published private(set) var statusText: String = "计步待读取"

    let isAvailable = CMPedometer.isStepCountingAvailable()

    private let pedometer = CMPedometer()
    private var lastQuery = Date.distantPast

    private init() {}

    func refresh() {
        guard isAvailable else {
            statusText = "此设备不支持计步"
            return
        }

        let now = Date()
        guard now.timeIntervalSince(lastQuery) > 8 else { return }
        lastQuery = now

        let start = Calendar.current.startOfDay(for: now)
        pedometer.queryPedometerData(from: start, to: now) { [weak self] data, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let data = data {
                    self.todaySteps = data.numberOfSteps.intValue
                    self.statusText = "今天已走 \(self.todaySteps) 步"
                } else if error != nil {
                    self.statusText = "没有运动权限，去设置里开启"
                } else {
                    self.statusText = "暂无步数"
                }
            }
        }
    }
}
