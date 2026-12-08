import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fuelprice/modules/calculadora/domain/economia_calculos.dart';
import 'package:fuelprice/modules/postos/widget/fuel_theme.dart';

/// "Vale a pena ir até o posto mais barato?" considerando o combustível gasto no trajeto extra.
class CalculadoraDeslocamentoView extends StatefulWidget {
  final double? precoProximo;
  final double? precoAlternativo;
  final double? distanciaAdicionalKm;
  final bool distanciaEhLinhaReta;

  const CalculadoraDeslocamentoView({
    super.key,
    this.precoProximo,
    this.precoAlternativo,
    this.distanciaAdicionalKm,
    this.distanciaEhLinhaReta = false,
  });

  @override
  State<CalculadoraDeslocamentoView> createState() => _CalculadoraDeslocamentoViewState();
}

class _CalculadoraDeslocamentoViewState extends State<CalculadoraDeslocamentoView> {
  late final _proximo = TextEditingController(text: _fmt(widget.precoProximo));
  late final _alternativo = TextEditingController(text: _fmt(widget.precoAlternativo));
  final _litros = TextEditingController(text: '40');
  final _consumo = TextEditingController(text: '12');
  late final _distancia = TextEditingController(text: _fmt(widget.distanciaAdicionalKm, digits: 1));
  ResultadoDeslocamento? _resultado;
  String? _erro;

  static String _fmt(double? v, {int digits = 2}) => v == null ? '' : v.toStringAsFixed(digits).replaceAll('.', ',');
  static double? _parse(String s) => double.tryParse(s.trim().replaceAll('R\$', '').replaceAll(' ', '').replaceAll(',', '.'));

  void _calcular() {
    final values = [_proximo, _alternativo, _litros, _consumo, _distancia].map((c) => _parse(c.text)).toList();
    if (values.any((v) => v == null)) {
      setState(() { _erro = 'Preencha todos os campos com números.'; _resultado = null; });
      return;
    }
    try {
      final r = calcularEconomiaDeslocamento(
        precoPostoProximo: values[0]!,
        precoPostoAlternativo: values[1]!,
        litros: values[2]!,
        consumoKmPorLitro: values[3]!,
        distanciaAdicionalTotalKm: values[4]!,
      );
      setState(() { _resultado = r; _erro = null; });
    } on ArgumentError catch (e) {
      setState(() { _erro = e.message.toString(); _resultado = null; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FuelColors.background,
      appBar: AppBar(backgroundColor: FuelColors.primary, foregroundColor: Colors.white, title: const Text('Compensa ir mais longe?')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _field('Preço no posto próximo (R\$/L)', _proximo),
        _field('Preço no posto alternativo (R\$/L)', _alternativo),
        _field('Quantidade a abastecer (litros)', _litros),
        _field('Consumo médio do veículo (km/L)', _consumo),
        _field('Distância adicional total, ida e volta (km)', _distancia),
        if (widget.distanciaEhLinhaReta)
          const SourceNote('Distância sugerida = 2 × distância em linha reta até o posto. É uma aproximação: '
              'a distância real pelas ruas costuma ser maior. Ajuste se souber o trajeto.'),
        const SizedBox(height: 8),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: FuelColors.primary, padding: const EdgeInsets.symmetric(vertical: 14)),
          onPressed: _calcular,
          child: const Text('Calcular'),
        ),
        if (_erro != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_erro!, style: const TextStyle(color: FuelColors.expensive))),
        if (_resultado != null) _result(_resultado!),
      ]),
    );
  }

  Widget _result(ResultadoDeslocamento r) {
    final color = r.compensa ? FuelColors.positive : FuelColors.expensive;
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: color, width: 1.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(r.compensa ? 'Compensa ir ao posto alternativo' : 'Não compensa o deslocamento',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: color)),
        const SizedBox(height: 12),
        _line('Economia bruta', formatMoney(r.economiaBruta)),
        _line('Custo do deslocamento (${r.litrosDeslocamento.toStringAsFixed(2).replaceAll('.', ',')} L)', formatMoney(r.custoDeslocamento)),
        const Divider(),
        _line('Economia líquida', formatMoney(r.economiaLiquida), bold: true, color: color),
        if (r.economiaBruta > 0) ...[
          const SizedBox(height: 8),
          Text('Compensa enquanto o trajeto extra (ida e volta) for menor que ${formatKm(r.distanciaMaximaCompensa)}.',
              style: const TextStyle(color: FuelColors.muted, fontSize: 13)),
        ],
      ]),
    );
  }

  Widget _line(String label, String value, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: FuelColors.text))),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: color ?? FuelColors.text)),
        ]),
      );

  Widget _field(String label, TextEditingController c) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))],
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), filled: true, fillColor: Colors.white),
        ),
      );
}
