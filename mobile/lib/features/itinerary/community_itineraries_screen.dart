import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';
import 'itinerary_detail_screen.dart';
import 'itinerary_models.dart';
import 'itinerary_repository.dart';

class CommunityItinerariesScreen extends ConsumerStatefulWidget {
  const CommunityItinerariesScreen({super.key});

  @override
  ConsumerState<CommunityItinerariesScreen> createState() =>
      _CommunityItinerariesScreenState();
}

class _CommunityItinerariesScreenState
    extends ConsumerState<CommunityItinerariesScreen> {
  final _searchController = TextEditingController();
  String? _transport;
  String _sort = 'newest';
  int _page = 1;
  bool _loading = true;
  String? _error;
  CommunityItineraryPage? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
      _page = page;
    });
    try {
      final res = await ref.read(itineraryRepositoryProvider).getCommunity(
            search: _searchController.text,
            transportMode: _transport,
            sort: _sort,
            page: page,
          );
      if (mounted) setState(() => _result = res);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(
      locale: 'vi',
      symbol: '₫',
      decimalDigits: 0,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Lịch trình cộng đồng')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(page: 1),
                decoration: InputDecoration(
                  hintText: 'Tìm lịch trình ở Huế...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'Tìm',
                    onPressed: () => _load(page: 1),
                    icon: const Icon(Icons.arrow_forward),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  FilterChip(
                    label: const Text('Mới nhất'),
                    selected: _sort == 'newest',
                    onSelected: (_) {
                      _sort = 'newest';
                      _load(page: 1);
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Yêu thích'),
                    selected: _sort == 'likes',
                    onSelected: (_) {
                      _sort = 'likes';
                      _load(page: 1);
                    },
                  ),
                  const SizedBox(width: 8),
                  for (final entry in const {
                    'motorbike': 'Xe máy',
                    'car': 'Ô tô',
                    'walking': 'Đi bộ',
                  }.entries) ...[
                    FilterChip(
                      label: Text(entry.value),
                      selected: _transport == entry.key,
                      onSelected: (selected) {
                        _transport = selected ? entry.key : null;
                        _load(page: 1);
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? AppErrorView(
                          message: _error!,
                          onRetry: () => _load(page: _page),
                        )
                      : (_result == null || _result!.items.isEmpty)
                          ? const AppEmptyView(
                              icon: Icons.explore_outlined,
                              title: 'Chưa có lịch trình phù hợp',
                              subtitle: 'Thử bỏ bớt bộ lọc hoặc tự tạo một lộ trình mới.',
                            )
                          : RefreshIndicator(
                              onRefresh: () => _load(page: _page),
                              child: ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _result!.items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final item = _result!.items[index];
                                  return Card(
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.all(14),
                                      title: Text(item.title),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: 4),
                                          Text(
                                            '${item.authorName} • ${item.daysCount} ngày • ${transportLabel(item.transportMode)}',
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.favorite,
                                                size: 14,
                                                color: AppColors.errorText,
                                              ),
                                              const SizedBox(width: 4),
                                              Text('${item.likesCount}'),
                                              const SizedBox(width: 12),
                                              const Icon(
                                                Icons.comment_outlined,
                                                size: 14,
                                              ),
                                              const SizedBox(width: 4),
                                              Text('${item.commentsCount}'),
                                              const Spacer(),
                                              Text(
                                                money.format(
                                                  item.totalEstimatedCost,
                                                ),
                                                style: const TextStyle(
                                                  color: AppColors.primary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ItineraryDetailScreen(
                                            itineraryId: item.id,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
            if (_result != null && _result!.totalPages > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    OutlinedButton(
                      onPressed:
                          _page > 1 ? () => _load(page: _page - 1) : null,
                      child: const Text('Trang trước'),
                    ),
                    Text('Trang $_page / ${_result!.totalPages}'),
                    OutlinedButton(
                      onPressed: _page < _result!.totalPages
                          ? () => _load(page: _page + 1)
                          : null,
                      child: const Text('Trang sau'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
