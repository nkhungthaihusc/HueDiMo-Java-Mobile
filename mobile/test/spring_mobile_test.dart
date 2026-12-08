import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/features/account/account_models.dart';
import 'package:mobile/features/account/auth_provider.dart';
import 'package:mobile/features/admin/admin_repository.dart';
import 'package:mobile/features/checkins/checkin_repository.dart';
import 'package:mobile/features/itinerary/itinerary_models.dart';
import 'package:mobile/features/itinerary/itinerary_repository.dart';
import 'package:mobile/features/map_places/hue_wards.dart';
import 'package:mobile/features/map_places/place.dart';
import 'package:mobile/features/map_places/place_detail_screen.dart';
import 'package:mobile/features/map_places/place_repository.dart';
import 'package:mobile/features/reviews/review_repository.dart';
import 'package:mobile/features/weather/weather_repository.dart';
import 'package:mobile/main.dart';

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(this._user);

  final AuthUser? _user;

  @override
  Future<AuthUser?> build() async => _user;
}

void main() {
  test('parses Spring Boot camelCase Place, RainfallReport, and ItineraryItem', () {
    final place = Place.fromJson({
      'id': 'dai-noi',
      'name': 'Đại Nội Huế',
      'category': 'ancient',
      'lat': 16.469,
      'lng': 107.577,
      'openingHours': '07:00 - 17:30',
      'imageUrl': 'https://example.com/dainoi.jpg',
      'bestTimeToVisit': 'Buổi sáng',
      'status': 'approved',
    });
    expect(place.hours, '07:00 - 17:30');
    expect(place.imageUrl, 'https://example.com/dainoi.jpg');
    expect(place.bestTimeToVisit, 'Buổi sáng');
    expect(place.status, 'approved');

    final weather = RainfallReport.fromJson({
      'source': 'fallback',
      'updatedAt': '2026-12-07T03:00:00Z',
      'summary': {
        'totalStations': 10,
        'rainingStations': 2,
        'avgRainDepth': 12.5,
        'floodRiskLevel': 'medium',
        'floodRiskLabel': 'Lưu ý mưa vừa',
        'maxRainStation': {'name': 'Kim Long', 'sumDepth': 35.0},
      },
      'stations': [
        {
          'sumDepth': 35.0,
          'level': 'Mưa vừa',
          'color': '#f59e0b',
          'station': {
            'name': 'Kim Long',
            'address': 'Huế',
            'area': {'name': 'TP Huế'},
          },
        },
      ],
    });
    expect(weather.isFallback, isTrue);
    expect(weather.hasWarning, isTrue);
    expect(weather.stations.single.name, 'Kim Long');

    final itinerary = ItineraryItem.fromJson({
      'id': 'it-1',
      'userId': 'u-1',
      'title': 'Huế 2 ngày',
      'daysCount': 2,
      'totalEstimatedCost': 800000,
      'transportMode': 'motorbike',
      'isPublic': true,
      'days': [
        {
          'date': '2026-12-08',
          'title': 'Ngày 1',
          'places': [
            {'placeId': 'dai-noi', 'reason': 'Sáng sớm', 'estimatedCost': 200000},
          ],
        },
      ],
    });
    expect(itinerary.days.single.places.single.placeId, 'dai-noi');
    expect(itinerary.isPublic, isTrue);

    final stats = AdminDashboardData.fromJson({
      'overview': {
        'totalPlaces': 42,
        'pendingPlaces': 3,
        'totalUsers': 10,
        'totalReviews': 5,
        'avgRating': 4.6,
        'totalItineraries': 8,
        'publicItineraries': 4,
        'totalItineraryComments': 12,
      },
      'categoryDistribution': [
        {'category': 'ancient', 'count': 6},
      ],
      'recentPlaces': [],
    });
    expect(stats.overview.pendingPlaces, 3);
    expect(stats.categoryDistribution.single.count, 6);
  });

  testWidgets('switches between 3 tabs and shows Admin entry only for admin users',
      (tester) async {
    final adminUser = const AuthUser(
      id: 'u-admin',
      email: 'admin@huedimo.vn',
      name: 'Quản trị Huế',
      role: 'admin',
      points: 300,
      checkinCount: 3,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
          authProvider.overrideWith(() => _FakeAuthNotifier(adminUser)),
          placesProvider.overrideWith((ref) async => []),
          hueWardsProvider.overrideWith((ref) async => []),
          rainfallProvider.overrideWith(
            (ref) async => const RainfallReport(
              source: 'fallback',
              updatedAt: '',
              totalStations: 1,
              rainingStations: 0,
              avgRainDepth: 0,
              floodRiskLevel: 'low',
              floodRiskLabel: 'Ổn định',
              maxStationName: 'Huế',
              maxStationDepth: 0,
              stations: [],
            ),
          ),
          myItinerariesProvider.overrideWith((ref) async => []),
        ],
        child: const HueDiMoApp(showTiles: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bản đồ'), findsOneWidget);
    expect(find.text('Lịch trình'), findsOneWidget);
    expect(find.text('Tài khoản'), findsOneWidget);

    await tester.tap(find.text('Lịch trình'));
    await tester.pumpAndSettle();
    expect(find.text('Tạo bằng AI'), findsOneWidget);
    expect(find.text('Tự xếp'), findsOneWidget);

    await tester.tap(find.text('Tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('Quản trị Huế'), findsOneWidget);
    expect(find.text('Quản trị hệ thống (Admin)'), findsOneWidget);
  });

  testWidgets('PlaceDetailScreen renders reviews and check-in state',
      (tester) async {
    final place = Place.fromJson({
      'id': 'dai-noi',
      'name': 'Đại Nội Huế',
      'category': 'ancient',
      'lat': 16.47023,
      'lng': 107.57725,
      'address': 'Đường 23/8, TP Huế',
      'openingHours': '07:00 - 17:30',
      'price': 200000,
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
          authProvider.overrideWith(() => _FakeAuthNotifier(null)),
          myCheckinPlaceIdsProvider.overrideWith((ref) async => <String>{}),
          placeReviewsProvider('dai-noi').overrideWith(
            (ref) async => [
              const PlaceReview(
                id: 'rev-1',
                placeId: 'dai-noi',
                userId: 'u-1',
                authorName: 'Minh Anh',
                rating: 5,
                comment: 'Rất đẹp và trang nghiêm',
                images: [],
              ),
            ],
          ),
        ],
        child: MaterialApp(home: PlaceDetailScreen(place: place)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đại Nội Huế'), findsWidgets);
    expect(find.text('Minh Anh'), findsOneWidget);
    expect(find.text('Rất đẹp và trang nghiêm'), findsOneWidget);
    expect(find.text('Check-in (+100đ)'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsOneWidget);
  });
}
