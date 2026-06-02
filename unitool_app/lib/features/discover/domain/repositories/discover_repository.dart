import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

import '../entities/discover_filters.dart';

abstract class DiscoverRepository {
  Future<List<ToolModel>> fetchTools({
    required DiscoverFilters filters,
    required int page,
    required int pageSize,
  });
}
