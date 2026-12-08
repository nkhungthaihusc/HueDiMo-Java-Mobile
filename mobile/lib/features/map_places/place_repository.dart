import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'place.dart';

final apiClientProvider = Provider<Dio>((ref) => ref.watch(dioProvider));

final placesProvider = FutureProvider<List<Place>>((ref) async {
  final cancellation = CancelToken();
  ref.onDispose(() => cancellation.cancel());
  try {
    final response = await ref
        .watch(apiClientProvider)
        .get<Object?>('/api/places', cancelToken: cancellation);
    final data = unwrapSpringData<List<dynamic>>(response);
    return [
      for (final row in data)
        if (row is Map<String, dynamic> &&
            row['id'] is String &&
            row['name'] is String)
          Place.fromJson(row),
    ].where((place) => place.hasValidPosition).toList(growable: false);
  } catch (error) {
    throw ApiException.fromDio(error);
  }
});
