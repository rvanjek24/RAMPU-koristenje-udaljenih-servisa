import Foundation
import Observation

@Observable
@MainActor
class WeatherViewModel {
    var cityName = ""
    var city: City?
    var weather: CurrentWeather?
    var errorMessage: String?
    var isLoading = false

    private let repository = WeatherRepository()

    func search() async {
        isLoading = true
        errorMessage = nil
        city = nil
        weather = nil

        do {
            let result = try await repository.getWeather(cityName: cityName)
            city = result.city
            weather = result.weather
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
