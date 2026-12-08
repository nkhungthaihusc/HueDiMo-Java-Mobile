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

class AiItineraryScreen extends ConsumerStatefulWidget {
  const AiItineraryScreen({super.key});

  @override
  ConsumerState<AiItineraryScreen> createState() => _AiItineraryScreenState();
}

class _AiItineraryScreenState extends ConsumerState<AiItineraryScreen> {
  final _budgetController = TextEditingController(text: '1500000');
  final _notesController = TextEditingController();
  DateTime _startDate = DateTime.now().add(const Duration(days: 1));
  DateTime _endDate = DateTime.now().add(const Duration(days: 2));
  final Set<String> _preferences = {'ancient', 'food'};
  String _transportMode = 'motorbike';
  int _groupSize = 2;

  bool _generating = false;
  bool _saving = false;
  String? _error;
  GeneratedItinerary? _generated;
  int _selectedDay = 0;

  @override
  void dispose() {
    _budgetController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _iso(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  Future<void> _pickDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );
    if (range == null) return;
    setState(() {
      _startDate = range.start;
      _endDate = range.end;
    });
  }

  Future<void> _generate() async {
    final ok = await ensureSignedIn(
      context,
      ref,
      reason: 'Đăng nhập để sử dụng AI Gemini tạo lịch trình Huế.',
    );
    if (!ok || _generating) return;

    final budget = double.tryParse(_budgetController.text.trim()) ?? 0;
    if (budget <= 0) {
      setState(() => _error = 'Ngân sách phải là số dương.');
      return;
    }
    if (_preferences.isEmpty) {
      setState(() => _error = 'Hãy chọn ít nhất một sở thích.');
      return;
    }

    setState(() {
      _generating = true;
      _error = null;
    });
    try {
      final result =
          await ref.read(itineraryRepositoryProvider).generateItinerary(
                startDate: _iso(_startDate),
                endDate: _iso(_endDate),
                budget: budget,
                preferences: _preferences.toList(),
                transportMode: _transportMode,
                groupSize: _groupSize,
                notes: _notesController.text,
              );
      if (mounted) {
        setState(() {
          _generated = result;
          _selectedDay = 0;
        });
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _saveGenerated() async {
    final gen = _generated;
    if (gen == null || _saving) return;
    setState(() => _saving = true);
    try {
      final saved = await ref.read(itineraryRepositoryProvider).saveItinerary(
            title: 'Khám phá Huế ${_iso(_startDate)}',
            startDate: _iso(_startDate),
            endDate: _iso(_endDate),
            budget: gen.budget,
            totalEstimatedCost: gen.totalEstimatedCost,
            transportMode: _transportMode,
            groupSize: _groupSize,
            preferences: _preferences.toList(),
            summary: gen.summary,
            days: gen.days,
          );
      ref.invalidate(myItinerariesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu lịch trình AI thành công!')),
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
    final places = ref.watch(placesProvider).value ?? const <Place>[];
    final placeMap = {for (final p in places) p.id: p};
    final money = NumberFormat.currency(
      locale: 'vi',
      symbol: '₫',
      decimalDigits: 0,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Tạo lịch trình bằng AI')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.date_range, color: AppColors.primary),
                title: const Text('Thời gian chuyến đi'),
                subtitle: Text('${_iso(_startDate)} → ${_iso(_endDate)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickDates,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _budgetController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Ngân sách dự kiến (VND)',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
            ),
            const SizedBox(height: 14),
            Text('Sở thích của bạn', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in categories.entries.take(7))
                  FilterChip(
                    label: Text(entry.value.label),
                    selected: _preferences.contains(entry.key),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _preferences.add(entry.key);
                        } else {
                          _preferences.remove(entry.key);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Tùy chọn thêm (phương tiện, số người, ghi chú)'),
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _transportMode,
                  decoration: const InputDecoration(labelText: 'Phương tiện'),
                  items: const [
                    DropdownMenuItem(value: 'motorbike', child: Text('Xe máy')),
                    DropdownMenuItem(value: 'car', child: Text('Ô tô / Taxi')),
                    DropdownMenuItem(value: 'bicycle', child: Text('Xe đạp')),
                    DropdownMenuItem(value: 'walking', child: Text('Đi bộ')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _transportMode = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Số người: '),
                    IconButton(
                      onPressed: _groupSize > 1
                          ? () => setState(() => _groupSize--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$_groupSize', style: theme.textTheme.titleMedium),
                    IconButton(
                      onPressed: () => setState(() => _groupSize++),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú cho AI',
                    hintText: 'Ví dụ: ưu tiên buổi sáng mát mẻ, thích quán địa phương',
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.errorBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.errorText),
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _generating ? null : _generate,
              icon: _generating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                _generating ? 'AI đang lập lộ trình...' : 'Tạo lịch trình AI',
              ),
            ),
            if (_generated != null) ...[
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gợi ý lộ trình', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Text(_generated!.summary),
                      const SizedBox(height: 10),
                      Text(
                        'Tổng chi phí dự kiến: ${money.format(_generated!.totalEstimatedCost)}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_generated!.days.isNotEmpty) ...[
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _generated!.days.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, index) => ChoiceChip(
                      label: Text('Ngày ${index + 1}'),
                      selected: index == _selectedDay,
                      onSelected: (_) => setState(() => _selectedDay = index),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _generated!.days[_selectedDay].title,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final stop in _generated!.days[_selectedDay].places) ...[
                  Card(
                    child: ListTile(
                      title: Text(placeMap[stop.placeId]?.name ?? stop.placeId),
                      subtitle: Text(stop.reason ?? ''),
                      trailing: Text(money.format(stop.estimatedCost)),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _saving ? null : _saveGenerated,
                icon: const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Đang lưu...' : 'Lưu lịch trình'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
