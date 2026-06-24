import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:animate_do/animate_do.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/share_hub/presentation/cubit/share_hub_cubit.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_request.dart';
import 'create_request_screen.dart';

class ShareHubFeedScreen extends StatefulWidget {
  const ShareHubFeedScreen({super.key});

  @override
  State<ShareHubFeedScreen> createState() => _ShareHubFeedScreenState();
}

class _ShareHubFeedScreenState extends State<ShareHubFeedScreen> {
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
                    colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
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
              const SizedBox(width: 12),
              const Text(
                'Share Hub',
                style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
              ),
            ],
          ),
          backgroundColor: Colors.white.withOpacity(0.95),
          elevation: 0,
          foregroundColor: AppColors.text,
          actions: [
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Remix.notification_3_line),
                  onPressed: () {
                    // TODO: Navigate to notifications
                  },
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
          ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<ShareHubCubit>().loadRequests(),
        color: AppColors.primary,
        child: Container(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.background,
                  Colors.white,
                  AppColors.primary.withOpacity(0.03),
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
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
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
                                child: Icon(Icons.error_outline, color: AppColors.error, size: 48),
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
                                style: TextStyle(fontSize: 14, color: AppColors.grey),
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                onPressed: () => context.read<ShareHubCubit>().loadRequests(),
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Try Again'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.inbox_outlined, size: 64, color: AppColors.primary),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No requests found',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Try adjusting your filters or create a new request',
                                style: TextStyle(fontSize: 14, color: AppColors.grey),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: state.requests.length + (state.isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == state.requests.length) {
                            return const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Center(
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            );
                          }

                          final request = state.requests[index];
                          return FadeInUp(
                            duration: Duration(milliseconds: 400 + (index * 100)),
                            child: _RequestCard(
                              request: request,
                              isLiked: state.likedRequests.contains(request.id),
                              onLikeToggle: () => context.read<ShareHubCubit>().toggleLike(request.id),
                              onTap: () {
                                context.read<ShareHubCubit>().selectRequest(request);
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
              'New Request',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
      ),
      );
    }
  }

  Widget _buildFilterChips() {
    return BlocBuilder<ShareHubCubit, ShareHubState>(
      buildWhen: (previous, current) =>
          previous.selectedTypeFilter != current.selectedTypeFilter ||
          previous.selectedStatusFilter != current.selectedStatusFilter ||
          previous.selectedCategoryFilter != current.selectedCategoryFilter,
      builder: (context, state) {
        final categories = context.read<ShareHubCubit>().getAvailableCategories();
        final hasActiveFilters = state.selectedTypeFilter != null || 
                                  state.selectedStatusFilter != null || 
                                  state.selectedCategoryFilter != null;
        
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: AppColors.border, width: 1),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Filters',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (hasActiveFilters)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_getActiveFilterCount(state)} active',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  if (hasActiveFilters)
                    TextButton.icon(
                      onPressed: () => context.read<ShareHubCubit>().clearFilters(),
                      icon: const Icon(Icons.clear_all_rounded, size: 14),
                      label: const Text('Clear All', style: TextStyle(fontSize: 11)),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _FilterChip(
                      label: 'All Types',
                      isSelected: state.selectedTypeFilter == null,
                      onTap: () => context.read<ShareHubCubit>().setTypeFilter(null),
                    ),
                    const SizedBox(width: 10),
                    _FilterChip(
                      label: 'Borrow',
                      icon: Remix.hourglass_line,
                      color: const Color(0xFF9C27B0),
                      isSelected: state.selectedTypeFilter == RequestType.borrow,
                      onTap: () => context.read<ShareHubCubit>().setTypeFilter(
                        state.selectedTypeFilter == RequestType.borrow ? null : RequestType.borrow,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _FilterChip(
                      label: 'Rent',
                      icon: Remix.money_dollar_circle_line,
                      color: const Color(0xFF2196F3),
                      isSelected: state.selectedTypeFilter == RequestType.rent,
                      onTap: () => context.read<ShareHubCubit>().setTypeFilter(
                        state.selectedTypeFilter == RequestType.rent ? null : RequestType.rent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _FilterChip(
                      label: 'Buy',
                      icon: Remix.shopping_cart_line,
                      color: const Color(0xFF4CAF50),
                      isSelected: state.selectedTypeFilter == RequestType.buy,
                      onTap: () => context.read<ShareHubCubit>().setTypeFilter(
                        state.selectedTypeFilter == RequestType.buy ? null : RequestType.buy,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _FilterChip(
                      label: 'Help',
                      icon: Remix.question_line,
                      color: const Color(0xFFFF9800),
                      isSelected: state.selectedTypeFilter == RequestType.needHelp,
                      onTap: () => context.read<ShareHubCubit>().setTypeFilter(
                        state.selectedTypeFilter == RequestType.needHelp ? null : RequestType.needHelp,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _FilterChip(
                            label: 'Open',
                            isSelected: state.selectedStatusFilter == RequestStatus.open,
                            isSmall: true,
                            onTap: () => context.read<ShareHubCubit>().setStatusFilter(
                              state.selectedStatusFilter == RequestStatus.open ? null : RequestStatus.open,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'In Progress',
                            isSelected: state.selectedStatusFilter == RequestStatus.inProgress,
                            isSmall: true,
                            onTap: () => context.read<ShareHubCubit>().setStatusFilter(
                              state.selectedStatusFilter == RequestStatus.inProgress ? null : RequestStatus.inProgress,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Resolved',
                            isSelected: state.selectedStatusFilter == RequestStatus.resolved,
                            isSmall: true,
                            onTap: () => context.read<ShareHubCubit>().setStatusFilter(
                              state.selectedStatusFilter == RequestStatus.resolved ? null : RequestStatus.resolved,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Closed',
                            isSelected: state.selectedStatusFilter == RequestStatus.closed,
                            isSmall: true,
                            onTap: () => context.read<ShareHubCubit>().setStatusFilter(
                              state.selectedStatusFilter == RequestStatus.closed ? null : RequestStatus.closed,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (categories.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(left: 8),
                      child: DropdownButtonHideUnderline(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: state.selectedCategoryFilter != null
                                ? AppColors.primary.withOpacity(0.1)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: state.selectedCategoryFilter != null
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: 1.5,
                            ),
                          ),
                          child: DropdownButton<String>(
                            value: state.selectedCategoryFilter,
                            hint: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.category_outlined, size: 14, color: AppColors.grey),
                                const SizedBox(width: 4),
                                const Text(
                                  'Category',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            icon: Icon(
                              Icons.arrow_drop_down_rounded,
                              size: 20,
                              color: state.selectedCategoryFilter != null
                                  ? AppColors.primary
                                  : AppColors.grey,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.text,
                            ),
                            items: [
                              const DropdownMenuItem<String>(
                                value: null,
                                child: Text('All Categories'),
                              ),
                              ...categories.map((category) {
                                return DropdownMenuItem<String>(
                                  value: category,
                                  child: Text(category),
                                );
                              }).toList(),
                            ],
                            onChanged: (value) {
                              context.read<ShareHubCubit>().setCategoryFilter(value);
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  int _getActiveFilterCount(ShareHubState state) {
    int count = 0;
    if (state.selectedTypeFilter != null) count++;
    if (state.selectedStatusFilter != null) count++;
    if (state.selectedCategoryFilter != null && state.selectedCategoryFilter!.isNotEmpty) count++;
    return count;
  }


class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isSmall;
  final IconData? icon;
  final Color? color;
  final VoidCallback? onTap;

  const _FilterChip({
    required this.label,
    this.isSelected = false,
    this.isSmall = false,
    this.icon,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? AppColors.primary;
    
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? 12 : 16,
          vertical: isSmall ? 6 : 10,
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
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? chipColor : AppColors.border,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: chipColor.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: isSmall ? 14 : 16,
                color: isSelected ? Colors.white : chipColor,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: isSmall ? 12 : 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.text,
              ),
            ),
          ],
        ),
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
      case RequestStatus.open:
        return AppColors.success;
      case RequestStatus.inProgress:
        return AppColors.warning;
      case RequestStatus.resolved:
        return AppColors.info;
      case RequestStatus.closed:
        return AppColors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = request.requestType.displayName;
    final category = request.category;
    final title = request.title;
    final description = request.description;
    final status = request.status;
    
    final typeColors = {
      'Borrow': const Color(0xFF9C27B0),
      'Rent': const Color(0xFF2196F3),
      'Buy': const Color(0xFF4CAF50),
      'Need Help': const Color(0xFFFF9800),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          (typeColors[type] ?? AppColors.primary),
                          (typeColors[type] ?? AppColors.primary).withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      type,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _getStatusColor(status).withOpacity(0.3), width: 1),
                    ),
                    child: Text(
                      status.displayName.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _getStatusColor(status),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 14),
              
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.category_outlined, size: 12, color: AppColors.grey),
                        const SizedBox(width: 4),
                        Text(
                          category,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time_rounded, size: 12, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          _formatTimeAgo(request.createdAt),
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                  color: AppColors.text,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              
              const SizedBox(height: 8),
              
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.grey,
                  height: 1.6,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              
              const SizedBox(height: 16),
              
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isLiked ? Remix.heart_fill : Remix.heart_line,
                            size: 14,
                            color: isLiked ? Colors.red : AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${request.likesCount}',
                            style: const TextStyle(fontSize: 12, color: AppColors.text, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      child: Row(
                        children: [
                          Icon(Remix.hand_coin_line, size: 14, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                            '${request.offersCount}',
                            style: const TextStyle(fontSize: 12, color: AppColors.text, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.touch_app_rounded, size: 14, color: AppColors.primary),
                          SizedBox(width: 4),
                          Text(
                            'View Details',
                            style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600),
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
