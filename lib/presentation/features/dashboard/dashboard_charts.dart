// ignore_for_file: deprecated_member_use
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/domain/dashboard/dashboard_service.dart';

double _maxOf(Iterable<double> values) {
  double max = 0;
  for (final double value in values) {
    if (value.abs() > max) max = value.abs();
  }
  return max <= 0 ? 100 : max * 1.2;
}

double _minOf(Iterable<double> values) {
  double min = 0;
  for (final double value in values) {
    if (value < min) min = value;
  }
  return min < 0 ? min * 1.2 : 0;
}

Widget _bottomTitle(BuildContext context, String label) {
  return Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.clip,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 9.5),
    ),
  );
}

FlTitlesData _titles(BuildContext context, List<ChartPoint> points) {
  return FlTitlesData(
    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 30,
        interval: 1,
        getTitlesWidget: (double value, TitleMeta meta) {
          final int index = value.round();
          if (index < 0 || index >= points.length) {
            return const SizedBox.shrink();
          }
          return _bottomTitle(context, points[index].label);
        },
      ),
    ),
  );
}

FlGridData _grid(BuildContext context) {
  final Color color = Theme.of(
    context,
  ).colorScheme.onSurface.withValues(alpha: 0.08);
  return FlGridData(
    show: true,
    drawVerticalLine: false,
    getDrawingHorizontalLine: (double value) =>
        FlLine(color: color, strokeWidth: 1),
  );
}

class ChartLegendItem {
  const ChartLegendItem({
    required this.color,
    required this.label,
    this.value,
  });

  final Color color;
  final String label;
  final String? value;
}

class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, required this.items, this.wrap = true});

  final List<ChartLegendItem> items;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = items
        .map(
          (ChartLegendItem item) => Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                item.value == null
                    ? item.label
                    : '${item.label}: ${item.value}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        )
        .toList();
    if (wrap) {
      return Wrap(spacing: 16, runSpacing: 8, children: children);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children
          .map(
            (Widget child) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: child,
            ),
          )
          .toList(),
    );
  }
}

class RevenueExpenseChart extends StatelessWidget {
  const RevenueExpenseChart({
    super.key,
    required this.points,
    required this.locale,
    required this.currency,
  });

  final List<ChartPoint> points;
  final String locale;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final Color revenueColor = AppColors.primaryBlueLight;
    final Color expenseColor = AppColors.amber;
    final double maxX = points.length > 1 ? (points.length - 1).toDouble() : 1;
    final List<double> values = <double>[
      ...points.map((ChartPoint p) => p.revenue.amount.toDouble()),
      ...points.map((ChartPoint p) => p.expenses.amount.toDouble()),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ChartLegend(
          items: <ChartLegendItem>[
            ChartLegendItem(color: revenueColor, label: s.revenueShort),
            ChartLegendItem(color: expenseColor, label: s.expensesShort),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: maxX,
              minY: _minOf(values),
              maxY: _maxOf(values),
              gridData: _grid(context),
              borderData: FlBorderData(show: false),
              titlesData: _titles(context, points),
              lineTouchData: LineTouchData(
                enabled: true,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (LineBarSpot spot) =>
                      Theme.of(context).colorScheme.surface,
                  getTooltipItems: (List<LineBarSpot> spots) {
                    return spots.map((LineBarSpot spot) {
                      final int index = spot.x.round().clamp(
                        0,
                        points.length - 1,
                      );
                      final ChartPoint point = points[index];
                      final bool revenue = spot.barIndex == 0;
                      final Money value = revenue
                          ? point.revenue
                          : point.expenses;
                      return LineTooltipItem(
                        '${revenue ? s.revenueShort : s.expensesShort}\n'
                        '${value.format(locale: locale)}',
                        TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
              lineBarsData: <LineChartBarData>[
                LineChartBarData(
                  spots: <FlSpot>[
                    for (int i = 0; i < points.length; i++)
                      FlSpot(i.toDouble(), points[i].revenue.amount.toDouble()),
                  ],
                  isCurved: true,
                  color: revenueColor,
                  barWidth: 3,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: revenueColor.withValues(alpha: 0.12),
                  ),
                ),
                LineChartBarData(
                  spots: <FlSpot>[
                    for (int i = 0; i < points.length; i++)
                      FlSpot(
                        i.toDouble(),
                        points[i].expenses.amount.toDouble(),
                      ),
                  ],
                  isCurved: true,
                  color: expenseColor,
                  barWidth: 3,
                  dashArray: const <int>[6, 4],
                  dotData: const FlDotData(show: false),
                ),
              ],
            ),
            duration: const Duration(milliseconds: 250),
          ),
        ),
      ],
    );
  }
}

class SalesPerformanceChart extends StatelessWidget {
  const SalesPerformanceChart({
    super.key,
    required this.points,
    required this.locale,
    required this.currency,
  });

  final List<ChartPoint> points;
  final String locale;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final Color color = AppColors.primaryBlueLight;
    final double maxY = _maxOf(
      points.map((ChartPoint p) => p.sales.amount.toDouble()),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: BarChart(
        BarChartData(
          minY: _minOf(
            points.map((ChartPoint p) => p.sales.amount.toDouble()),
          ),
          maxY: maxY,
          gridData: _grid(context),
          borderData: FlBorderData(show: false),
          titlesData: _titles(context, points),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (BarChartGroupData group) =>
                  Theme.of(context).colorScheme.surface,
              getTooltipItem:
                  (
                    BarChartGroupData group,
                    int groupIndex,
                    BarChartRodData rod,
                    int rodIndex,
                  ) {
                    final int index = groupIndex.clamp(
                      0,
                      points.length - 1,
                    );
                    return BarTooltipItem(
                      '${points[index].label}\n'
                      '${points[index].sales.format(locale: locale)}',
                      TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    );
                  },
            ),
          ),
          barGroups: <BarChartGroupData>[
            for (int i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barRods: <BarChartRodData>[
                  BarChartRodData(
                    toY: points[i].sales.amount.toDouble(),
                    color: color,
                    width: points.length > 8 ? 10 : 18,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                  ),
                ],
              ),
          ],
        ),
        duration: const Duration(milliseconds: 250),
      ),
    );
  }
}

class ProfitTrendChart extends StatelessWidget {
  const ProfitTrendChart({
    super.key,
    required this.points,
    required this.locale,
    required this.currency,
  });

  final List<ChartPoint> points;
  final String locale;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final Color profitColor = AppColors.success;
    final Color lossColor = AppColors.danger;
    final double maxX = points.length > 1 ? (points.length - 1).toDouble() : 1;
    final double maxY = _maxOf(
      points.map((ChartPoint p) => p.netProfit.amount.toDouble()),
    );
    final double minY = _minOf(
      points.map((ChartPoint p) => p.netProfit.amount.toDouble()),
    );
    return Stack(
      children: <Widget>[
        Positioned(
          top: 6,
          insetInlineEnd: 4,
          child: ChartLegend(
            items: <ChartLegendItem>[
              ChartLegendItem(color: profitColor, label: s.netProfitShort),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: maxX,
              minY: minY,
              maxY: maxY,
              gridData: _grid(context),
              borderData: FlBorderData(show: false),
              titlesData: _titles(context, points),
              lineTouchData: LineTouchData(
                enabled: true,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (LineBarSpot spot) =>
                      Theme.of(context).colorScheme.surface,
                  getTooltipItems: (List<LineBarSpot> spots) {
                    return spots.map((LineBarSpot spot) {
                      final int index = spot.x.round().clamp(
                        0,
                        points.length - 1,
                      );
                      final Money value = points[index].netProfit;
                      return LineTooltipItem(
                        '${points[index].label}\n'
                        '${value.format(locale: locale)}',
                        TextStyle(
                          color: value.isNegative ? lossColor : profitColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
              lineBarsData: <LineChartBarData>[
                LineChartBarData(
                  spots: <FlSpot>[
                    for (int i = 0; i < points.length; i++)
                      FlSpot(
                        i.toDouble(),
                        points[i].netProfit.amount.toDouble(),
                      ),
                  ],
                  isCurved: true,
                  color: profitColor,
                  barWidth: 3,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter:
                        (
                          FlSpot spot,
                          double percent,
                          LineChartBarData bar,
                          int index,
                        ) {
                          final bool loss = spot.y < 0;
                          return FlDotCirclePainter(
                            radius: 3.5,
                            color: loss ? lossColor : profitColor,
                            strokeWidth: 1,
                            strokeColor: Colors.white,
                          );
                        },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color: profitColor.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
            duration: const Duration(milliseconds: 250),
          ),
        ),
      ],
    );
  }
}

class CashFlowChart extends StatelessWidget {
  const CashFlowChart({
    super.key,
    required this.points,
    required this.locale,
    required this.currency,
  });

  final List<ChartPoint> points;
  final String locale;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final Color inColor = AppColors.primaryBlueLight;
    final Color outColor = AppColors.amber;
    final double maxY = _maxOf(<double>[
      ...points.map((ChartPoint p) => p.cashIn.amount.toDouble()),
      ...points.map((ChartPoint p) => p.cashOut.amount.toDouble()),
    ]);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: BarChart(
        BarChartData(
          maxY: maxY,
          gridData: _grid(context),
          borderData: FlBorderData(show: false),
          titlesData: _titles(context, points),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (BarChartGroupData group) =>
                  Theme.of(context).colorScheme.surface,
              getTooltipItem:
                  (
                    BarChartGroupData group,
                    int groupIndex,
                    BarChartRodData rod,
                    int rodIndex,
                  ) {
                    final int index = groupIndex.clamp(
                      0,
                      points.length - 1,
                    );
                    final bool isIn = rod.color == inColor;
                    return BarTooltipItem(
                      '${points[index].label}\n'
                      '${isIn ? s.cashIn : s.cashOut}: '
                      '${(isIn ? points[index].cashIn : points[index].cashOut).format(locale: locale)}',
                      TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    );
                  },
            ),
          ),
          barGroups: <BarChartGroupData>[
            for (int i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: <BarChartRodData>[
                  BarChartRodData(
                    toY: points[i].cashIn.amount.toDouble(),
                    color: inColor,
                    width: points.length > 8 ? 6 : 10,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                  BarChartRodData(
                    toY: points[i].cashOut.amount.toDouble(),
                    color: outColor,
                    width: points.length > 8 ? 6 : 10,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ],
              ),
          ],
        ),
        duration: const Duration(milliseconds: 250),
      ),
    );
  }
}

class SalesPurchasesChart extends StatelessWidget {
  const SalesPurchasesChart({
    super.key,
    required this.points,
    required this.locale,
    required this.currency,
  });

  final List<ChartPoint> points;
  final String locale;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final Color salesColor = AppColors.primaryBlue;
    final Color purchasesColor = AppColors.sky;
    final double maxY = _maxOf(<double>[
      ...points.map((ChartPoint p) => p.sales.amount.toDouble()),
      ...points.map((ChartPoint p) => p.purchases.amount.toDouble()),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ChartLegend(
          items: <ChartLegendItem>[
            ChartLegendItem(color: salesColor, label: s.sales),
            ChartLegendItem(color: purchasesColor, label: s.purchases),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: BarChart(
            BarChartData(
              minY: _minOf(<double>[
                ...points.map((ChartPoint p) => p.sales.amount.toDouble()),
                ...points.map((ChartPoint p) => p.purchases.amount.toDouble()),
              ]),
              maxY: maxY,
              gridData: _grid(context),
              borderData: FlBorderData(show: false),
              titlesData: _titles(context, points),
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (BarChartGroupData group) =>
                      Theme.of(context).colorScheme.surface,
                  getTooltipItem:
                      (
                        BarChartGroupData group,
                        int groupIndex,
                        BarChartRodData rod,
                        int rodIndex,
                      ) {
                        final int index = groupIndex.clamp(
                          0,
                          points.length - 1,
                        );
                        final bool sales = rod.color == salesColor;
                        return BarTooltipItem(
                          '${points[index].label}\n'
                          '${sales ? s.sales : s.purchases}: '
                          '${(sales ? points[index].sales : points[index].purchases).format(locale: locale)}',
                          TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        );
                      },
                ),
              ),
              barGroups: <BarChartGroupData>[
                for (int i = 0; i < points.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 4,
                    barRods: <BarChartRodData>[
                      BarChartRodData(
                        toY: points[i].sales.amount.toDouble(),
                        color: salesColor,
                        width: points.length > 8 ? 6 : 10,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                      BarChartRodData(
                        toY: points[i].purchases.amount.toDouble(),
                        color: purchasesColor,
                        width: points.length > 8 ? 6 : 10,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            duration: const Duration(milliseconds: 250),
          ),
        ),
      ],
    );
  }
}

class ExpenseBreakdownChart extends StatelessWidget {
  const ExpenseBreakdownChart({
    super.key,
    required this.slices,
    required this.locale,
    required this.currency,
  });

  final List<ExpenseSlice> slices;
  final String locale;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    if (slices.isEmpty) {
      return Center(
        child: Text(
          s.noExpenseData,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    final List<ExpenseSlice> top = slices.take(5).toList();
    Money other = Money.zero(currency);
    for (final ExpenseSlice slice in slices.skip(5)) {
      other += slice.amount;
    }
    final List<_ExpenseLegend> legend = <_ExpenseLegend>[
      for (int i = 0; i < top.length; i++)
        _ExpenseLegend(
          label: top[i].accountName,
          amount: top[i].amount,
          color: AppColors.chartPalette[i % AppColors.chartPalette.length],
        ),
      if (other.isPositive)
        _ExpenseLegend(
          label: s.otherLabel,
          amount: other,
          color:
              AppColors.chartPalette[(top.length) % AppColors.chartPalette.length],
        ),
    ];
    final double total = legend.fold<double>(
      0,
      (double sum, _ExpenseLegend item) => sum + item.amount.amount.toDouble(),
    );
    return Row(
      children: <Widget>[
        SizedBox(
          width: 132,
          height: 132,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 34,
              sectionsSpace: 2,
              sections: <PieChartSectionData>[
                for (final _ExpenseLegend item in legend)
                  PieChartSectionData(
                    value: item.amount.amount.toDouble(),
                    color: item.color,
                    radius: 48,
                    showTitle: false,
                  ),
              ],
            ),
            duration: const Duration(milliseconds: 250),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: legend
                  .map(
                    (_ExpenseLegend item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: item.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Text(
                                item.amount.format(locale: locale),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (total > 0)
                                Text(
                                  '${(item.amount.amount.toDouble() / total * 100).toStringAsFixed(1)}%',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(fontSize: 10),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ExpenseLegend {
  const _ExpenseLegend({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final Money amount;
  final Color color;
}
