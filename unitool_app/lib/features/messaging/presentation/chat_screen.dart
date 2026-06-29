import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';

import '../../../core/theme/app_color.dart';
import '../../../core/helpers/error_dialog.dart';
import '../data/conversation_model.dart';
import '../data/messaging_repository.dart';

class ChatScreen extends StatefulWidget {
  ChatScreen({
    super.key,
    required this.conversationId,
    required this.title,
    this.avatarUrl,
    this.productInfo,
    this.paymentSuccessful = false, // New parameter
  }) {
    debugPrint(
      '[ChatScreen] constructor: conversationId=$conversationId, title=$title, '
      'paymentSuccessful=$paymentSuccessful, hasProductInfo=${productInfo != null}',
    );
  }

  final String conversationId;
  final String title;
  final String? avatarUrl;
  final ProductChatInfo? productInfo;
  final bool paymentSuccessful; // New parameter

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _repository = MessagingRepository();
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;
  bool _isMarkingRead = false;
  late bool _isConversationUnlocked;
  bool _attachmentsSupported = false;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    debugPrint(
      '[ChatScreen] initState: conversationId=${widget.conversationId}, '
      'title=${widget.title}, paymentSuccessful=${widget.paymentSuccessful}',
    );
    _isConversationUnlocked = widget.paymentSuccessful;
    _loadConversationAccess();
    _markConversationReadOptimistically();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom(force: true);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending || !_isConversationUnlocked)
      return; // Check paymentSuccessful
    setState(() => _isSending = true);
    try {
      _messageController.clear();
      await _repository.sendMessage(
        conversationId: widget.conversationId,
        content: text,
      );
      _scrollToBottom(force: true);
    } catch (error) {
      if (!mounted) return;
      showErrorDialog(context, title: 'Error', message: error.toString());
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _sendAttachment(File file, String attachmentType) async {
    if (_isSending || !_isConversationUnlocked || !_attachmentsSupported)
      return; // Check paymentSuccessful
    setState(() => _isSending = true);
    try {
      final url = await _repository.uploadChatAttachment(
        conversationId: widget.conversationId,
        file: file,
        attachmentType: attachmentType,
      );
      await _repository.sendMessage(
        conversationId: widget.conversationId,
        content: _messageController.text.trim(),
        attachmentUrl: url,
        attachmentType: attachmentType,
      );
      _messageController.clear();
      _scrollToBottom(force: true);
    } catch (error) {
      if (!mounted) return;
      showErrorDialog(context, title: 'Error', message: error.toString());
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 82);
    if (picked == null) return;
    await _sendAttachment(File(picked.path), 'image/jpeg');
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(withReadStream: false);
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) return;
    final mime = result.files.single.extension == 'pdf'
        ? 'application/pdf'
        : 'application/octet-stream';
    await _sendAttachment(File(path), mime);
  }

  void _showAttachmentOptions() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Remix.image_line),
              title: const Text('Photo from gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Remix.camera_line),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Remix.file_line),
              title: const Text('File attachment'),
              onTap: () {
                Navigator.pop(ctx);
                _pickFile();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadConversationAccess() async {
    try {
      final isUnlocked = await _repository.isConversationUnlocked(
        widget.conversationId,
      );
      var attachmentsSupported = false;
      try {
        attachmentsSupported = await _repository.supportsMessageAttachments();
      } catch (error) {
        debugPrint('[ChatScreen] attachment support check failed: $error');
      }
      if (!mounted) return;
      setState(() {
        _isConversationUnlocked = _isConversationUnlocked || isUnlocked;
        _attachmentsSupported = attachmentsSupported;
      });
      debugPrint(
        '[ChatScreen] access resolved: conversationId=${widget.conversationId}, '
        'isConversationUnlocked=$_isConversationUnlocked, attachmentsSupported=$_attachmentsSupported',
      );
    } catch (error) {
      debugPrint(
        '[ChatScreen] access check failed for conversationId=${widget.conversationId}: $error',
      );
    }
  }

  Future<void> _markConversationReadOptimistically() async {
    final summary = await _repository.fetchConversationSummary(
      widget.conversationId,
    );
    if (summary != null && summary.unreadCount > 0) {
      await _repository.markConversationReadLocally(
        widget.conversationId,
        unreadCountHint: summary.unreadCount,
      );
    }
    await _repository.markConversationRead(widget.conversationId);
  }

  void _scrollToBottom({bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (force || target > 0) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _repository.currentUserId;

    return Scaffold(
      backgroundColor: const Color(0xFFEFF5F4),
      body: Column(
        children: [
          _ChatHeader(title: widget.title, avatarUrl: widget.avatarUrl),
          Expanded(
            child: StreamBuilder<ConversationSummary?>(
              stream: _repository.watchConversationSummary(
                widget.conversationId,
              ),
              builder: (context, snapshot) {
                final productInfo = _bestProductInfo(
                  widget.productInfo,
                  snapshot.data?.productChatInfo,
                );
                if (productInfo != null) {
                  return Column(
                    children: [
                      _ProductInfoHeader(productInfo: productInfo),
                      Expanded(child: _buildMessageList(currentUserId)),
                    ],
                  );
                }
                return _buildMessageList(currentUserId);
              },
            ),
          ),
          _MessageComposer(
            controller: _messageController,
            isSending: _isSending,
            onSend: _send,
            onAttachmentPressed: _attachmentsSupported
                ? _showAttachmentOptions
                : null,
            isLocked: !_isConversationUnlocked,
          ),
        ],
      ),
    );
  }

  ProductChatInfo? _bestProductInfo(
    ProductChatInfo? routeInfo,
    ProductChatInfo? fetchedInfo,
  ) {
    if (routeInfo == null) return fetchedInfo;
    if (fetchedInfo == null) return routeInfo;

    final routeHasImage =
        routeInfo.productImage != null && routeInfo.productImage!.isNotEmpty;
    final fetchedHasImage =
        fetchedInfo.productImage != null && fetchedInfo.productImage!.isNotEmpty;
    final routeHasPrice = routeInfo.productPrice > 0;
    final fetchedHasPrice = fetchedInfo.productPrice > 0;

    if ((routeHasImage && !fetchedHasImage) ||
        (routeHasPrice && !fetchedHasPrice)) {
      return routeInfo;
    }
    return fetchedInfo;
  }

  Widget _buildMessageList(String? currentUserId) {
    return StreamBuilder<List<ChatMessage>>(
      stream: _repository.watchMessages(widget.conversationId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !(snapshot.hasData && snapshot.data!.isNotEmpty)) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        if (snapshot.hasError) {
          return _ChatState(
            icon: Remix.wifi_off_line,
            title: 'Could not load chat',
            message: 'Pull back and open this conversation again.',
          );
        }

        final messages = _oldestMessagesFirst(snapshot.data ?? const []);
        _markIncomingMessagesRead(messages, currentUserId);
        if (messages.length != _lastMessageCount) {
          _lastMessageCount = messages.length;
          _scrollToBottom(force: true);
        }
        if (messages.isEmpty) {
          return const _ChatState(
            icon: Remix.chat_new_line,
            title: 'Start the conversation',
            message:
                'Say hello, ask about pickup details, or confirm availability.',
          );
        }

        return Stack(
          children: [
            const _ChatBackdrop(),
            ListView.builder(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final previous = index == 0 ? null : messages[index - 1];
                final next = index == messages.length - 1
                    ? null
                    : messages[index + 1];
                final isMine = message.senderId == currentUserId;
                final startsGroup =
                    previous == null ||
                    previous.senderId != message.senderId ||
                    message.createdAt
                            .difference(previous.createdAt)
                            .inMinutes
                            .abs() >
                        6;
                final endsGroup =
                    next == null || next.senderId != message.senderId;
                final showDate =
                    previous == null ||
                    !_isSameDay(previous.createdAt, message.createdAt);

                return Column(
                  children: [
                    if (showDate) _DateDivider(date: message.createdAt),
                    _MessageBubble(
                      message: message,
                      isMine: isMine,
                      startsGroup: startsGroup,
                      endsGroup: endsGroup,
                    ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }

  void _markIncomingMessagesRead(
    List<ChatMessage> messages,
    String? currentUserId,
  ) {
    if (_isMarkingRead || currentUserId == null) return;
    final hasUnreadIncoming = messages.any(
      (message) =>
          message.senderId != currentUserId &&
          message.status.toLowerCase() != 'read',
    );
    if (!hasUnreadIncoming) return;

    _isMarkingRead = true;
    _markConversationReadOptimistically().whenComplete(() {
      _isMarkingRead = false;
    });
  }

  List<ChatMessage> _oldestMessagesFirst(List<ChatMessage> messages) {
    final sorted = [...messages];
    sorted.sort((first, second) {
      final byDate = first.createdAt.compareTo(second.createdAt);
      if (byDate != 0) return byDate;
      return first.id.compareTo(second.id);
    });
    return sorted;
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({required this.title, required this.avatarUrl});

  final String title;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 14, 12),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Back',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Remix.arrow_left_s_line, size: 28),
              ),
              _HeaderAvatar(title: title, avatarUrl: avatarUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          height: 7,
                          width: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Active for campus chat',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Conversation options',
                onPressed: () {},
                icon: const Icon(Remix.more_2_fill),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderAvatar extends StatelessWidget {
  const _HeaderAvatar({required this.title, required this.avatarUrl});

  final String title;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final normalizedAvatarUrl = avatarUrl?.trim();
    final hasAvatarUrl =
        normalizedAvatarUrl != null && normalizedAvatarUrl.isNotEmpty;

    return Container(
      height: 42,
      width: 42,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [AppColors.primary, AppColors.accent]),
      ),
      child: ClipOval(
        child: hasAvatarUrl
            ? Image.network(
                normalizedAvatarUrl!,
                width: 42,
                height: 42,
                fit: BoxFit.cover,

                // ✅ أثناء التحميل
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },

                // ✅ لو فشلت الصورة
                errorBuilder: (_, __, ___) {
                  return Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    child: Text(_initials(title)),
                  );
                },
              )
            // ✅ مفيش صورة أصلاً
            : Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                child: Text(_initials(title)),
              ),
      ),
    );
  }
}

class _ProductInfoHeader extends StatelessWidget {
  const _ProductInfoHeader({required this.productInfo});

  final ProductChatInfo productInfo;

  @override
  Widget build(BuildContext context) {
    final isSale = productInfo.offerType?.toLowerCase() == 'sale';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Product Image
          if (productInfo.productImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                productInfo.productImage!,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Remix.shopping_bag_line,
                    color: AppColors.primary,
                  ),
                ),
              ),
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Remix.shopping_bag_line, color: AppColors.primary),
            ),
          const SizedBox(width: 12),
          // Product Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productInfo.productName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isSale
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : AppColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        productInfo.offerType ?? 'Item',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isSale ? AppColors.primary : AppColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '\$${productInfo.productPrice.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBackdrop extends StatelessWidget {
  const _ChatBackdrop();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(child: CustomPaint(painter: _ChatPatternPainter()));
  }
}

class _DateDivider extends StatelessWidget {
  const _DateDivider({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, top: 2),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white),
        ),
        child: Text(
          _formatDateDivider(date),
          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.startsGroup,
    required this.endsGroup,
  });

  final ChatMessage message;
  final bool isMine;
  final bool startsGroup;
  final bool endsGroup;

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width * 0.76;
    final bubbleColor = isMine ? AppColors.primary : Colors.white;
    final textColor = isMine ? Colors.white : AppColors.text;
    final radius = BorderRadius.only(
      topLeft: Radius.circular(isMine || startsGroup ? 21 : 8),
      topRight: Radius.circular(!isMine || startsGroup ? 21 : 8),
      bottomLeft: Radius.circular(isMine || endsGroup ? 21 : 8),
      bottomRight: Radius.circular(!isMine || endsGroup ? 21 : 8),
    );

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        margin: EdgeInsets.only(
          top: startsGroup ? 9 : 3,
          bottom: endsGroup ? 8 : 0,
          left: isMine ? 42 : 0,
          right: isMine ? 0 : 42,
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 7),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: AppColors.secondary.withValues(
                alpha: isMine ? 0.12 : 0.06,
              ),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.hasAttachment && message.isImageAttachment)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  message.attachmentUrl!,
                  width: 220,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 220,
                    height: 120,
                    color: Colors.black12,
                    child: const Icon(Remix.image_line),
                  ),
                ),
              )
            else if (message.hasAttachment)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isMine
                      ? Colors.white.withValues(alpha: 0.15)
                      : const Color(0xFFF4F8F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Remix.file_line,
                      color: isMine ? Colors.white : AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Attachment',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (message.content.isNotEmpty &&
                !message.content.startsWith('📷') &&
                !message.content.startsWith('📎'))
              Padding(
                padding: EdgeInsets.only(top: message.hasAttachment ? 8 : 0),
                child: Text(
                  message.content,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14.5,
                    height: 1.34,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('h:mm a').format(message.createdAt),
                  style: TextStyle(
                    fontSize: 10.5,
                    color: isMine ? Colors.white70 : Colors.grey.shade500,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 5),
                  Text(
                    message.status == 'read' ? '✓✓' : '✓',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageComposer extends StatefulWidget {
  const _MessageComposer({
    required this.controller,
    required this.isSending,
    required this.onSend,
    required this.onAttachmentPressed,
    this.isLocked = false, // New parameter
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback? onAttachmentPressed;
  final bool isLocked; // New parameter

  @override
  State<_MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<_MessageComposer> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _ComposerIconButton(
                icon: Remix.add_line,
                tooltip: 'Attach file or image',
                onPressed:
                    widget.isSending ||
                        widget.isLocked ||
                        widget.onAttachmentPressed == null
                    ? null
                    : widget.onAttachmentPressed, // Disable if locked
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F8F8),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    minLines: 1,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    onSubmitted: (_) => widget.onSend(),
                    enabled: !widget.isLocked, // Disable if locked
                    decoration: InputDecoration(
                      hintText: widget.isLocked
                          ? 'Messages locked until payment succeeds'
                          : 'Message...',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 46,
                width: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: AppColors.primary,
                    shape: const CircleBorder(),
                  ),
                  onPressed: widget.isSending || widget.isLocked
                      ? null
                      : widget.onSend, // Disable if locked
                  child: widget.isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Remix.send_plane_fill, size: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComposerIconButton extends StatelessWidget {
  const _ComposerIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      width: 46,
      child: IconButton.filledTonal(
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          foregroundColor: AppColors.primary,
        ),
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    );
  }
}

class _ChatState extends StatelessWidget {
  const _ChatState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const _ChatBackdrop(),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 82,
                  width: 82,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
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
          ),
        ),
      ],
    );
  }
}

class _ChatPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.38)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    for (double x = -24; x < size.width; x += 68) {
      for (double y = -10; y < size.height; y += 68) {
        canvas.drawCircle(Offset(x + 18, y + 18), 9, paint);
        canvas.drawLine(Offset(x + 36, y + 36), Offset(x + 48, y + 48), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  final letters = parts.take(2).map((part) => part[0].toUpperCase()).join();
  return letters.isEmpty ? 'U' : letters;
}

bool _isSameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

String _formatDateDivider(DateTime value) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(value.year, value.month, value.day);
  if (date == today) return 'Today';
  if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return DateFormat('EEE, MMM d').format(value);
}
