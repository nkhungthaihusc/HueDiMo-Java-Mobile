import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/auth_prompt_sheet.dart';
import '../../core/widgets/state_views.dart';
import '../account/auth_provider.dart';
import '../map_places/place.dart';
import '../map_places/place_detail_screen.dart';
import '../map_places/place_repository.dart';
import 'itinerary_models.dart';
import 'itinerary_repository.dart';

class ItineraryDetailScreen extends ConsumerStatefulWidget {
  const ItineraryDetailScreen({super.key, required this.itineraryId});

  final String itineraryId;

  @override
  ConsumerState<ItineraryDetailScreen> createState() =>
      _ItineraryDetailScreenState();
}

class _ItineraryDetailScreenState
    extends ConsumerState<ItineraryDetailScreen> {
  final _commentController = TextEditingController();
  ItineraryItem? _item;
  List<ItineraryComment> _comments = const [];
  bool _loading = true;
  String? _error;
  int _selectedDay = 0;
  bool _busyAction = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(itineraryRepositoryProvider);
      final results = await Future.wait([
        repo.getById(widget.itineraryId),
        repo.getComments(widget.itineraryId),
      ]);
      if (!mounted) return;
      setState(() {
        _item = results[0] as ItineraryItem;
        _comments = results[1] as List<ItineraryComment>;
        _selectedDay = 0;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleReaction() async {
    final ok = await ensureSignedIn(
      context,
      ref,
      reason: 'Đăng nhập để thả tim cho lịch trình này.',
    );
    if (!ok || _item == null || _busyAction) return;
    setState(() => _busyAction = true);
    try {
      final res = await ref
          .read(itineraryRepositoryProvider)
          .toggleReaction(_item!.id);
      if (mounted) {
        setState(() {
          _item = _item!.copyWith(
            isLiked: res.isLiked,
            likesCount: res.likesCount,
          );
        });
      }
    } on ApiException catch (e) {
      _showMsg(e.message);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _toggleBookmark() async {
    final ok = await ensureSignedIn(
      context,
      ref,
      reason: 'Đăng nhập để lưu trữ lịch trình này.',
    );
    if (!ok || _item == null || _busyAction) return;
    setState(() => _busyAction = true);
    try {
      final res = await ref
          .read(itineraryRepositoryProvider)
          .toggleBookmark(_item!.id);
      if (mounted) {
        setState(() {
          _item = _item!.copyWith(
            isBookmarked: res.isBookmarked,
            bookmarksCount: res.bookmarksCount,
          );
        });
      }
    } on ApiException catch (e) {
      _showMsg(e.message);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _fork() async {
    final ok = await ensureSignedIn(
      context,
      ref,
      reason: 'Đăng nhập để sao chép lịch trình này về danh sách của bạn.',
    );
    if (!ok || _item == null || _busyAction) return;
    setState(() => _busyAction = true);
    try {
      await ref.read(itineraryRepositoryProvider).fork(_item!.id);
      ref.invalidate(myItinerariesProvider);
      if (mounted) {
        setState(() {
          _item = _item!.copyWith(forksCount: _item!.forksCount + 1);
        });
        _showMsg('Đã sao chép lộ trình vào danh sách của bạn!');
      }
    } on ApiException catch (e) {
      _showMsg(e.message);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _toggleVisibility(bool value) async {
    if (_item == null || _busyAction) return;
    setState(() => _busyAction = true);
    try {
      final updated = await ref
          .read(itineraryRepositoryProvider)
          .updateVisibility(_item!.id, value);
      ref.invalidate(myItinerariesProvider);
      if (mounted) {
        setState(() => _item = updated);
        _showMsg(
          value ? 'Đã chia sẻ lên cộng đồng' : 'Đã chuyển sang riêng tư',
        );
      }
    } on ApiException catch (e) {
      _showMsg(e.message);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _deleteItinerary() async {
    if (_item == null || _busyAction) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa lịch trình?'),
        content: const Text('Thao tác này sẽ xóa vĩnh viễn lịch trình này.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busyAction = true);
    try {
      await ref.read(itineraryRepositoryProvider).deleteItinerary(_item!.id);
      ref.invalidate(myItinerariesProvider);
      if (mounted) {
        _showMsg('Đã xóa lịch trình');
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      _showMsg(e.message);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _sendComment() async {
    final ok = await ensureSignedIn(
      context,
      ref,
      reason: 'Đăng nhập để gửi bình luận cho lịch trình.',
    );
    if (!ok || _item == null) return;
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    setState(() => _busyAction = true);
    try {
      final created = await ref.read(itineraryRepositoryProvider).addComment(
            id: _item!.id,
            content: text,
          );
      _commentController.clear();
      if (mounted) {
        setState(() {
          _comments = [created, ..._comments];
        });
      }
    } on ApiException catch (e) {
      _showMsg(e.message);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  void _showMsg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUser = ref.watch(authProvider).value;
    final places = ref.watch(placesProvider).value ?? const <Place>[];
    final placeMap = {for (final p in places) p.id: p};
    final money = NumberFormat.currency(
      locale: 'vi',
      symbol: '₫',
      decimalDigits: 0,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_item?.title ?? 'Chi tiết lịch trình'),
        actions: [
          if (_item != null && currentUser?.id == _item!.userId)
            IconButton(
              tooltip: 'Xóa lịch trình',
              onPressed: _busyAction ? null : _deleteItinerary,
              icon: const Icon(Icons.delete_outline, color: AppColors.errorText),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? AppErrorView(message: _error!, onRetry: _load)
                : _item == null
                    ? const AppEmptyView(
                        icon: Icons.map_outlined,
                        title: 'Không tìm thấy lịch trình',
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _item!.title,
                                    style: theme.textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tác giả: ${_item!.authorName} • ${transportLabel(_item!.transportMode)} • ${_item!.groupSize} người',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  if (_item!.summary.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(_item!.summary),
                                  ],
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      StatusBadge.neutral(
                                        'Dự kiến: ${money.format(_item!.totalEstimatedCost)}',
                                      ),
                                      StatusBadge(
                                        label: _item!.isPublic
                                            ? 'Công khai'
                                            : 'Riêng tư',
                                        foreground: _item!.isPublic
                                            ? AppColors.successText
                                            : AppColors.textSecondary,
                                        background: _item!.isPublic
                                            ? AppColors.successBg
                                            : AppColors.selectedBg,
                                      ),
                                    ],
                                  ),
                                  if (currentUser?.id == _item!.userId) ...[
                                    const SizedBox(height: 8),
                                    SwitchListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text('Chia sẻ với cộng đồng'),
                                      value: _item!.isPublic,
                                      onChanged:
                                          _busyAction ? null : _toggleVisibility,
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed:
                                            _busyAction ? null : _toggleReaction,
                                        icon: Icon(
                                          _item!.isLiked
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: _item!.isLiked
                                              ? AppColors.errorText
                                              : null,
                                        ),
                                        label: Text('${_item!.likesCount}'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed:
                                            _busyAction ? null : _toggleBookmark,
                                        icon: Icon(
                                          _item!.isBookmarked
                                              ? Icons.bookmark
                                              : Icons.bookmark_border,
                                        ),
                                        label: Text('${_item!.bookmarksCount}'),
                                      ),
                                      FilledButton.tonalIcon(
                                        onPressed: _busyAction ? null : _fork,
                                        icon: const Icon(Icons.copy_all),
                                        label: Text(
                                          'Dùng lịch này (${_item!.forksCount})',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_item!.days.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 44,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _item!.days.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (_, index) {
                                  final selected = index == _selectedDay;
                                  return ChoiceChip(
                                    label: Text('Ngày ${index + 1}'),
                                    selected: selected,
                                    onSelected: (_) =>
                                        setState(() => _selectedDay = index),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _item!.days[_selectedDay].title,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            for (var i = 0;
                                i < _item!.days[_selectedDay].places.length;
                                i++) ...[
                              Builder(
                                builder: (_) {
                                  final stop =
                                      _item!.days[_selectedDay].places[i];
                                  final place = placeMap[stop.placeId];
                                  return Card(
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: AppColors.selectedBg,
                                        foregroundColor: AppColors.primary,
                                        child: Text('${i + 1}'),
                                      ),
                                      title: Text(
                                        place?.name ??
                                            stop.placeName ??
                                            stop.placeId,
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (stop.reason != null &&
                                              stop.reason!.isNotEmpty)
                                            Text(stop.reason!),
                                          Text(
                                            stop.estimatedCost > 0
                                                ? 'Chi phí: ${money.format(stop.estimatedCost)}'
                                                : 'Miễn phí',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                      onTap: place == null
                                          ? null
                                          : () => Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      PlaceDetailScreen(
                                                    place: place,
                                                  ),
                                                ),
                                              ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                          const SizedBox(height: 20),
                          Text(
                            'Bình luận (${_comments.length})',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _commentController,
                                  decoration: const InputDecoration(
                                    hintText: 'Viết góp ý cho lịch trình...',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: _busyAction ? null : _sendComment,
                                child: const Text('Gửi'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_comments.isEmpty)
                            const Text('Chưa có bình luận nào.')
                          else
                            for (final c in _comments) ...[
                              Card(
                                child: ListTile(
                                  title: Text(c.userName),
                                  subtitle: Text(c.content),
                                  trailing: currentUser?.id == c.userId
                                      ? IconButton(
                                          tooltip: 'Xóa bình luận',
                                          icon: const Icon(Icons.delete_outline),
                                          onPressed: () async {
                                            await ref
                                                .read(
                                                  itineraryRepositoryProvider,
                                                )
                                                .deleteComment(_item!.id, c.id);
                                            if (mounted) {
                                              setState(() {
                                                _comments = _comments
                                                    .where((x) => x.id != c.id)
                                                    .toList();
                                              });
                                            }
                                          },
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                        ],
                      ),
      ),
    );
  }
}
