import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Identidade visual do módulo de postos (verde escuro, esmeralda, âmbar, vermelho discreto).
class FuelColors {
  static const primary = Color(0xFF14532D);
  static const primarySoft = Color(0xFFE7F0EA);
  static const positive = Color(0xFF047857);
  static const attention = Color(0xFFB45309);
  static const attentionSoft = Color(0xFFFEF3C7);
  static const expensive = Color(0xFFB4413C);
  static const background = Color(0xFFF6F7F6);
  static const text = Color(0xFF1C2421);
  static const muted = Color(0xFF5F6B66);
  static const border = Color(0xFFDDE3DF);
}

final _currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$', decimalDigits: 2);
final _price3 = NumberFormat('#,##0.00#', 'pt_BR');
final _dateFmt = DateFormat('dd/MM/yyyy');

String formatMoney(double v) => _currency.format(v);
String formatPrice(double v) => 'R\$ ${_price3.format(v)}';
String formatDate(DateTime d) => _dateFmt.format(d);
String formatKm(double km) => '${km.toStringAsFixed(km < 10 ? 1 : 0).replaceAll('.', ',')} km';

String formatAge(int days) {
  if (days <= 0) return 'hoje';
  if (days == 1) return 'há 1 dia';
  return 'há $days dias';
}

/// Classificação visual de um preço dentro da amostra exibida.
enum PriceTier { cheap, middle, expensive }

PriceTier tierFor(double price, double min, double max) {
  if (max - min < 0.005) return PriceTier.middle;
  final pos = (price - min) / (max - min);
  if (pos <= 0.25) return PriceTier.cheap;
  if (pos >= 0.75) return PriceTier.expensive;
  return PriceTier.middle;
}

Color tierColor(PriceTier t) => switch (t) {
      PriceTier.cheap => FuelColors.positive,
      PriceTier.middle => FuelColors.text,
      PriceTier.expensive => FuelColors.expensive,
    };

class FreshnessBadge extends StatelessWidget {
  final bool recent;
  final int ageDays;
  const FreshnessBadge({super.key, required this.recent, required this.ageDays});

  @override
  Widget build(BuildContext context) {
    final color = recent ? FuelColors.positive : FuelColors.attention;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: recent ? FuelColors.primarySoft : FuelColors.attentionSoft,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        recent ? 'Coleta ${formatAge(ageDays)}' : 'Antigo · ${formatAge(ageDays)}',
        style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class SourceNote extends StatelessWidget {
  final String text;
  const SourceNote(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, size: 14, color: FuelColors.muted),
            const SizedBox(width: 6),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: FuelColors.muted))),
          ],
        ),
      );
}
