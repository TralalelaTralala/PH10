import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final _money = NumberFormat.currency(locale: 'uk', symbol: '₴', decimalDigits: 2);
final _date = DateFormat('dd.MM.yyyy');

String fmtMoney(num v) => _money.format(v);
String fmtDate(DateTime d) => _date.format(d);

const _palette = <Color>[
  Color(0xFF3949AB), Color(0xFF00897B), Color(0xFFF4511E), Color(0xFF8E24AA),
  Color(0xFF1E88E5), Color(0xFF43A047), Color(0xFFFB8C00), Color(0xFFE53935),
];
Color categoryColor(int? id) => _palette[(id ?? 0) % _palette.length];

/// Іконка категорії за назвою (для краси), інакше перша літера.
IconData? categoryIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('електрон')) return Icons.devices;
  if (n.contains('продукт') || n.contains('їжа')) return Icons.local_grocery_store;
  if (n.contains('книг')) return Icons.menu_book;
  if (n.contains('спорт')) return Icons.fitness_center;
  if (n.contains('дім') || n.contains('дом')) return Icons.chair;
  if (n.contains('одяг')) return Icons.checkroom;
  if (n.contains('іграш')) return Icons.toys;
  return null;
}

class CategoryAvatar extends StatelessWidget {
  final int? id;
  final String name;
  final double radius;
  const CategoryAvatar({super.key, required this.id, required this.name, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final c = categoryColor(id);
    final icon = categoryIcon(name);
    return CircleAvatar(
      radius: radius,
      backgroundColor: c.withValues(alpha: .15),
      child: icon != null
          ? Icon(icon, color: c, size: radius)
          : Text(name.isEmpty ? '?' : name[0].toUpperCase(),
              style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: radius * .8)),
    );
  }
}

/// Бейдж залишку: червоний, якщо мало.
class StockChip extends StatelessWidget {
  final int stock;
  final int lowThreshold;
  const StockChip({super.key, required this.stock, this.lowThreshold = 5});

  @override
  Widget build(BuildContext context) {
    final low = stock < lowThreshold;
    final color = stock == 0 ? Colors.red.shade700 : low ? Colors.orange.shade800 : Colors.green.shade700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
      child: Text(stock == 0 ? 'немає' : '$stock шт.',
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const StatTile({super.key, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text(label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      );
}

void showError(BuildContext context, Object e) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red.shade700));

void showInfo(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Виконати дію з обробкою помилок. true - успіх.
Future<bool> runSafe(BuildContext context, Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (success != null && context.mounted) showInfo(context, success);
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

Future<bool> confirmDelete(BuildContext context, String title, String message) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Скасувати')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Видалити'),
        ),
      ],
    ),
  );
  return ok == true;
}
