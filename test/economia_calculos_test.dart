import 'package:flutter_test/flutter_test.dart';
import 'package:fuelprice/modules/calculadora/domain/economia_calculos.dart';

void main() {
  group('calcularEconomiaDeslocamento', () {
    test('exemplo da especificação: não compensa', () {
      // Posto próximo R$ 6,19; alternativo R$ 5,99; 40 L; 12 km/L; 20 km extras
      final r = calcularEconomiaDeslocamento(
        precoPostoProximo: 6.19,
        precoPostoAlternativo: 5.99,
        litros: 40,
        consumoKmPorLitro: 12,
        distanciaAdicionalTotalKm: 20,
      );
      expect(r.economiaBruta, closeTo(8.00, 0.001));
      expect(r.custoDeslocamento, closeTo(9.983, 0.001)); // 20/12 × 5,99
      expect(r.economiaLiquida, closeTo(-1.98, 0.01));
      expect(r.compensa, isFalse);
    });

    test('compensa quando o trajeto extra é curto', () {
      final r = calcularEconomiaDeslocamento(
        precoPostoProximo: 6.19, precoPostoAlternativo: 5.99, litros: 40,
        consumoKmPorLitro: 12, distanciaAdicionalTotalKm: 5);
      expect(r.economiaLiquida, closeTo(8.00 - 5 / 12 * 5.99, 0.001));
      expect(r.compensa, isTrue);
      expect(r.distanciaMaximaCompensa, closeTo(8.00 / 5.99 * 12, 0.001));
    });

    test('alternativo mais caro nunca compensa', () {
      final r = calcularEconomiaDeslocamento(
        precoPostoProximo: 5.79, precoPostoAlternativo: 5.99, litros: 40,
        consumoKmPorLitro: 12, distanciaAdicionalTotalKm: 0);
      expect(r.economiaBruta, lessThan(0));
      expect(r.compensa, isFalse);
      expect(r.distanciaMaximaCompensa, 0);
    });

    test('usa o preço informado do combustível consumido', () {
      final r = calcularEconomiaDeslocamento(
        precoPostoProximo: 6.19, precoPostoAlternativo: 5.99, litros: 40,
        consumoKmPorLitro: 10, distanciaAdicionalTotalKm: 10, precoCombustivelConsumido: 6.19);
      expect(r.custoDeslocamento, closeTo(6.19, 0.0001));
    });

    test('rejeita entradas inválidas', () {
      expect(() => calcularEconomiaDeslocamento(precoPostoProximo: 6, precoPostoAlternativo: 5, litros: 40,
          consumoKmPorLitro: 0, distanciaAdicionalTotalKm: 1), throwsArgumentError);
      expect(() => calcularEconomiaDeslocamento(precoPostoProximo: 6, precoPostoAlternativo: 5, litros: 0,
          consumoKmPorLitro: 10, distanciaAdicionalTotalKm: 1), throwsArgumentError);
      expect(() => calcularEconomiaDeslocamento(precoPostoProximo: 6, precoPostoAlternativo: 5, litros: 40,
          consumoKmPorLitro: 10, distanciaAdicionalTotalKm: -1), throwsArgumentError);
    });
  });

  group('compararGasolinaEtanol', () {
    test('usa o consumo real e não a regra dos 70%', () {
      // relação de preço 0,72 (regra dos 70% diria gasolina),
      // mas este veículo faz 9,5 km/L com etanol e 12 km/L com gasolina (equilíbrio 0,79)
      final c = compararGasolinaEtanol(precoGasolina: 6.00, precoEtanol: 4.32, kmPorLitroGasolina: 12, kmPorLitroEtanol: 9.5);
      expect(c.custoKmGasolina, closeTo(0.5, 0.0001));
      expect(c.custoKmEtanol, closeTo(4.32 / 9.5, 0.0001));
      expect(c.melhor, Combustivel.etanol);
      expect(relacaoEquilibrio(kmPorLitroGasolina: 12, kmPorLitroEtanol: 9.5), closeTo(0.7917, 0.0001));
    });

    test('gasolina melhor quando o etanol rende pouco', () {
      final c = compararGasolinaEtanol(precoGasolina: 6.00, precoEtanol: 4.08, kmPorLitroGasolina: 12, kmPorLitroEtanol: 7.8);
      expect(c.melhor, Combustivel.gasolina);
      expect(c.diferencaPercentual, greaterThan(0));
    });

    test('rejeita consumo zero', () {
      expect(() => compararGasolinaEtanol(precoGasolina: 6, precoEtanol: 4, kmPorLitroGasolina: 0, kmPorLitroEtanol: 8),
          throwsArgumentError);
    });
  });
}
