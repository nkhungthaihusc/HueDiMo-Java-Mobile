import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../account/auth_provider.dart';

class CheckinResult {
  const CheckinResult({
    required this.checkinId,
    required this.placeId,
    required this.pointsEarned,
    required this.totalPoints,
    required this.totalCheckins,
    required this.message,
  });

  factory CheckinResult.fromJson(Map<String, dynamic> json) {
    return CheckinResult(
      checkinId: (json['checkinId'] ?? '').toString(),
      placeId: (json['placeId'] ?? '').toString(),
      pointsEarned: (json['pointsEarned'] as num?)?.toInt() ?? 100,
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      totalCheckins: (json['totalCheckins'] as num?)?.toInt() ?? 0,
      message: (json['message'] ?? 'Check-in thành công!').toString(),
    );
  }

  final String checkinId;
  final String placeId;
  final int pointsEarned;
  final int totalPoints;
  final int totalCheckins;
  final String message;
}

class CheckinRepository {
  CheckinRepository(this._dio);

  final Dio _dio;

  Future<CheckinResult> checkin({
    required String placeId,
    double? userLat,
    double? userLng,
    String? note,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/checkins',
        data: {
          'placeId': placeId,
          'userLat': ?userLat,
          'userLng': ?userLng,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return CheckinResult.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<Set<String>> getMyCheckedPlaceIds() async {
    try {
      final response = await _dio.get<Object?>('/api/checkins/me');
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      final ids = data['checkedPlaceIds'] as List? ?? const [];
      return ids.map((e) => e.toString()).toSet();
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final checkinRepositoryProvider = Provider<CheckinRepository>(
  (ref) => CheckinRepository(ref.watch(dioProvider)),
);

final myCheckinPlaceIdsProvider = FutureProvider<Set<String>>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return const <String>{};
  return ref.watch(checkinRepositoryProvider).getMyCheckedPlaceIds();
});
