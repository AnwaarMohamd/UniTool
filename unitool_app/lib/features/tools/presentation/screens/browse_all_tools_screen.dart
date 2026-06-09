import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/di/dependency_injection.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/discover/domain/entities/discover_filters.dart';
import 'package:unitool_app/features/discover/presentation/cubit/discover_cubit.dart';
import 'package:unitool_app/features/discover/presentation/cubit/discover_state.dart';
import 'package:unitool_app/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:unitool_app/features/favorites/presentation/cubit/favorites_state.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/presentation/widgets/tool_card.dart';

class BrowseAllToolsScreen extends StatelessWidget {
  const BrowseAllToolsScreen({super.key, this.tools = const []});

  final List<ToolModel> tools;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DiscoverCubit(
        repository: DependencyInjection.discoverRepository,
      )..loadInitial(),
      child: const _BrowseAllContent(),
    );
  }
}

class _BrowseAllContent extends StatefulWidget {
  const _BrowseAllContent();

  @override
  State<_BrowseAllContent> createState() => _BrowseAllContentState();
}

class _BrowseAllContentState extends State<_BrowseAllContent> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  static const _colleges = [
    'Engineering',
    'Pharmacy',
    'Science',
    'Arts',
    'Medicine',
    'Business',
  ];
  static const _categories = [
    'Tools',
    'Electronics',
    'Books',
    'Supplies',
    'Calculators',
    'Engineering Tools',
    'Laptops',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final threshold = _scrollController.position.maxScrollExtent - 500;
    if (_scrollController.position.pixels >= threshold) {
      context.read<DiscoverCubit>().loadMore();
    }
  }

  void _updateSearch(String value, DiscoverFilters filters) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
      context.read<DiscoverCubit>().updateFilters(
            filters.copyWith(searchQuery: value),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Browse All',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: BlocBuilder<DiscoverCubit, DiscoverState>(
        builder: (context, state) {
          final filters =
              state is DiscoverLoaded ? state.filters : const DiscoverFilters();
          final count = state is DiscoverLoaded ? state.tools.length : 0;
          if (_searchController.text != filters.searchQuery) {
            _searchController.text = filters.searchQuery;
          }

          return RefreshIndicator(
            onRefresh: () => context.read<DiscoverCubit>().refresh(),
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          onChanged: (value) => _updateSearch(value, filters),
                          decoration: InputDecoration(
                            hintText: 'Search tools, books, supplies...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              icon: Icon(
                                Icons.tune,
                                color: filters.hasActiveFilters
                                    ? AppColors.primary
                                    : Colors.black54,
                              ),
                              onPressed: () => _showFilterSheet(filters),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              '$count listings',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const Spacer(),
                            if (filters.hasActiveFilters)
                              TextButton(
                                onPressed: () {
                                  _searchController.clear();
                                  context.read<DiscoverCubit>().clearFilters();
                                },
                                child: const Text('Clear'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (state is DiscoverLoading || state is DiscoverInitial)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state is DiscoverError)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(state.message, textAlign: TextAlign.center),
                      ),
                    ),
                  )
                else if (state is DiscoverLoaded && state.tools.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: Text('No listings match your filters.')),
                  )
                else if (state is DiscoverLoaded) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    sliver: BlocBuilder<FavoritesCubit, FavoritesState>(
                      builder: (context, favoritesState) {
                        final favoriteIds = favoritesState is FavoritesLoaded
                            ? favoritesState.favoriteIds
                            : context.read<FavoritesCubit>().favoriteIds;
                        return SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final tool = state.tools[index];
                              return ToolCard(
                                tool: tool,
                                isFavorite: favoriteIds.contains(tool.id),
                                onFavoriteToggle: () => context
                                    .read<FavoritesCubit>()
                                    .toggleFavorite(tool.id),
                              );
                            },
                            childCount: state.tools.length,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.72,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 16,
                          ),
                        );
                      },
                    ),
                  ),
                  if (state.isLoadingMore)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 100),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showFilterSheet(DiscoverFilters filters) async {
    final discoverCubit = context.read<DiscoverCubit>();
    final minPrice = TextEditingController(
      text: filters.minPrice?.toStringAsFixed(0) ?? '',
    );
    final maxPrice = TextEditingController(
      text: filters.maxPrice?.toStringAsFixed(0) ?? '',
    );
    final minDuration = TextEditingController(
      text: filters.minRentalDuration?.toString() ?? '',
    );
    final maxDuration = TextEditingController(
      text: filters.maxRentalDuration?.toString() ?? '',
    );
    var draft = filters;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Filters',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 18),
                  _NumberRange(
                    title: 'Price',
                    first: minPrice,
                    second: maxPrice,
                    firstLabel: 'Min price',
                    secondLabel: 'Max price',
                  ),
                  _NumberRange(
                    title: 'Rental Duration',
                    first: minDuration,
                    second: maxDuration,
                    firstLabel: 'Minimum days',
                    secondLabel: 'Maximum days',
                  ),
                  _ChoiceGroup(
                    title: 'College',
                    options: _colleges,
                    selected: draft.faculty,
                    onSelected: (value) => setSheetState(() {
                      draft = draft.copyWith(
                        faculty: draft.faculty == value ? null : value,
                        clearFaculty: draft.faculty == value,
                      );
                    }),
                  ),
                  _ChoiceGroup(
                    title: 'Category',
                    options: _categories,
                    selected: draft.category,
                    onSelected: (value) => setSheetState(() {
                      draft = draft.copyWith(
                        category: draft.category == value ? null : value,
                        clearCategory: draft.category == value,
                      );
                    }),
                  ),
                  _ChoiceGroup(
                    title: 'Listing Type',
                    options: const ['Rent', 'Sale'],
                    selected: draft.listingType == null
                        ? null
                        : draft.listingType == 'rent'
                            ? 'Rent'
                            : 'Sale',
                    onSelected: (value) => setSheetState(() {
                      final normalized = value == 'Sale' ? 'sale' : 'rent';
                      draft = draft.copyWith(
                        listingType:
                            draft.listingType == normalized ? null : normalized,
                        clearListingType: draft.listingType == normalized,
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _searchController.clear();
                            discoverCubit.clearFilters();
                          },
                          child: const Text('Clear'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            discoverCubit.updateFilters(
                                  draft.copyWith(
                                    minPrice:
                                        double.tryParse(minPrice.text.trim()),
                                    maxPrice:
                                        double.tryParse(maxPrice.text.trim()),
                                    minRentalDuration:
                                        int.tryParse(minDuration.text.trim()),
                                    maxRentalDuration:
                                        int.tryParse(maxDuration.text.trim()),
                                    clearMinPrice:
                                        minPrice.text.trim().isEmpty,
                                    clearMaxPrice:
                                        maxPrice.text.trim().isEmpty,
                                    clearMinRentalDuration:
                                        minDuration.text.trim().isEmpty,
                                    clearMaxRentalDuration:
                                        maxDuration.text.trim().isEmpty,
                                  ),
                                );
                          },
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _NumberRange extends StatelessWidget {
  const _NumberRange({
    required this.title,
    required this.first,
    required this.second,
    required this.firstLabel,
    required this.secondLabel,
  });

  final String title;
  final TextEditingController first;
  final TextEditingController second;
  final String firstLabel;
  final String secondLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _SheetField(controller: first, label: firstLabel)),
              const SizedBox(width: 12),
              Expanded(child: _SheetField(controller: second, label: secondLabel)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: const Color(0xFFF5F7F8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _ChoiceGroup extends StatelessWidget {
  const _ChoiceGroup({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options
                .map(
                  (option) => FilterChip(
                    label: Text(option),
                    selected: selected == option,
                    onSelected: (_) => onSelected(option),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
