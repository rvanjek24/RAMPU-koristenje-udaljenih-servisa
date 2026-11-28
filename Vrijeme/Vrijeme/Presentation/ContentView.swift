import SwiftUI

struct ContentView: View {
    @State private var viewModel = WeatherViewModel()

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                TextField("Upiši grad", text: $viewModel.cityName)
                    .textFieldStyle(.roundedBorder)

                Button("Traži") {
                    Task {
                        await viewModel.search()
                    }
                }
                .buttonStyle(.bordered)
                .tint(.white)
            }

            if viewModel.isLoading {
                ProgressView()
                    .tint(.white)
            } else if let errorMessage = viewModel.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.white)
                    .padding()
                    .background(.red, in: .rect(cornerRadius: 12))
            } else if let city = viewModel.city, let weather = viewModel.weather {
                VStack(spacing: 8) {
                    Text(city.name)
                        .font(.largeTitle.bold())
                    Text(city.country)

                    Image(systemName: weather.icon)
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 80))
                        .padding()

                    Text("\(weather.temperature_2m.formatted())°")
                        .font(.system(size: 64, weight: .thin))
                    Text(weather.description)
                        .font(.title3)

                    VStack(spacing: 12) {
                        WeatherRow(icon: "thermometer.medium", title: "Osjećaj", value: "\(weather.apparent_temperature.formatted()) °C")
                        WeatherRow(icon: "humidity.fill", title: "Vlažnost", value: "\(weather.relative_humidity_2m.formatted()) %")
                        WeatherRow(icon: "umbrella.fill", title: "Oborine", value: "\(weather.precipitation.formatted()) mm")
                        WeatherRow(icon: "gauge.medium", title: "Tlak", value: "\(weather.pressure_msl.formatted()) hPa")
                        WeatherRow(icon: "wind", title: "Vjetar", value: "\(weather.wind_speed_10m.formatted()) km/h")
                    }
                    .padding()
                    .background(.white.opacity(0.2), in: .rect(cornerRadius: 16))
                    .padding(.top)
                }
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
            }

            Spacer()
        }
        .padding()
        .background(.blue.gradient)
    }
}

struct WeatherRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack {
            Label(title, systemImage: icon)
            Spacer()
            Text(value)
                .bold()
        }
    }
}

extension CurrentWeather {
    var icon: String {
        switch weather_code {
        case 0: "sun.max.fill"
        case 1, 2: "cloud.sun.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51...57: "cloud.drizzle.fill"
        case 61...67, 80...82: "cloud.rain.fill"
        case 71...77, 85, 86: "cloud.snow.fill"
        case 95...99: "cloud.bolt.rain.fill"
        default: "questionmark"
        }
    }

    var description: String {
        switch weather_code {
        case 0: "Vedro"
        case 1, 2: "Djelomično oblačno"
        case 3: "Oblačno"
        case 45, 48: "Magla"
        case 51...57: "Rosulja"
        case 61...67, 80...82: "Kiša"
        case 71...77, 85, 86: "Snijeg"
        case 95...99: "Grmljavina"
        default: "Nepoznato"
        }
    }
}

#Preview {
    ContentView()
}
