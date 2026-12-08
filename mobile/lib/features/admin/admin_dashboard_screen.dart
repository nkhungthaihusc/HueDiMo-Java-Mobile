import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';
import '../map_places/place.dart';
import '../map_places/place_repository.dart';
import 'admin_repository.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản trị Spring Boot'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Tổng quan'),
            Tab(text: 'Địa điểm'),
            Tab(text: 'Người dùng'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: const [
            _AdminStatsTab(),
            _AdminPlacesTab(),
            _AdminUsersTab(),
          ],
        ),
      ),
    );
  }
}

class _AdminStatsTab extends ConsumerStatefulWidget {
  const _AdminStatsTab();

  @override
  ConsumerState<_AdminStatsTab> createState() => _AdminStatsTabState();
}

class _AdminStatsTabState extends ConsumerState<_AdminStatsTab> {
  AdminDashboardData? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(adminRepositoryProvider).getStats();
      if (mounted) setState(() => _data = data);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return AppErrorView(message: _error!, onRetry: _load);
    final data = _data;
    if (data == null) return const SizedBox.shrink();
    final o = data.overview;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              _StatCard(label: 'Tổng địa điểm', value: '${o.totalPlaces}'),
              _StatCard(
                label: 'Chờ duyệt',
                value: '${o.pendingPlaces}',
                highlight: o.pendingPlaces > 0,
              ),
              _StatCard(label: 'Người dùng', value: '${o.totalUsers}'),
              _StatCard(
                label: 'Lịch trình',
                value: '${o.totalItineraries} (${o.publicItineraries} public)',
              ),
              _StatCard(
                label: 'Đánh giá',
                value: '${o.totalReviews} (★ ${o.avgRating})',
              ),
              _StatCard(
                label: 'Bình luận lịch trình',
                value: '${o.totalItineraryComments}',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Phân bố theo danh mục',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final row in data.categoryDistribution)
                  ListTile(
                    dense: true,
                    title: Text(categoryFor(row.category).label),
                    trailing: Text(
                      '${row.count}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: highlight ? AppColors.warningBg : AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: highlight
                        ? AppColors.warningText
                        : AppColors.primary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminPlacesTab extends ConsumerStatefulWidget {
  const _AdminPlacesTab();

  @override
  ConsumerState<_AdminPlacesTab> createState() => _AdminPlacesTabState();
}

class _AdminPlacesTabState extends ConsumerState<_AdminPlacesTab> {
  final _searchController = TextEditingController();
  String _status = 'pending';
  List<Place> _items = const [];
  bool _loading = true;
  String? _error;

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(adminRepositoryProvider).getPlaces(
            q: _searchController.text,
            status: _status,
          );
      if (mounted) setState(() => _items = res.items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setStatus(Place place, String newStatus) async {
    try {
      await ref
          .read(adminRepositoryProvider)
          .updatePlaceStatus(place.id, newStatus);
      ref.invalidate(placesProvider);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã cập nhật ${place.name} → $newStatus')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Tìm địa điểm...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: _load,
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
              for (final entry in const {
                'pending': 'Chờ duyệt',
                'approved': 'Đã duyệt',
                'rejected': 'Từ chối',
                'all': 'Tất cả',
              }.entries) ...[
                FilterChip(
                  label: Text(entry.value),
                  selected: _status == entry.key,
                  onSelected: (_) {
                    _status = entry.key;
                    _load();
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
                  ? AppErrorView(message: _error!, onRetry: _load)
                  : _items.isEmpty
                      ? const AppEmptyView(
                          icon: Icons.fact_check_outlined,
                          title: 'Không có địa điểm nào',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, index) {
                              final place = _items[index];
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        place.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      if (place.address != null) ...[
                                        const SizedBox(height: 4),
                                        Text(place.address!),
                                      ],
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          if (place.status != 'approved')
                                            FilledButton(
                                              onPressed: () =>
                                                  _setStatus(place, 'approved'),
                                              child: const Text('Duyệt'),
                                            ),
                                          if (place.status != 'rejected')
                                            OutlinedButton(
                                              onPressed: () =>
                                                  _setStatus(place, 'rejected'),
                                              child: const Text('Từ chối'),
                                            ),
                                          if (place.status != 'pending')
                                            TextButton(
                                              onPressed: () =>
                                                  _setStatus(place, 'pending'),
                                              child: const Text('Chờ duyệt'),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

class _AdminUsersTab extends ConsumerStatefulWidget {
  const _AdminUsersTab();

  @override
  ConsumerState<_AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<_AdminUsersTab> {
  final _searchController = TextEditingController();
  List<AdminUserAccount> _users = const [];
  bool _loading = true;
  String? _error;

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref
          .read(adminRepositoryProvider)
          .getUsers(q: _searchController.text);
      if (mounted) setState(() => _users = res.items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleRole(AdminUserAccount user) async {
    final next = user.role == 'admin' ? 'user' : 'admin';
    try {
      await ref.read(adminRepositoryProvider).updateUserRole(user.id, next);
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _toggleStatus(AdminUserAccount user) async {
    final next = user.status == 'banned' ? 'active' : 'banned';
    try {
      await ref.read(adminRepositoryProvider).updateUserStatus(user.id, next);
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Tìm theo tên hoặc email...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: _load,
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? AppErrorView(message: _error!, onRetry: _load)
                  : _users.isEmpty
                      ? const AppEmptyView(
                          icon: Icons.group_outlined,
                          title: 'Không tìm thấy tài khoản',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _users.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, index) {
                              final user = _users[index];
                              final isBanned = user.status == 'banned';
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              user.name,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium,
                                            ),
                                          ),
                                          StatusBadge(
                                            label: user.role.toUpperCase(),
                                            foreground: user.role == 'admin'
                                                ? AppColors.primary
                                                : AppColors.textSecondary,
                                            background: AppColors.selectedBg,
                                          ),
                                          const SizedBox(width: 6),
                                          isBanned
                                              ? StatusBadge.error('Đã khóa')
                                              : StatusBadge.success('Hoạt động'),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(user.email),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${user.points} điểm • ${user.checkinCount} check-in',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          OutlinedButton(
                                            onPressed: () => _toggleRole(user),
                                            child: Text(
                                              user.role == 'admin'
                                                  ? 'Hạ xuống User'
                                                  : 'Cấp quyền Admin',
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                _toggleStatus(user),
                                            child: Text(
                                              isBanned
                                                  ? 'Mở khóa'
                                                  : 'Khóa tài khoản',
                                              style: TextStyle(
                                                color: isBanned
                                                    ? AppColors.successText
                                                    : AppColors.errorText,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}
