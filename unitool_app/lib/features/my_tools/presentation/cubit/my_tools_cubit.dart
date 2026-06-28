import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/my_tools/data/my_tools_repository.dart';

abstract class MyToolsState {}

class MyToolsInitial extends MyToolsState {}

class MyToolsLoading extends MyToolsState {}

class MyToolsLoaded extends MyToolsState {
  MyToolsLoaded(this.tools);

  final List<ToolModel> tools;
}

class MyToolsError extends MyToolsState {
  MyToolsError(this.message);

  final String message;
}

class MyToolsActionSuccess extends MyToolsState {
  MyToolsActionSuccess(this.message, this.tools);

  final String message;
  final List<ToolModel> tools;
}

class MyToolsCubit extends Cubit<MyToolsState> {
  MyToolsCubit(this._repository) : super(MyToolsInitial()) {
    _watchMyTools();
  }

  final MyToolsRepository _repository;
  StreamSubscription<List<Map<String, dynamic>>>? _itemsSubscription;

  /// Static callback invoked after an item is created/updated so the
  /// currently active MyToolsCubit can re-fetch the list automatically.
  static void Function()? onItemChanged;

  void _watchMyTools() {
    _itemsSubscription = Supabase.instance.client
        .from('items')
        .stream(primaryKey: ['id'])
        .listen((_) {
          final currentState = state;
          if (currentState is MyToolsLoaded ||
              currentState is MyToolsActionSuccess) {
            loadTools();
          }
        });
  }

  Future<void> loadTools() async {
    if (isClosed) return;
    emit(MyToolsLoading());
    try {
      final tools = await _repository.fetchMyTools();
      if (isClosed) return;
      emit(MyToolsLoaded(tools));
    } catch (error) {
      if (isClosed) return;
      emit(MyToolsError(error.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> toggleAvailability(ToolModel tool) async {
    try {
      await _repository.updateAvailability(
        itemId: tool.id,
        available: !tool.available,
      );
      await loadTools();
    } catch (error) {
      if (isClosed) return;
      emit(MyToolsError(error.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> deleteTool(String itemId) async {
    try {
      await _repository.deleteTool(itemId);
      final tools = await _repository.fetchMyTools();
      if (isClosed) return;
      emit(MyToolsActionSuccess('Tool deleted successfully.', tools));
    } catch (error) {
      if (isClosed) return;
      emit(MyToolsError(error.toString().replaceFirst('Exception: ', '')));
    }
  }

  @override
  Future<void> close() {
    _itemsSubscription?.cancel();
    return super.close();
  }
}
