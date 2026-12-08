import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../map_places/hue_boundary.dart';
import '../map_places/place.dart';
import '../media/media_repository.dart';
import 'contributions_repository.dart';

class ContributePlaceScreen extends ConsumerStatefulWidget {
  const ContributePlaceScreen({
    super.key,
    this.initialPoint,
    this.showTiles = true,
  });

  final LatLng? initialPoint;
  final bool showTiles;

  @override
  ConsumerState<ContributePlaceScreen> createState() =>
      _ContributePlaceScreenState();
}

class _ContributePlaceScreenState extends ConsumerState<ContributePlaceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _priceController = TextEditingController();
  final _hoursController = TextEditingController();
  final _descController = TextEditingController();

  late LatLng _selectedPoint;
  String _category = 'food';
  final List<XFile> _pickedImages = [];
  bool _submitting = false;
  bool _resolvingAddress = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedPoint = widget.initialPoint ?? const LatLng(16.4637, 107.5907);
    _lookupAddress(_selectedPoint);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    _hoursController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _lookupAddress(LatLng point) async {
    setState(() => _resolvingAddress = true);
    try {
      final address = await ref
          .read(contributionsRepositoryProvider)
          .reverseGeocode(point.latitude, point.longitude);
      if (mounted && address.isNotEmpty) {
        _addressController.text = address;
      }
    } catch (_) {
      // Keep user editable address if reverse geocode fails.
    } finally {
      if (mounted) setState(() => _resolvingAddress = false);
    }
  }

  Future<void> _useCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showMessage('Hãy bật dịch vụ vị trí GPS.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        _showMessage('Chưa có quyền vị trí.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 12),
        ),
      );
      final point = LatLng(pos.latitude, pos.longitude);
      if (!isInHue(point)) {
        _showMessage('Vị trí hiện tại nằm ngoài phạm vi thành phố Huế.');
        return;
      }
      if (mounted) {
        setState(() => _selectedPoint = point);
        await _lookupAddress(point);
      }
    } catch (_) {
      _showMessage('Không lấy được vị trí hiện tại.');
    }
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
            .uploadImages(folder: 'places', files: _pickedImages);
      }
      final parsedPrice = int.tryParse(_priceController.text.trim());
      await ref.read(contributionsRepositoryProvider).contributePlace(
            name: _nameController.text,
            category: _category,
            lat: _selectedPoint.latitude,
            lng: _selectedPoint.longitude,
            address: _addressController.text,
            price: parsedPrice,
            openingHours: _hoursController.text,
            description: _descController.text,
            images: imageUrls,
          );
      ref.invalidate(myContributionsProvider);
      if (mounted) {
        _showMessage('Đã gửi đề xuất địa điểm! Đang chờ quản trị viên duyệt.');
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đóng góp địa điểm mới')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Chạm trên bản đồ để chọn tọa độ chính xác',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 190,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: _selectedPoint,
                        initialZoom: 14,
                        onTap: (_, point) {
                          setState(() => _selectedPoint = point);
                          _lookupAddress(point);
                        },
                      ),
                      children: [
                        if (widget.showTiles)
                          TileLayer(
                            urlTemplate: const String.fromEnvironment(
                              'MAP_TILE_URL',
                              defaultValue:
                                  'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                            ),
                            userAgentPackageName: 'vn.hungthaisoft.huedimo',
                          ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _selectedPoint,
                              width: 44,
                              height: 44,
                              child: const Icon(
                                Icons.location_pin,
                                color: AppColors.primary,
                                size: 40,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tọa độ: ${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _useCurrentLocation,
                      icon: const Icon(Icons.my_location, size: 18),
                      label: const Text('Vị trí hiện tại'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_error != null) ...[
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
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Tên địa điểm *'),
                  validator: (value) {
                    if ((value?.trim() ?? '').isEmpty) {
                      return 'Tên địa điểm không được để trống';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Danh mục *'),
                  items: [
                    for (final entry in categories.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  decoration: InputDecoration(
                    labelText: 'Địa chỉ *',
                    suffixIcon: _resolvingAddress
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                  ),
                  validator: (value) {
                    if ((value?.trim() ?? '').isEmpty) {
                      return 'Địa chỉ không được để trống';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Giá tham khảo (VND)',
                          hintText: '0 nếu miễn phí',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _hoursController,
                        decoration: const InputDecoration(
                          labelText: 'Giờ mở cửa',
                          hintText: '07:00 - 21:00',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả & gợi ý trải nghiệm',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _submitting ? null : _pickImages,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    _pickedImages.isEmpty
                        ? 'Chọn ảnh minh họa (tối đa 5)'
                        : 'Đã chọn ${_pickedImages.length} ảnh',
                  ),
                ),
                const SizedBox(height: 20),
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
                      : const Text('Gửi đề xuất địa điểm'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
