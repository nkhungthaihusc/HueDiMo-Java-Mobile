import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';

class PickedUploadFile {
  const PickedUploadFile({
    required this.bytes,
    required this.contentType,
    required this.name,
  });

  final Uint8List bytes;
  final String contentType;
  final String name;
}

class MediaRepository {
  MediaRepository(this._dio);

  final Dio _dio;

  Future<List<String>> uploadImages({
    required String folder,
    required List<XFile> files,
  }) async {
    if (files.isEmpty) return const [];
    final prepared = <PickedUploadFile>[];
    for (final file in files) {
      final bytes = await file.readAsBytes();
      final contentType = _detectContentType(file.name, file.mimeType);
      prepared.add(
        PickedUploadFile(
          bytes: bytes,
          contentType: contentType,
          name: file.name,
        ),
      );
    }
    return uploadPreparedFiles(folder: folder, files: prepared);
  }

  Future<List<String>> uploadPreparedFiles({
    required String folder,
    required List<PickedUploadFile> files,
  }) async {
    if (files.isEmpty) return const [];
    try {
      final presignResponse = await _dio.post<Object?>(
        '/api/upload/presign',
        data: {
          'folder': folder,
          'files': [
            for (final file in files)
              {
                'contentType': file.contentType,
                'size': file.bytes.length,
              },
          ],
        },
      );
      final rawList = unwrapSpringData<List<dynamic>>(presignResponse);
      if (rawList.length != files.length) {
        throw const FormatException('Số lượng URL tải ảnh không khớp.');
      }

      final uploadClient = Dio();
      final urls = <String>[];
      try {
        for (var i = 0; i < files.length; i++) {
          final item = rawList[i] as Map<String, dynamic>;
          final uploadUrl = item['uploadUrl'] as String;
          final publicUrl = item['publicUrl'] as String;
          await uploadClient.put<Object?>(
            uploadUrl,
            data: Stream.fromIterable([files[i].bytes]),
            options: Options(
              headers: {
                'Content-Type': files[i].contentType,
                'Content-Length': files[i].bytes.length,
              },
            ),
          );
          urls.add(publicUrl);
        }
      } finally {
        uploadClient.close();
      }
      return urls;
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  String _detectContentType(String fileName, String? mimeType) {
    if (mimeType != null && mimeType.startsWith('image/')) {
      return mimeType;
    }
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.heic')) return 'image/heic';
    if (lower.endsWith('.heif')) return 'image/heif';
    return 'image/jpeg';
  }
}

final mediaRepositoryProvider = Provider<MediaRepository>(
  (ref) => MediaRepository(ref.watch(dioProvider)),
);
