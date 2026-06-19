import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remixicon/remixicon.dart';
import 'package:shimmer/shimmer.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/add_item/presentation/screens/add_item_master_screen.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/my_tools/data/my_tools_repository.dart';
import 'package:unitool_app/features/my_tools/presentation/cubit/my_tools_cubit.dart';

class MyToolsScreen extends StatelessWidget {
  const MyToolsScreen({super.key, this.isEmbedded = false});

  final bool isEmbedded;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MyToolsCubit(MyToolsRepository())..loadTools(),
      child: _MyToolsView(isEmbedded: isEmbedded),
    );
  }
}

class _MyToolsView extends StatelessWidget {
  const _MyToolsView({required this.isEmbedded});

  final bool isEmbedded;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MyToolsCubit, MyToolsState>(
      listener: (context, state) {
        if (state is MyToolsActionSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            automaticallyImplyLeading: !isEmbedded,
            title: const Text(
              'My Tools',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24),
            ),

            elevation: 0,
            backgroundColor: Colors.transparent,
            foregroundColor: AppColors.text,
          ),
          body: switch (state) {
            MyToolsLoading() || MyToolsInitial() => const _MyToolsShimmer(),
            MyToolsError(:final message) => _MyToolsError(
              message: message,
              onRetry: () => context.read<MyToolsCubit>().loadTools(),
            ),
            MyToolsLoaded(:final tools) ||
            MyToolsActionSuccess(:final tools) => _MyToolsList(tools: tools),
            _ => const SizedBox.shrink(),
          },
        );
      },
    );
  }
}

class _MyToolsList extends StatelessWidget {
  const _MyToolsList({required this.tools});

  final List<ToolModel> tools;

  @override
  Widget build(BuildContext context) {
    if (tools.isEmpty) {
      return const _EmptyState();
    }

    return RefreshIndicator(
      onRefresh: () => context.read<MyToolsCubit>().loadTools(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        itemCount: tools.length,
        itemBuilder: (context, index) {
          final tool = tools[index];
          return _MyToolCard(tool: tool);
        },
      ),
    );
  }
}

// ==================== Empty State ====================
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 120,
              width: 120,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Remix.tools_line,
                color: AppColors.primary,
                size: 60,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No tools yet',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Start listing your tools and earn money!\nTap the + button to add your first item.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== Tool Card (النسخة الجامدة) ====================
class _MyToolCard extends StatelessWidget {
  const _MyToolCard({required this.tool});

  final ToolModel tool;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Delete Tool'),
        content: Text('Are you sure you want to delete "${tool.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<MyToolsCubit>().deleteTool(tool.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = tool.available ? AppColors.success : Colors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 25,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {}, // لو عاوزة تفتح تفاصيل
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.network(
                          tool.imageUrl,
                          width: 92,
                          height: 102,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 92,
                            height: 102,
                            color: Colors.grey.shade100,
                            child: const Icon(
                              Remix.image_line,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    tool.available
                                        ? 'AVAILABLE'
                                        : 'UNAVAILABLE',
                                    style: TextStyle(
                                      color: statusColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  tool.isForRent ? 'For Rent' : 'For Sale',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              tool.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tool.category,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'EGP ${tool.price.toStringAsFixed(0)}${tool.priceSuffix}',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: AppColors.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    AddItemMasterScreen(editTool: tool),
                              ),
                            ).then((_) {
                              if (context.mounted)
                                context.read<MyToolsCubit>().loadTools();
                            });
                          },
                          icon: const Icon(Remix.edit_line, size: 18),
                          label: const Text('Edit'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.secondary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context
                              .read<MyToolsCubit>()
                              .toggleAvailability(tool),
                          icon: Icon(
                            tool.available
                                ? Remix.eye_off_line
                                : Remix.eye_line,
                            size: 18,
                          ),
                          label: Text(tool.available ? 'Disable' : 'Enable'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: () => _confirmDelete(context),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.error.withValues(
                            alpha: 0.1,
                          ),
                          foregroundColor: AppColors.error,
                          padding: const EdgeInsets.all(14),
                        ),
                        icon: const Icon(Remix.delete_bin_line),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Shimmer & Error (محسنين شوية)
class _MyToolsShimmer extends StatelessWidget {
  const _MyToolsShimmer();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.white,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        itemBuilder: (_, __) => Container(
          height: 185,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
    );
  }
}

class _MyToolsError extends StatelessWidget {
  const _MyToolsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Remix.error_warning_line, color: AppColors.error, size: 52),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
