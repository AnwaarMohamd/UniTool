import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:animate_do/animate_do.dart';
import 'package:remixicon/remixicon.dart';
import 'package:shimmer/shimmer.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/share_hub/presentation/cubit/share_hub_cubit.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_request.dart';
import 'need_details_screen.dart';
import 'create_request_screen.dart';
import 'package:unitool_app/features/notifications/data/notification_repository.dart';

class ShareHubFeedScreen extends StatefulWidget {
  const ShareHubFeedScreen({super.key});

  @override
  State<ShareHubFeedScreen> createState() => _ShareHubFeedScreenState();
}

class _ShareHubFeedScreenState extends State<ShareHubFeedScreen> {
  final NotificationRepository _notificationRepository =
      NotificationRepository();
  bool _filtersExpanded = false;
  bool _showMyNeeds = false;

  @override
  void initState() {
    super.initState();
    _loadLikedRequests();
  }

  Future<void> _loadLikedRequests() async {
    await context.read<ShareHubCubit>().loadLikedRequests();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary,
                    AppColors.primary.withOpacity(0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Remix.share_forward_fill,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'UniShare',
              
              style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 1.2 , fontFamily: 'Poppins'),
            ),
          ],
        ),
        backgroundColor: Colors.white.withOpacity(0.95),
        elevation: 0,
        foregroundColor: AppColors.text,
        actions: [
          StreamBuilder<int>(
            stream: _notificationRepository.watchUnreadCount(),
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: const Icon(Remix.notification_3_line),
                    onPressed: () {
                      Navigator.pushNamed(context, '/notifications');
                    },
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          unreadCount > 9 ? '9+' : unreadCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _showMyNeeds
            ? context.read<ShareHubCubit>().loadMyRequests()
            : context.read<ShareHubCubit>().loadRequests(),
        color: AppColors.primary,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE8F4F8),
                Colors.white,
                Color(0xFFF0F8FF),
                Color(0xFFE0F2F1),
              ],
            ),
          ),
          child: Column(
            children: [
              _buildFilterChips(),
              Expanded(
                child: BlocBuilder<ShareHubCubit, ShareHubState>(
                  builder: (context, state) {
                    if (state.isLoading) {
                      return _buildNeedsShimmer();
                    }

                    if (state.error != null) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.error.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.error_outline,
                                color: AppColors.error,
                                size: 48,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Oops! Something went wrong',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              state.error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.grey,
                              ),
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton.icon(
                              onPressed: () =>
                                  context.read<ShareHubCubit>().loadRequests(),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Try Again'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (state.requests.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(28),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.primary.withOpacity(0.15),
                                      AppColors.primary.withOpacity(0.05),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Remix.share_forward_line,
                                  size: 56,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'No Needs Yet',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Be the first to share a need!\nHelp others find what they\'re looking for.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.grey,
                                  height: 1.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 28),
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.primary.withOpacity(0.85),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withOpacity(0.3),
                                      blurRadius: 16,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => BlocProvider.value(
                                          value: context.read<ShareHubCubit>(),
                                          child: const CreateRequestScreen(),
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'Create First Need',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 28,
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount:
                          state.requests.length + (state.isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == state.requests.length) {
                          return const Padding(
                            padding: EdgeInsets.only(bottom: 16),
                            child: _NeedCardSkeleton(),
                          );
                        }

                        final request = state.requests[index];
                        return FadeInUp(
                          duration: Duration(milliseconds: 400 + (index * 100)),
                          child: _RequestCard(
                            request: request,
                            isLiked: state.likedRequests.contains(request.id),
                            onLikeToggle: () => context
                                .read<ShareHubCubit>()
                                .toggleLike(request.id),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BlocProvider.value(
                                    value: context.read<ShareHubCubit>(),
                                    child: NeedDetailsScreen(
                                      needId: request.id,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.primary.withOpacity(0.85)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () {
            debugPrint('=== FAB PRESSED ===');
            debugPrint('Navigating to CreateRequestScreen');
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<ShareHubCubit>(),
                  child: const CreateRequestScreen(),
                ),
              ),
            );
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text(
            'New Need',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  int _getActiveFilterCount(ShareHubState state) {
    int count = 0;
    if (state.selectedPriorityFilter != null) count++;
    if (state.selectedStatusFilter != null) count++;
    if (state.selectedCategoryFilter != null &&
        state.selectedCategoryFilter!.isNotEmpty)
      count++;
    return count;
  }

  Widget _buildNeedsShimmer() {
    return Shimmer.fromColors(
      baseColor: AppColors.border.withOpacity(0.55),
      highlightColor: Colors.white.withOpacity(0.9),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 4,
        itemBuilder: (_, __) => const _NeedCardSkeleton(),
      ),
    );
  }

  Widget _buildFilterChips() {
    return BlocBuilder<ShareHubCubit, ShareHubState>(
      buildWhen: (previous, current) =>
          previous.selectedPriorityFilter != current.selectedPriorityFilter ||
          previous.selectedStatusFilter != current.selectedStatusFilter ||
          previous.selectedCategoryFilter != current.selectedCategoryFilter ||
          true,
      builder: (context, state) {
        final categories = context
            .read<ShareHubCubit>()
            .getAvailableCategories();
        final hasActiveFilters =
            state.selectedPriorityFilter != null ||
            state.selectedStatusFilter != null ||
            (state.selectedCategoryFilter != null &&
                state.selectedCategoryFilter!.isNotEmpty);

        return Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.15),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.12),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.tune_rounded, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Filters',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                      letterSpacing: 0.3,
                    ),
                  ),
                  if (hasActiveFilters) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_getActiveFilterCount(state)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (hasActiveFilters)
                    GestureDetector(
                      onTap: () => context.read<ShareHubCubit>().clearFilters(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Clear',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  _buildModeChip(
                    label: 'All',
                    isSelected: !_showMyNeeds,
                    onTap: () {
                      if (!_showMyNeeds) return;
                      setState(() => _showMyNeeds = false);
                      context.read<ShareHubCubit>().loadRequests();
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildModeChip(
                    label: 'My Needs',
                    isSelected: _showMyNeeds,
                    onTap: () {
                      if (_showMyNeeds) return;
                      setState(() => _showMyNeeds = true);
                      context.read<ShareHubCubit>().loadMyRequests();
                    },
                  ),
                ],
              ),

              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFilterSection(
                        icon: Icons.flag_rounded,
                        label: 'Priority',
                        children: [
                          _buildAnimatedChip(
                            label: 'All',
                            isSelected: state.selectedPriorityFilter == null,
                            onTap: () {
                              if (_showMyNeeds) {
                                setState(() => _showMyNeeds = false);
                              }
                              context.read<ShareHubCubit>().setPriorityFilter(
                                null,
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                          _buildAnimatedChip(
                            label: 'Low',
                            color: const Color(0xFF4CAF50),
                            isSelected:
                                state.selectedPriorityFilter ==
                                NeedPriority.low,
                            onTap: () {
                              if (_showMyNeeds) {
                                setState(() => _showMyNeeds = false);
                              }
                              context.read<ShareHubCubit>().setPriorityFilter(
                                state.selectedPriorityFilter == NeedPriority.low
                                    ? null
                                    : NeedPriority.low,
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                          _buildAnimatedChip(
                            label: 'Medium',
                            color: const Color(0xFFFF9800),
                            isSelected:
                                state.selectedPriorityFilter ==
                                NeedPriority.normal,
                            onTap: () {
                              if (_showMyNeeds) {
                                setState(() => _showMyNeeds = false);
                              }
                              context.read<ShareHubCubit>().setPriorityFilter(
                                state.selectedPriorityFilter ==
                                        NeedPriority.normal
                                    ? null
                                    : NeedPriority.normal,
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                          _buildAnimatedChip(
                            label: 'Urgent',
                            color: const Color(0xFFF44336),
                            isSelected:
                                state.selectedPriorityFilter ==
                                NeedPriority.urgent,
                            onTap: () {
                              if (_showMyNeeds) {
                                setState(() => _showMyNeeds = false);
                              }
                              context.read<ShareHubCubit>().setPriorityFilter(
                                state.selectedPriorityFilter ==
                                        NeedPriority.urgent
                                    ? null
                                    : NeedPriority.urgent,
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      _buildFilterSection(
                        icon: Icons.sync_alt_rounded,
                        label: 'Status',
                        children: [
                          _buildAnimatedChip(
                            label: 'All',
                            isSelected: state.selectedStatusFilter == null,
                            onTap: () {
                              if (_showMyNeeds) {
                                setState(() => _showMyNeeds = false);
                              }
                              context.read<ShareHubCubit>().setStatusFilter(
                                null,
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                          _buildAnimatedChip(
                            label: 'Open',
                            isSmall: true,
                            isSelected:
                                state.selectedStatusFilter ==
                                RequestStatus.active,
                            onTap: () {
                              if (_showMyNeeds) {
                                setState(() => _showMyNeeds = false);
                              }
                              context.read<ShareHubCubit>().setStatusFilter(
                                state.selectedStatusFilter ==
                                        RequestStatus.active
                                    ? null
                                    : RequestStatus.active,
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                          _buildAnimatedChip(
                            label: 'Completed',
                            isSmall: true,
                            isSelected:
                                state.selectedStatusFilter ==
                                RequestStatus.completed,
                            onTap: () {
                              if (_showMyNeeds) {
                                setState(() => _showMyNeeds = false);
                              }
                              context.read<ShareHubCubit>().setStatusFilter(
                                state.selectedStatusFilter ==
                                        RequestStatus.completed
                                    ? null
                                    : RequestStatus.completed,
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      _buildCategoryDropdown(
                        categories: categories,
                        selectedCategory: state.selectedCategoryFilter,
                        onChanged: (value) {
                          if (_showMyNeeds) {
                            setState(() => _showMyNeeds = false);
                          }
                          context.read<ShareHubCubit>().setCategoryFilter(
                            value,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                crossFadeState: _filtersExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 220),
                firstCurve: Curves.easeOut,
                secondCurve: Curves.easeOut,
                sizeCurve: Curves.easeInOut,
              ),

              const SizedBox(height: 4),
              Center(
                child: IconButton(
                  onPressed: () =>
                      setState(() => _filtersExpanded = !_filtersExpanded),
                  icon: Icon(
                    _filtersExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primary,
                  ),
                  tooltip: _filtersExpanded
                      ? 'Collapse filters'
                      : 'Expand filters',
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterSection({
    required IconData icon,
    required String label,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, const Color(0xFFFAFBFE)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.1), width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withOpacity(0.12),
                  AppColors.primary.withOpacity(0.06),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.primary.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: children),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : const Color(0xFFF7FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : AppColors.border.withOpacity(0.55),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isSelected ? Colors.white : AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedChip({
    required String label,
    required bool isSelected,
    bool isSmall = false,
    Color? color,
    VoidCallback? onTap,
  }) {
    final chipColor = color ?? AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? 12 : 14,
          vertical: isSmall ? 8 : 10,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [chipColor, chipColor.withOpacity(0.8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? chipColor : AppColors.border.withOpacity(0.4),
            width: isSelected ? 2 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: chipColor.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: chipColor.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 250),
          curve: Curves.elasticOut,
          scale: isSelected ? 1.08 : 1.0,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: isSelected ? 1.0 : 0.8,
            child: Text(
              label,
              style: TextStyle(
                fontSize: isSmall ? 13 : 14,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.text,
                letterSpacing: isSelected ? 0.3 : 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown({
    required List<String> categories,
    required String? selectedCategory,
    required ValueChanged<String?> onChanged,
  }) {
    const allValue = '__all__';
    final selectedLabel = selectedCategory == null || selectedCategory.isEmpty
        ? 'All'
        : selectedCategory;
    final isSelected = selectedCategory != null && selectedCategory.isNotEmpty;

    return Container(
      width: 140,
      height: 44,
      decoration: BoxDecoration(
        gradient: isSelected
            ? LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isSelected ? null : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? AppColors.primary
              : AppColors.border.withOpacity(0.5),
          width: 1.5,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: PopupMenuButton<String>(
        tooltip: 'Category',
        initialValue: selectedCategory ?? allValue,
        onSelected: (value) => onChanged(value == allValue ? null : value),
        itemBuilder: (context) => [
          const PopupMenuItem<String>(
            value: allValue,
            child: Text(
              'All',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          ...categories.map(
            (category) => PopupMenuItem<String>(
              value: category,
              child: Text(
                category,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: isSelected ? Colors.white : AppColors.text,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: isSelected ? Colors.white : AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NeedCardSkeleton extends StatelessWidget {
  const _NeedCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.08),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              _SkeletonBlock(width: 72, height: 26, radius: 14),
              Spacer(),
              _SkeletonBlock(width: 58, height: 26, radius: 10),
            ],
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(flex: 4, child: _SkeletonBlock(height: 28, radius: 10)),
              SizedBox(width: 8),
              Expanded(flex: 3, child: _SkeletonBlock(height: 28, radius: 10)),
              SizedBox(width: 8),
              Expanded(flex: 2, child: _SkeletonBlock(height: 28, radius: 10)),
            ],
          ),
          const SizedBox(height: 16),
          const _SkeletonBlock(width: double.infinity, height: 18, radius: 8),
          const SizedBox(height: 8),
          const FractionallySizedBox(
            widthFactor: 0.72,
            child: _SkeletonBlock(height: 18, radius: 8),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.background.withOpacity(0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                _SkeletonBlock(width: 54, height: 28, radius: 12),
                SizedBox(width: 10),
                _SkeletonBlock(width: 54, height: 28, radius: 12),
                Spacer(),
                _SkeletonBlock(width: 58, height: 28, radius: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.height, this.width, this.radius = 8});

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final ShareHubRequest request;
  final bool isLiked;
  final VoidCallback onLikeToggle;
  final VoidCallback onTap;

  const _RequestCard({
    required this.request,
    required this.isLiked,
    required this.onLikeToggle,
    required this.onTap,
  });

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  Color _getStatusColor(RequestStatus status) {
    switch (status) {
      case RequestStatus.active:
        return AppColors.success;
      case RequestStatus.accepted:
        return AppColors.info;
      case RequestStatus.completed:
        return AppColors.grey;
    }
  }

  Color _getPriorityColor(NeedPriority priority) {
    switch (priority) {
      case NeedPriority.low:
        return const Color(0xFF4CAF50);
      case NeedPriority.normal:
        return const Color(0xFFFF9800);
      case NeedPriority.urgent:
        return const Color(0xFFF44336);
    }
  }

  Widget _buildStatChip({
    required IconData icon,
    required String count,
    required bool isActive,
    required Color activeColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        gradient: isActive
            ? LinearGradient(
                colors: [activeColor, activeColor.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : LinearGradient(
                colors: [Colors.white, Colors.white.withOpacity(0.9)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? activeColor : AppColors.border,
          width: 1.5,
        ),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: activeColor.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: isActive ? Colors.white : activeColor),
          const SizedBox(width: 6),
          Text(
            count,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isActive ? Colors.white : AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip({
    required IconData icon,
    required String text,
    required Color iconColor,
    required Color textColor,
    required List<Color> colors,
    required Color borderColor,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 10,
      vertical: 5,
    ),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = request.category;
    final description = request.description;
    final status = request.status;
    final priority = request.priority;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, const Color(0xFFFAFBFE)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.12),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.1),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _getPriorityColor(priority),
                          _getPriorityColor(priority).withOpacity(0.75),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: _getPriorityColor(priority).withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      priority.displayName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _getStatusColor(status).withOpacity(0.15),
                          _getStatusColor(status).withOpacity(0.08),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _getStatusColor(status).withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      status.displayName.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _getStatusColor(status),
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: _buildMetaChip(
                      icon: Remix.user_line,
                      text: request.userName,
                      iconColor: AppColors.primary,
                      textColor: AppColors.primary,
                      colors: [
                        AppColors.primary.withOpacity(0.1),
                        AppColors.primary.withOpacity(0.05),
                      ],
                      borderColor: AppColors.primary.withOpacity(0.2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 3,
                    child: _buildMetaChip(
                      icon: Icons.category_outlined,
                      text: category,
                      iconColor: AppColors.text,
                      textColor: AppColors.text,
                      colors: [
                        AppColors.background,
                        AppColors.background.withOpacity(0.6),
                      ],
                      borderColor: AppColors.border.withOpacity(0.5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 2,
                    child: _buildMetaChip(
                      icon: Icons.access_time_rounded,
                      text: _formatTimeAgo(request.createdAt),
                      iconColor: AppColors.primary,
                      textColor: AppColors.primary,
                      colors: [
                        AppColors.primary.withOpacity(0.12),
                        AppColors.primary.withOpacity(0.06),
                      ],
                      borderColor: AppColors.primary.withOpacity(0.2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              Text(
                description,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                  color: AppColors.text,
                  letterSpacing: 0.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 18),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.background.withOpacity(0.5),
                      AppColors.background.withOpacity(0.3),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.border.withOpacity(0.4),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: onLikeToggle,
                      child: _buildStatChip(
                        icon: isLiked ? Remix.heart_fill : Remix.heart_line,
                        count: '${request.likesCount}',
                        isActive: isLiked,
                        activeColor: Colors.red,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildStatChip(
                      icon: Remix.hand_coin_line,
                      count: '${request.offersCount}',
                      isActive: false,
                      activeColor: AppColors.primary,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.primary.withOpacity(0.85),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.touch_app_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'View',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
