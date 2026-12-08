import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/auth_prompt_sheet.dart';
import '../../core/widgets/state_views.dart';
import '../account/auth_provider.dart';
import '../checkins/checkin_repository.dart';
import '../media/media_repository.dart';
import '../reviews/review_repository.dart';
import 'place.dart';
import 'place_detail.dart';

class PlaceDetailScreen extends ConsumerStatefulWidget {
  const PlaceDetailScreen({
    super.key,
    required this.place,
    this.userLocation,
  });

  final Place place;
  final LatLng? userLocation;

  @override
  ConsumerState<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends ConsumerState<PlaceDetailScreen> {
  bool _checkingIn = false;

  Future<void> _handleCheckin() async {
    final ok = await ensureSignedIn(
      context,
      ref,
      reason: 'Đăng nhập để check-in tại ${widget.place.name} và nhận +100 điểm.',
    );
    if (!ok || !mounted) return;

    setState(() => _checkingIn = true);
    try {
      double? lat = widget.userLocation?.latitude;
      double? lng = widget.userLocation?.longitude;

      if (lat == null || lng == null) {
        if (!await Geolocator.isLocationServiceEnabled()) {
          _showMessage('Hãy bật dịch vụ vị trí GPS để check-in tại địa điểm.');
          return;
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission != LocationPermission.always &&
            permission != LocationPermission.whileInUse) {
          _showMessage('Bạn cần cấp quyền vị trí để hệ thống xác nhận bán kính check-in.');
          return;
        }
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            timeLimit: Duration(seconds: 12),
          ),
        );
        lat = pos.latitude;
        lng = pos.longitude;
      }

      final result = await ref.read(checkinRepositoryProvider).checkin(
            placeId: widget.place.id,
            userLat: lat,
            userLng: lng,
          );
      ref.read(authProvider.notifier).updateGamification(
            points: result.totalPoints,
            checkinCount: result.totalCheckins,
          );
      ref.invalidate(myCheckinPlaceIdsProvider);
      if (mounted) {
        _showMessage(
          '${result.message} (+${result.pointsEarned} điểm • Tổng ${result.totalPoints}đ)',
        );
      }
    } on ApiException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Không thể xác định vị trí hoặc check-in lúc này.');
    } finally {
      if (mounted) setState(() => _checkingIn = false);
    }
  }

  Future<void> _openWriteReview() async {
    final ok = await ensureSignedIn(
      context,
      ref,
      reason: 'Đăng nhập để viết đánh giá và chia sẻ hình ảnh về ${widget.place.name}.',
    );
    if (!ok || !mounted) return;

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _WriteReviewSheet(place: widget.place),
    );
    if (created == true) {
      ref.invalidate(placeReviewsProvider(widget.place.id));
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final category = categoryFor(place.category);
    final theme = Theme.of(context);
    final reviewsAsync = ref.watch(placeReviewsProvider(place.id));
    final checkedIdsAsync = ref.watch(myCheckinPlaceIdsProvider);
    final isCheckedIn =
        checkedIdsAsync.value?.contains(place.id) ?? false;
    final gallery = place.galleryImages;

    return Scaffold(
      appBar: AppBar(title: Text(place.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            if (gallery.isNotEmpty) ...[
              SizedBox(
                height: 200,
                child: PageView.builder(
                  itemCount: gallery.length,
                  itemBuilder: (_, index) => Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: HueNetworkImage(
                      url: gallery[index],
                      height: 200,
                      borderRadius: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge(
                  label: category.label,
                  foreground: category.color,
                  background: category.color.withValues(alpha: 0.12),
                  icon: category.icon,
                ),
                if (place.rating != null && place.rating! > 0)
                  StatusBadge.warning(
                    '${place.rating!.toStringAsFixed(1)} / 5',
                    icon: Icons.star,
                  ),
                if (isCheckedIn)
                  StatusBadge.success(
                    'Đã check-in',
                    icon: Icons.verified,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(place.name, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (place.address != null)
                      _InfoRow(
                        icon: Icons.location_on_outlined,
                        text: place.address!,
                      ),
                    if (place.hours != null)
                      _InfoRow(
                        icon: Icons.schedule,
                        text: 'Giờ mở cửa: ${place.hours!}',
                      ),
                    if (place.bestTimeToVisit != null)
                      _InfoRow(
                        icon: Icons.wb_sunny_outlined,
                        text: 'Thời điểm đẹp: ${place.bestTimeToVisit!}',
                      ),
                    if (place.price != null)
                      _InfoRow(
                        icon: Icons.confirmation_number_outlined,
                        text: place.price == 0
                            ? 'Miễn phí vé vào cửa'
                            : 'Giá tham khảo: ${NumberFormat.currency(locale: 'vi', symbol: '₫', decimalDigits: 0).format(place.price)}',
                      ),
                  ],
                ),
              ),
            ),
            if (place.description != null) ...[
              const SizedBox(height: 16),
              Text('Giới thiệu', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(place.description!, style: theme.textTheme.bodyMedium),
            ],
            if (place.highlights.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Điểm nổi bật', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              for (final item in place.highlights)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(item)),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Đánh giá cộng đồng',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                TextButton.icon(
                  onPressed: _openWriteReview,
                  icon: const Icon(Icons.rate_review_outlined),
                  label: const Text('Viết đánh giá'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            reviewsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(placeReviewsProvider(place.id)),
              ),
              data: (reviews) {
                if (reviews.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Chưa có đánh giá nào. Hãy là người đầu tiên chia sẻ cảm nhận!',
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final review in reviews) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      review.authorName,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        size: 16,
                                        color: Color(0xFFD97706),
                                      ),
                                      const SizedBox(width: 4),
                                      Text('${review.rating}/5'),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(review.comment),
                              if (review.images.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 84,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: review.images.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(width: 8),
                                    itemBuilder: (_, idx) => HueNetworkImage(
                                      url: review.images[idx],
                                      width: 84,
                                      height: 84,
                                      borderRadius: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ],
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
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _checkingIn ? null : _handleCheckin,
                  icon: _checkingIn
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          isCheckedIn ? Icons.verified : Icons.pin_drop_outlined,
                        ),
                  label: Text(
                    isCheckedIn ? 'Check-in lại' : 'Check-in (+100đ)',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      openDirections(context, place, widget.userLocation),
                  icon: const Icon(Icons.directions),
                  label: const Text('Chỉ đường'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _WriteReviewSheet extends ConsumerStatefulWidget {
  const _WriteReviewSheet({required this.place});

  final Place place;

  @override
  ConsumerState<_WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends ConsumerState<_WriteReviewSheet> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  final List<XFile> _pickedImages = [];
  int _rating = 5;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(maxWidth: 1600, imageQuality: 82);
    if (files.isEmpty || !mounted) return;
    setState(() {
      _pickedImages
        ..clear()
        ..addAll(files.take(5));
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      List<String> imageUrls = const [];
      if (_pickedImages.isNotEmpty) {
        imageUrls = await ref
            .read(mediaRepositoryProvider)
            .uploadImages(folder: 'reviews', files: _pickedImages);
      }
      await ref.read(reviewRepositoryProvider).createReview(
            placeId: widget.place.id,
            rating: _rating,
            comment: _commentController.text,
            images: imageUrls,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã gửi đánh giá thành công!')),
        );
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Đánh giá ${widget.place.name}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Số sao: '),
                    for (var star = 1; star <= 5; star++)
                      IconButton(
                        tooltip: '$star sao',
                        onPressed: () => setState(() => _rating = star),
                        icon: Icon(
                          star <= _rating ? Icons.star : Icons.star_border,
                          color: const Color(0xFFD97706),
                        ),
                      ),
                  ],
                ),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.errorText),
                  ),
                  const SizedBox(height: 8),
                ],
                TextFormField(
                  controller: _commentController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Nhận xét của bạn',
                    hintText: 'Không gian, trải nghiệm, giá vé...',
                  ),
                  validator: (value) {
                    if ((value?.trim() ?? '').isEmpty) {
                      return 'Vui lòng nhập nhận xét';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _submitting ? null : _pickImages,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(
                        _pickedImages.isEmpty
                            ? 'Thêm ảnh (tối đa 5)'
                            : 'Đã chọn ${_pickedImages.length} ảnh',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Gửi đánh giá'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
