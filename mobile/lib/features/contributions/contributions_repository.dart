import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../map_places/place.dart';

class ContributionsRepository {
  ContributionsRepository(this._dio);

  final Dio _dio;

  Future<String> reverseGeocode(double lat, double lng) async {
    try {
      final response = await _dio.get<Object?>(
        '/api/reverse-geocode',
        queryParameters: {'lat': lat, 'lng': lng},
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return (data['address'] ?? data['fullAddress'] ?? '').toString();
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<Place> contributePlace({
    required String name,
    required String category,
    required double lat,
    required double lng,
    required String address,
    int? price,
    String? openingHours,
    String? description,
    List<String> images = const [],
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/places',
        data: {
          'name': name.trim(),
          'category': category,
          'lat': lat,
          'lng': lng,
          'address': address.trim(),
          'price': ?price,
          if (openingHours != null && openingHours.trim().isNotEmpty)
            'openingHours': openingHours.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          if (images.isNotEmpty) 'images': images,
          if (images.isNotEmpty) 'imageUrl': images.first,
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return Place.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<Place>> getMyPlaces() async {
    try {
      final response = await _dio.get<Object?>('/api/places/my');
      final list = unwrapSpringData<List<dynamic>>(response);
      return [
        for (final row in list)
          if (row is Map<String, dynamic>) Place.fromJson(row),
      ];
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final contributionsRepositoryProvider = Provider<ContributionsRepository>(
  (ref) => ContributionsRepository(ref.watch(dioProvider)),
);

final myContributionsProvider = FutureProvider<List<Place>>((ref) {
  return ref.watch(contributionsRepositoryProvider).getMyPlaces();
});
