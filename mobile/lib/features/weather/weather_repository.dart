import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';

class RainfallStation {
  const RainfallStation({
    required this.name,
    required this.address,
    required this.areaName,
    required this.sumDepth,
    required this.level,
    required this.color,
  });

  factory RainfallStation.fromJson(Map<String, dynamic> json) {
    final station = json['station'] as Map<String, dynamic>? ?? const {};
    final area = station['area'] as Map<String, dynamic>?;
    return RainfallStation(
      name: (station['name'] ?? 'Trạm đo').toString(),
      address: (station['address'] ?? '').toString(),
      areaName: (area?['name'] ?? '').toString(),
      sumDepth: (json['sumDepth'] as num?)?.toDouble() ?? 0,
      level: (json['level'] ?? 'Không mưa').toString(),
      color: (json['color'] ?? '').toString(),
    );
  }

  final String name;
  final String address;
  final String areaName;
  final double sumDepth;
  final String level;
  final String color;
}

class RainfallReport {
  const RainfallReport({
    required this.source,
    required this.updatedAt,
    required this.totalStations,
    required this.rainingStations,
    required this.avgRainDepth,
    required this.floodRiskLevel,
    required this.floodRiskLabel,
    required this.maxStationName,
    required this.maxStationDepth,
    required this.stations,
  });

  factory RainfallReport.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] as Map<String, dynamic>? ?? const {};
    final maxStation =
        summary['maxRainStation'] as Map<String, dynamic>? ?? const {};
    final rawStations = json['stations'] as List? ?? const [];
    return RainfallReport(
      source: (json['source'] ?? 'live').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
      totalStations: (summary['totalStations'] as num?)?.toInt() ?? 0,
      rainingStations: (summary['rainingStations'] as num?)?.toInt() ?? 0,
      avgRainDepth: (summary['avgRainDepth'] as num?)?.toDouble() ?? 0,
      floodRiskLevel: (summary['floodRiskLevel'] ?? 'low').toString(),
      floodRiskLabel: (summary['floodRiskLabel'] ?? '').toString(),
      maxStationName: (maxStation['name'] ?? '').toString(),
      maxStationDepth: (maxStation['sumDepth'] as num?)?.toDouble() ?? 0,
      stations: [
        for (final row in rawStations)
          if (row is Map<String, dynamic>) RainfallStation.fromJson(row),
      ],
    );
  }

  final String source;
  final String updatedAt;
  final int totalStations;
  final int rainingStations;
  final double avgRainDepth;
  final String floodRiskLevel;
  final String floodRiskLabel;
  final String maxStationName;
  final double maxStationDepth;
  final List<RainfallStation> stations;

  bool get isFallback => source == 'fallback';
  bool get hasWarning =>
      floodRiskLevel == 'medium' ||
      floodRiskLevel == 'high' ||
      floodRiskLevel == 'severe';
}

class WeatherRepository {
  WeatherRepository(this._dio);

  final Dio _dio;

  Future<RainfallReport> getRainfall() async {
    try {
      final response = await _dio.get<Object?>('/api/weather/rainfall');
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return RainfallReport.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final weatherRepositoryProvider = Provider<WeatherRepository>(
  (ref) => WeatherRepository(ref.watch(dioProvider)),
);

final rainfallProvider = FutureProvider<RainfallReport>((ref) {
  return ref.watch(weatherRepositoryProvider).getRainfall();
});
