import Foundation

struct WeatherRepository {
    private let service = WeatherService()

    func getWeather(cityName: String) async throws -> (city: City, weather: CurrentWeather) {
        let cities = try await service.searchCity(name: cityName)

        guard let city = cities.first else {
            throw APIError.cityNotFound
        }

        let weather = try await service.fetchWeather(latitude: city.latitude, longitude: city.longitude)

        return (city, weather)
    }
}
