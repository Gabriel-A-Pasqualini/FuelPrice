import 'package:flutter/material.dart';
import 'package:fuelprice/modules/postos/data/fuel_api_client.dart';
import 'package:fuelprice/modules/postos/model/fuel_models.dart';
import 'package:fuelprice/modules/postos/widget/fuel_theme.dart';
import 'package:fuelprice/modules/postos/widget/price_chart.dart';

/// Indicadores do município calculados sobre a amostra da ANP.
class PainelMunicipioView extends StatefulWidget {
  final FuelApiClient api;
  final String state;
  final String city;
  final FuelCode fuel;
  final int maxAgeDays;

  const PainelMunicipioView({super.key, required this.api, required this.state, required this.city, required this.fuel, required this.maxAgeDays});

  @override
  State<PainelMunicipioView> createState() => _PainelMunicipioViewState();
}

class _PainelMunicipioViewState extends State<PainelMunicipioView> {
  late FuelCode _fuel = widget.fuel;
  CitySummary? _summary;
  List<HistoryPoint> _history = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final r = await Future.wait([
        widget.api.citySummary(state: widget.state, city: widget.city, fuel: _fuel, maxAgeDays: widget.maxAgeDays),
        widget.api.cityHistory(state: widget.state, city: widget.city, fuel: _fuel),
      ]);
      setState(() { _summary = r[0] as CitySummary; _history = r[1] as List<HistoryPoint>; });
    } on FuelApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    return Scaffold(
      backgroundColor: FuelColors.background,
      appBar: AppBar(backgroundColor: FuelColors.primary, foregroundColor: Colors.white,
          title: Text('${widget.city}/${widget.state}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 6, children: [
          for (final f in FuelCode.values)
            ChoiceChip(
              label: Text(f.label),
              selected: _fuel == f,
              showCheckmark: false,
              selectedColor: FuelColors.primary,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(color: _fuel == f ? Colors.white : FuelColors.text),
              onSelected: (_) { _fuel = f; _load(); },
            ),
        ]),
        const SizedBox(height: 12),
        if (_loading) const LinearProgressIndicator(color: FuelColors.primary),
        if (_error != null) Text(_error!, style: const TextStyle(color: FuelColors.expensive)),
        if (s != null && !_loading) ...[
          if (s.stationsSampled == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text('Nenhuma observação de ${_fuel.label.toLowerCase()} nos últimos ${widget.maxAgeDays} dias. '
                  'A ANP pode não pesquisar este município.', textAlign: TextAlign.center, style: const TextStyle(color: FuelColors.muted)),
            )
          else
            _stats(s),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: FuelColors.border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Evolução semanal (12 meses)', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              PriceLineChart(series: [
                ChartSeries('Mínimo', FuelColors.positive, [for (final p in _history) (p.periodStart, p.min)]),
                ChartSeries('Média', FuelColors.primary, [for (final p in _history) (p.periodStart, p.avg)]),
                ChartSeries('Máximo', FuelColors.expensive, [for (final p in _history) (p.periodStart, p.max)]),
              ]),
            ]),
          ),
          SourceNote('${s.note} Fonte: ${s.source}.'),
        ],
      ]),
    );
  }

  Widget _stats(CitySummary s) {
    final period = s.periodFrom == null
        ? '—'
        : s.periodFrom == s.periodTo ? formatDate(s.periodFrom!) : '${formatDate(s.periodFrom!)} a ${formatDate(s.periodTo!)}';
    final coverage = s.coveragePercent ?? 0;
    final rows = <(String, String, Color?)>[
      ('Menor preço observado', s.minPrice == null ? '—' : formatPrice(s.minPrice!), FuelColors.positive),
      ('Maior preço observado', s.maxPrice == null ? '—' : formatPrice(s.maxPrice!), FuelColors.expensive),
      ('Preço médio da amostra', s.avgPrice == null ? '—' : formatPrice(s.avgPrice!), null),
      ('Postos pesquisados', '${s.stationsSampled}', null),
      ('Postos cadastrados', '${s.stationsRegistered}', null),
      ('Período das observações', period, null),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: FuelColors.border)),
      child: Column(children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              Expanded(child: Text(r.$1, style: const TextStyle(color: FuelColors.muted))),
              Text(r.$2, style: TextStyle(fontWeight: FontWeight.w700, color: r.$3 ?? FuelColors.text)),
            ]),
          ),
        const SizedBox(height: 8),
        Row(children: [
          const Expanded(child: Text('Cobertura da amostra', style: TextStyle(color: FuelColors.muted))),
          Text('${coverage.toStringAsFixed(0)}%', style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (coverage / 100).clamp(0, 1),
            minHeight: 8,
            backgroundColor: FuelColors.primarySoft,
            color: coverage >= 50 ? FuelColors.positive : FuelColors.attention,
          ),
        ),
      ]),
    );
  }
}
