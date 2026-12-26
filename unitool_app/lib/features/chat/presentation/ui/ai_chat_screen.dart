import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:animate_do/animate_do.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/chat/presentation/cubit/ai_chat_cubit.dart';
import 'package:unitool_app/features/chat/repo/ai_repository_impl.dart';
import 'package:unitool_app/features/chat/data/ai_chat_message.dart';
import 'package:unitool_app/features/share_hub/presentation/screens/share_hub_feed_screen.dart';
import 'package:unitool_app/features/discover/presentation/screens/browse_all_tools_screen.dart';


class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  IconData _getActionIcon(MessageAction action) {
    switch (action) {
      case MessageAction.navigateToDiscover:
        return Remix.compass_3_line;
      case MessageAction.navigateToShareHub:
        return Remix.share_forward_fill;
      case MessageAction.searchTools:
        return Remix.search_line;
      case MessageAction.suggestRequestTitle:
      case MessageAction.suggestRequestDescription:
      case MessageAction.suggestCategory:
      case MessageAction.suggestRequestType:
        return Remix.edit_line;
      default:
        return Icons.arrow_forward;
    }
  }

  String _getActionTitle(MessageAction action) {
    switch (action) {
      case MessageAction.navigateToDiscover:
        return 'Go to Marketplace';
      case MessageAction.navigateToShareHub:
        return 'Go to UniShare';
      case MessageAction.searchTools:
        return 'Search Tools';
      case MessageAction.suggestRequestTitle:
        return 'Use Suggested Title';
      case MessageAction.suggestRequestDescription:
        return 'Use Suggested Description';
      case MessageAction.suggestCategory:
        return 'Use Suggested Category';
      case MessageAction.suggestRequestType:
        return 'Use Suggested Type';
      default:
        return 'Execute Action';
    }
  }

  String _getActionButtonText(MessageAction action) {
    switch (action) {
      case MessageAction.navigateToDiscover:
        return 'Go to Marketplace';
      case MessageAction.navigateToShareHub:
        return 'Go to UniShare';
      case MessageAction.searchTools:
        return 'Search';
      case MessageAction.suggestRequestTitle:
      case MessageAction.suggestRequestDescription:
      case MessageAction.suggestCategory:
      case MessageAction.suggestRequestType:
        return 'Copy & Use';
      default:
        return 'OK';
    }
  }

  void _executeAction(BuildContext context, MessageAction action, Map<String, dynamic>? actionData) {
    switch (action) {
      case MessageAction.navigateToDiscover:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const BrowseAllToolsScreen()));
        break;
      case MessageAction.navigateToShareHub:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ShareHubFeedScreen()));
        break;
      case MessageAction.searchTools:
        final query = actionData?['value'] ?? '';
        // Navigate to discover with search query
        Navigator.push(context, MaterialPageRoute(builder: (_) => const BrowseAllToolsScreen()));
        // TODO: Pass search query to discover screen
        break;
      case MessageAction.suggestRequestTitle:
      case MessageAction.suggestRequestDescription:
      case MessageAction.suggestCategory:
      case MessageAction.suggestRequestType:
        final value = actionData?['value'] ?? '';
        // Copy suggestion to clipboard
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Copied: $value'), duration: const Duration(seconds: 1)),
        );
        break;
      default:
        break;
    }
  }

  void _showActionDialog(BuildContext context, MessageAction action, Map<String, dynamic> actionData) {
    final value = actionData['value'] ?? '';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getActionTitle(action)),
        content: Text(value),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _executeAction(context, action, actionData);
            },
            child: Text(_getActionButtonText(action)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AiChatCubit(AiRepositoryImpl()),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.background,
              Colors.white,
              AppColors.primary.withOpacity(0.05),
            ],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.secondary, AppColors.secondary.withOpacity(0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Remix.sparkling_2_fill,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'UniTool AI',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.white.withOpacity(0.9),
            elevation: 0,
            foregroundColor: AppColors.text,
            actions: [
              IconButton(
                icon: const Icon(Remix.chat_delete_line),
                onPressed: () => context.read<AiChatCubit>().clearChatHistory(),
                tooltip: 'Clear chat',
              ),
            ],
          ),
          body: Column(
          children: [
            Expanded(
              child: BlocConsumer<AiChatCubit, AiChatState>(
                listener: (context, state) => _scrollToBottom(),
                builder: (context, state) {
                  if (state.messages.isEmpty || state.showOnboarding) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FadeInDown(
                            duration: const Duration(milliseconds: 800),
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [AppColors.secondary, AppColors.secondary.withOpacity(0.8)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.secondary.withOpacity(0.4),
                                    blurRadius: 30,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Remix.sparkling_2_fill,
                                color: Colors.white,
                                size: 60,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          FadeInUp(
                            duration: const Duration(milliseconds: 800),
                            delay: const Duration(milliseconds: 200),
                            child: const Text(
                              'Hi! I\'m UniTool AI',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          FadeInUp(
                            duration: const Duration(milliseconds: 800),
                            delay: const Duration(milliseconds: 400),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 48),
                              child: Text(
                                'Your intelligent assistant for tools, requests, and study help',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.grey,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          if (state.suggestions.isNotEmpty)
                            FadeInUp(
                              duration: const Duration(milliseconds: 800),
                              delay: const Duration(milliseconds: 600),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  alignment: WrapAlignment.center,
                                  children: state.suggestions.take(4).map((suggestion) {
                                    return _SuggestionChip(
                                      suggestion: suggestion,
                                      onTap: () => context.read<AiChatCubit>().useSuggestion(suggestion),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: state.messages.length + (state.isLoading || state.isStreaming ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == state.messages.length && (state.isLoading || state.isStreaming)) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.all(12.0),
                            child: _LoadingIndicator(),
                          ),
                        );
                      }
                      if (index >= state.messages.length) {
                        return const SizedBox.shrink();
                      }
                      final msg = state.messages[index];
                      if (msg.text.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return FadeInUp(
                        duration: const Duration(milliseconds: 400),
                        child: _ChatBubble(message: msg),
                      );
                    },
                  );
                },
              ),
            ),
            _buildInput(context),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildInput(BuildContext context) {
    final state = context.watch<AiChatCubit>().state;
    final showQuickActions = state.quickActions.isNotEmpty && state.messages.length <= 1;
    
    // Check for pending actions in the last message (only when not streaming)
    final lastMessage = state.messages.isNotEmpty ? state.messages.last : null;
    if (!state.isStreaming && lastMessage != null && lastMessage.action != MessageAction.none && lastMessage.actionData != null) {
      final actionValue = lastMessage.actionData!['value'];
      if (actionValue != null && actionValue is String && actionValue.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showActionDialog(context, lastMessage.action!, lastMessage.actionData!);
        });
      }
    }
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          if (showQuickActions)
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(22),
              ),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: state.quickActions.length,
                itemBuilder: (context, index) {
                  final action = state.quickActions[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: ActionChip(
                      label: Text(
                        action,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: () => context.read<AiChatCubit>().useQuickAction(action),
                      backgroundColor: Colors.white,
                      side: BorderSide(color: AppColors.border, width: 1),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  );
                },
              ),
            ),
          if (showQuickActions) const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.border, width: 1.5),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'Ask me anything...',
                      hintStyle: TextStyle(color: AppColors.grey.withOpacity(0.6)),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.transparent,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    ),
                    maxLines: 4,
                    minLines: 1,
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Builder(builder: (context) {
                    return Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary, AppColors.primary.withOpacity(0.85)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                  child: IconButton(
                    onPressed: () {
                      final text = _controller.text;
                      if (text.isNotEmpty) {
                        context.read<AiChatCubit>().sendMessage(text);
                        _controller.clear();
                      }
                    },
                    icon: const Icon(
                      Remix.send_plane_fill,
                      color: Colors.white,
                      size: 20,
                    ),
                    tooltip: 'Send message',
                  ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  final String suggestion;
  final VoidCallback onTap;

  const _SuggestionChip({
    required this.suggestion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Remix.cursor_line,
              size: 16,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              suggestion,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingIndicator extends StatelessWidget {
  const _LoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _TypingDot(color: AppColors.primary),
          SizedBox(width: 4),
          _TypingDot(color: AppColors.primary, delay: 200),
          SizedBox(width: 4),
          _TypingDot(color: AppColors.primary, delay: 400),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final AiChatMessage message;
  final bool isStreaming;
  const _ChatBubble({
    required this.message,
    this.isStreaming = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final displayText = message.text.isEmpty ? '...' : message.text;
    
    return GestureDetector(
      onLongPress: !isUser ? () => _showMessageActions(context) : null,
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
          decoration: BoxDecoration(
            gradient: isUser 
                ? LinearGradient(
                    colors: [AppColors.primary, AppColors.primary.withOpacity(0.85)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isUser ? null : Colors.white,
            borderRadius: BorderRadius.circular(20).copyWith(
              bottomRight: isUser ? const Radius.circular(8) : const Radius.circular(20),
              bottomLeft: isUser ? const Radius.circular(20) : const Radius.circular(8),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayText,
                style: TextStyle(
                  color: isUser ? Colors.white : AppColors.text,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              if (isStreaming) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TypingDot(color: isUser ? Colors.white70 : AppColors.primary),
                    const SizedBox(width: 4),
                    _TypingDot(color: isUser ? Colors.white70 : AppColors.primary, delay: 200),
                    const SizedBox(width: 4),
                    _TypingDot(color: isUser ? Colors.white70 : AppColors.primary, delay: 400),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showMessageActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy, color: AppColors.primary),
              title: const Text('Copy'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.text));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 1)),
                );
              },
            ),
            if (message.action != MessageAction.none)
              ListTile(
                leading: Icon(_getActionIcon(message.action!), color: AppColors.primary),
                title: Text(_getActionTitle(message.action!)),
                onTap: () {
                  Navigator.pop(context);
                  _executeAction(context, message.action!, message.actionData);
                },
              ),
            ListTile(
              leading: const Icon(Icons.share, color: AppColors.primary),
              title: const Text('Share'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implement share
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sharing...'), duration: Duration(seconds: 1)),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  IconData _getActionIcon(MessageAction action) {
    switch (action) {
      case MessageAction.navigateToDiscover:
        return Remix.compass_3_line;
      case MessageAction.navigateToShareHub:
        return Remix.share_forward_fill;
      case MessageAction.searchTools:
        return Remix.search_line;
      case MessageAction.suggestRequestTitle:
      case MessageAction.suggestRequestDescription:
      case MessageAction.suggestCategory:
      case MessageAction.suggestRequestType:
        return Remix.edit_line;
      default:
        return Icons.arrow_forward;
    }
  }

  String _getActionTitle(MessageAction action) {
    switch (action) {
      case MessageAction.navigateToDiscover:
        return 'Go to Marketplace';
      case MessageAction.navigateToShareHub:
        return 'Go to UniShare';
      case MessageAction.searchTools:
        return 'Search Tools';
      case MessageAction.suggestRequestTitle:
        return 'Use Suggested Title';
      case MessageAction.suggestRequestDescription:
        return 'Use Suggested Description';
      case MessageAction.suggestCategory:
        return 'Use Suggested Category';
      case MessageAction.suggestRequestType:
        return 'Use Suggested Type';
      default:
        return 'Execute Action';
    }
  }

  void _executeAction(BuildContext context, MessageAction action, Map<String, dynamic>? actionData) {
    switch (action) {
      case MessageAction.navigateToDiscover:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const BrowseAllToolsScreen()));
        break;
      case MessageAction.navigateToShareHub:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ShareHubFeedScreen()));
        break;
      case MessageAction.searchTools:
        final query = actionData?['value'] ?? '';
        // Navigate to discover with search query
        Navigator.push(context, MaterialPageRoute(builder: (_) => const BrowseAllToolsScreen()));
        // TODO: Pass search query to discover screen
        break;
      case MessageAction.suggestRequestTitle:
      case MessageAction.suggestRequestDescription:
      case MessageAction.suggestCategory:
      case MessageAction.suggestRequestType:
        final value = actionData?['value'] ?? '';
        // Copy suggestion to clipboard
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Copied: $value'), duration: const Duration(seconds: 1)),
        );
        break;
      default:
        break;
    }
  }
}

class _TypingDot extends StatefulWidget {
  final Color color;
  final int delay;
  const _TypingDot({required this.color, this.delay = 0});

  @override
  State<_TypingDot> createState() => _TypingDotState();
}

class _TypingDotState extends State<_TypingDot> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..repeat(reverse: true);
    
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: widget.color.withOpacity(_animation.value),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }
}
