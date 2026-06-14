import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/discover/domain/entities/discover_filters.dart';
import 'package:unitool_app/features/discover/presentation/cubit/discover_cubit.dart';
import 'package:unitool_app/features/discover/presentation/cubit/discover_state.dart';
import 'package:unitool_app/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:unitool_app/features/favorites/presentation/cubit/favorites_state.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  static const List<String> _categoryOptions = [
    'Calculators',
    'Engineering Tools',
    'Books',
    'Laptops',
  ];
  static const List<String> _facultyOptions = [
    'Engineering',
    'Medicine',
    'Science',
    'Business',
    'Arts',
  ];
  static const List<String> _rentalPeriods = [
    'Per Hour',
    'Per Day',
    'Per Week',
    'Per Month',
    'Per Semester',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final threshold = _scrollController.position.maxScrollExtent - 500;
    if (_scrollController.position.pixels >= threshold) {
      context.read<DiscoverCubit>().loadMore();
    }
  }

  void _updateSearch(String value, DiscoverFilters currentFilters) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      context.read<DiscoverCubit>().updateFilters(
        currentFilters.copyWith(searchQuery: value),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocConsumer<DiscoverCubit, DiscoverState>(
          listener: (context, state) {
            if (state is DiscoverLoaded &&
                _searchController.text != state.filters.searchQuery) {
              _searchController.text = state.filters.searchQuery;
            }
          },
          builder: (context, state) {
            final filters = state is DiscoverLoaded
                ? state.filters
                : const DiscoverFilters();

            return RefreshIndicator(
              onRefresh: () => context.read<DiscoverCubit>().refresh(),
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _Header(totalCount: _count(state))),
                  SliverToBoxAdapter(
                    child: _SearchAndFilters(
                      controller: _searchController,
                      filters: filters,
                      categoryOptions: _categoryOptions,
                      onSearchChanged: (value) => _updateSearch(value, filters),
                      onFilterChanged: (newFilters) => context
                          .read<DiscoverCubit>()
                          .updateFilters(newFilters),
                      onOpenFilters: () => _showFilterSheet(filters),
                      onClearFilters: () {
                        _searchController.clear();
                        context.read<DiscoverCubit>().clearFilters();
                      },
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
                      child: _ErrorState(
                        message: state.message,
                        onRetry: () =>
                            context.read<DiscoverCubit>().loadInitial(),
                      ),
                    )
                  else if (state is DiscoverLoaded && state.tools.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        hasFilters: state.filters.hasActiveFilters,
                        onClear: () {
                          _searchController.clear();
                          context.read<DiscoverCubit>().clearFilters();
                        },
                      ),
                    )
                  else if (state is DiscoverLoaded) ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                      sliver: SliverGrid(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          return BlocBuilder<FavoritesCubit, FavoritesState>(
                            buildWhen: (previous, current) =>
                                current is FavoritesLoaded,
                            builder: (context, favoritesState) {
                              final favoriteIds =
                                  favoritesState is FavoritesLoaded
                                  ? favoritesState.favoriteIds
                                  : context.read<FavoritesCubit>().favoriteIds;
                              final tool = state.tools[index];
                              return _MarketplaceToolCard(
                                tool: tool,
                                isFavorite: favoriteIds.contains(tool.id),
                                onFavoriteToggle: () => context
                                    .read<FavoritesCubit>()
                                    .toggleFavorite(tool.id),
                              );
                            },
                          );
                        }, childCount: state.tools.length),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 260,
                              childAspectRatio: 0.72,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 16,
                            ),
                      ),
                    ),
                    if (state.isLoadingMore)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 120),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  int _count(DiscoverState state) {
    return state is DiscoverLoaded ? state.tools.length : 0;
  }

  Future<void> _showFilterSheet(DiscoverFilters filters) async {
    final discoverCubit = context.read<DiscoverCubit>();
    final minController = TextEditingController(
      text: filters.minPrice?.toStringAsFixed(0) ?? '',
    );
    final maxController = TextEditingController(
      text: filters.maxPrice?.toStringAsFixed(0) ?? '',
    );
    DiscoverFilters draft = filters;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Filters',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _FilterSection(
                      title: 'Faculty',
                      children: _facultyOptions
                          .map(
                            (faculty) => FilterChip(
                              label: Text(faculty),
                              selected: draft.faculty == faculty,
                              onSelected: (_) => setSheetState(() {
                                draft = draft.copyWith(
                                  faculty: draft.faculty == faculty
                                      ? null
                                      : faculty,
                                  clearFaculty: draft.faculty == faculty,
                                );
                              }),
                            ),
                          )
                          .toList(),
                    ),
                    _FilterSection(
                      title: 'Rental Period',
                      children: _rentalPeriods
                          .map(
                            (period) => FilterChip(
                              label: Text(period),
                              selected: draft.rentalPeriod == period,
                              onSelected: (_) => setSheetState(() {
                                draft = draft.copyWith(
                                  rentalPeriod: draft.rentalPeriod == period
                                      ? null
                                      : period,
                                  clearRentalPeriod:
                                      draft.rentalPeriod == period,
                                );
                              }),
                            ),
                          )
                          .toList(),
                    ),
                    _FilterSection(
                      title: 'Price Range',
                      children: [
                        ChoiceChip(
                          label: const Text('0 - 100 EGP'),
                          selected:
                              draft.minPrice == 0 && draft.maxPrice == 100,
                          onSelected: (_) => setSheetState(() {
                            draft = draft.copyWith(minPrice: 0, maxPrice: 100);
                            minController.text = '0';
                            maxController.text = '100';
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('100 - 500 EGP'),
                          selected:
                              draft.minPrice == 100 && draft.maxPrice == 500,
                          onSelected: (_) => setSheetState(() {
                            draft = draft.copyWith(
                              minPrice: 100,
                              maxPrice: 500,
                            );
                            minController.text = '100';
                            maxController.text = '500';
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('500+ EGP'),
                          selected:
                              draft.minPrice == 500 && draft.maxPrice == null,
                          onSelected: (_) => setSheetState(() {
                            draft = draft.copyWith(
                              minPrice: 500,
                              clearMaxPrice: true,
                            );
                            minController.text = '500';
                            maxController.clear();
                          }),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minController,
                            keyboardType: TextInputType.number,
                            decoration: _sheetInputDecoration('Min EGP'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: maxController,
                            keyboardType: TextInputType.number,
                            decoration: _sheetInputDecoration('Max EGP'),
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available now'),
                      value: draft.availableNow,
                      activeThumbColor: AppColors.primary,
                      onChanged: (value) => setSheetState(() {
                        draft = draft.copyWith(availableNow: value);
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
                              final min = double.tryParse(
                                minController.text.trim(),
                              );
                              final max = double.tryParse(
                                maxController.text.trim(),
                              );
                              Navigator.pop(sheetContext);
                              discoverCubit.updateFilters(
                                draft.copyWith(
                                  minPrice: min,
                                  maxPrice: max,
                                  clearMinPrice: min == null,
                                  clearMaxPrice: max == null,
                                ),
                              );
                            },
                            child: const Text('Apply'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  InputDecoration _sheetInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF5F7F8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.totalCount});

  final int totalCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Discover',
                  style: TextStyle(fontSize: 30, color: AppColors.primary, fontWeight: FontWeight.bold , fontFamily: 'Roboto'),
                ),
                SizedBox(height: 4),
                Text(
                  'Find tools to rent from students',
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Text(
              '$totalCount items',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchAndFilters extends StatelessWidget {
  const _SearchAndFilters({
    required this.controller,
    required this.filters,
    required this.categoryOptions,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onOpenFilters,
    required this.onClearFilters,
  });

  final TextEditingController controller;
  final DiscoverFilters filters;
  final List<String> categoryOptions;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<DiscoverFilters> onFilterChanged;
  final VoidCallback onOpenFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          TextField(
            controller: controller,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search Calculator, Laptop, Book...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: filters.hasActiveFilters
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: onClearFilters,
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _FilterButton(
                  active: filters.hasActiveFilters,
                  onTap: onOpenFilters,
                ),
                const SizedBox(width: 8),
                ...categoryOptions.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: filters.category == category,
                      onSelected: (_) {
                        onFilterChanged(
                          filters.copyWith(
                            category: filters.category == category
                                ? null
                                : category,
                            clearCategory: filters.category == category,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                if (filters.hasActiveFilters)
                  TextButton(
                    onPressed: onClearFilters,
                    child: const Text('Clear Filters'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(
              Icons.tune,
              size: 18,
              color: active ? Colors.white : AppColors.primary,
            ),
            const SizedBox(width: 6),
            Text(
              'Filters',
              style: TextStyle(
                color: active ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MarketplaceToolCard extends StatelessWidget {
  const _MarketplaceToolCard({
    required this.tool,
    required this.isFavorite,
    required this.onFavoriteToggle,
  });

  final ToolModel tool;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    final isUnavailable = !tool.available;
    final cardColor = isUnavailable ? const Color(0xFFE1E6E7) : Colors.white;
    final primaryTextColor = isUnavailable
        ? const Color(0xFF455154)
        : Colors.black;
    final secondaryTextColor =
        isUnavailable ? const Color(0xFF6A7578) : Colors.black54;

    return InkWell(
      onTap: () => Navigator.pushNamed(
        context,
        '/productDetails',
        arguments: {'tool': tool},
      ),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isUnavailable ? 0.1 : 0.07),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                    child: CachedNetworkImage(
                      imageUrl: tool.imageUrl,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: Colors.grey.shade100,
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.image_not_supported_outlined),
                      ),
                    ),
                  ),
                  if (isUnavailable)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: _StatusPill(available: tool.available),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      child: IconButton(
                        constraints: const BoxConstraints(
                          minHeight: 36,
                          minWidth: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: onFavoriteToggle,
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite ? Colors.red : Colors.black54,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tool.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: primaryTextColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tool.location.isEmpty ? tool.ownerFaculty : tool.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: secondaryTextColor, fontSize: 11),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${tool.price.toStringAsFixed(0)} EGP',
                          style: TextStyle(
                            color: isUnavailable
                                ? const Color(0xFF3F6668)
                                : AppColors.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Text(
                        tool.rentalPeriod,
                        style: TextStyle(
                          color: isUnavailable
                              ? const Color(0xFF6A7578)
                              : Colors.black45,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.available});

  final bool available;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: available ? Colors.green.shade600 : Colors.red.shade600,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        available ? 'Available' : 'Rented',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasFilters, required this.onClear});

  final bool hasFilters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 56,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 14),
            const Text(
              'No tools found',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters
                  ? 'Try adjusting or clearing your filters.'
                  : 'New tools will appear here when students list them.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            if (hasFilters) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onClear, child: const Text('Clear')),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.red, size: 48),
            const SizedBox(height: 14),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
