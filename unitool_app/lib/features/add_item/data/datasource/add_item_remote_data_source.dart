import 'dart:io';

import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/add_item_model.dart';

abstract class AddItemRemoteDataSource {
  Future<List<String>> uploadImages({
    required List<File> images,
    required String userId,
  });

  Future<String> insertItem({
    required AddItemModel item,
    required String ownerId,
    required List<String> imageUrls,
  });

  Future<void> updateItem({
    required String itemId,
    required AddItemModel item,
    required String ownerId,
    required List<String> imageUrls,
  });
}

class AddItemRemoteDataSourceImpl implements AddItemRemoteDataSource {
  AddItemRemoteDataSourceImpl({required SupabaseClient supabase})
    : _supabase = supabase;

  final SupabaseClient _supabase;

  @override
  Future<List<String>> uploadImages({
    required List<File> images,
    required String userId,
  }) async {
    final storage = _supabase.storage.from('item-images');
    final imageUrls = <String>[];

    for (final image in images) {
      final fileName = _sanitizeFileName(
        image.path.split(RegExp(r'[\\/]')).last,
      );
      final timestamp = DateTime.now().microsecondsSinceEpoch;
      final path = 'items/$userId/${timestamp}_$fileName';

      developer.log('Uploading item image to $path', name: 'AddItem');
      await storage.upload(
        path,
        image,
        fileOptions: FileOptions(
          upsert: false,
          contentType: _contentTypeFor(fileName),
        ),
      );

      imageUrls.add(storage.getPublicUrl(path));
    }

    return imageUrls;
  }

  @override
  Future<String> insertItem({
    required AddItemModel item,
    required String ownerId,
    required List<String> imageUrls,
  }) async {
    developer.log('Inserting item for owner $ownerId', name: 'AddItem');
    final response = await _supabase
        .from('items')
        .insert(item.toSupabaseJson(ownerId, imageUrls))
        .select('id')
        .single();
    return response['id'].toString();
  }

  @override
  Future<void> updateItem({
    required String itemId,
    required AddItemModel item,
    required String ownerId,
    required List<String> imageUrls,
  }) async {
    developer.log('Updating item $itemId for owner $ownerId', name: 'AddItem');
    await _supabase
        .from('items')
        .update(
          item.toSupabaseJson(ownerId, imageUrls, includeAvailability: false),
        )
        .eq('id', itemId)
        .eq('owner_id', ownerId);
  }

  String _sanitizeFileName(String fileName) {
    final sanitized = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return sanitized.isEmpty ? 'item_image.jpg' : sanitized;
  }

  String _contentTypeFor(String fileName) {
    final lowerName = fileName.toLowerCase();
    if (lowerName.endsWith('.png')) return 'image/png';
    if (lowerName.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
