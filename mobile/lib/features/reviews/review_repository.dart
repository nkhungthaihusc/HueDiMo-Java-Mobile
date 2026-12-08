import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';

class PlaceReview {
  const PlaceReview({
    required this.id,
    required this.placeId,
    required this.userId,
    required this.authorName,
    required this.rating,
    required this.comment,
    required this.images,
    this.createdAt,
  });

  factory PlaceReview.fromJson(Map<String, dynamic> json) {
    return PlaceReview(
      id: (json['id'] ?? '').toString(),
      placeId: (json['placeId'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      authorName: (json['authorName'] ?? 'Du khách').toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: (json['comment'] ?? '').toString(),
      images: [
        for (final item in (json['images'] as List? ?? const []))
          if (item is String && item.trim().isNotEmpty) item.trim(),
      ],
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  final String id;
  final String placeId;
  final String userId;
  final String authorName;
  final int rating;
  final String comment;
  final List<String> images;
  final DateTime? createdAt;
}

class ReviewRepository {
  ReviewRepository(this._dio);

  final Dio _dio;

  Future<List<PlaceReview>> getReviews(String placeId) async {
    try {
      final response =
          await _dio.get<Object?>('/api/places/$placeId/reviews');
      final list = unwrapSpringData<List<dynamic>>(response);
      return [
        for (final row in list)
          if (row is Map<String, dynamic>) PlaceReview.fromJson(row),
      ];
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<PlaceReview> createReview({
    required String placeId,
    required int rating,
    required String comment,
    List<String> images = const [],
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/places/$placeId/reviews',
        data: {
          'rating': rating,
          'comment': comment.trim(),
          if (images.isNotEmpty) 'images': images,
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return PlaceReview.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => ReviewRepository(ref.watch(dioProvider)),
);

final placeReviewsProvider = FutureProvider.family<List<PlaceReview>, String>(
  (ref, placeId) => ref.watch(reviewRepositoryProvider).getReviews(placeId),
);
