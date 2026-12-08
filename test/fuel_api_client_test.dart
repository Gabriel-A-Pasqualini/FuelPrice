import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fuelprice/modules/postos/controller/postos_controller.dart';
import 'package:fuelprice/modules/postos/data/fuel_api_client.dart';
import 'package:fuelprice/modules/postos/model/fuel_models.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Response shape produced by FuelPriceApi GET /api/v1/stations (recorded from a local run).
const _stationsJson = '''
{"items":[
 {"station":{"id":7,"cnpj":"09157650000110","legalName":"AUTO POSTO VOX LTDA","tradeName":null,"brand":"BANDEIRA BRANCA",
   "street":"AVENIDA BRASIL","addressNumber":"1.789","complement":null,"neighborhood":"JD. SAO PAULO","city":"AMERICANA",
   "state":"SP","postalCode":"13468000","location":{"latitude":-22.7532655,"longitude":-47.3463283,
   "validation":"Posição Geográfica não validada","accuracy":"4","obtainedOn":"2023-09-28","source":"Agente de fiscalização da ANP"}},
  "price":{"fuel":"gasoline","fuelName":"Gasolina comum","price":6.19,"unit":"R\$ / litro","collectedOn":"2026-11-24",
   "ageDays":7,"freshness":"RECENT","source":"ANP - Levantamento de Preços de Combustíveis (pesquisa semanal amostral)"},
  "distanceKm":null,"distanceKind":null},
 {"station":{"id":9,"cnpj":"01234567000189","legalName":"POSTO SEM COORDENADA LTDA","tradeName":null,"brand":"IPIRANGA",
   "street":null,"addressNumber":null,"complement":null,"neighborhood":null,"city":"AMERICANA","state":"SP","postalCode":null,"location":null},
  "price":null,"distanceKm":null,"distanceKind":null}
],"page":0,"size":200,"total":2}
''';

void main() {
  test('parses station list and keeps CNPJ leading zeros', () async {
    late Uri requested;
    final client = FuelApiClient(
      baseUrl: 'http://api.test',
      httpClient: MockClient((req) async {
        requested = req.url;
        return http.Response.bytes(utf8.encode(_stationsJson), 200, headers: {'content-type': 'application/json'});
      }),
    );
    final page = await client.cityStations(state: 'SP', city: 'AMERICANA', fuel: FuelCode.gasoline, maxAgeDays: 30, sort: 'price');

    expect(requested.path, '/api/v1/stations');
    expect(requested.queryParameters, containsPair('fuel', 'gasoline'));
    expect(requested.queryParameters, containsPair('city', 'AMERICANA'));
    expect(page.total, 2);
    final first = page.items.first;
    expect(first.price!.price, 6.19);
    expect(first.price!.collectedOn, DateTime(2026, 11, 24));
    expect(first.price!.recent, isTrue);
    expect(first.price!.unit, 'R\$ / litro');
    expect(first.station.brandLabel, 'Bandeira branca');
    expect(first.station.location!.latitude, -22.7532655);
    expect(first.station.location!.validation, contains('não validada'));
    expect(page.items.last.station.cnpj, '01234567000189');
    expect(page.items.last.price, isNull);
    expect(page.items.last.station.location, isNull);
  });

  test('turns API problem details into readable errors', () async {
    final client = FuelApiClient(
      baseUrl: 'http://api.test',
      httpClient: MockClient((_) async => http.Response('{"detail":"Unknown fuel \'x\'"}', 400)),
    );
    expect(
      () => client.cityStations(state: 'SP', city: 'X', fuel: FuelCode.gasoline, maxAgeDays: 30, sort: 'price'),
      throwsA(isA<FuelApiException>().having((e) => e.message, 'message', contains('Unknown fuel'))),
    );
  });

  test('controller separates stations with price, on map and last collection', () async {
    final controller = PostosController(
      api: FuelApiClient(
        baseUrl: 'http://api.test',
        httpClient: MockClient((_) async => http.Response.bytes(utf8.encode(_stationsJson), 200)),
      ),
    );
    await controller.load();
    expect(controller.error, isNull);
    expect(controller.items, hasLength(2));
    expect(controller.withPrice, hasLength(1));
    expect(controller.onMap, hasLength(1)); // station without coordinates stays only in the list
    expect(controller.lastCollected, DateTime(2026, 11, 24));
    expect(controller.priceRange, (6.19, 6.19));
  });

  test('controller reports connection errors without crashing', () async {
    final controller = PostosController(
      api: FuelApiClient(baseUrl: 'http://api.test', httpClient: MockClient((_) async => throw http.ClientException('down'))),
    );
    await controller.load();
    expect(controller.error, contains('Não foi possível conectar'));
    expect(controller.items, isEmpty);
  });
}
