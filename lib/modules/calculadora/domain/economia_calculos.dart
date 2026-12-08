/// Cálculos puros (sem Flutter) usados pelas calculadoras. Testados em test/economia_calculos_test.dart.
library;

class ResultadoDeslocamento {
  /// (preço posto próximo - preço posto alternativo) × litros
  final double economiaBruta;

  /// (distância adicional total / consumo) × preço do combustível consumido
  final double custoDeslocamento;

  /// economiaBruta - custoDeslocamento
  final double economiaLiquida;

  /// Litros gastos só para ir e voltar do posto alternativo.
  final double litrosDeslocamento;

  /// Distância adicional (ida e volta) a partir da qual deixa de compensar.
  final double distanciaMaximaCompensa;

  const ResultadoDeslocamento({
    required this.economiaBruta,
    required this.custoDeslocamento,
    required this.economiaLiquida,
    required this.litrosDeslocamento,
    required this.distanciaMaximaCompensa,
  });

  bool get compensa => economiaLiquida > 0;
}

/// Decide se compensa andar mais para abastecer no posto alternativo.
///
/// [precoCombustivelConsumido] é o preço do combustível queimado no trajeto.
/// Quando não informado usa o preço do posto alternativo (é onde o tanque será reabastecido).
ResultadoDeslocamento calcularEconomiaDeslocamento({
  required double precoPostoProximo,
  required double precoPostoAlternativo,
  required double litros,
  required double consumoKmPorLitro,
  required double distanciaAdicionalTotalKm,
  double? precoCombustivelConsumido,
}) {
  if (precoPostoProximo <= 0 || precoPostoAlternativo <= 0) {
    throw ArgumentError('Preços devem ser maiores que zero');
  }
  if (litros <= 0) throw ArgumentError('Litros deve ser maior que zero');
  if (consumoKmPorLitro <= 0) throw ArgumentError('Consumo deve ser maior que zero');
  if (distanciaAdicionalTotalKm < 0) throw ArgumentError('Distância não pode ser negativa');

  final precoConsumido = precoCombustivelConsumido ?? precoPostoAlternativo;
  final economiaBruta = (precoPostoProximo - precoPostoAlternativo) * litros;
  final litrosDeslocamento = distanciaAdicionalTotalKm / consumoKmPorLitro;
  final custoDeslocamento = litrosDeslocamento * precoConsumido;
  final distanciaMaxima = economiaBruta <= 0 ? 0.0 : economiaBruta / precoConsumido * consumoKmPorLitro;

  return ResultadoDeslocamento(
    economiaBruta: economiaBruta,
    custoDeslocamento: custoDeslocamento,
    economiaLiquida: economiaBruta - custoDeslocamento,
    litrosDeslocamento: litrosDeslocamento,
    distanciaMaximaCompensa: distanciaMaxima,
  );
}

enum Combustivel { gasolina, etanol }

class ComparacaoCombustivel {
  final double custoKmGasolina;
  final double custoKmEtanol;

  const ComparacaoCombustivel({required this.custoKmGasolina, required this.custoKmEtanol});

  /// Combustível com menor custo por km. Em empate exato, gasolina.
  Combustivel get melhor => custoKmEtanol < custoKmGasolina ? Combustivel.etanol : Combustivel.gasolina;

  /// Diferença percentual do mais caro em relação ao mais barato.
  double get diferencaPercentual {
    final menor = custoKmEtanol < custoKmGasolina ? custoKmEtanol : custoKmGasolina;
    final maior = custoKmEtanol < custoKmGasolina ? custoKmGasolina : custoKmEtanol;
    return menor == 0 ? 0 : (maior - menor) / menor * 100;
  }

}

/// Compara pelo custo por km considerando o consumo real do veículo com cada combustível.
ComparacaoCombustivel compararGasolinaEtanol({
  required double precoGasolina,
  required double precoEtanol,
  required double kmPorLitroGasolina,
  required double kmPorLitroEtanol,
}) {
  if (precoGasolina <= 0 || precoEtanol <= 0) throw ArgumentError('Preços devem ser maiores que zero');
  if (kmPorLitroGasolina <= 0 || kmPorLitroEtanol <= 0) {
    throw ArgumentError('Consumo deve ser maior que zero');
  }
  return ComparacaoCombustivel(
    custoKmGasolina: precoGasolina / kmPorLitroGasolina,
    custoKmEtanol: precoEtanol / kmPorLitroEtanol,
  );
}

/// Relação etanol/gasolina de equilíbrio para o veículo (ex.: 8/12 = 0,667).
double relacaoEquilibrio({required double kmPorLitroGasolina, required double kmPorLitroEtanol}) =>
    kmPorLitroEtanol / kmPorLitroGasolina;
