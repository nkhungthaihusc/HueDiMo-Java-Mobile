import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/state_views.dart';
import '../map_places/place.dart';
import '../map_places/place_detail_screen.dart';
import 'contribute_place_screen.dart';
import 'contributions_repository.dart';

class MyContributionsScreen extends ConsumerWidget {
  const MyContributionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myPlaces = ref.watch(myContributionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Địa điểm đã đóng góp'),
        actions: [
          IconButton(
            tooltip: 'Đóng góp mới',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ContributePlaceScreen()),
            ),
            icon: const Icon(Icons.add_location_alt_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: myPlaces.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorView(
            message: error.toString(),
            onRetry: () => ref.invalidate(myContributionsProvider),
          ),
          data: (places) {
            if (places.isEmpty) {
              return AppEmptyView(
                icon: Icons.add_location_alt_outlined,
                title: 'Bạn chưa đóng góp địa điểm nào',
                subtitle: 'Chia sẻ quán ngon hoặc góc check-in đẹp ở Huế.',
                action: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ContributePlaceScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Đóng góp địa điểm'),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () => ref.refresh(myContributionsProvider.future),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: places.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final place = places[index];
                  final cat = categoryFor(place.category);
                  final badge = switch (place.status) {
                    'approved' => StatusBadge.success('Đã duyệt'),
                    'rejected' => StatusBadge.error('Từ chối'),
                    _ => StatusBadge.warning('Chờ duyệt'),
                  };
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: cat.color.withValues(alpha: 0.14),
                        child: Icon(cat.icon, color: cat.color),
                      ),
                      title: Text(place.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (place.address != null) Text(place.address!),
                          const SizedBox(height: 6),
                          badge,
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PlaceDetailScreen(place: place),
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
