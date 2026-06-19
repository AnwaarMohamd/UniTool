import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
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

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({
    super.key,
    this.isEmbedded = false,
    this.initialTools = const [],
  });

  final bool isEmbedded;
  final List<ToolModel> initialTools;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DiscoverCubit>(
      create: (context) =>
          DiscoverCubit(repository: DependencyInjection.discoverRepository)
            ..loadInitial(),
      child: _DiscoverView(isEmbedded: isEmbedded),
    );
  }
}

class _DiscoverView extends StatefulWidget {
  const _DiscoverView({required this.isEmbedded});

  final bool isEmbedded;

  @override
  State<_DiscoverView> createState() => _DiscoverViewState();
}

class _DiscoverViewState extends State<_DiscoverView> {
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
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isEmbedded,
        title: const Text(
          'Discover',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24),
        ),
        elevation: 0,
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
      ),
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
                  if (widget.isEmbedded)
                    SliverToBoxAdapter(
                      child: _Header(totalCount: _count(state)),
                    ),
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

  void _showFilterSheet(DiscoverFilters currentFilters) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.7,
              maxChildSize: 0.9,
              expand: false,
              builder: (_, scrollController) => Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        children: [
                          const Text(
                            'Filter Tools',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _FilterSection(
                            title: 'Faculty',
                            children: _facultyOptions.map((f) {
                              final selected = currentFilters.faculties
                                  .contains(f);
                              return FilterChip(
                                label: Text(f),
                                selected: selected,
                                onSelected: (val) {
                                  setModalState(() {
                                    final updated = Set<String>.from(
                                      currentFilters.faculties,
                                    );
                                    val ? updated.add(f) : updated.remove(f);
                                    currentFilters = currentFilters.copyWith(
                                      faculties: updated,
                                    );
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          _FilterSection(
                            title: 'Rental Period',
                            children: _rentalPeriods.map((p) {
                              final selected = currentFilters.rentalPeriods
                                  .contains(p);
                              return FilterChip(
                                label: Text(p),
                                selected: selected,
                                onSelected: (val) {
                                  setModalState(() {
                                    final updated = Set<String>.from(
                                      currentFilters.rentalPeriods,
                                    );
                                    val ? updated.add(p) : updated.remove(p);
                                    currentFilters = currentFilters.copyWith(
                                      rentalPeriods: updated,
                                    );
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const Text(
                            'Price Range',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          RangeSlider(
                            values: RangeValues(
                              currentFilters.minPrice ?? 0,
                              currentFilters.maxPrice ?? 5000,
                            ),
                            min: 0,
                            max: 5000,
                            divisions: 50,
                            labels: RangeLabels(
                              '${currentFilters.minPrice?.round() ?? 0}',
                              '${currentFilters.maxPrice?.round() ?? 5000}',
                            ),
                            onChanged: (val) {
                              setModalState(() {
                                currentFilters = currentFilters.copyWith(
                                  minPrice: val.start,
                                  maxPrice: val.end,
                                );
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () {
                          this.context.read<DiscoverCubit>().updateFilters(
                            currentFilters,
                          );
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Apply Filters',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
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
                  style: TextStyle(
                    fontSize: 30,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                  ),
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
                      selected: filters.categories.contains(category),
                      onSelected: (_) {
                        final updated = Set<String>.from(filters.categories);
                        if (updated.contains(category)) {
                          updated.remove(category);
                        } else {
                          updated.add(category);
                        }
                        onFilterChanged(filters.copyWith(categories: updated));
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
    final secondaryTextColor = isUnavailable
        ? const Color(0xFF6A7578)
        : Colors.black54;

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
