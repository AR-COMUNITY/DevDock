import 'dart:math' as math;

import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Response time of a hosted site over a chosen range.
class ResponseTimeCard extends ConsumerStatefulWidget {
  const ResponseTimeCard(this.resource, {super.key});

  final RemoteKey resource;

  @override
  ConsumerState<ResponseTimeCard> createState() => _ResponseTimeCardState();
}

class _ResponseTimeCardState extends ConsumerState<ResponseTimeCard> {
  static final _ranges = {
    const Duration(hours: 1): '1h',
    const Duration(hours: 24): '24h',
    const Duration(days: 7): '7d',
  };

  Duration _range = const Duration(hours: 24);

  @override
  Widget build(BuildContext context) {
    final query = (widget.resource, _range);
    final points = ref.watch(responseTimesProvider(query));
    final latest = points.value?.lastOrNull;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Response time',
                        style: context.text.titleMedium,
                      ),
                    ),
                    if (latest != null)
                      Text(
                        '${latest.value.round()} ms',
                        style: context.text.headlineMedium,
                      ),
                  ],
                ),
              ),
              AppSelect(
                label: 'Range',
                value: _range,
                options: _ranges,
                onChanged: (range) => setState(() => _range = range),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AsyncPanel(
            value: points,
            name: 'response times',
            isOffline: isOfflineError(points.error),
            skeleton: const Skeleton(
              child: SkeletonBox(height: 190, radius: AppRadius.control),
            ),
            isEmpty: (points) => points.length < 2,
            empty: const StateMessage(
              icon: LucideIcons.chartLine,
              title: 'No history',
            ),
            onRetry: () => ref.invalidate(responseTimesProvider(query)),
            builder: (points) =>
                _Chart(points, watchTime(ref), _ranges[_range]!),
          ),
        ],
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart(this.points, this.time, this.range);

  final List<MetricPoint> points;
  final TimeFormat time;
  final String range;

  String _label(DateTime at) =>
      range == '7d' ? time.date(at).split(',').first : time.hour(at);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final values = [for (final point in points) point.value];
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    // Round steps around the line, at least one above and below it.
    const step = 40.0;
    final bottom = math.max(0, ((low / step).floor() - 1) * step).toDouble();
    final top = ((high / step).floor() + 1) * step;
    final style = context.text.bodySmall!.copyWith(color: colors.secondary);
    final scale = MediaQuery.textScalerOf(context).scale(1);

    return Semantics(
      label:
          'Response time, last $range: ${low.round()} to ${high.round()} ms, '
          'now ${values.last.round()} ms',
      container: true,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final every = math.max(
            1,
            (points.length / (constraints.maxWidth / (84 * scale))).ceil(),
          );
          Widget axisLabel(TitleMeta meta, String text) => SideTitleWidget(
            meta: meta,
            child: Text(text, style: style),
          );
          return SizedBox(
            height: 160 + 30 * scale,
            child: LineChart(
              duration: Duration.zero,
              LineChartData(
                minY: bottom,
                maxY: top,
                minX: 0,
                maxX: points.length - 1,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: step,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: colors.border, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: step,
                      reservedSize: 56 * scale,
                      getTitlesWidget: (value, meta) =>
                          axisLabel(meta, '${value.round()} ms'),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: every.toDouble(),
                      reservedSize: 30 * scale,
                      getTitlesWidget: (value, meta) {
                        final index = value.round();
                        // The last label would stick out of the card.
                        final hidden =
                            index % every != 0 ||
                            index > points.length - 1 - every / 2;
                        return hidden
                            ? const SizedBox.shrink()
                            : axisLabel(meta, _label(points[index].time));
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipColor: (_) => colors.elevated,
                    tooltipBorder: BorderSide(color: colors.border),
                    getTooltipItems: (spots) => [
                      for (final spot in spots)
                        LineTooltipItem(
                          '${spot.y.round()} ms\n',
                          context.text.labelLarge!,
                          children: [
                            TextSpan(
                              text: _label(points[spot.spotIndex].time),
                              style: style,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (final (index, value) in values.indexed)
                        FlSpot(index.toDouble(), value),
                    ],
                    color: colors.success,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
