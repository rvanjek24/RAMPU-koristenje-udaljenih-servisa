import Foundation

struct WeatherService {

    func searchCity(name: String) async throws -> [City] {
        let url = "https://geocoding-api.open-meteo.com/v1/search?name=\(name)&count=1&language=hr&format=json"
        let response: GeocodingResponse = try await fetch(url: url)

        return response.results ?? []
    }

    func fetchWeather(latitude: Double, longitude: Double) async throws -> CurrentWeather {
        let url = "https://api.open-meteo.com/v1/forecast?latitude=\(latitude)&longitude=\(longitude)&current=temperature_2m,apparent_temperature,relative_humidity_2m,precipitation,pressure_msl,wind_speed_10m,weather_code"
        let response: ForecastResponse = try await fetch(url: url)

        return response.current
    }

    private func fetch<T: Decodable>(url: String) async throws -> T {
        guard let url = URL(string: url) else {
            throw APIError.invalidURL
        }

        guard let (data, response) = try? await URLSession.shared.data(from: url) else {
            throw APIError.noConnection
        }

        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(statusCode) else {
            throw APIError.badStatus(statusCode)
        }

        guard let result = try? JSONDecoder().decode(T.self, from: data) else {
            throw APIError.invalidJSON
        }
        return result
    }
}
