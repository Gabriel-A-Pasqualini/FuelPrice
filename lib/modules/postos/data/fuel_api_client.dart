import 'dart:async';
import 'dart:convert';

import 'package:fuelprice/modules/postos/data/fuel_api_config.dart';
import 'package:fuelprice/modules/postos/model/fuel_models.dart';
import 'package:http/http.dart' as http;

class FuelApiException implements Exception {
  final String message;
  FuelApiException(this.message);
  @override
  String toString() => message;
}

/// Cliente HTTP do FuelPriceApi (/api/v1).
class FuelApiClient {
  final http.Client _http;
  final String baseUrl;

  FuelApiClient({http.Client? httpClient, String? baseUrl})
      : _http = httpClient ?? http.Client(),
        baseUrl = baseUrl ?? FuelApiConfig.baseUrl;

  Future<dynamic> _get(String path, [Map<String, Object?> query = const {}]) async {
    final params = <String, String>{
      for (final e in query.entries)
        if (e.value != null) e.key: e.value.toString(),
    };
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: params.isEmpty ? null : params);
    http.Response response;
    try {
      response = await _http.get(uri, headers: {'Accept': 'application/json'}).timeout(FuelApiConfig.timeout);
    } on TimeoutException {
      throw FuelApiException('O servidor demorou para responder. Tente novamente.');
    } on Exception {
      // SocketException (mobile/desktop) or ClientException (web)
      throw FuelApiException('Não foi possível conectar ao servidor de preços ($baseUrl).');
    }
    final body = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 400) {
      String detail = 'Erro ${response.statusCode}';
      try {
        final j = jsonDecode(body);
        if (j is Map && j['detail'] != null) detail = j['detail'] as String;
      } catch (_) {}
      throw FuelApiException(detail);
    }
    return jsonDecode(body);
  }

  PageResult<StationPrice> _page(dynamic j) => PageResult(
        (j['items'] as List).map((e) => StationPrice.fromJson(e as Map<String, dynamic>)).toList(),
        (j['total'] as num).toInt(),
      );

  Future<List<City>> cities({String? state, String? query, int limit = 10}) async {
    final j = await _get('/api/v1/cities', {'state': state, 'q': query, 'limit': limit});
    return (j as List).map((e) => City.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Últimos preços por posto num município. Inclui postos sem preço quando [onlyWithPrice] = false.
  Future<PageResult<StationPrice>> cityStations({
    required String state,
    required String city,
    required FuelCode fuel,
    required int maxAgeDays,
    required String sort,
    bool onlyWithPrice = false,
  }) async {
    final j = await _get('/api/v1/stations', {
      'state': state,
      'city': city,
      'fuel': fuel.code,
      'maxAgeDays': maxAgeDays,
      'hasPrice': onlyWithPrice,
      'sort': sort == 'distance' ? 'name' : sort,
      'size': 200,
    });
    return _page(j);
  }

  Future<PageResult<StationPrice>> nearby({
    required double lat,
    required double lon,
    required double radiusKm,
    required FuelCode fuel,
    required int maxAgeDays,
    required String sort,
    bool onlyWithPrice = false,
  }) async {
    final j = await _get('/api/v1/stations/nearby', {
      'lat': lat,
      'lon': lon,
      'radiusKm': radiusKm,
      'fuel': fuel.code,
      'maxAgeDays': maxAgeDays,
      'hasPrice': onlyWithPrice,
      'sort': sort,
      'size': 200,
    });
    return _page(j);
  }

  Future<StationDetail> station(int id, {double? lat, double? lon}) async =>
      StationDetail.fromJson(await _get('/api/v1/stations/$id', {'lat': lat, 'lon': lon}) as Map<String, dynamic>);

  Future<List<FuelPrice>> stationHistory(int id, {FuelCode? fuel}) async {
    final j = await _get('/api/v1/stations/$id/prices', {'fuel': fuel?.code});
    return (j as List).map((e) => FuelPrice.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<CitySummary> citySummary({required String state, required String city, required FuelCode fuel, required int maxAgeDays}) async =>
      CitySummary.fromJson(await _get('/api/v1/cities/summary',
          {'state': state, 'city': city, 'fuel': fuel.code, 'maxAgeDays': maxAgeDays}) as Map<String, dynamic>);

  Future<List<HistoryPoint>> cityHistory({required String state, required String city, required FuelCode fuel}) async {
    final j = await _get('/api/v1/prices/history', {'state': state, 'city': city, 'fuel': fuel.code});
    return ((j as Map)['points'] as List).map((e) => HistoryPoint.fromJson(e as Map<String, dynamic>)).toList();
  }
}
