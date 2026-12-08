import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';
import '../account/auth_provider.dart';
import '../account/login_screen.dart';
import 'ai_itinerary_screen.dart';
import 'community_itineraries_screen.dart';
import 'itinerary_detail_screen.dart';
import 'itinerary_models.dart';
import 'itinerary_repository.dart';
import 'manual_itinerary_screen.dart';

class ItineraryTabScreen extends ConsumerWidget {
  const ItineraryTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authProvider).value;
    final myItineraries = ref.watch(myItinerariesProvider);
    final money = NumberFormat.currency(
      locale: 'vi',
      symbol: '₫',
      decimalDigits: 0,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Lịch trình Huế')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            if (user != null) {
              ref.invalidate(myItinerariesProvider);
              await ref.read(myItinerariesProvider.future);
            }
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AiItineraryScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Tạo bằng AI'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ManualItineraryScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.edit_calendar_outlined),
                      label: const Text('Tự xếp'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.selectedBg,
                    child: Icon(Icons.public, color: AppColors.primary),
                  ),
                  title: const Text('Khám phá lịch trình cộng đồng'),
                  subtitle: const Text(
                    'Tham khảo, thả tim và sao chép lộ trình từ du khách khác',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CommunityItinerariesScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Lịch trình đã lưu', style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              if (user == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Đăng nhập để lưu và đồng bộ lịch trình cá nhân của bạn.',
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(
                                reason:
                                    'Đăng nhập để xem và lưu lịch trình du lịch Huế.',
                              ),
                            ),
                          ),
                          child: const Text('Đăng nhập'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                myItineraries.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => AppErrorView(
                    message: err.toString(),
                    onRetry: () => ref.invalidate(myItinerariesProvider),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return const AppEmptyView(
                        icon: Icons.event_note_outlined,
                        title: 'Chưa có lịch trình nào',
                        subtitle:
                            'Hãy thử Tạo bằng AI hoặc Tự xếp ở phía trên nhé.',
                      );
                    }
                    return Column(
                      children: [
                        for (final item in items) ...[
                          Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(14),
                              title: Text(item.title),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.daysCount} ngày • ${transportLabel(item.transportMode)} • ${money.format(item.totalEstimatedCost)}',
                                  ),
                                  const SizedBox(height: 6),
                                  item.isPublic
                                      ? StatusBadge.success('Công khai')
                                      : StatusBadge.neutral('Riêng tư'),
                                ],
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ItineraryDetailScreen(
                                    itineraryId: item.id,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
