import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../account/auth_provider.dart';
import 'itinerary_models.dart';

class ItineraryRepository {
  ItineraryRepository(this._dio);

  final Dio _dio;

  Future<GeneratedItinerary> generateItinerary({
    required String startDate,
    required String endDate,
    required double budget,
    required List<String> preferences,
    String transportMode = 'motorbike',
    int groupSize = 1,
    String? notes,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/itineraries/generate',
        data: {
          'startDate': startDate,
          'endDate': endDate,
          'budget': budget,
          'preferences': preferences,
          'transportMode': transportMode,
          'groupSize': groupSize,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return GeneratedItinerary.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ItineraryItem> saveItinerary({
    String? id,
    required String title,
    required String startDate,
    required String endDate,
    required double budget,
    required double totalEstimatedCost,
    required String transportMode,
    required int groupSize,
    required List<String> preferences,
    required String summary,
    required List<ItineraryDay> days,
    bool isPublic = false,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/itineraries/save',
        data: {
          'id': ?id,
          'title': title.trim(),
          'startDate': startDate,
          'endDate': endDate,
          'budget': budget,
          'totalEstimatedCost': totalEstimatedCost,
          'transportMode': transportMode,
          'groupSize': groupSize,
          'preferences': preferences,
          'summary': summary,
          'days': [for (final day in days) day.toJson()],
          'isPublic': isPublic,
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return ItineraryItem.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<ItineraryItem>> getMyItineraries() async {
    try {
      final response = await _dio.get<Object?>('/api/itineraries/my');
      final list = unwrapSpringData<List<dynamic>>(response);
      return [
        for (final row in list)
          if (row is Map<String, dynamic>) ItineraryItem.fromJson(row),
      ];
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<CommunityItineraryPage> getCommunity({
    String search = '',
    String? transportMode,
    String sort = 'newest',
    int page = 1,
    int limit = 12,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        '/api/itineraries/community',
        queryParameters: {
          if (search.trim().isNotEmpty) 'search': search.trim(),
          if (transportMode != null && transportMode.isNotEmpty)
            'transportMode': transportMode,
          'sort': sort,
          'page': page,
          'limit': limit,
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return CommunityItineraryPage.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ItineraryItem> getById(String id) async {
    try {
      final response = await _dio.get<Object?>('/api/itineraries/$id');
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return ItineraryItem.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ItineraryItem> updateVisibility(String id, bool isPublic) async {
    try {
      final response = await _dio.patch<Object?>(
        '/api/itineraries/$id/visibility',
        data: {'isPublic': isPublic},
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return ItineraryItem.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ItineraryItem> fork(String id) async {
    try {
      final response = await _dio.post<Object?>('/api/itineraries/$id/fork');
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return ItineraryItem.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> deleteItinerary(String id) async {
    try {
      final response = await _dio.delete<Object?>('/api/itineraries/$id');
      unwrapSpringData<Object?>(response);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<({bool isLiked, int likesCount})> toggleReaction(String id) async {
    try {
      final response =
          await _dio.post<Object?>('/api/itineraries/$id/reaction');
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return (
        isLiked: data['isLiked'] == true,
        likesCount: (data['likesCount'] as num?)?.toInt() ?? 0,
      );
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<({bool isBookmarked, int bookmarksCount})> toggleBookmark(
    String id,
  ) async {
    try {
      final response =
          await _dio.post<Object?>('/api/itineraries/$id/bookmark');
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return (
        isBookmarked: data['isBookmarked'] == true,
        bookmarksCount: (data['bookmarksCount'] as num?)?.toInt() ?? 0,
      );
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<ItineraryComment>> getComments(String id) async {
    try {
      final response =
          await _dio.get<Object?>('/api/itineraries/$id/comments');
      final list = unwrapSpringData<List<dynamic>>(response);
      return [
        for (final row in list)
          if (row is Map<String, dynamic>) ItineraryComment.fromJson(row),
      ];
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ItineraryComment> addComment({
    required String id,
    required String content,
    int? rating,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/itineraries/$id/comments',
        data: {
          'content': content.trim(),
          'rating': ?rating,
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return ItineraryComment.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> deleteComment(String itineraryId, String commentId) async {
    try {
      final response = await _dio.delete<Object?>(
        '/api/itineraries/$itineraryId/comments/$commentId',
      );
      unwrapSpringData<Object?>(response);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final itineraryRepositoryProvider = Provider<ItineraryRepository>(
  (ref) => ItineraryRepository(ref.watch(dioProvider)),
);

final myItinerariesProvider = FutureProvider<List<ItineraryItem>>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return const [];
  return ref.watch(itineraryRepositoryProvider).getMyItineraries();
});
