# FuelPrice - Fuel Calculator App

FuelPrice is a Flutter mobile application designed to help users calculate fuel consumption, track vehicle information, and manage refueling costs efficiently. The app provides real-time location services, vehicle management, and tracking features, all integrated into an easy-to-use interface.

## Key Features

- **Fuel Consumption Calculator:** Quickly calculate fuel efficiency and cost for your vehicle.
- **Vehicle Management:** Add, view, and manage multiple vehicles.
- **Location Services:** Access maps to track fueling stations and routes.
- **Tracking:** Monitor fuel usage and vehicle history over time.
- **Responsive Design:** Optimized for different screen sizes.

## Technologies

- Flutter & Dart
- Google Maps / Geolocation services
- Material Design
- State management and navigation using Flutter best practices
- Docker


## Postos e preços (dados da ANP)

A aba **Postos** consome o backend [FuelPriceApi](https://github.com/Gabriel-A-Pasqualini/FuelPriceApi) (`/api/v1`). O backend importa o cadastro de postos e a pesquisa semanal de preços da ANP. A aba oferece:

- Mapa (OpenStreetMap) e lista de postos por município ou perto de você.
- Filtros por combustível, raio, atualidade da coleta e ordenação por preço ou distância.
- Detalhe do posto com os últimos preços, a data de cada coleta, o histórico e um link "Como chegar".
- Painel do município (mín./méd./máx., cobertura da amostra, evolução semanal).
- Calculadora "Compensa ir mais longe?" (economia líquida descontando o combustível do trajeto).

A calculadora etanol × gasolina passou a decidir pelo **custo por km do seu veículo**, e não mais pela regra fixa dos 70%.

Os preços são observações da pesquisa amostral da ANP, com data. Não são preços em tempo real, e nem todo posto ou município é pesquisado.

### Apontando o app para o backend

```bash
# backend (no repositório FuelPriceApi)
docker compose up --build -d

# emulador Android: usa http://10.0.2.2:8080 automaticamente
flutter run

# celular físico na mesma rede / outra URL
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8080

# web/desktop: usa http://localhost:8080
flutter run -d chrome
```

- Builds de debug no Android liberam HTTP sem TLS (`android/app/src/debug/AndroidManifest.xml`).
- Em release, a API precisa estar em HTTPS.

### Testes

```bash
flutter test   # calculadoras (inclui o exemplo R$ 6,19 × R$ 5,99 → -R$ 1,98), cliente da API e controller
```

## 🐳 Docker

See the complete Docker setup guide in:
👉 docs/docker.md

