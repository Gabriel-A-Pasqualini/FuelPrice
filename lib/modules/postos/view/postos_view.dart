import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:fuelprice/modules/localizacao/datasource/geolocator_datasource.dart';
import 'package:fuelprice/modules/postos/controller/postos_controller.dart';
import 'package:fuelprice/modules/postos/data/fuel_api_client.dart';
import 'package:fuelprice/modules/postos/model/fuel_models.dart';
import 'package:fuelprice/modules/postos/view/calculadora_deslocamento_view.dart';
import 'package:fuelprice/modules/postos/view/painel_municipio_view.dart';
import 'package:fuelprice/modules/postos/view/posto_detalhe_view.dart';
import 'package:fuelprice/modules/postos/widget/fuel_theme.dart';
import 'package:latlong2/latlong.dart';

/// Tela principal de comparação: mapa + lista de postos com o último preço coletado pela ANP.
class PostosView extends StatefulWidget {
  const PostosView({super.key});

  @override
  State<PostosView> createState() => _PostosViewState();
}

class _PostosViewState extends State<PostosView> {
  final controller = PostosController();
  final mapController = MapController();
  bool _showMap = true;
  bool _locating = false;

  static const _ages = [7, 15, 30, 60, 180];
  static const _radii = [2.0, 5.0, 10.0, 20.0];

  @override
  void initState() {
    super.initState();
    controller.addListener(_onData);
    controller.load();
  }

  @override
  void dispose() {
    controller.removeListener(_onData);
    controller.dispose();
    super.dispose();
  }

  void _onData() {
    if (!mounted) return;
    setState(() {});
    final points = controller.onMap.map((s) => LatLng(s.station.location!.latitude, s.station.location!.longitude)).toList();
    if (points.isEmpty || !_showMap) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (points.length == 1) {
          mapController.move(points.first, 15);
        } else {
          mapController.fitCamera(CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points), padding: const EdgeInsets.all(36)));
        }
      } catch (_) {
        // map not rendered yet
      }
    });
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      final pos = await GeolocatorDatasource().getCurrentLocation();
      controller.sort = 'distance';
      controller.useLocation(pos.latitude, pos.longitude);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pickCity() async {
    final picked = await showModalBottomSheet<City>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CitySearchSheet(api: controller.api),
    );
    if (picked != null) controller.useCity(picked.state, picked.city);
  }

  String get _locationLabel => controller.mode == SearchMode.nearMe
      ? 'Perto de você · raio ${formatKm(controller.radiusKm)}'
      : '${_titleCase(controller.city)}/${controller.state}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FuelColors.background,
      appBar: AppBar(
        backgroundColor: FuelColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Postos e preços', style: TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            tooltip: 'Vale a pena ir mais longe?',
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CalculadoraDeslocamentoView(
                  precoProximo: controller.withPrice.isEmpty ? null : controller.withPrice.last.price!.price,
                  precoAlternativo: controller.withPrice.isEmpty ? null : controller.withPrice.first.price!.price,
                ))),
          ),
          if (controller.mode == SearchMode.city)
            IconButton(
              tooltip: 'Painel do município',
              icon: const Icon(Icons.insights_outlined),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PainelMunicipioView(
                    api: controller.api, state: controller.state, city: controller.city,
                    fuel: controller.fuel, maxAgeDays: controller.maxAgeDays))),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _filters(),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _filters() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: InkWell(
                onTap: _pickCity,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(border: Border.all(color: FuelColors.border), borderRadius: BorderRadius.circular(8)),
                  child: Row(children: [
                    Icon(controller.mode == SearchMode.nearMe ? Icons.my_location : Icons.location_city,
                        size: 18, color: FuelColors.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_locationLabel, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: FuelColors.text))),
                    const Icon(Icons.search, size: 18, color: FuelColors.muted),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Usar minha localização',
              onPressed: _locating ? null : _useMyLocation,
              icon: _locating
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.near_me_outlined, color: FuelColors.primary),
            ),
          ]),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final f in FuelCode.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(f.label),
                      selected: controller.fuel == f,
                      selectedColor: FuelColors.primary,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(color: controller.fuel == f ? Colors.white : FuelColors.text, fontSize: 13),
                      showCheckmark: false,
                      onSelected: (_) => controller.update(fuel: f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _dropdown<int>('Atualidade', controller.maxAgeDays, _ages, (d) => 'até $d dias',
                  (v) => controller.update(maxAgeDays: v)),
              if (controller.mode == SearchMode.nearMe)
                _dropdown<double>('Raio', controller.radiusKm, _radii, formatKm, (v) => controller.update(radiusKm: v)),
              _dropdown<String>('Ordem', controller.sort,
                  controller.mode == SearchMode.nearMe ? ['price', 'distance'] : ['price', 'name'],
                  (s) => switch (s) { 'price' => 'menor preço', 'distance' => 'distância', _ => 'nome' },
                  (v) => controller.update(sort: v)),
              FilterChip(
                label: const Text('Só com preço', style: TextStyle(fontSize: 13)),
                selected: controller.onlyWithPrice,
                onSelected: (v) => controller.update(onlyWithPrice: v),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: _showMap ? 'Esconder mapa' : 'Mostrar mapa',
                icon: Icon(_showMap ? Icons.map : Icons.map_outlined, color: FuelColors.primary),
                onPressed: () => setState(() => _showMap = !_showMap),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _dropdown<T>(String label, T value, List<T> options, String Function(T) text, void Function(T) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(children: [
        Text('$label: ', style: const TextStyle(fontSize: 13, color: FuelColors.muted)),
        DropdownButton<T>(
          value: options.contains(value) ? value : options.first,
          isDense: true,
          underline: const SizedBox(),
          style: const TextStyle(fontSize: 13, color: FuelColors.text, fontWeight: FontWeight.w600),
          items: [for (final o in options) DropdownMenuItem(value: o, child: Text(text(o)))],
          onChanged: (v) => v == null ? null : onChanged(v),
        ),
      ]),
    );
  }

  Widget _body() {
    if (controller.loading && controller.items.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: FuelColors.primary));
    }
    if (controller.error != null) {
      return _EmptyState(icon: Icons.cloud_off, title: 'Não foi possível carregar os preços',
          message: controller.error!, action: TextButton(onPressed: controller.load, child: const Text('Tentar novamente')));
    }
    final range = controller.priceRange;
    return RefreshIndicator(
      onRefresh: controller.load,
      child: CustomScrollView(
        slivers: [
          if (_showMap && controller.onMap.isNotEmpty) SliverToBoxAdapter(child: _map(range)),
          SliverToBoxAdapter(child: _summaryLine()),
          if (controller.withPrice.isEmpty)
            SliverToBoxAdapter(
              child: _EmptyState(
                icon: Icons.local_gas_station_outlined,
                title: 'Nenhum preço coletado no período',
                message: 'A ANP pesquisa uma amostra de postos por semana e nem todos os municípios '
                    'são pesquisados. Aumente o filtro de atualidade ou escolha outro município.',
              ),
            ),
          SliverList.separated(
            itemCount: controller.items.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: FuelColors.border),
            itemBuilder: (_, i) => _StationTile(
              item: controller.items[i],
              range: range,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostoDetalheView(
                    api: controller.api, stationId: controller.items[i].station.id,
                    fuel: controller.fuel, lat: controller.lat, lon: controller.lon))),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 4, 12, 24),
              child: SourceNote('Fonte: ANP — Levantamento de Preços de Combustíveis (pesquisa semanal amostral) '
                  'e cadastro de revendedores. Os preços são observações da data indicada, não confirmados em tempo real. '
                  'Distâncias em linha reta.'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryLine() {
    final last = controller.lastCollected;
    final priced = controller.withPrice.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Row(children: [
        Expanded(
          child: Text(
            '$priced de ${controller.items.length} postos com preço de ${controller.fuel.label.toLowerCase()}'
            '${controller.items.length < controller.total ? ' (mostrando ${controller.items.length} de ${controller.total})' : ''}',
            style: const TextStyle(fontSize: 13, color: FuelColors.text, fontWeight: FontWeight.w600),
          ),
        ),
        if (last != null) Text('Última coleta ${formatDate(last)}', style: const TextStyle(fontSize: 12, color: FuelColors.muted)),
        if (controller.loading) const Padding(padding: EdgeInsets.only(left: 8), child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))),
      ]),
    );
  }

  Widget _map((double, double)? range) {
    // Sem preço: ponto discreto. Com preço: etiqueta, desenhada por último para ficar por cima.
    final stations = [...controller.onMap]..sort((a, b) => (a.price == null ? 0 : 1).compareTo(b.price == null ? 0 : 1));
    final markers = <Marker>[
      for (final s in stations)
        Marker(
          point: LatLng(s.station.location!.latitude, s.station.location!.longitude),
          width: s.price == null ? 14 : 74,
          height: s.price == null ? 14 : 30,
          child: GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostoDetalheView(
                  api: controller.api, stationId: s.station.id, fuel: controller.fuel,
                  lat: controller.lat, lon: controller.lon))),
            child: s.price == null
                ? Tooltip(
                    message: '${s.station.displayName} · sem preço no período',
                    child: Container(decoration: BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle,
                        border: Border.all(color: FuelColors.muted, width: 2))),
                  )
                : _PriceMarker(price: s.price, range: range),
          ),
        ),
      if (controller.mode == SearchMode.nearMe && controller.lat != null)
        Marker(
          point: LatLng(controller.lat!, controller.lon!),
          width: 22,
          height: 22,
          child: const Icon(Icons.my_location, color: Colors.blue, size: 22),
        ),
    ];
    final first = controller.onMap.first.station.location!;
    return SizedBox(
      height: 260,
      child: FlutterMap(
        mapController: mapController,
        options: MapOptions(initialCenter: LatLng(first.latitude, first.longitude), initialZoom: 13),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.fuelprice',
          ),
          MarkerLayer(markers: markers),
          const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
        ],
      ),
    );
  }

  static String _titleCase(String s) => s
      .toLowerCase()
      .split(' ')
      .map((w) => w.isEmpty || const {'de', 'da', 'do', 'das', 'dos', "d'oeste"}.contains(w) ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

class _PriceMarker extends StatelessWidget {
  final FuelPrice? price;
  final (double, double)? range;
  const _PriceMarker({required this.price, required this.range});

  @override
  Widget build(BuildContext context) {
    final p = price;
    final color = p == null || range == null ? FuelColors.muted : tierColor(tierFor(p.price, range!.$1, range!.$2));
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: p != null && !p.recent ? FuelColors.attention : color, width: p == null ? 1 : 2),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 3, offset: Offset(0, 1))],
      ),
      child: Text(
        p == null ? 'sem preço' : formatPrice(p.price).replaceFirst('R\$ ', ''),
        style: TextStyle(fontSize: p == null ? 10 : 13, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _StationTile extends StatelessWidget {
  final StationPrice item;
  final (double, double)? range;
  final VoidCallback onTap;
  const _StationTile({required this.item, required this.range, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = item.station;
    final p = item.price;
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: FuelColors.text)),
                    const SizedBox(height: 2),
                    Text('${s.brandLabel} · ${s.address}', maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: FuelColors.muted)),
                    const SizedBox(height: 4),
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      if (p != null) FreshnessBadge(recent: p.recent, ageDays: p.ageDays),
                      if (p == null) const _Tag('Cadastrado · sem preço no período'),
                      if (s.location == null) const _Tag('Sem coordenadas'),
                      if (item.distanceKm != null) _Tag('${formatKm(item.distanceKm!)} em linha reta'),
                    ]),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    p == null ? '—' : formatPrice(p.price),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p == null || range == null ? FuelColors.muted : tierColor(tierFor(p.price, range!.$1, range!.$2)),
                    ),
                  ),
                  if (p != null) Text('coleta ${formatDate(p.collectedOn)}', style: const TextStyle(fontSize: 11, color: FuelColors.muted)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: FuelColors.background, borderRadius: BorderRadius.circular(4)),
        child: Text(text, style: const TextStyle(fontSize: 11, color: FuelColors.muted)),
      );
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const _EmptyState({required this.icon, required this.title, required this.message, this.action});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 40, color: FuelColors.muted),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: FuelColors.muted)),
          if (action != null) action!,
        ]),
      );
}

class _CitySearchSheet extends StatefulWidget {
  final FuelApiClient api;
  const _CitySearchSheet({required this.api});

  @override
  State<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<_CitySearchSheet> {
  List<City> _cities = [];
  String? _error;
  bool _loading = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  Future<void> _search(String q) async {
    final id = ++_request;
    setState(() => _loading = true);
    try {
      final r = await widget.api.cities(state: 'SP', query: q.trim().isEmpty ? null : q.trim(), limit: 15);
      if (id == _request) setState(() { _cities = r; _error = null; });
    } on FuelApiException catch (e) {
      if (id == _request) setState(() => _error = e.message);
    } finally {
      if (id == _request && mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Buscar município (SP)', border: OutlineInputBorder()),
              onChanged: _search,
            ),
          ),
          if (_loading) const LinearProgressIndicator(color: FuelColors.primary),
          if (_error != null) Padding(padding: const EdgeInsets.all(12), child: Text(_error!)),
          Expanded(
            child: ListView.builder(
              itemCount: _cities.length,
              itemBuilder: (_, i) {
                final c = _cities[i];
                return ListTile(
                  title: Text('${c.city}/${c.state}'),
                  subtitle: Text('${c.registeredStations} postos cadastrados · '
                      '${c.stationsWithRecentPrice} com preço recente'
                      '${c.lastCollectedOn == null ? ' · sem pesquisa da ANP' : ' · última coleta ${formatDate(c.lastCollectedOn!)}'}'),
                  onTap: () => Navigator.pop(context, c),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
