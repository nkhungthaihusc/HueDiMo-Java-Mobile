import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';
import 'weather_repository.dart';

class WeatherScreen extends ConsumerWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rainfall = ref.watch(rainfallProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Thời tiết & Lượng mưa Huế')),
      body: SafeArea(
        child: rainfall.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorView(
            message: error.toString(),
            onRetry: () => ref.invalidate(rainfallProvider),
          ),
          data: (report) {
            final badge = switch (report.floodRiskLevel) {
              'severe' => StatusBadge.error(
                  'Cảnh báo ngập rất cao',
                  icon: Icons.warning_amber_rounded,
                ),
              'high' => StatusBadge.error(
                  'Cảnh báo mưa lớn',
                  icon: Icons.warning_amber_rounded,
                ),
              'medium' => StatusBadge.warning(
                  'Lưu ý mưa vừa',
                  icon: Icons.grain,
                ),
              _ => StatusBadge.success(
                  'Thời tiết ổn định',
                  icon: Icons.check_circle_outline,
                ),
            };

            return RefreshIndicator(
              onRefresh: () => ref.refresh(rainfallProvider.future),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: badge),
                              if (report.isFallback)
                                const Text(
                                  'Dữ liệu dự phòng',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            report.floodRiskLabel,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _MetricTile(
                                  label: 'Trạm đang mưa',
                                  value:
                                      '${report.rainingStations}/${report.totalStations}',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _MetricTile(
                                  label: 'Trung bình',
                                  value: '${report.avgRainDepth} mm',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _MetricTile(
                                  label: 'Cao nhất',
                                  value: '${report.maxStationDepth} mm',
                                ),
                              ),
                            ],
                          ),
                          if (report.maxStationName.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Điểm đo lớn nhất: ${report.maxStationName}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Chi tiết các trạm quan trắc (${report.stations.length})',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  for (final station in report.stations) ...[
                    Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: station.sumDepth > 0
                              ? AppColors.warningBg
                              : AppColors.selectedBg,
                          child: Icon(
                            station.sumDepth > 0
                                ? Icons.water_drop
                                : Icons.wb_sunny_outlined,
                            color: station.sumDepth > 0
                                ? AppColors.warningText
                                : AppColors.primary,
                          ),
                        ),
                        title: Text(station.name),
                        subtitle: Text(
                          [
                            if (station.areaName.isNotEmpty) station.areaName,
                            station.level,
                          ].join(' • '),
                        ),
                        trailing: Text(
                          '${station.sumDepth.toStringAsFixed(1)} mm',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}
