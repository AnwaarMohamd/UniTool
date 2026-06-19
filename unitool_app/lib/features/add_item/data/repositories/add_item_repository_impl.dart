import 'dart:io';

import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/repositories/add_item_repository.dart';
import '../../../notifications/data/notification_repository.dart';
import '../datasource/add_item_remote_data_source.dart';
import '../models/add_item_model.dart';
import 'add_item_exceptions.dart';

class AddItemRepositoryImpl implements AddItemRepository {
  AddItemRepositoryImpl({
    required AddItemRemoteDataSource remoteDataSource,
    required SupabaseClient supabase,
    NotificationRepository? notificationRepository,
  }) : _remoteDataSource = remoteDataSource,
       _supabase = supabase,
       _notificationRepository =
           notificationRepository ?? NotificationRepository(supabase: supabase);

  final AddItemRemoteDataSource _remoteDataSource;
  final SupabaseClient _supabase;
  final NotificationRepository _notificationRepository;

  @override
  Future<void> createItem(AddItemModel item) async {
    _validateItem(item);

    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const AddItemAuthenticationException();
    }

    final List<String> imageUrls;
    try {
      imageUrls = await _remoteDataSource.uploadImages(
        images: item.images,
        userId: userId,
      );
    } on SocketException {
      developer.log(
        'Network error while uploading item images',
        name: 'AddItem',
      );
      throw const AddItemNetworkException();
    } on StorageException catch (error, stackTrace) {
      developer.log(
        'Supabase storage upload failed: ${error.message}',
        name: 'AddItem',
        error: error,
        stackTrace: stackTrace,
      );
      if (error.statusCode == '403' ||
          error.message.toLowerCase().contains('row-level security')) {
        throw const AddItemStoragePermissionException();
      }
      throw const AddItemStorageException();
    } catch (error, stackTrace) {
      developer.log(
        'Unexpected image upload failure',
        name: 'AddItem',
        error: error,
        stackTrace: stackTrace,
      );
      throw const AddItemStorageException();
    }

    try {
      final itemId = await _remoteDataSource.insertItem(
        item: item,
        ownerId: userId,
        imageUrls: imageUrls,
      );
      await _notificationRepository.createNotification(
        userId: userId,
        type: 'item_added',
        content: '${item.title} was added successfully.',
        actorId: userId,
        itemId: itemId,
      );
    } on SocketException {
      developer.log('Network error while inserting item', name: 'AddItem');
      throw const AddItemNetworkException();
    } on PostgrestException catch (error, stackTrace) {
      developer.log(
        'Supabase item insert failed: ${error.message}',
        name: 'AddItem',
        error: error,
        stackTrace: stackTrace,
      );
      throw const AddItemDatabaseException();
    } catch (error, stackTrace) {
      developer.log(
        'Unexpected item insert failure',
        name: 'AddItem',
        error: error,
        stackTrace: stackTrace,
      );
      throw const AddItemDatabaseException();
    }
  }

  @override
  Future<void> updateItem({
    required String itemId,
    required AddItemModel item,
  }) async {
    _validateItem(item);

    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const AddItemAuthenticationException();
    }

    final List<String> newImageUrls;
    try {
      newImageUrls = item.images.isEmpty
          ? const []
          : await _remoteDataSource.uploadImages(
              images: item.images,
              userId: userId,
            );
    } on SocketException {
      throw const AddItemNetworkException();
    } on StorageException catch (error) {
      if (error.statusCode == '403' ||
          error.message.toLowerCase().contains('row-level security')) {
        throw const AddItemStoragePermissionException();
      }
      throw const AddItemStorageException();
    }

    try {
      await _remoteDataSource.updateItem(
        itemId: itemId,
        item: item,
        ownerId: userId,
        imageUrls: newImageUrls,
      );
    } on PostgrestException {
      throw const AddItemDatabaseException();
    }
  }

  void _validateItem(AddItemModel item) {
    final title = item.title.trim();
    final description = item.description.trim();
    final category = item.category.trim();
    final condition = item.condition.trim();
    final rentalPeriod = item.rentalPeriod.trim();
    final location = item.location.trim();
    final availabilityDate = item.availabilityDate;

    if (item.images.isEmpty && item.existingImageUrls.isEmpty) {
      throw const AddItemValidationException('Add at least one image.');
    }
    if (item.images.length + item.existingImageUrls.length > 5) {
      throw const AddItemValidationException('You can upload up to 5 images.');
    }
    if (title.length < 3) {
      throw const AddItemValidationException(
        'Title must be at least 3 characters.',
      );
    }
    if (title.length > 100) {
      throw const AddItemValidationException(
        'Title cannot exceed 100 characters.',
      );
    }
    if (description.length < 20) {
      throw const AddItemValidationException(
        'Description must be at least 20 characters.',
      );
    }
    if (category.isEmpty) {
      throw const AddItemValidationException('Choose a category.');
    }
    if (condition.isEmpty) {
      throw const AddItemValidationException('Choose an item condition.');
    }
    if (item.price <= 0) {
      throw AddItemValidationException(
        item.isForRent ? 'Enter a valid rental price.' : 'Enter a valid sale price.',
      );
    }
    if (item.isForRent && item.deposit != null && item.deposit! < 0) {
      throw const AddItemValidationException('Deposit cannot be negative.');
    }
    if (item.isForRent && rentalPeriod.isEmpty) {
      throw const AddItemValidationException('Choose a rental period.');
    }
    if (availabilityDate == null) {
      throw const AddItemValidationException('Choose an availability date.');
    }

    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final selectedOnly = DateTime(
      availabilityDate.year,
      availabilityDate.month,
      availabilityDate.day,
    );
    if (selectedOnly.isBefore(todayOnly)) {
      throw const AddItemValidationException(
        'Availability date cannot be before today.',
      );
    }
    if (location.length < 3) {
      throw const AddItemValidationException(
        'Location must be at least 3 characters.',
      );
    }
  }
}
