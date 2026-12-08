/// Modelos das respostas de /api/v1 (FuelPriceApi).
library;

enum FuelCode {
  gasoline('gasoline', 'Gasolina'),
  gasolineAdditive('gasoline_additive', 'Gasolina aditivada'),
  ethanol('ethanol', 'Etanol'),
  dieselS10('diesel_s10', 'Diesel S10'),
  dieselS500('diesel_s500', 'Diesel S500'),
  cng('cng', 'GNV');

  final String code;
  final String label;
  const FuelCode(this.code, this.label);

  static FuelCode? fromCode(String? code) {
    for (final f in values) {
      if (f.code == code) return f;
    }
    return null;
  }
}

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);
double? _double(Object? v) => v == null ? null : (v as num).toDouble();

class StationLocation {
  final double latitude;
  final double longitude;
  final String? validation;

  StationLocation({required this.latitude, required this.longitude, this.validation});

  factory StationLocation.fromJson(Map<String, dynamic> j) => StationLocation(
        latitude: _double(j['latitude'])!,
        longitude: _double(j['longitude'])!,
        validation: j['validation'] as String?,
      );
}

class Station {
  final int id;
  final String cnpj;
  final String legalName;
  final String? tradeName;
  final String? brand;
  final String? street;
  final String? addressNumber;
  final String? neighborhood;
  final String city;
  final String state;
  final String? postalCode;
  final StationLocation? location;

  Station({
    required this.id,
    required this.cnpj,
    required this.legalName,
    this.tradeName,
    this.brand,
    this.street,
    this.addressNumber,
    this.neighborhood,
    required this.city,
    required this.state,
    this.postalCode,
    this.location,
  });

  String get displayName => tradeName ?? legalName;

  String get address {
    final parts = <String>[
      [street, addressNumber].whereType<String>().join(', '),
      if (neighborhood != null) neighborhood!,
      '$city/$state',
    ].where((p) => p.isNotEmpty);
    return parts.join(' - ');
  }

  /// "BANDEIRA BRANCA" significa posto sem bandeira de distribuidora.
  String get brandLabel => brand == null || brand == 'BANDEIRA BRANCA' ? 'Bandeira branca' : brand!;

  factory Station.fromJson(Map<String, dynamic> j) => Station(
        id: (j['id'] as num).toInt(),
        cnpj: j['cnpj'] as String,
        legalName: j['legalName'] as String,
        tradeName: j['tradeName'] as String?,
        brand: j['brand'] as String?,
        street: j['street'] as String?,
        addressNumber: j['addressNumber'] as String?,
        neighborhood: j['neighborhood'] as String?,
        city: j['city'] as String,
        state: j['state'] as String,
        postalCode: j['postalCode'] as String?,
        location: j['location'] == null ? null : StationLocation.fromJson(j['location'] as Map<String, dynamic>),
      );
}

class FuelPrice {
  final FuelCode? fuel;
  final String fuelName;
  final double price;
  final String unit;
  final DateTime collectedOn;
  final int ageDays;
  final bool recent;
  final String source;

  FuelPrice({
    required this.fuel,
    required this.fuelName,
    required this.price,
    required this.unit,
    required this.collectedOn,
    required this.ageDays,
    required this.recent,
    required this.source,
  });

  factory FuelPrice.fromJson(Map<String, dynamic> j) => FuelPrice(
        fuel: FuelCode.fromCode(j['fuel'] as String?),
        fuelName: j['fuelName'] as String,
        price: _double(j['price'])!,
        unit: j['unit'] as String,
        collectedOn: _date(j['collectedOn'])!,
        ageDays: (j['ageDays'] as num).toInt(),
        recent: j['freshness'] == 'RECENT',
        source: j['source'] as String,
      );
}

class StationPrice {
  final Station station;
  final FuelPrice? price;
  final double? distanceKm;

  StationPrice({required this.station, this.price, this.distanceKm});

  factory StationPrice.fromJson(Map<String, dynamic> j) => StationPrice(
        station: Station.fromJson(j['station'] as Map<String, dynamic>),
        price: j['price'] == null ? null : FuelPrice.fromJson(j['price'] as Map<String, dynamic>),
        distanceKm: _double(j['distanceKm']),
      );
}

class PageResult<T> {
  final List<T> items;
  final int total;
  PageResult(this.items, this.total);
}

class StationDetail {
  final Station station;
  final List<String> registeredProducts;
  final List<FuelPrice> latestPrices;
  final double? distanceKm;
  final String registrySource;

  StationDetail({
    required this.station,
    required this.registeredProducts,
    required this.latestPrices,
    this.distanceKm,
    required this.registrySource,
  });

  factory StationDetail.fromJson(Map<String, dynamic> j) => StationDetail(
        station: Station.fromJson(j['station'] as Map<String, dynamic>),
        registeredProducts: (j['registeredProducts'] as List).cast<String>(),
        latestPrices: (j['latestPrices'] as List).map((e) => FuelPrice.fromJson(e as Map<String, dynamic>)).toList(),
        distanceKm: _double(j['distanceKm']),
        registrySource: j['registrySource'] as String,
      );
}

class City {
  final String state;
  final String city;
  final int registeredStations;
  final int stationsWithRecentPrice;
  final DateTime? lastCollectedOn;

  City({
    required this.state,
    required this.city,
    required this.registeredStations,
    required this.stationsWithRecentPrice,
    this.lastCollectedOn,
  });

  factory City.fromJson(Map<String, dynamic> j) => City(
        state: j['state'] as String,
        city: j['city'] as String,
        registeredStations: (j['registeredStations'] as num).toInt(),
        stationsWithRecentPrice: (j['stationsWithRecentPrice'] as num).toInt(),
        lastCollectedOn: _date(j['lastCollectedOn']),
      );
}

class CitySummary {
  final double? minPrice;
  final double? maxPrice;
  final double? avgPrice;
  final int stationsSampled;
  final int stationsRegistered;
  final double? coveragePercent;
  final DateTime? periodFrom;
  final DateTime? periodTo;
  final String source;
  final String note;

  CitySummary({
    this.minPrice,
    this.maxPrice,
    this.avgPrice,
    required this.stationsSampled,
    required this.stationsRegistered,
    this.coveragePercent,
    this.periodFrom,
    this.periodTo,
    required this.source,
    required this.note,
  });

  factory CitySummary.fromJson(Map<String, dynamic> j) => CitySummary(
        minPrice: _double(j['minPrice']),
        maxPrice: _double(j['maxPrice']),
        avgPrice: _double(j['avgPrice']),
        stationsSampled: (j['stationsSampled'] as num).toInt(),
        stationsRegistered: (j['stationsRegistered'] as num).toInt(),
        coveragePercent: _double(j['coveragePercent']),
        periodFrom: _date(j['periodFrom']),
        periodTo: _date(j['periodTo']),
        source: j['source'] as String,
        note: j['note'] as String,
      );
}

class HistoryPoint {
  final DateTime periodStart;
  final double min;
  final double avg;
  final double max;
  final int stations;

  HistoryPoint({required this.periodStart, required this.min, required this.avg, required this.max, required this.stations});

  factory HistoryPoint.fromJson(Map<String, dynamic> j) => HistoryPoint(
        periodStart: _date(j['periodStart'])!,
        min: _double(j['min'])!,
        avg: _double(j['avg'])!,
        max: _double(j['max'])!,
        stations: (j['stations'] as num).toInt(),
      );
}
