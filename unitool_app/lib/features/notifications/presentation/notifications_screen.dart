import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:remixicon/remixicon.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_color.dart';
import '../../messaging/data/messaging_repository.dart';
import '../../messaging/presentation/chat_screen.dart';
import '../../orders_history/data/repos/orders_history_repository.dart';
import '../../orders_history/presentation/screens/my_orders_and_rentals_screen.dart';
import '../data/notification_repository.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationRepository _repository = NotificationRepository();
  final MessagingRepository _messagingRepository = MessagingRepository();
  final OrdersHistoryRepository _ordersRepository = OrdersHistoryRepository();
  final Set<String> _readOverrides = {};
  final Set<String> _deletedOverrides = {};
  List<AppNotification> _latestNotifications = const [];
  bool _clearAllPending = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: StreamBuilder<List<AppNotification>>(
        stream: _repository.watchNotifications(),
        builder: (context, snapshot) {
          if (snapshot.hasData && !_clearAllPending) {
            _latestNotifications = snapshot.data ?? const [];
          }
          final notifications = _visibleNotifications(_latestNotifications);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _NotificationsAppBar(
                onMarkAllRead: _markAllAsRead,
                onClearAll: () => _confirmClearAll(context),
              ),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  _latestNotifications.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: _LoadingShimmer(),
                )
              else if (snapshot.hasError)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text('Error: ${snapshot.error}')),
                )
              else
                _NotificationsList(
                  notifications: notifications,
                  readOverrides: _readOverrides,
                  onDismissed: _deleteNotification,
                  onTap: _handleNotificationTap,
                ),
            ],
          );
        },
      ),
    );
  }

  List<AppNotification> _visibleNotifications(
    List<AppNotification> notifications,
  ) {
    if (_clearAllPending) return const [];
    return notifications
        .where((notification) => !_deletedOverrides.contains(notification.id))
        .toList(growable: false);
  }

  Future<void> _markAllAsRead() async {
    setState(() {
      _readOverrides.addAll(
        _latestNotifications.map((notification) => notification.id),
      );
    });
    await _repository.markAllAsRead();
  }

  Future<void> _deleteNotification(String notificationId) async {
    setState(() => _deletedOverrides.add(notificationId));
    await _repository.deleteNotification(notificationId);
  }

  Future<void> _clearAllNotifications() async {
    setState(() {
      _clearAllPending = true;
      _readOverrides.addAll(
        _latestNotifications.map((notification) => notification.id),
      );
      _deletedOverrides.addAll(
        _latestNotifications.map((notification) => notification.id),
      );
      _latestNotifications = const [];
    });
    await _repository.deleteAllNotifications();
    if (mounted) {
      setState(() => _clearAllPending = false);
    }
  }

  void _confirmClearAll(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Clear all notifications?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _clearAllNotifications();
            },
            child: Text(
              'Clear All',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleNotificationTap(AppNotification notification) async {
    setState(() => _readOverrides.add(notification.id));
    await _repository.markAsRead(notification.id);
    if (!mounted) return;

    final type = notification.type.toLowerCase();
    // Check if notification has an itemId — navigate to item details if so
    if (notification.itemId != null && notification.itemId!.isNotEmpty) {
      if (type.contains('message')) {
        await _openChatNotification(notification);
        return;
      }
      // For any notification type with an itemId (item, listing, tool, rental, purchase, etc.)
      // navigate to the item details page
      await _openItemNotification(notification);
      return;
    }

    if (type.contains('rental') || type.contains('purchase')) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MyOrdersAndRentalsScreen()),
      );
    }
  }

  Future<void> _openItemNotification(AppNotification notification) async {
    try {
      final tool = await _ordersRepository.fetchToolById(notification.itemId!);
      if (!mounted) return;
      await Navigator.pushNamed(context, '/productDetails', arguments: tool);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  Future<void> _openChatNotification(AppNotification notification) async {
    if (notification.conversationId == null &&
        (notification.actorId == null || notification.actorId!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this conversation.')),
      );
      return;
    }

    final summary = notification.conversationId == null
        ? await _messagingRepository.findConversationSummary(
            otherUserId: notification.actorId!,
            needId: notification.itemId,
            rentalId: notification.rentalId ?? notification.purchaseId,
          )
        : await _messagingRepository.fetchConversationSummary(
            notification.conversationId!,
          );

    if (!mounted) return;
    if (summary == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this conversation.')),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: summary.id,
          title: summary.participantName,
          avatarUrl: summary.participantAvatar,
        ),
      ),
    );
  }
}

class _NotificationsAppBar extends StatelessWidget {
  const _NotificationsAppBar({
    required this.onMarkAllRead,
    required this.onClearAll,
  });

  final VoidCallback onMarkAllRead;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 110,
      pinned: true,
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Notifications',
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
      centerTitle: false,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.background,
                AppColors.background.withValues(alpha: 0.98),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: onMarkAllRead,
          icon: const Icon(Remix.check_double_line, size: 18),
          label: const Text('Mark all read'),
          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
        ),
        IconButton(
          icon: const Icon(Remix.delete_bin_line, color: AppColors.error),
          onPressed: onClearAll,
        ),
      ],
    );
  }
}

class _NotificationsList extends StatelessWidget {
  const _NotificationsList({
    required this.notifications,
    required this.readOverrides,
    required this.onDismissed,
    required this.onTap,
  });

  final List<AppNotification> notifications;
  final Set<String> readOverrides;
  final ValueChanged<String> onDismissed;
  final ValueChanged<AppNotification> onTap;

  @override
  Widget build(BuildContext context) {
    if (notifications.isEmpty) {
      return const SliverFillRemaining(child: _EmptyNotificationsState());
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final notification = notifications[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FadeInUp(
              duration: Duration(milliseconds: 280 + (index * 40)),
              child: _NotificationItem(
                notification: notification,
                isReadOverride: readOverrides.contains(notification.id),
                onDismissed: () => onDismissed(notification.id),
                onTap: () => onTap(notification),
              ),
            ),
          );
        }, childCount: notifications.length),
      ),
    );
  }
}

class _NotificationItem extends StatelessWidget {
  const _NotificationItem({
    required this.notification,
    required this.isReadOverride,
    required this.onDismissed,
    required this.onTap,
  });

  final AppNotification notification;
  final bool isReadOverride;
  final VoidCallback onDismissed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = _getIconForType(notification.type);
    final displayContent = _getDisplayContent(notification);
    final isRead = notification.isRead || isReadOverride;

    return Dismissible(
      key: ValueKey(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismissed(),
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(26),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Remix.delete_bin_line, color: Colors.white, size: 26),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 25,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: onTap,
            child: Row(
              children: [
                if (!isRead)
                  Container(
                    width: 5,
                    height: 78,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(26),
                        bottomLeft: Radius.circular(26),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: CircleAvatar(
                    radius: 27,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.09),
                    child: Icon(icon, color: AppColors.primary, size: 27),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayContent,
                          style: TextStyle(
                            fontSize: 15.8,
                            fontWeight:
                                isRead ? FontWeight.w500 : FontWeight.w700,
                            color: isRead ? Colors.black87 : Colors.black,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          DateFormat('MMM d - h:mm a')
                              .format(notification.createdAt),
                          style: TextStyle(
                            fontSize: 13.2,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isRead)
                  const Padding(
                    padding: EdgeInsets.only(right: 22),
                    child: _UnreadIndicator(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getDisplayContent(AppNotification n) {
    if (n.type.toLowerCase().contains('message') && n.actorName != null) {
      return '${n.content}\nfrom ${n.actorName}';
    }
    return n.content;
  }

  IconData _getIconForType(String type) {
    final t = type.toLowerCase();
    if (t.contains('message')) return Remix.message_3_line;
    if (t.contains('rental')) return Remix.calendar_check_line;
    if (t.contains('purchase')) return Remix.shopping_bag_3_line;
    if (t.contains('item')) return Remix.archive_line;
    return Remix.information_line;
  }
}

class _UnreadIndicator extends StatelessWidget {
  const _UnreadIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 11,
      height: 11,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.6),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }
}

class _EmptyNotificationsState extends StatelessWidget {
  const _EmptyNotificationsState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FadeIn(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Lottie.asset(
                'assets/lotties/empty_notifications.json',
                height: 200,
              ),
              const SizedBox(height: 28),
              const Text(
                'All Caught Up!',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'You have no new notifications.\nEnjoy your day!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15.5, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingShimmer extends StatelessWidget {
  const _LoadingShimmer();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: List.generate(
            7,
            (_) => Container(
              height: 95,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
