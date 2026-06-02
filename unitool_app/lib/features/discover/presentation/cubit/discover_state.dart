import 'package:unitool_app/features/discover/domain/entities/discover_filters.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

abstract class DiscoverState {
  const DiscoverState();
}

class DiscoverInitial extends DiscoverState {
  const DiscoverInitial();
}

class DiscoverLoading extends DiscoverState {
  const DiscoverLoading();
}

class DiscoverLoaded extends DiscoverState {
  const DiscoverLoaded({
    required this.tools,
    required this.filters,
    required this.hasMore,
    this.isLoadingMore = false,
  });

  final List<ToolModel> tools;
  final DiscoverFilters filters;
  final bool hasMore;
  final bool isLoadingMore;

  DiscoverLoaded copyWith({
    List<ToolModel>? tools,
    DiscoverFilters? filters,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return DiscoverLoaded(
      tools: tools ?? this.tools,
      filters: filters ?? this.filters,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class DiscoverError extends DiscoverState {
  const DiscoverError(this.message);

  final String message;
}
