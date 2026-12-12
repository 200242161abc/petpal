import Foundation
import CoreLocation

struct WeatherSnapshot: Codable, Equatable {
    var temperature: Double
    var code: Int
    var text: String
    var symbol: String
    var updatedAt: Date

    var temperatureText: String {
        "\(Int(temperature.rounded()))°"
    }
}

enum WeatherError: Error {
    case locationDenied
    case network

    var message: String {
        switch self {
        case .locationDenied: return "定位未开启，拿不到本地天气"
        case .network: return "天气获取失败，稍后再试"
        }
    }
}

enum WeatherCode {
    static func info(for code: Int) -> (text: String, symbol: String) {
        switch code {
        case 0: return ("晴", "sun.max.fill")
        case 1: return ("大致晴朗", "sun.max.fill")
        case 2: return ("多云", "cloud.sun.fill")
        case 3: return ("阴", "cloud.fill")
        case 45, 48: return ("雾", "cloud.fog.fill")
        case 51, 53, 55: return ("毛毛雨", "cloud.drizzle.fill")
        case 56, 57: return ("冻雨", "cloud.sleet.fill")
        case 61, 63, 65: return ("下雨", "cloud.rain.fill")
        case 66, 67: return ("冻雨", "cloud.sleet.fill")
        case 71, 73, 75, 77: return ("下雪", "cloud.snow.fill")
        case 80, 81, 82: return ("阵雨", "cloud.heavyrain.fill")
        case 85, 86: return ("阵雪", "cloud.snow.fill")
        case 95: return ("雷雨", "cloud.bolt.rain.fill")
        case 96, 99: return ("雷暴冰雹", "cloud.bolt.fill")
        default: return ("天气未知", "cloud.fill")
        }
    }
}

final class WeatherService: ObservableObject {

    static let shared = WeatherService()

    @Published private(set) var snapshot: WeatherSnapshot?
    @Published private(set) var statusText: String = "天气待获取"
    @Published private(set) var isLoading = false

    private let manager = CLLocationManager()
    private let proxy = LocationProxy()
    private var continuation: CheckedContinuation<CLLocation, Error>?

    private init() {
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.delegate = proxy
        proxy.owner = self
    }

    // MARK: 刷新

    func refresh() {
        guard !isLoading else { return }
        isLoading = true
        statusText = "正在获取天气…"

        Task { [weak self] in
            guard let self = self else { return }
            do {
                let location = try await self.currentLocation()
                let result = try await self.requestWeather(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude
                )
                await MainActor.run {
                    self.snapshot = result
                    self.statusText = "刚刚更新"
                    self.isLoading = false
                    PetInterop.refresh?()
                }
            } catch {
                let message = (error as? WeatherError)?.message ?? "天气获取失败"
                await MainActor.run {
                    self.statusText = message
                    self.isLoading = false
                }
            }
        }
    }

    // MARK: 定位

    private func currentLocation() async throws -> CLLocation {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation

            switch manager.authorizationStatus {
            case .notDetermined:
                manager.requestWhenInUseAuthorization()
            case .restricted, .denied:
                self.continuation = nil
                continuation.resume(throwing: WeatherError.locationDenied)
            default:
                manager.requestLocation()
            }
        }
    }

    fileprivate func locationReceived(_ location: CLLocation) {
        continuation?.resume(returning: location)
        continuation = nil
    }

    fileprivate func locationFailed() {
        continuation?.resume(throwing: WeatherError.network)
        continuation = nil
    }

    fileprivate func authorizationChanged() {
        guard continuation != nil else { return }
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            continuation?.resume(throwing: WeatherError.locationDenied)
            continuation = nil
        default:
            break
        }
    }

    // MARK: 请求

    private struct OpenMeteoResponse: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
        }
        let current: Current
    }

    private func requestWeather(latitude: Double, longitude: Double) async throws -> WeatherSnapshot {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        guard let url = components?.url else { throw WeatherError.network }

        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw WeatherError.network
        }

        let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        let info = WeatherCode.info(for: decoded.current.weather_code)
        return WeatherSnapshot(
            temperature: decoded.current.temperature_2m,
            code: decoded.current.weather_code,
            text: info.text,
            symbol: info.symbol,
            updatedAt: Date()
        )
    }
}

// MARK: - 定位代理（避免 WeatherService 继承 NSObject）

private final class LocationProxy: NSObject, CLLocationManagerDelegate {

    weak var owner: WeatherService?

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        owner?.locationReceived(location)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        owner?.locationFailed()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        owner?.authorizationChanged()
    }
}
