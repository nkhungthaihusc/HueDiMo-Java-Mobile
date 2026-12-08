import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/auth_prompt_sheet.dart';
import '../map_places/place.dart';
import '../map_places/place_repository.dart';
import 'itinerary_detail_screen.dart';
import 'itinerary_models.dart';
import 'itinerary_repository.dart';

class ManualItineraryScreen extends ConsumerStatefulWidget {
  const ManualItineraryScreen({super.key});

  @override
  ConsumerState<ManualItineraryScreen> createState() =>
      _ManualItineraryScreenState();
}

class _ManualItineraryScreenState extends ConsumerState<ManualItineraryScreen> {
  final _titleController =
      TextEditingController(text: 'Chuyến đi Huế tự túc');
  DateTime _startDate = DateTime.now().add(const Duration(days: 1));
  final List<List<Place>> _dayPlaces = [[]];
  int _activeDay = 0;
  String _transportMode = 'motorbike';
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _addPlaceToCurrentDay() async {
    final places = ref.read(placesProvider).value ?? const <Place>[];
    if (places.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Danh mục địa điểm chưa sẵn sàng.')),
      );
      return;
    }

    final picked = await showModalBottomSheet<Place>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PlacePickerSheet(places: places),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dayPlaces[_activeDay].add(picked);
    });
  }

  Future<void> _save() async {
    final ok = await ensureSignedIn(
      context,
      ref,
      reason: 'Đăng nhập để lưu lịch trình tự xếp của bạn.',
    );
    if (!ok || !mounted || _saving) return;

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tiêu đề lịch trình.')),
      );
      return;
    }

    final hasAnyPlace = _dayPlaces.any((d) => d.isNotEmpty);
    if (!hasAnyPlace) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hãy thêm ít nhất một địa điểm.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final fmt = DateFormat('yyyy-MM-dd');
      final days = <ItineraryDay>[];
      double totalCost = 0;
      for (var i = 0; i < _dayPlaces.length; i++) {
        final date = fmt.format(_startDate.add(Duration(days: i)));
        final stops = [
          for (final place in _dayPlaces[i])
            ItineraryStop(
              placeId: place.id,
              placeName: place.name,
              estimatedCost: place.price ?? 0,
            ),
        ];
        totalCost += stops.fold(0.0, (acc, s) => acc + s.estimatedCost);
        days.add(
          ItineraryDay(
            date: date,
            title: 'Ngày ${i + 1} khám phá Huế',
            places: stops,
          ),
        );
      }

      final endDate = _startDate.add(Duration(days: _dayPlaces.length - 1));
      final saved = await ref.read(itineraryRepositoryProvider).saveItinerary(
            title: title,
            startDate: fmt.format(_startDate),
            endDate: fmt.format(endDate),
            budget: totalCost > 0 ? totalCost : 500000,
            totalEstimatedCost: totalCost,
            transportMode: _transportMode,
            groupSize: 1,
            preferences: const [],
            summary: 'Lộ trình tự xếp gồm ${_dayPlaces.length} ngày tại Huế.',
            days: days,
          );
      ref.invalidate(myItinerariesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu lịch trình tự xếp!')),
        );
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ItineraryDetailScreen(itineraryId: saved.id),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalCost = _dayPlaces
        .expand((d) => d)
        .fold<double>(0, (sum, p) => sum + (p.price ?? 0));
    final money = NumberFormat.currency(
      locale: 'vi',
      symbol: '₫',
      decimalDigits: 0,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Tự xếp lịch trình')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Tiêu đề chuyến đi'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => _startDate = picked);
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(DateFormat('dd/MM/yyyy').format(_startDate)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _transportMode,
                    decoration: const InputDecoration(labelText: 'Phương tiện'),
                    items: const [
                      DropdownMenuItem(value: 'motorbike', child: Text('Xe máy')),
                      DropdownMenuItem(value: 'car', child: Text('Ô tô')),
                      DropdownMenuItem(value: 'bicycle', child: Text('Xe đạp')),
                      DropdownMenuItem(value: 'walking', child: Text('Đi bộ')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _transportMode = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < _dayPlaces.length; i++) ...[
                    ChoiceChip(
                      label: Text('Ngày ${i + 1} (${_dayPlaces[i].length})'),
                      selected: _activeDay == i,
                      onSelected: (_) => setState(() => _activeDay = i),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (_dayPlaces.length < 7)
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('Thêm ngày'),
                      onPressed: () => setState(() {
                        _dayPlaces.add([]);
                        _activeDay = _dayPlaces.length - 1;
                      }),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Điểm dừng Ngày ${_activeDay + 1}',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: _addPlaceToCurrentDay,
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Thêm địa điểm'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_dayPlaces[_activeDay].isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Chạm "Thêm địa điểm" để chọn điểm dừng cho ngày này.'),
                ),
              )
            else
              for (var idx = 0; idx < _dayPlaces[_activeDay].length; idx++) ...[
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.selectedBg,
                      foregroundColor: AppColors.primary,
                      child: Text('${idx + 1}'),
                    ),
                    title: Text(_dayPlaces[_activeDay][idx].name),
                    subtitle: Text(
                      (_dayPlaces[_activeDay][idx].price ?? 0) > 0
                          ? money.format(_dayPlaces[_activeDay][idx].price)
                          : 'Miễn phí',
                    ),
                    trailing: IconButton(
                      tooltip: 'Xóa điểm dừng',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(
                        () => _dayPlaces[_activeDay].removeAt(idx),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 12),
            Text(
              'Tổng chi phí vé ước tính: ${money.format(totalCost)}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Đang lưu...' : 'Lưu lịch trình'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlacePickerSheet extends StatefulWidget {
  const _PlacePickerSheet({required this.places});

  final List<Place> places;

  @override
  State<_PlacePickerSheet> createState() => _PlacePickerSheetState();
}

class _PlacePickerSheetState extends State<_PlacePickerSheet> {
  final _search = TextEditingController();
  String? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = foldVietnamese(_search.text);
    final filtered = widget.places.where((p) {
      final matchesCat = _category == null || p.category == _category;
      final matchesText =
          query.isEmpty || foldVietnamese(p.name).contains(query);
      return matchesCat && matchesText;
    }).toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Tìm địa điểm ở Huế...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  FilterChip(
                    label: const Text('Tất cả'),
                    selected: _category == null,
                    onSelected: (_) => setState(() => _category = null),
                  ),
                  const SizedBox(width: 8),
                  for (final entry in categories.entries) ...[
                    FilterChip(
                      label: Text(entry.value.label),
                      selected: _category == entry.key,
                      onSelected: (_) => setState(() => _category = entry.key),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (_, index) {
                  final place = filtered[index];
                  final cat = categoryFor(place.category);
                  return ListTile(
                    leading: Icon(cat.icon, color: cat.color),
                    title: Text(place.name),
                    subtitle: place.address != null ? Text(place.address!) : null,
                    onTap: () => Navigator.of(context).pop(place),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
