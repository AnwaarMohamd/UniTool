import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/messaging/data/conversation_model.dart';
import 'package:unitool_app/features/messaging/data/messaging_repository.dart';
import 'package:unitool_app/features/messaging/presentation/chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _repository = MessagingRepository();
  final _searchController = TextEditingController();
  List<ConversationSummary> _cachedConversations = const [];
  final Set<String> _locallyReadConversationIds = {};
  bool _hasLoadedCachedConversations = false;
  int _refreshKey = 0;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadCachedConversations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCachedConversations() async {
    final conversations = await _repository.getCachedConversations();
    if (!mounted) return;
    setState(() {
      _cachedConversations = conversations;
      _hasLoadedCachedConversations = true;
    });
  }

  Future<void> _refresh() async {
    setState(() => _refreshKey++);
    final conversations = await _repository.fetchConversations();
    if (!mounted) return;
    setState(() => _cachedConversations = conversations);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: StreamBuilder<List<ConversationSummary>>(
        key: ValueKey(_refreshKey),
        stream: _repository.watchConversations(),
        initialData: _cachedConversations,
        builder: (context, snapshot) {
          final isLoading =
              snapshot.connectionState == ConnectionState.waiting &&
              !_hasLoadedCachedConversations &&
              _cachedConversations.isEmpty;
          final conversations = _displayedConversations(
            snapshot.data ?? const [],
          );
          final filteredConversations = _filteredConversations(conversations);
          final isSearching = _searchQuery.trim().isNotEmpty;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                _InboxHeader(
                  conversations: conversations,
                  controller: _searchController,
                  onSearchChanged: (value) =>
                      setState(() => _searchQuery = value),
                ),
                if (isLoading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _InboxState(
                      icon: Remix.wifi_off_line,
                      title: 'Messages are taking a break',
                      message:
                          'Could not load messages. Pull down to try again.',
                    ),
                  )
                else if (filteredConversations.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _InboxState(
                      icon: isSearching
                          ? Remix.search_eye_line
                          : Remix.chat_smile_2_line,
                      title: isSearching
                          ? 'No matching conversations'
                          : 'No conversations yet',
                      message: isSearching
                          ? 'Try another student name or message.'
                          : 'Chats appear after a completed rental or purchase.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                    sliver: SliverList.separated(
                      itemCount: filteredConversations.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final conversation = filteredConversations[index];
                        return _ConversationTile(
                          conversation: conversation,
                          onTap: () async {
                            _markConversationReadLocally(conversation);
                            _repository.markConversationRead(conversation.id);
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  conversationId: conversation.id,
                                  title: conversation.participantName,
                                  avatarUrl: conversation.participantAvatar,
                                ),
                              ),
                            );
                            _refresh();
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<ConversationSummary> _displayedConversations(
    List<ConversationSummary> conversations,
  ) {
    if (_locallyReadConversationIds.isEmpty) return conversations;
    return conversations
        .map(
          (conversation) =>
              _locallyReadConversationIds.contains(conversation.id)
              ? conversation.copyWith(unreadCount: 0)
              : conversation,
        )
        .toList(growable: false);
  }

  List<ConversationSummary> _filteredConversations(
    List<ConversationSummary> conversations,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return conversations;
    return conversations.where((conversation) {
      return conversation.participantName.toLowerCase().contains(query) ||
          conversation.lastMessage.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  void _markConversationReadLocally(ConversationSummary conversation) {
    setState(() {
      _locallyReadConversationIds.add(conversation.id);
      _cachedConversations = _displayedConversations(_cachedConversations);
    });
    _repository
        .markConversationReadLocally(
          conversation.id,
          unreadCountHint: conversation.unreadCount,
        )
        .catchError((error) {
          debugPrint(
            '[ChatList] local read cache update failed for ${conversation.id}: $error',
          );
        });
  }
}

class _InboxHeader extends StatelessWidget {
  const _InboxHeader({
    required this.conversations,
    required this.controller,
    required this.onSearchChanged,
  });

  final List<ConversationSummary> conversations;
  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    final unreadTotal = conversations.fold<int>(
      0,
      (total, conversation) => total + conversation.unreadCount,
    );

    return SliverAppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      expandedHeight: 214,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Messages',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Campus deals, replies, and handoffs.',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.secondary.withValues(alpha: 0.08),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Center(
                            child: Icon(
                              Remix.notification_3_line,
                              color: AppColors.secondary,
                            ),
                          ),
                          if (unreadTotal > 0)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                height: 9,
                                width: 9,
                                decoration: const BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.75),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Remix.search_line, color: Colors.grey.shade500),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          onChanged: onSearchChanged,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Search conversations',
                            hintStyle: TextStyle(
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (controller.text.isNotEmpty)
                        IconButton(
                          tooltip: 'Clear search',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            controller.clear();
                            onSearchChanged('');
                          },
                          icon: Icon(
                            Remix.close_circle_line,
                            color: Colors.grey.shade500,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _HeaderPill(
                      icon: Remix.chat_1_line,
                      label: '${conversations.length} chats',
                      selected: true,
                    ),
                    const SizedBox(width: 8),
                    _HeaderPill(
                      icon: Remix.flashlight_line,
                      label: unreadTotal == 0
                          ? 'All caught up'
                          : '$unreadTotal new',
                      selected: unreadTotal > 0,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({
    required this.icon,
    required this.label,
    required this.selected,
  });

  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: selected ? Colors.white : Colors.grey.shade600,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey.shade700,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation, required this.onTap});

  final ConversationSummary conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasUnread = conversation.unreadCount > 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: hasUnread
                  ? AppColors.primary.withValues(alpha: 0.32)
                  : Colors.transparent,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.secondary.withValues(alpha: 0.06),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              _Avatar(
                imageUrl: conversation.participantAvatar,
                name: conversation.participantName,
                isActive: hasUnread,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.participantName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.text,
                              fontWeight: hasUnread
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _formatConversationTime(conversation.lastMessageAt),
                          style: TextStyle(
                            color: hasUnread
                                ? AppColors.primary
                                : Colors.grey.shade500,
                            fontSize: 11,
                            fontWeight: hasUnread
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: hasUnread
                                  ? AppColors.text
                                  : Colors.grey.shade600,
                              fontSize: 13,
                              fontWeight: hasUnread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (hasUnread)
                          Container(
                            constraints: const BoxConstraints(minWidth: 24),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              conversation.unreadCount > 99
                                  ? '99+'
                                  : conversation.unreadCount.toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        else
                          Icon(
                            Remix.arrow_right_s_line,
                            color: Colors.grey.shade400,
                            size: 20,
                          ),
                      ],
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

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.imageUrl,
    required this.name,
    required this.isActive,
  });

  final String imageUrl;
  final String name;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          height: 54,
          width: 54,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: isActive
                  ? const [AppColors.primary, AppColors.accent]
                  : [Colors.grey.shade200, Colors.grey.shade100],
            ),
          ),
          child: CircleAvatar(
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            backgroundImage: NetworkImage(imageUrl),
            onBackgroundImageError: (_, _) {},
            child: Text(
              _initials(name),
              style: const TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        Positioned(
          right: 1,
          bottom: 2,
          child: Container(
            height: 13,
            width: 13,
            decoration: BoxDecoration(
              color: isActive ? AppColors.success : Colors.grey.shade300,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _InboxState extends StatelessWidget {
  const _InboxState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 82,
            width: 82,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 34),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  final letters = parts.take(2).map((part) => part[0].toUpperCase()).join();
  return letters.isEmpty ? 'U' : letters;
}

String _formatConversationTime(DateTime? value) {
  if (value == null) return '';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(value.year, value.month, value.day);
  if (date == today) return DateFormat('h:mm a').format(value);
  if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return DateFormat('MMM d').format(value);
}
