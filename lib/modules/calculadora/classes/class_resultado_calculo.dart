import 'package:fuelprice/modules/calculadora/classes/class_combustivel_info.dart';
import 'package:fuelprice/modules/calculadora/classes/class_economia_info.dart';

class ResultadoCalculo {
  final double relacao;
  /// Relação etanol/gasolina abaixo da qual o etanol compensa para este veículo.
  final double relacaoEquilibrio;
  final String melhorCombustivel;
  final double valorAbastecido;

  final CombustivelInfo km;
  final CombustivelInfo custoKm;
  final CombustivelInfo tanque;

  final EconomiaInfo economia;

  const ResultadoCalculo({
    required this.relacao,
    required this.relacaoEquilibrio,
    required this.melhorCombustivel,
    required this.valorAbastecido,
    required this.km,
    required this.custoKm,
    required this.tanque,
    required this.economia,
  });
}