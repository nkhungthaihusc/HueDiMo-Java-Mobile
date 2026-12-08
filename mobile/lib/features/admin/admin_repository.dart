import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../map_places/place.dart';

class AdminStatsOverview {
  const AdminStatsOverview({
    required this.totalPlaces,
    required this.pendingPlaces,
    required this.totalUsers,
    required this.totalReviews,
    required this.avgRating,
    required this.totalItineraries,
    required this.publicItineraries,
    required this.totalItineraryComments,
  });

  factory AdminStatsOverview.fromJson(Map<String, dynamic> json) {
    return AdminStatsOverview(
      totalPlaces: (json['totalPlaces'] as num?)?.toInt() ?? 0,
      pendingPlaces: (json['pendingPlaces'] as num?)?.toInt() ?? 0,
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      totalReviews: (json['totalReviews'] as num?)?.toInt() ?? 0,
      avgRating: (json['avgRating'] as num?)?.toDouble() ?? 0,
      totalItineraries: (json['totalItineraries'] as num?)?.toInt() ?? 0,
      publicItineraries: (json['publicItineraries'] as num?)?.toInt() ?? 0,
      totalItineraryComments:
          (json['totalItineraryComments'] as num?)?.toInt() ?? 0,
    );
  }

  final int totalPlaces;
  final int pendingPlaces;
  final int totalUsers;
  final int totalReviews;
  final double avgRating;
  final int totalItineraries;
  final int publicItineraries;
  final int totalItineraryComments;
}

class AdminDashboardData {
  const AdminDashboardData({
    required this.overview,
    required this.categoryDistribution,
    required this.recentPlaces,
  });

  factory AdminDashboardData.fromJson(Map<String, dynamic> json) {
    final overview = AdminStatsOverview.fromJson(
      json['overview'] as Map<String, dynamic>? ?? const {},
    );
    final rawCategories = json['categoryDistribution'] as List? ?? const [];
    final rawRecent = json['recentPlaces'] as List? ?? const [];
    return AdminDashboardData(
      overview: overview,
      categoryDistribution: [
        for (final row in rawCategories)
          if (row is Map<String, dynamic>)
            (
              category: (row['category'] ?? '').toString(),
              count: (row['count'] as num?)?.toInt() ?? 0,
            ),
      ],
      recentPlaces: [
        for (final row in rawRecent)
          if (row is Map<String, dynamic>) Place.fromJson(row),
      ],
    );
  }

  final AdminStatsOverview overview;
  final List<({String category, int count})> categoryDistribution;
  final List<Place> recentPlaces;
}

class AdminUserAccount {
  const AdminUserAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.points,
    required this.checkinCount,
  });

  factory AdminUserAccount.fromJson(Map<String, dynamic> json) {
    return AdminUserAccount(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      status: (json['status'] ?? 'active').toString(),
      points: (json['points'] as num?)?.toInt() ?? 0,
      checkinCount:
          (json['checkin_count'] ?? json['checkinCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String name;
  final String email;
  final String role;
  final String status;
  final int points;
  final int checkinCount;
}

class AdminRepository {
  AdminRepository(this._dio);

  final Dio _dio;

  Future<AdminDashboardData> getStats() async {
    try {
      final response = await _dio.get<Object?>('/api/admin/stats');
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return AdminDashboardData.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<({List<Place> items, int page, int totalPages})> getPlaces({
    int page = 1,
    int limit = 20,
    String q = '',
    String status = 'all',
  }) async {
    try {
      final response = await _dio.get<Object?>(
        '/api/admin/places',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (q.trim().isNotEmpty) 'q': q.trim(),
          'status': status,
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      final rawItems = data['items'] as List? ?? const [];
      final pagination =
          data['pagination'] as Map<String, dynamic>? ?? const {};
      return (
        items: [
          for (final row in rawItems)
            if (row is Map<String, dynamic>) Place.fromJson(row),
        ],
        page: (pagination['page'] as num?)?.toInt() ?? 1,
        totalPages: (pagination['totalPages'] as num?)?.toInt() ?? 1,
      );
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<Place> updatePlaceStatus(String id, String status) async {
    try {
      final response = await _dio.patch<Object?>(
        '/api/admin/places/$id/status',
        data: {'status': status},
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return Place.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<({List<AdminUserAccount> items, int page, int totalPages})> getUsers({
    int page = 1,
    int limit = 20,
    String q = '',
    String role = '',
  }) async {
    try {
      final response = await _dio.get<Object?>(
        '/api/admin/users',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (q.trim().isNotEmpty) 'q': q.trim(),
          if (role.isNotEmpty) 'role': role,
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      final rawItems = data['items'] as List? ?? const [];
      final pagination =
          data['pagination'] as Map<String, dynamic>? ?? const {};
      return (
        items: [
          for (final row in rawItems)
            if (row is Map<String, dynamic>) AdminUserAccount.fromJson(row),
        ],
        page: (pagination['page'] as num?)?.toInt() ?? 1,
        totalPages: (pagination['totalPages'] as num?)?.toInt() ?? 1,
      );
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<AdminUserAccount> updateUserRole(String id, String role) async {
    try {
      final response = await _dio.patch<Object?>(
        '/api/admin/users/$id/role',
        data: {'role': role},
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return AdminUserAccount.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<AdminUserAccount> updateUserStatus(String id, String status) async {
    try {
      final response = await _dio.patch<Object?>(
        '/api/admin/users/$id/status',
        data: {'status': status},
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return AdminUserAccount.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(dioProvider)),
);
