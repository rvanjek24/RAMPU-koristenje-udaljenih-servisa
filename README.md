# Vrijeme – iOS aplikacija koja koristi udaljene servise

**Vrijeme** je jednostavna iOS aplikacija izrađena za seminarski rad iz kolegija _Razvoj aplikacija za mobilne i pametne uređaje_ na temu **korištenja udaljenih servisa i servisa treće strane**. Korisnik upiše naziv grada, a aplikacija preko interneta dohvati i prikaže trenutno vrijeme u tom gradu.

![Aplikacija Vrijeme](Dokumentacija/Slike/uspjesno-dohvaceno.png)

## Kako aplikacija radi

Podaci o vremenu dolaze s besplatnog servisa treće strane **[Open-Meteo](https://open-meteo.com)**, za koji ne treba registracija ni ključ. Open-Meteo je podijeljen na manje, zasebne servise (**mikroservise**). Svaki ima svoju adresu i radi samo jednu stvar. Aplikacija koristi dva:

- **Geocoding** – za upisani naziv grada vrati podatke o gradu i njegove koordinate,
- **Forecast** – za te koordinate vrati trenutno vrijeme.

Aplikacija servisima šalje HTTP **GET** zahtjeve (**REST**), a odgovor dobiva u **JSON** formatu. JSON pretvara u Swift objekte i prikazuje ih na ekranu. Ako nešto pođe po krivu (npr. grad ne postoji, nema interneta) aplikacija prikaže poruku greške umjesto da se sruši.

## Korištene tehnologije

Aplikacija je napisana u jeziku **Swift**, sučelje je izrađeno u **SwiftUI**-ju, a razvijana je u **Xcodeu**. Za mrežne zahtjeve koristi se ugrađeni **URLSession**, a za pretvaranje JSON-a u objekte **Codable** i **JSONDecoder**, pa nisu potrebne vanjske biblioteke. Aplikacija radi na **iOS-u 17.6 ili novijem**.

## Struktura projekta

```
Vrijeme/Vrijeme/
├── VrijemeApp.swift
├── Data/
│   ├── Models.swift
│   ├── APIError.swift
│   ├── WeatherService.swift
│   └── WeatherRepository.swift
└── Presentation/
    ├── WeatherViewModel.swift
    └── ContentView.swift
```

Kod je podijeljen u **dva sloja**, a gornji sloj poziva samo donji:

- **Data** (podatkovni sloj) dohvaća podatke i sadrži poslovnu logiku. `WeatherService` je izvor podataka: razgovara sa servisima i pretvara JSON u objekte. `WeatherRepository` spaja podatke iz dva servisa u jedan rezultat i odlučuje što je greška.
- **Presentation** (prezentacijski sloj) prikazuje podatke. Složen je po obrascu **MVVM**: _View_ (`ContentView`) samo prikazuje ekran, a _ViewModel_ (`WeatherViewModel`) čuva stanje ekrana.

Podjela slojeva prati [Googleov vodič za arhitekturu aplikacija](https://developer.android.com/topic/architecture), koji preporučuje najmanje dva sloja: UI sloj i Data sloj. Treći, **Domain** sloj prema istom je vodiču [neobavezan](https://developer.android.com/topic/architecture/domain-layer). Uvodi se tek za složenu logiku ili za logiku koju koristi više ViewModela, pa ga ova aplikacija nema. Unutar prezentacijskog sloja koristi se MVVM, najčešći obrazac za SwiftUI aplikacije.

---

## Izrada aplikacije korak po korak

### Korak 1: `.gitignore`

**Commit:** [`56eda5e`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/56eda5ee54691f3ed84bb893791cf61291020b08)

Dodan je GitHubov [predložak za Swift](https://github.com/github/gitignore/blob/main/Swift.gitignore) i pravilo za `.DS_Store`, da se u repozitorij ne spremaju osobne Xcode postavke i skrivene macOS datoteke.

### Korak 2: Kreiranje projekta

**Commit:** [`f64b436`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/f64b436c29fc94362432de4b15e1cea6a04ee087)

Projekt je kreiran u Xcodeu (**File → New → Project**). Na prvom ekranu odabran je predložak **iOS → App**:

![Odabir predloška](Dokumentacija/Slike/01-odabir-predloska.png)

Na sljedećem ekranu projekt je nazvan `Vrijeme`, a odabrani su sučelje **SwiftUI** i jezik **Swift**:

![Postavke novog projekta](Dokumentacija/Slike/02-postavke-projekta.png)

Minimalna verzija postavljena je na **iOS 17.6** (postavke targeta, **General → Minimum Deployments**), jer kasnije koristimo `@Observable`, koji postoji tek od iOS-a 17.

### Korak 3: Modeli za JSON odgovore

- **Commit:** [`01fc92d`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/01fc92db89975cf74d8c20549fc9c6ceb9be9740)
- **Datoteka:** `Data/Models.swift`

Modeli su Swift strukture koje opisuju **oblik JSON-a** koji šalje servis. Geocoding servis za Zagreb vrati ovakav odgovor ([otvori u pregledniku](https://geocoding-api.open-meteo.com/v1/search?name=Zagreb&count=1&language=hr&format=json)):

```json
{
  "results": [
    {
      "id": 3186886,
      "name": "Zagreb",
      "latitude": 45.81444,
      "longitude": 15.97798,
      "country": "Republika Hrvatska",
      "population": 663592
    }
  ],
  "generationtime_ms": 0.14
}
```

Swift strukture za taj odgovor:

```swift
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
```

- **`Codable`** je protokol koji omogućuje da `JSONDecoder` sam pretvori JSON u ovu strukturu. Za to ne treba pisati nikakav dodatni kod.
- Imena svojstava moraju biti **ista kao ključevi u JSON-u**. Ključeve koje ne navedemo (npr. `id`, `population`, itd.) dekoder preskoči.
- Podaci o gradu nalaze se unutar **NIZA** `results`, pa nam treba i vanjska struktura `GeocodingResponse`. Struktura modela prati strukturu JSON-a.
- `[City]?` je **opcionalan** (`?`) jer servis ključ `results` uopće ne pošalje kad grad nije pronađen. Bez `?` bi dekodiranje tada javilo grešku.

Na isti način napravljeni su modeli za Forecast servis. Njegov odgovor za koordinate Zagreba ([otvori u pregledniku](https://api.open-meteo.com/v1/forecast?latitude=45.81&longitude=15.98&current=temperature_2m,apparent_temperature,relative_humidity_2m,precipitation,pressure_msl,wind_speed_10m,weather_code)) izgleda ovako:

```json
{
  "latitude": 45.816822,
  "longitude": 15.986753,
  "generationtime_ms": 0.179886817932129,
  "utc_offset_seconds": 0,
  "timezone": "GMT",
  "timezone_abbreviation": "GMT",
  "elevation": 126,
  "current_units": {
    "time": "iso8601",
    "interval": "seconds",
    "temperature_2m": "°C",
    "apparent_temperature": "°C",
    "relative_humidity_2m": "%",
    "precipitation": "mm",
    "pressure_msl": "hPa",
    "wind_speed_10m": "km/h",
    "weather_code": "wmo code"
  },
  "current": {
    "time": "2026-11-28T22:00",
    "interval": 900,
    "temperature_2m": 2.2,
    "apparent_temperature": -1.5,
    "relative_humidity_2m": 78,
    "precipitation": 0,
    "pressure_msl": 1033.1,
    "wind_speed_10m": 9.2,
    "weather_code": 3
  }
}
```

Od cijelog odgovora uzimamo samo objekt `current` s trenutnim vremenom. Vlažnost (`relative_humidity_2m`) servis šalje kao cijeli broj, a dekoder ga bez problema pretvori u `Double`:

```swift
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
```

Dokumentacija:

- [Codable](https://developer.apple.com/documentation/swift/codable)
- [Encoding and Decoding Custom Types](https://developer.apple.com/documentation/foundation/encoding-and-decoding-custom-types)
- [Open-Meteo Geocoding API](https://open-meteo.com/en/docs/geocoding-api)
- [Open-Meteo Forecast API](https://open-meteo.com/en/docs)

### Korak 4: Greške

- **Commit:** [`547cd43`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/547cd43aa75a0b046b9a6a4d6373de6acbccb275)
- **Datoteka:** `Data/APIError.swift`

Na jednom mjestu popisane su sve greške koje se mogu dogoditi pri radu sa servisom, svaka s porukom na hrvatskom:

```swift
import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case noConnection
    case badStatus(Int)
    case cityNotFound
    case invalidJSON

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "Neispravna adresa servisa."
        case .noConnection:
            "Nema veze sa serverom. Provjeri internetsku vezu."
        case .badStatus(let code):
            "Servis je vratio grešku (HTTP status \(code))."
        case .cityNotFound:
            "Grad nije pronađen."
        case .invalidJSON:
            "Podaci sa servisa nisu u očekivanom obliku."
        }
    }
}
```

- `enum` je popis mogućnosti: greška je uvijek točno jedna od ovih pet.
- `badStatus(Int)` uz sebe nosi i HTTP kod koji je servis vratio (npr. 404).
- Protokol **`LocalizedError`** omogućuje da `error.localizedDescription` kasnije vrati **našu** poruku iz `errorDescription`, a ne klasničnu englesku.

Dokumentacija:

- [LocalizedError](https://developer.apple.com/documentation/foundation/localizederror)

### Korak 5: Servis

- **Commit:** [`2ad43fd`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/2ad43fd3d6fef598318b9339d2a2f9cd3b561544)
- **Datoteka:** `Data/WeatherService.swift`

`WeatherService` je **jedino mjesto u aplikaciji koje razgovara s internetom**. Za svaki mikroservis ima po jednu funkciju:

```swift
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
```

- Adresa je **REST GET zahtjev**: podaci koje šaljemo (naziv grada, koordinate) nalaze se u samoj adresi, iza znaka `?`.
- **`async`** znači da funkcija čeka odgovor s interneta, a **`await`** je mjesto gdje se čeka. Za vrijeme čekanja ekran se ne smrzne.
- **`throws`** znači da funkcija može baciti grešku, a **`try`** se piše ispred poziva koji može baciti grešku.
- Tipom varijable (`let response: GeocodingResponse`) kažemo funkciji `fetch` u koji model treba pretvoriti JSON.
- `?? []` vraća prazan niz ako servis nije poslao `results`.

Sav posao oko zahtjeva radi zajednička funkcija `fetch`. U četiri koraka kreira URL, pošalje zahtjev, provjeri odgovor i pretvori JSON u objekt. Ako neki korak ne uspije, baci odgovarajuću grešku iz `APIError`:

```swift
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
```

1. **Tekst u URL.** `URL(string:)` od teksta napravi adresu. Na primjer, razmak se zamijeni s "%20".
2. **Slanje zahtjeva.** `URLSession.shared.data(from:)` pošalje HTTP GET zahtjev i vrati podatke (`data`) i informacije o odgovoru (`response`). Ako nema interneta, nastaje greška `noConnection`.
3. **Provjera statusa.** Server može odgovoriti s greškama poput 404 ili 500. Zato provjeravamo da je HTTP status između 200 i 299, što znači uspjeh.
4. **JSON u objekt.** `JSONDecoder().decode(T.self, from: data)` pretvori primljeni JSON u Swift objekt.

`<T: Decodable>` znači da je funkcija **generička**: radi za bilo koji model, a koji je to model, odredi onaj tko je poziva. Zato ista funkcija služi za oba servisa. `guard` provjerava je li korak uspio, ako nije odmah baca grešku i izlazi iz funkcije.

Dokumentacija:

- [URLSession](https://developer.apple.com/documentation/foundation/urlsession)
- [JSONDecoder](https://developer.apple.com/documentation/foundation/jsondecoder)
- [Concurrency (async/await)](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/concurrency/)
- [Error Handling](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/errorhandling/)

### Korak 6: Repository

- **Commitovi:** [`4a7234d`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/4a7234d63db83792b6ebfbeecf837e795eaf7c35) (izrada), [`62b2977`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/62b2977c15e498a7453a3c59c46f90864f965258) (premještanje u Data sloj)
- **Datoteka:** `Domain/WeatherRepository.swift`

Repository spaja **dva mikroservisa u jedan rezultat**:

```swift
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
```

1. Geocoding servisom pronađe grad.
2. Ako je popis gradova prazan, baca grešku `cityNotFound`. Servis može vratiti prazan niz gradova, no to nije moguće prikazati zato se u tom slučaju baca greška.
3. S koordinatama pronađenog grada pozove Forecast servis. Drugi servis treba rezultat prvoga, zato se pozivaju jedan za drugim.
4. Vrati grad i vrijeme zajedno.

Ostale greške iz servisa Repository ne hvata, nego ih propušta dalje prema ViewModelu.

Dokumentacija:

- [Guide to app architecture](https://developer.android.com/topic/architecture)

### Korak 7: ViewModel

- **Commit:** [`6c6ba2f`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/6c6ba2f6d418a1ba6451248746019a23a6dff017)
- **Datoteka:** `Presentation/WeatherViewModel.swift`

ViewModel čuva **stanje ekrana** i poziva Repository kad korisnik klikne "Traži":

```swift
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
```

- **`@Observable`** prati svojstva klase. Kad se neko promijeni (npr. `isLoading = true`), SwiftUI **osvježi ekran**. ViewModel nikad ne mijenja ekran izravno, nego samo svoje podatke.
- **`@MainActor`** osigurava da se stanje mijenja na glavnoj niti, jer samo ona smije mijenjati ekran.
- Svojstva su stanje ekrana. `nil` znači "toga trenutno nema", npr. `errorMessage == nil` znači da nema greške.
- **`do` / `catch`**: ovo je jedino mjesto u aplikaciji gdje se greške hvataju. Bilo koja greška iz servisa ili Repositoryja završi u `catch` bloku i postane poruka za ekran. Zato se aplikacija ne ruši.

Dokumentacija:

- [Observation](https://developer.apple.com/documentation/observation)
- [Managing model data in your app](https://developer.apple.com/documentation/swiftui/managing-model-data-in-your-app)
- [MainActor](https://developer.apple.com/documentation/swift/mainactor)

### Korak 8: Izgled ekrana

- **Commit:** [`0522de5`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/0522de53c0a77ea1f36fd8d0bebb7f0d80adf831)
- **Datoteka:** `Presentation/ContentView.swift`

Kod je prikazan u cijelosti, u dijelovima redom kako ide u datoteci. Objašnjeni su samo dijelovi vezani uz temu. Ostalo je uobičajen SwiftUI raspored: `VStack` slaže elemente jedan ispod drugog, `HStack` jedan pored drugog, a modifikatori poput `.font()`, `.padding()` i `.background()` uređuju izgled.

**Stvaranje ViewModela, unos i gumb:**

```swift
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
```

- SwiftUI ekrane često stvara iznova. **`@State`** čuva isti ViewModel cijelo vrijeme dok je ekran prikazan, pa se upisani grad i rezultat ne izgube.
- `$` stvara **dvosmjernu vezu**: sve što korisnik upiše odmah se sprema u `viewModel.cityName`.
- `search()` je `async` funkcija, a klik na gumb nije. **`Task`** pokreće asinkronu funkciju kada se klikne na gumb.

**Prikaz stanja:**

```swift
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
```

Ekran prikazuje jedno od tri stanja ViewModela:

- dok se čeka odgovor servisa (`isLoading`), prikazuje se `ProgressView`, ugrađeni kružić,
- ako postoji poruka greške, prikazuje se u crvenom okviru,
- ako postoje grad i vrijeme, prikazuju se podaci.

`if let` provjeri da vrijednost postoji (nije `nil`) i samo tada prikaže taj dio. `.formatted()` ispisuje broj prema postavkama uređaja, pa se na hrvatskom dobije 2,3 umjesto 2.3.

**Jedan red kartice:**

```swift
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
```

Kartica ima pet redova istog oblika, pa je jedan red izdvojen u vlastitu komponentu koja se koristi pet puta.

**Kod vremena u ikonu i opis:**

```swift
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
```

Forecast servis ne šalje opis vremena kao tekst, nego kao broj, `weather_code`, po standardu Svjetske meteorološke organizacije (**WMO**). Na primjer, 0 je vedro, 3 je oblačno, 61 je kiša. Taj broj pretvaramo u ikonu iz [SF Symbols](https://developer.apple.com/sf-symbols/) i opis na hrvatskom. `61...67` znači "od 61 do 67", a `default` pokriva sve ostale kodove.

`#Preview` na kraju samo prikazuje ekran u Xcodeu bez pokretanja simulatora.

**`extension`** dodaje nova svojstva postojećem tipu. `CurrentWeather` iz modela tako dobiva `icon` i `description`, a sam model ostaje čista slika JSON-a. Ikona i opis služe samo za prikaz, pa su u prezentacijskom sloju.

Dokumentacija:

- [State](https://developer.apple.com/documentation/swiftui/state)
- [Task](https://developer.apple.com/documentation/swift/task)
- [ProgressView](https://developer.apple.com/documentation/swiftui/progressview)
- [Extensions](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/extensions/)
- [WMO kodovi vremena (Open-Meteo)](https://open-meteo.com/en/docs)

### Korak 9: Testiranje

**Commit:** [`54434e8`](https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa/commit/54434e83d8f428084d02aaa5544bc0200acb5495)

|                                   Početno stanje                                    |                                     Uspješno dohvaćeno                                      |                                    Grad ne postoji                                    |                                   Nema interneta                                    |
| :---------------------------------------------------------------------------------: | :-----------------------------------------------------------------------------------------: | :-----------------------------------------------------------------------------------: | :---------------------------------------------------------------------------------: |
| ![Početno stanje](Dokumentacija/Slike/pocetno-stanje.png) | ![Uspješno dohvaćeno](Dokumentacija/Slike/uspjesno-dohvaceno.png) | ![Grad ne postoji](Dokumentacija/Slike/grad-ne-postoji.png) | ![Nema interneta](Dokumentacija/Slike/nema-interneta.png) |

Grešku "Nema veze sa serverom" najlakše je isprobati tako da na Macu isključiš Wi-Fi, jer simulator koristi internetsku vezu Maca.

---

## Pokretanje projekta

Potrebni su Mac s **Xcodeom 16 ili novijim** i internetska veza.

1. Preuzmi repozitorij (na GitHubu klikni **Code** pa **Download ZIP**) ili ga kloniraj:
   ```bash
   git clone https://github.com/rvanjek24/RAMPU-koristenje-udaljenih-servisa.git
   ```
2. Otvori `Vrijeme/Vrijeme.xcodeproj` u Xcodeu.
3. Odaberi neki iPhone simulator i pokreni aplikaciju (**⌘R**).

## Korištenje aplikacije

U polje **Upiši grad** upiše se naziv grada (npr. _Zagreb_) i klikne **Traži**. Aplikacija prikaže grad i državu, ikonu i opis vremena, temperaturu te osjećaj temperature, vlažnost, oborine, tlak i vjetar. Ako grad ne postoji ili nema interneta, prikaže se poruka greške.

---

## Izvori

- [Open-Meteo – Weather Forecast API](https://open-meteo.com/en/docs) (uključuje WMO kodove vremena)
- [Open-Meteo – Geocoding API](https://open-meteo.com/en/docs/geocoding-api)
- [The Swift Programming Language – Concurrency](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/concurrency/)
- [The Swift Programming Language – Error Handling](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/errorhandling/)
- [The Swift Programming Language – Extensions](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/extensions/)
- [Apple – URLSession](https://developer.apple.com/documentation/foundation/urlsession)
- [Apple – JSONDecoder](https://developer.apple.com/documentation/foundation/jsondecoder)
- [Apple – Codable](https://developer.apple.com/documentation/swift/codable)
- [Apple – Encoding and Decoding Custom Types](https://developer.apple.com/documentation/foundation/encoding-and-decoding-custom-types)
- [Apple – LocalizedError](https://developer.apple.com/documentation/foundation/localizederror)
- [Apple – Observation](https://developer.apple.com/documentation/observation)
- [Apple – Managing model data in your app](https://developer.apple.com/documentation/swiftui/managing-model-data-in-your-app)
- [Apple – MainActor](https://developer.apple.com/documentation/swift/mainactor)
- [Apple – Task](https://developer.apple.com/documentation/swift/task)
- [Apple – SwiftUI State](https://developer.apple.com/documentation/swiftui/state)
- [Apple – SwiftUI ProgressView](https://developer.apple.com/documentation/swiftui/progressview)
- [Apple – SF Symbols](https://developer.apple.com/sf-symbols/)
- [Android Developers – Guide to app architecture](https://developer.android.com/topic/architecture)
- [GitHub – Swift.gitignore](https://github.com/github/gitignore/blob/main/Swift.gitignore)
- [Android Developers – Data layer](https://developer.android.com/topic/architecture/data-layer)
- [Android Developers – Domain layer](https://developer.android.com/topic/architecture/domain-layer)

---

Roman Vanjek<br>
Fakultet organizacije i informatike, Varaždin<br>
Razvoj aplikacija za mobilne i pametne uređaje
