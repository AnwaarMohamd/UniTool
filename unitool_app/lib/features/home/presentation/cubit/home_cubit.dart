import 'package:bloc/bloc.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/data/repos/home_repository.dart';
import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final HomeRepository _repository;
  List<ToolModel> _cachedTools = [];
  String _userFaculty = "Engineering";

  HomeCubit(this._repository) : super(HomeInitial());
  List<String> getCategories() {
    final categories = _cachedTools.map((e) => e.category).toSet().toList();

    categories.sort();
    return ["All", ...categories];
  }

  /// جلب البيانات الحقيقية من الـ Supabase عبر الـ Repository
  Future<void> loadHomeContent() async {
    // التأكد أولاً إن الـ Cubit لم يُغلق
    if (isClosed) return;
    emit(HomeLoading());

    try {
      // جلب كلية اليوزر الحالي
      final faculty = await _repository.fetchUserFaculty();
      if (isClosed) return; // حماية بعد الـ await الأول
      _userFaculty = faculty;

      // جلب الأدوات من السيرفر
      final tools = await _repository.fetchHomeTools();
      if (isClosed) return; // حماية بعد الـ await الثاني
      _cachedTools = tools;

      emit(
        HomeLoaded(
          allTools: _cachedTools,
          filteredTools: _cachedTools,
          selectedCategory: "All",
          favoriteToolIds: const [],
          userFaculty: _userFaculty,
          searchQuery: "",
          categories: getCategories(),
        ),
      );
    } catch (e) {
      // حماية قبل الـ emit بتاع الخطأ
      if (isClosed) return;
      emit(HomeError(e.toString()));
    }
  }

  /// الفلترة بناءً على الـ Category والـ Search
  void updateFilters({String? category, String? searchTxt}) {
    if (state is HomeLoaded) {
      final currentState = state as HomeLoaded;

      final targetCategory = category ?? currentState.selectedCategory;
      final targetSearch = searchTxt ?? currentState.searchQuery;

      List<ToolModel> filtered = _cachedTools;

      // 1. تطبيق فلتر الفئة
      if (targetCategory != "All") {
        filtered = filtered
            .where(
              (tool) =>
                  tool.category.toLowerCase() == targetCategory.toLowerCase(),
            )
            .toList();
      }

      // 2. تطبيق فلتر البحث (شغال الآن)
      if (targetSearch.isNotEmpty) {
        filtered = filtered
            .where(
              (tool) =>
                  tool.title.toLowerCase().contains(
                    targetSearch.toLowerCase(),
                  ) ||
                  tool.description.toLowerCase().contains(
                    targetSearch.toLowerCase(),
                  ),
            )
            .toList();
      }

      emit(
        currentState.copyWith(
          filteredTools: filtered,
          selectedCategory: targetCategory,
          searchQuery: targetSearch,
        ),
      );
    }
  }

  /// تفعيل أو إلغاء المفضلة local ومستقبلاً تتربط بالـ Database
  void toggleFavorite(String toolId) {
    if (state is HomeLoaded) {
      final currentState = state as HomeLoaded;
      List<String> updatedFavorites = List.from(currentState.favoriteToolIds);

      if (updatedFavorites.contains(toolId)) {
        updatedFavorites.remove(toolId);
      } else {
        updatedFavorites.add(toolId);
      }

      emit(currentState.copyWith(favoriteToolIds: updatedFavorites));
    }
  }
}
