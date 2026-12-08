import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';
import 'account_repository.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboard = ref.watch(leaderboardProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Bảng xếp hạng du khách')),
      body: SafeArea(
        child: leaderboard.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorView(
            message: error.toString(),
            onRetry: () => ref.invalidate(leaderboardProvider),
          ),
          data: (users) {
            if (users.isEmpty) {
              return const AppEmptyView(
                icon: Icons.emoji_events_outlined,
                title: 'Chưa có dữ liệu xếp hạng',
                subtitle: 'Hãy check-in địa điểm ở Huế để ghi danh bảng vàng!',
              );
            }
            return RefreshIndicator(
              onRefresh: () => ref.refresh(leaderboardProvider.future),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: users.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final user = users[index];
                  final rank = user.rank > 0 ? user.rank : index + 1;
                  final isTop3 = rank <= 3;
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: isTop3
                            ? AppColors.primary
                            : AppColors.selectedBg,
                        foregroundColor:
                            isTop3 ? Colors.white : AppColors.primary,
                        child: Text(
                          '#$rank',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      title: Text(
                        user.name,
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text('${user.checkinCount} lượt check-in'),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.selectedBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${user.points} điểm',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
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
