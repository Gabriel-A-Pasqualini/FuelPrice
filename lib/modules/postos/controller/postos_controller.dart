import 'package:flutter/foundation.dart';
import 'package:fuelprice/modules/postos/data/fuel_api_client.dart';
import 'package:fuelprice/modules/postos/model/fuel_models.dart';

enum SearchMode { city, nearMe }

class PostosController extends ChangeNotifier {
  final FuelApiClient api;

  PostosController({FuelApiClient? api}) : api = api ?? FuelApiClient();

  // Filtros. Município piloto: Americana/SP.
  SearchMode mode = SearchMode.city;
  String state = 'SP';
  String city = 'AMERICANA';
  double? lat;
  double? lon;
  FuelCode fuel = FuelCode.gasoline;
  double radiusKm = 5;
  int maxAgeDays = 30;
  String sort = 'price';
  bool onlyWithPrice = false;

  // Resultado
  bool loading = false;
  String? error;
  List<StationPrice> items = [];
  int total = 0;

  List<StationPrice> get withPrice => items.where((i) => i.price != null).toList();
  List<StationPrice> get onMap => items.where((i) => i.station.location != null).toList();

  DateTime? get lastCollected {
    DateTime? last;
    for (final i in withPrice) {
      if (last == null || i.price!.collectedOn.isAfter(last)) last = i.price!.collectedOn;
    }
    return last;
  }

  (double, double)? get priceRange {
    final prices = withPrice.map((e) => e.price!.price).toList();
    if (prices.isEmpty) return null;
    prices.sort();
    return (prices.first, prices.last);
  }

  void useCity(String newState, String newCity) {
    mode = SearchMode.city;
    state = newState;
    city = newCity;
    if (sort == 'distance') sort = 'price'; // distância só no modo "perto de mim"
    load();
  }

  void useLocation(double latitude, double longitude) {
    mode = SearchMode.nearMe;
    lat = latitude;
    lon = longitude;
    load();
  }

  void update({FuelCode? fuel, double? radiusKm, int? maxAgeDays, String? sort, bool? onlyWithPrice}) {
    this.fuel = fuel ?? this.fuel;
    this.radiusKm = radiusKm ?? this.radiusKm;
    this.maxAgeDays = maxAgeDays ?? this.maxAgeDays;
    this.sort = sort ?? this.sort;
    this.onlyWithPrice = onlyWithPrice ?? this.onlyWithPrice;
    load();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final page = mode == SearchMode.nearMe && lat != null
          ? await api.nearby(
              lat: lat!, lon: lon!, radiusKm: radiusKm, fuel: fuel, maxAgeDays: maxAgeDays,
              sort: sort, onlyWithPrice: onlyWithPrice)
          : await api.cityStations(
              state: state, city: city, fuel: fuel, maxAgeDays: maxAgeDays,
              sort: sort, onlyWithPrice: onlyWithPrice);
      items = page.items;
      total = page.total;
    } on FuelApiException catch (e) {
      error = e.message;
      items = [];
      total = 0;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
