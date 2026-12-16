import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/catalog_repository.dart';
import '../models/models.dart';
import '../widgets/common.dart';

/// Статистика: агрегати, кількість товарів у категоріях (COUNT),
/// найдорожчі товари (GROUP BY), низький запас.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final _repo = CatalogRepository();
  bool _loading = true;
  Map<String, num> _totals = {};
  double _stockValue = 0;
  List<CategoryWithCount> _counts = [];
  List<MostExpensive> _top = [];
  List<ProductWithCategory> _low = [];
  double _threshold = 5;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final totals = await _repo.getTotals();
      final value = await _repo.getTotalStockValue();
      final counts = await _repo.getCategoriesWithCount();
      final top = await _repo.getMostExpensiveByCategory();
      final low = await _repo.getLowStockProducts(_threshold.round());
      if (!mounted) return;
      setState(() {
        _totals = totals;
        _stockValue = value;
        _counts = counts;
        _top = top;
        _low = low;
        _loading = false;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _loadLow() async {
    try {
      final low = await _repo.getLowStockProducts(_threshold.round());
      if (mounted) setState(() => _low = low);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Статистика')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  _totalsCard(),
                  _section('Товарів у категоріях (COUNT)', _countChart()),
                  _section('Найдорожчий товар у кожній категорії', _topList()),
                  _section('Низький запас', _lowList()),
                ],
              ),
      );

  Widget _section(String title, Widget child) => Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      );

  Widget _totalsCard() => Card(
        color: Theme.of(context).colorScheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Text(fmtMoney(_stockValue),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              const Text('загальна вартість складу SUM(price * stock)'),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  StatTile(icon: Icons.category, label: 'Категорій', value: '${_totals['categories']}'),
                  StatTile(icon: Icons.inventory_2, label: 'Товарів', value: '${_totals['products']}'),
                  StatTile(icon: Icons.layers, label: 'Одиниць', value: '${_totals['units']}'),
                  StatTile(
                      icon: Icons.sell,
                      label: 'Середня ціна',
                      value: fmtMoney((_totals['avgPrice'] ?? 0)).replaceAll(',00', '')),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _countChart() {
    if (_counts.isEmpty) return const Text('Немає категорій');
    final maxY = (_counts.fold<int>(0, (m, c) => c.productCount > m ? c.productCount : m) + 1).toDouble();
    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          gridData: const FlGridData(drawVerticalLine: false, horizontalInterval: 1),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (g, _, rod, _) => BarTooltipItem(
                '${_counts[g.x].category.name}\n${rod.toY.toInt()} товарів',
                const TextStyle(color: Colors.white),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 26,
                getTitlesWidget: (v, meta) => SideTitleWidget(meta: meta, child: Text(v.toInt().toString())),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                getTitlesWidget: (v, meta) {
                  final c = _counts[v.toInt()].category;
                  return SideTitleWidget(meta: meta, child: CategoryAvatar(id: c.id, name: c.name, radius: 13));
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < _counts.length; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: _counts[i].productCount.toDouble(),
                  color: categoryColor(_counts[i].category.id),
                  width: 26,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                ),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _topList() {
    if (_top.isEmpty) return const Text('Немає товарів');
    return Column(
      children: [
        for (final t in _top)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.emoji_events, color: Colors.amber),
            title: Text(t.productName),
            subtitle: Text(t.categoryName),
            trailing: Text(fmtMoney(t.maxPrice), style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
      ],
    );
  }

  Widget _lowList() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Залишок менше ${_threshold.round()} шт.'),
          Slider(
            value: _threshold,
            min: 1,
            max: 20,
            divisions: 19,
            label: '${_threshold.round()}',
            onChanged: (v) => setState(() => _threshold = v),
            onChangeEnd: (_) => _loadLow(),
          ),
          if (_low.isEmpty) const Text('Усіх товарів достатньо'),
          for (final e in _low)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CategoryAvatar(id: e.product.categoryId, name: e.categoryName, radius: 16),
              title: Text(e.product.name),
              subtitle: Text(e.categoryName),
              trailing: StockChip(stock: e.product.stock, lowThreshold: 1000),
            ),
        ],
      );
}
