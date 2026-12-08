import 'package:flutter/material.dart';
import 'package:fuelprice/modules/postos/data/fuel_api_client.dart';
import 'package:fuelprice/modules/postos/model/fuel_models.dart';
import 'package:fuelprice/modules/postos/view/calculadora_deslocamento_view.dart';
import 'package:fuelprice/modules/postos/widget/fuel_theme.dart';
import 'package:fuelprice/modules/postos/widget/price_chart.dart';
import 'package:url_launcher/url_launcher.dart';

class PostoDetalheView extends StatefulWidget {
  final FuelApiClient api;
  final int stationId;
  final FuelCode fuel;
  final double? lat;
  final double? lon;

  const PostoDetalheView({
    super.key,
    required this.api,
    required this.stationId,
    required this.fuel,
    this.lat,
    this.lon,
  });

  @override
  State<PostoDetalheView> createState() => _PostoDetalheViewState();
}

class _PostoDetalheViewState extends State<PostoDetalheView> {
  StationDetail? _detail;
  List<FuelPrice> _history = [];
  String? _error;

  static const _seriesColors = {
    FuelCode.gasoline: FuelColors.primary,
    FuelCode.gasolineAdditive: Color(0xFF6B8F71),
    FuelCode.ethanol: Color(0xFF0E7490),
    FuelCode.dieselS10: Color(0xFF7C5E10),
    FuelCode.dieselS500: Color(0xFF9A6B3F),
    FuelCode.cng: Color(0xFF6D28D9),
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        widget.api.station(widget.stationId, lat: widget.lat, lon: widget.lon),
        widget.api.stationHistory(widget.stationId),
      ]);
      setState(() {
        _detail = results[0] as StationDetail;
        _history = results[1] as List<FuelPrice>;
      });
    } on FuelApiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _openNavigation(Station s) async {
    final destination = s.location != null
        ? '${s.location!.latitude},${s.location!.longitude}'
        : Uri.encodeComponent('${s.street ?? ''} ${s.addressNumber ?? ''}, ${s.city} - ${s.state}');
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$destination');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível abrir o aplicativo de navegação')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    return Scaffold(
      backgroundColor: FuelColors.background,
      appBar: AppBar(
        backgroundColor: FuelColors.primary,
        foregroundColor: Colors.white,
        title: Text(d?.station.displayName ?? 'Posto', overflow: TextOverflow.ellipsis),
      ),
      body: _error != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
          : d == null
              ? const Center(child: CircularProgressIndicator(color: FuelColors.primary))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  _header(d),
                  const SizedBox(height: 16),
                  _section('Últimos preços coletados', _prices(d)),
                  const SizedBox(height: 16),
                  _section('Histórico de preços', _historyChart()),
                  const SizedBox(height: 16),
                  _section('Combustíveis cadastrados na ANP', Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final p in d.registeredProducts)
                      Chip(label: Text(p, style: const TextStyle(fontSize: 12)), visualDensity: VisualDensity.compact),
                  ])),
                  SourceNote('Preços: ${d.latestPrices.isEmpty ? 'ANP' : d.latestPrices.first.source}. '
                      'Cadastro: ${d.registrySource}. CNPJ ${_cnpj(d.station.cnpj)}. '
                      'Os preços são de coletas passadas, não confirmados em tempo real.'),
                ]),
    );
  }

  Widget _header(StationDetail d) {
    final s = d.station;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: FuelColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.displayName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: FuelColors.text)),
        const SizedBox(height: 4),
        Text(s.brandLabel, style: const TextStyle(color: FuelColors.primary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(s.address, style: const TextStyle(color: FuelColors.text)),
        if (s.postalCode != null) Text('CEP ${s.postalCode}', style: const TextStyle(color: FuelColors.muted, fontSize: 12)),
        const SizedBox(height: 8),
        if (d.distanceKm != null)
          Text('${formatKm(d.distanceKm!)} de você (linha reta, aproximado)', style: const TextStyle(color: FuelColors.muted)),
        if (s.location == null)
          const Text('A ANP não informa coordenadas para este posto: ele não aparece no mapa.',
              style: TextStyle(color: FuelColors.attention, fontSize: 12)),
        if (s.location?.validation != null)
          Text('Localização: ${s.location!.validation!.toLowerCase()} pela ANP', style: const TextStyle(color: FuelColors.muted, fontSize: 12)),
        const SizedBox(height: 12),
        Row(children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: FuelColors.primary),
            onPressed: () => _openNavigation(s),
            icon: const Icon(Icons.navigation_outlined, size: 18),
            label: const Text('Como chegar'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () {
              final mine = d.latestPrices.where((p) => p.fuel == widget.fuel).firstOrNull;
              Navigator.push(context, MaterialPageRoute(builder: (_) => CalculadoraDeslocamentoView(
                    precoAlternativo: mine?.price,
                    distanciaAdicionalKm: d.distanceKm == null ? null : d.distanceKm! * 2,
                    distanciaEhLinhaReta: d.distanceKm != null,
                  )));
            },
            icon: const Icon(Icons.calculate_outlined, size: 18),
            label: const Text('Compensa ir?'),
          ),
        ]),
      ]),
    );
  }

  Widget _prices(StationDetail d) {
    if (d.latestPrices.isEmpty) {
      return const Text('Posto cadastrado, mas sem preço coletado pela ANP. A pesquisa é amostral: nem todos os postos são visitados.',
          style: TextStyle(color: FuelColors.muted));
    }
    return Column(children: [
      for (final p in d.latestPrices)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.fuelName, style: TextStyle(fontWeight: p.fuel == widget.fuel ? FontWeight.w700 : FontWeight.w500)),
                const SizedBox(height: 2),
                Row(children: [
                  Text('coleta ${formatDate(p.collectedOn)}  ', style: const TextStyle(fontSize: 12, color: FuelColors.muted)),
                  FreshnessBadge(recent: p.recent, ageDays: p.ageDays),
                ]),
              ]),
            ),
            Text('${formatPrice(p.price)}${p.unit.contains('m³') ? '/m³' : '/L'}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ]),
        ),
    ]);
  }

  Widget _historyChart() {
    final byFuel = <FuelCode, List<(DateTime, double)>>{};
    for (final p in _history) {
      if (p.fuel == null) continue;
      byFuel.putIfAbsent(p.fuel!, () => []).add((p.collectedOn, p.price));
    }
    // GNV (R$/m³) usa outra escala: fica fora do gráfico conjunto
    byFuel.remove(FuelCode.cng);
    return PriceLineChart(series: [
      for (final e in byFuel.entries) ChartSeries(e.key.label, _seriesColors[e.key]!, e.value),
    ]);
  }

  Widget _section(String title, Widget child) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: FuelColors.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: FuelColors.text)),
          const SizedBox(height: 10),
          child,
        ]),
      );

  static String _cnpj(String c) => c.length != 14
      ? c
      : '${c.substring(0, 2)}.${c.substring(2, 5)}.${c.substring(5, 8)}/${c.substring(8, 12)}-${c.substring(12)}';
}
