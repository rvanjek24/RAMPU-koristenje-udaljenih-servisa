import Foundation

struct GeocodingResponse: Codable {
    let results: [City]?
}

struct City: Codable {
    let name: String
    let country: String
    let latitude: Double
    let longitude: Double
}

struct ForecastResponse: Codable {
    let current: CurrentWeather
}

struct CurrentWeather: Codable {
    let temperature_2m: Double
    let apparent_temperature: Double
    let relative_humidity_2m: Double
    let precipitation: Double
    let pressure_msl: Double
    let wind_speed_10m: Double
    let weather_code: Int
}
