import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:animate_do/animate_do.dart';
import 'package:remixicon/remixicon.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/helpers/success_dialog.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/helpers/error_dialog.dart';
import 'package:unitool_app/shared/widgets/payment_success_dialog.dart';
import 'package:unitool_app/features/share_hub/presentation/cubit/share_hub_cubit.dart';
import 'package:unitool_app/features/share_hub/presentation/screens/create_offer_screen.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_request.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_offer.dart';
import 'package:unitool_app/features/checkout/data/repos/checkout_repository.dart';
import 'package:unitool_app/features/checkout/presentation/screens/stripe_checkout_screen.dart';
import 'package:unitool_app/features/messaging/presentation/chat_screen.dart';
import 'package:unitool_app/features/messaging/data/conversation_model.dart';
import 'package:unitool_app/features/notifications/data/notification_repository.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class NeedDetailsScreen extends StatefulWidget {
  final String needId;

  const NeedDetailsScreen({super.key, required this.needId});

  @override
  State<NeedDetailsScreen> createState() => _NeedDetailsScreenState();
}

class _NeedDetailsScreenState extends State<NeedDetailsScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final _notificationRepository = NotificationRepository();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _loadNeedDetails();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadNeedDetails() async {
    final cubit = context.read<ShareHubCubit>();
    await cubit.getRequestById(widget.needId);
    await cubit.loadOffers(widget.needId);
    await cubit.loadLikedRequests();
  }

  Future<void> _makeOffer() async {
    final cubit = context.read<ShareHubCubit>();
    final request = cubit.state.selectedRequest;
    if (request == null) return;
    if (request.status == RequestStatus.completed) return;

    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final alreadySubmitted = cubit.state.offers.any(
      (offer) => offer.needId == widget.needId && offer.userId == currentUserId,
    );
    if (alreadySubmitted) return;

    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: CreateOfferScreen(needId: widget.needId),
        ),
      ),
    );

    if (created == true && mounted) {
      await cubit.loadOffers(widget.needId);
      await cubit.refreshRequest(widget.needId);
    }
  }

  Future<void> _toggleLike() async {
    await context.read<ShareHubCubit>().toggleLike(widget.needId);
  }

  Future<void> _reportNeed() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Report this Need'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ReportOption(
              icon: Remix.spam_line,
              label: 'Spam or Scam',
              onTap: () => Navigator.pop(ctx, 'Spam or Scam'),
            ),
            _ReportOption(
              icon: Remix.emotion_unhappy_line,
              label: 'Inappropriate Content',
              onTap: () => Navigator.pop(ctx, 'Inappropriate Content'),
            ),
            _ReportOption(
              icon: Remix.information_line,
              label: 'Misleading Information',
              onTap: () => Navigator.pop(ctx, 'Misleading Information'),
            ),
            _ReportOption(
              icon: Remix.flag_line,
              label: 'Other',
              onTap: () => Navigator.pop(ctx, 'Other'),
            ),
          ],
        ),
      ),
    );
    if (reason != null && mounted) {
      try {
        await context.read<ShareHubCubit>().reportNeed(widget.needId, reason);
        if (mounted) {
          showSuccessDialog(
            context,
            title: 'Report Submitted',
            message: 'Thank you for helping keep UniTool safe.',
            buttonText: 'Done',
          );
        }
      } catch (e) {
        if (mounted) {
          showErrorDialog(context, title: 'Error', message: e.toString());
        }
      }
    }
  }

  Future<void> _acceptOffer(ShareHubOffer offer) async {
    final request = context.read<ShareHubCubit>().state.selectedRequest;
    if (request?.status == RequestStatus.completed) return;

    // Show confirmation popup first
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirm Purchase'),
        content: Text(
          'You are about to purchase "${offer.displayTitle}" for ${offer.price != null ? 'EGP ${offer.price!.toStringAsFixed(2)}' : 'agreed price'}.\n\n'
          'This will reject all other offers. Do you want to proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Confirm & Pay'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      // Show payment confirmation popup (similar to rental flow)
      if (mounted) {
        final paymentConfirmed = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (paymentCtx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Complete Payment'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Item: ${offer.displayTitle}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  'Amount: EGP ${offer.price?.toStringAsFixed(2) ?? '0.00'}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'You will be redirected to complete the payment securely.',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(paymentCtx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(paymentCtx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Proceed to Payment'),
              ),
            ],
          ),
        );

        if (paymentConfirmed == true && mounted) {
          await _proceedToPayment(offer);
        }
      }
    } catch (e) {
      if (mounted) {
        showErrorDialog(
          context,
          title: 'Error',
          message: 'Failed to accept offer: $e',
        );
      }
    }
  }

  Future<void> _rejectOffer(ShareHubOffer offer) async {
    final request = context.read<ShareHubCubit>().state.selectedRequest;
    if (request?.status == RequestStatus.completed) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reject Offer?'),
        content: Text(
          'Reject "${offer.displayTitle}" from ${offer.userName}? They will be notified.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<ShareHubCubit>().updateOfferStatus(
          offer.id,
          OfferStatus.rejected,
        );

        // Send notification to offer sender
        try {
          await _notificationRepository.createNotification(
            userId: offer.userId,
            type: 'offer_rejected',
            content:
                'Your "${offer.displayTitle}" offer was not selected. Keep looking for other opportunities!',
            actorId: Supabase.instance.client.auth.currentUser?.id,
            itemId: widget.needId,
          );
        } catch (_) {}

        if (mounted) {
          showSuccessDialog(
            context,
            title: 'Offer Rejected',
            message:
                'The offer has been rejected and the student has been notified.',
            buttonText: 'Done',
          );
        }
      } catch (e) {
        if (mounted) {
          showErrorDialog(
            context,
            title: 'Error',
            message: 'Failed to reject offer: $e',
          );
        }
      }
    }
  }

  Future<void> _proceedToPayment(ShareHubOffer offer) async {
    final request = context.read<ShareHubCubit>().state.selectedRequest;
    if (request == null || !mounted) return;

    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser == null) return;

    try {
      // Navigate to Stripe checkout screen (same as rental flow)
      final result = await Navigator.push<CheckoutTransactionResult>(
        context,
        MaterialPageRoute(
          builder: (_) => StripeCheckoutScreen(
            tool: ToolModel(
              id: offer.id,
              title: offer.displayTitle,
              description: offer.message,
              price: offer.price ?? 0,
              rentalPeriod: 'Purchase',
              condition: 'N/A',
              imageUrl: offer.imageUrl ?? 'https://placehold.co/600x400/png',
              category: request.category,
              location: request.userUniversity,
              available: true,
              ownerName: offer.userName,
              ownerUniversity: offer.userUniversity,
              ownerAvatar: 'https://ui-avatars.com/api/?name=${offer.userName}',
            ),
            shareHubOffer: offer,
            totalDue: offer.price ?? 0,
          ),
        ),
      );

      if (result == null || !mounted) return;

      // Complete the ShareHub flow only after checkout succeeds.
      await context.read<ShareHubCubit>().acceptOffer(widget.needId, offer.id);

      // Send notification to seller
      try {
        await _notificationRepository.createNotification(
          userId: offer.userId,
          type: 'offer_accepted',
          content:
              'Your "${offer.displayTitle}" offer has been accepted and paid.',
          actorId: currentUser.id,
          itemId: widget.needId,
          conversationId: result.conversationId,
        );
        await _notificationRepository.createNotification(
          userId: offer.userId,
          type: 'payment_received',
          content:
              'Payment received for "${offer.displayTitle}". Please proceed.',
          actorId: currentUser.id,
          itemId: widget.needId,
          conversationId: result.conversationId,
        );
      } catch (_) {}

      // Show success dialog with chat option (same as rental flow)
      showDialog(
        context: context,
        builder: (ctx) => PaymentSuccessDialog(
          onOpenConversation: () {
            Navigator.pop(ctx); // Close the dialog
            _openChat(result.conversationId, offer, request);
          },
        ),
      );
    } catch (e) {
      if (mounted) {
        showErrorDialog(
          context,
          title: 'Payment Failed',
          message: 'Failed to process payment: $e',
        );
      }
    }
  }

  Future<void> _shareNeed(ShareHubRequest request) async {
    final box = context.findRenderObject() as RenderBox?;
    final title = 'ShareComunity need: ${request.category}';
    final details = [
      title,
      if (request.description.trim().isNotEmpty) request.description.trim(),
    ].join('\n\n');

    await SharePlus.instance.share(
      ShareParams(
        text: details,
        subject: title,
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Future<void> _openChat(
    String conversationId,
    ShareHubOffer offer,
    ShareHubRequest request,
  ) async {
    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: conversationId,
          title: offer.userName,
          avatarUrl: null,
          paymentSuccessful: true,
          productInfo: ProductChatInfo(
            productName: offer.displayTitle,
            productPrice: offer.price ?? 0,
            productImage: offer.imageUrl,
            sellerName: offer.userName,
            offerType: offer.offerType.displayName,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<ShareHubCubit, ShareHubState>(
        builder: (context, state) {
          if (state.isLoading && state.selectedRequest == null) {
            return _buildSkeletonLoading();
          }

          final request = state.selectedRequest;
          if (request == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Remix.inbox_line, size: 64, color: AppColors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'Need not found',
                    style: TextStyle(color: AppColors.grey, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          final isOwner = _isCurrentUserOwner(request);
          final offers = state.offers;
          final currentUserId = Supabase.instance.client.auth.currentUser?.id;
          final hasSubmittedOffer = offers.any(
            (offer) =>
                offer.needId == widget.needId && offer.userId == currentUserId,
          );
          final isCompleted = request.status == RequestStatus.completed;
          final isLiked = state.likedRequests.contains(widget.needId);
          final isAccepted =
              request.status == RequestStatus.accepted || isCompleted;

          return CustomScrollView(
            slivers: [
              _buildSliverAppBar(request),
              SliverToBoxAdapter(
                child: _buildNeedContent(
                  request,
                  isOwner,
                  isAccepted,
                  isLiked,
                  hasSubmittedOffer,
                ),
              ),
              SliverToBoxAdapter(child: _buildDividerWithLabel('OFFERS')),
              if (state.isLoadingOffers)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (offers.isEmpty)
                SliverToBoxAdapter(child: _buildEmptyOffers(isOwner))
              else
                ..._buildOffersSlivers(offers, isOwner, isAccepted),
              if (isCompleted)
                SliverToBoxAdapter(child: _buildCompletedButton()),
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          );
        },
      ),
    );
  }

  // ============================================
  // BUILD METHODS
  // ============================================

  Widget _buildSkeletonLoading() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SkeletonWidget(height: 32, width: 120),
          const SizedBox(height: 16),
          _SkeletonWidget(height: 100),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _SkeletonWidget(height: 48)),
              const SizedBox(width: 12),
              Expanded(child: _SkeletonWidget(height: 48)),
            ],
          ),
          const SizedBox(height: 16),
          _SkeletonWidget(height: 120),
          const SizedBox(height: 16),
          _SkeletonWidget(height: 80),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(ShareHubRequest request) {
    return SliverAppBar(
      expandedHeight: 0,
      floating: false,
      pinned: true,
      backgroundColor: Colors.white,
      elevation: 0,
      foregroundColor: AppColors.text,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.background,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back_rounded, size: 20),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        request.category,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.text,
          fontSize: 16,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: Icon(Remix.share_line, size: 18, color: AppColors.text),
          ),
          onPressed: () => _shareNeed(request),
        ),
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: Icon(Remix.more_2_line, size: 18, color: AppColors.text),
          ),
          onPressed: _reportNeed,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildNeedContent(
    ShareHubRequest request,
    bool isOwner,
    bool isAccepted,
    bool isLiked,
    bool hasSubmittedOffer,
  ) {
    return FadeInUp(
      duration: const Duration(milliseconds: 300),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== Badges Row =====
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PremiumBadge(
                  label: request.priority.displayName,
                  color: _getPriorityColor(request.priority),
                  icon: _getPriorityIcon(request.priority),
                ),
                _PremiumBadge(
                  label: request.status.displayName,
                  color: _getStatusColor(request.status),
                  icon: _getStatusIcon(request.status),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ===== Title / Category Header =====
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.white, AppColors.primary.withOpacity(0.03)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Remix.information_line,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        'Description',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (request.description.isNotEmpty)
                    Text(
                      request.description,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.7,
                        color: AppColors.text.withOpacity(0.85),
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          Icon(
                            Remix.edit_box_line,
                            size: 40,
                            color: AppColors.grey.withOpacity(0.4),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No description provided',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.grey,
                            ),
                          ),
                          Text(
                            'The student posted this need in "${request.category}"',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.grey.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===== Stats Row =====
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: isLiked ? Remix.heart_fill : Remix.heart_line,
                    value: '${request.likesCount}',
                    label: 'Likes',
                    color: AppColors.error,
                    isActive: isLiked,
                    onTap: _toggleLike,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: Remix.hand_coin_line,
                    value: '${request.offersCount}',
                    label: 'Offers',
                    color: AppColors.accent,
                    isActive: false,
                  ),
                ),
              ],
            ),
            if (!isOwner && !isAccepted)
              _buildMakeOfferButton(
                hasSubmittedOffer: hasSubmittedOffer,
                padding: const EdgeInsets.only(top: 16),
              ),
            const SizedBox(height: 16),

            // ===== Details Card =====
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Remix.file_info_line,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Details',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(
                    icon: Remix.grid_line,
                    label: 'Category',
                    value: request.category,
                  ),
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: Remix.time_line,
                    label: 'Posted',
                    value: _formatDate(request.createdAt),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===== Owner Info Card =====
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.white, AppColors.primary.withOpacity(0.03)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Remix.user_line,
                          size: 16,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Posted by',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      // Avatar
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primary.withOpacity(0.8),
                            ],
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
                        child: Center(
                          child: Text(
                            _getInitials(request.userName),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.userName,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Remix.school_line,
                                  size: 14,
                                  color: AppColors.grey,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    request.userUniversity,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.grey,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Remix.verified_badge_fill,
                              size: 14,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Student',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.success,
                              ),
                            ),
                          ],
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

  Widget _buildDividerWithLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.3),
                    AppColors.primary.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyOffers(bool isOwner) {
    return FadeInUp(
      duration: const Duration(milliseconds: 400),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(
                isOwner ? Remix.inbox_line : Remix.hand_coin_line,
                size: 48,
                color: AppColors.grey.withOpacity(0.4),
              ),
              const SizedBox(height: 16),
              Text(
                isOwner ? 'No offers yet' : 'Be the first to offer!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.grey,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isOwner
                    ? 'Offers will appear here when\nstudents respond to your need.'
                    : 'Help this student by making\nan offer for their need.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.grey.withOpacity(0.7),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildOffersSlivers(
    List<ShareHubOffer> offers,
    bool isOwner,
    bool isAccepted,
  ) {
    final acceptedOffer = offers
        .where((o) => o.status == OfferStatus.accepted)
        .firstOrNull;

    if (!isOwner) {
      final currentUserId = Supabase.instance.client.auth.currentUser?.id;
      return [
        for (var i = 0; i < offers.length; i++)
          SliverToBoxAdapter(
            child: FadeInUp(
              duration: Duration(milliseconds: 300 + (i * 80)),
              child: _ViewerOfferCard(
                offer: offers[i],
                isCurrentUserOffer: offers[i].userId == currentUserId,
              ),
            ),
          ),
      ];
    }

    final pendingOrRelevant = isOwner
        ? offers
        : offers
              .where(
                (o) =>
                    o.status == OfferStatus.accepted ||
                    o.status == OfferStatus.pending,
              )
              .toList();

    final cards = <Widget>[];

    if (acceptedOffer != null) {
      cards.add(
        SliverToBoxAdapter(child: _buildAcceptedBanner(acceptedOffer, isOwner)),
      );
    }

    for (var i = 0; i < pendingOrRelevant.length; i++) {
      final offer = pendingOrRelevant[i];
      final isAcceptedCard = offer.status == OfferStatus.accepted;
      // Don't show accepted card again if we already showed it as a banner
      if (isAcceptedCard && acceptedOffer != null) continue;

      cards.add(
        SliverToBoxAdapter(
          child: FadeInUp(
            duration: Duration(milliseconds: 300 + (i * 80)),
            child: _OwnerOfferCard(
              offer: offer,
              onAccept: () => _acceptOffer(offer),
              onReject: () => _rejectOffer(offer),
              actionsEnabled: !isAccepted,
            ),
          ),
        ),
      );
    }

    return cards;
  }

  Widget _buildAcceptedBanner(ShareHubOffer acceptedOffer, bool isOwner) {
    return FadeInUp(
      duration: const Duration(milliseconds: 400),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.success.withOpacity(0.1),
                AppColors.success.withOpacity(0.05),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.success.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Remix.check_double_line,
                  color: AppColors.success,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Offer Accepted',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isOwner
                          ? 'You accepted "${acceptedOffer.displayTitle}". Proceed to arrange payment.'
                          : 'Your offer was accepted! The owner will contact you.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.grey,
                        height: 1.3,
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

  Widget _buildCompletedButton() {
    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: SizedBox(
          width: double.infinity,
          height: 60,
          child: ElevatedButton.icon(
            onPressed: null,
            icon: const Icon(Remix.check_double_line, size: 22),
            label: const Text(
              'Completed',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              disabledBackgroundColor: AppColors.grey.withOpacity(0.35),
              disabledForegroundColor: AppColors.grey,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMakeOfferButton({
    required bool hasSubmittedOffer,
    EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(16, 16, 16, 0),
  }) {
    final isDisabled = hasSubmittedOffer;

    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      child: Padding(
        padding: padding,
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(scale: _pulseAnimation.value, child: child);
          },
          child: SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: isDisabled ? null : _makeOffer,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.success.withOpacity(0.18),
                disabledForegroundColor: AppColors.success,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                shadowColor: AppColors.primary.withOpacity(0.3),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isDisabled ? Remix.check_line : Remix.add_circle_line,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isDisabled ? 'Offer Submitted' : 'Make an Offer',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _isCurrentUserOwner(ShareHubRequest request) {
    final currentUser = Supabase.instance.client.auth.currentUser;
    return currentUser?.id == request.userId;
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

  IconData _getPriorityIcon(NeedPriority priority) {
    switch (priority) {
      case NeedPriority.low:
        return Remix.arrow_down_line;
      case NeedPriority.normal:
        return Remix.alert_line;
      case NeedPriority.urgent:
        return Remix.arrow_up_line;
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

  IconData _getStatusIcon(RequestStatus status) {
    switch (status) {
      case RequestStatus.active:
        return Remix.time_line;
      case RequestStatus.accepted:
        return Remix.check_double_line;
      case RequestStatus.completed:
        return Remix.checkbox_circle_fill;
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return letters.isEmpty ? 'U' : letters;
  }

  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}
// ============================================
// PREMIUM BADGE WIDGET
// ============================================

class _PremiumBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _PremiumBadge({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================
// STAT CARD WIDGET
// ============================================

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final bool isActive;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.isActive = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              isActive ? color.withOpacity(0.15) : Colors.white,
              isActive ? color.withOpacity(0.08) : Colors.white,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? color.withOpacity(0.3) : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: isActive ? color : AppColors.grey),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isActive ? color : AppColors.text,
              ),
            ),
            if (label.isNotEmpty)
              Text(
                label,
                style: TextStyle(fontSize: 11, color: AppColors.grey),
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================
// DETAIL ROW WIDGET
// ============================================

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================
// OWNER OFFER CARD
// ============================================

class _ViewerOfferCard extends StatelessWidget {
  const _ViewerOfferCard({
    required this.offer,
    required this.isCurrentUserOffer,
  });

  final ShareHubOffer offer;
  final bool isCurrentUserOffer;

  @override
  Widget build(BuildContext context) {
    if (!isCurrentUserOffer) {
      return _LockedOfferCard();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary,
                        AppColors.primary.withOpacity(0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      _initials(offer.userName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.userName,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Your offer',
                        style: TextStyle(fontSize: 12, color: AppColors.grey),
                      ),
                    ],
                  ),
                ),
                _OfferStatusBadge(status: offer.status),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: offer.imageUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            offer.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Remix.image_line,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : Icon(Remix.shopping_bag_line, color: AppColors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.displayTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _OfferMiniBadge(
                            label: offer.offerType.displayName,
                            color: offer.offerType == OfferType.sale
                                ? AppColors.primary
                                : AppColors.accent,
                          ),
                          if (offer.rentalPeriod != null &&
                              offer.rentalPeriod!.trim().isNotEmpty)
                            Text(
                              offer.rentalPeriod!,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.grey,
                              ),
                            ),
                          if (offer.price != null)
                            Text(
                              'EGP ${offer.price!.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 16,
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
          ],
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return letters.isEmpty ? 'U' : letters;
  }
}

class _LockedOfferCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 148,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _SkeletonBlock(width: 44, height: 44, radius: 22),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            _SkeletonBlock(width: 130, height: 14),
                            SizedBox(height: 8),
                            _SkeletonBlock(width: 90, height: 10),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: const [
                      _SkeletonBlock(width: 56, height: 56, radius: 14),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SkeletonBlock(width: double.infinity, height: 14),
                            SizedBox(height: 10),
                            _SkeletonBlock(width: 120, height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                child: Container(color: Colors.white.withOpacity(0.62)),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Remix.lock_line,
                    color: AppColors.accent,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "You're not allowed to see others' offers.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferMiniBadge extends StatelessWidget {
  const _OfferMiniBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    required this.width,
    required this.height,
    this.radius = 8,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _OwnerOfferCard extends StatefulWidget {
  final ShareHubOffer offer;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final bool actionsEnabled;

  const _OwnerOfferCard({
    required this.offer,
    required this.onAccept,
    required this.onReject,
    this.actionsEnabled = true,
  });

  @override
  State<_OwnerOfferCard> createState() => _OwnerOfferCardState();
}

class _OwnerOfferCardState extends State<_OwnerOfferCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _expandController;
  late Animation<double> _expandAnimation;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;
    final isPending = offer.status == OfferStatus.pending;
    final canAct = isPending && widget.actionsEnabled;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _isExpanded = !_isExpanded;
            if (_isExpanded) {
              _expandController.forward();
            } else {
              _expandController.reverse();
            }
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isPending
                  ? AppColors.primary.withOpacity(0.2)
                  : offer.status == OfferStatus.accepted
                  ? AppColors.success.withOpacity(0.3)
                  : AppColors.border,
              width: isPending ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  // Avatar
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary,
                          AppColors.primary.withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        _getInitials(offer.userName),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          offer.userName,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Remix.school_line,
                              size: 12,
                              color: AppColors.grey,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                offer.userUniversity,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.grey,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _OfferStatusBadge(status: offer.status),
                ],
              ),
              const SizedBox(height: 14),

              // Product Info
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: offer.imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              offer.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                Remix.image_line,
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        : Icon(
                            Remix.shopping_bag_line,
                            color: AppColors.primary,
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          offer.displayTitle,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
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
                                color: offer.offerType == OfferType.sale
                                    ? AppColors.primary.withOpacity(0.1)
                                    : AppColors.accent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                offer.offerType.displayName,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: offer.offerType == OfferType.sale
                                      ? AppColors.primary
                                      : AppColors.accent,
                                ),
                              ),
                            ),
                            if (offer.price != null) ...[
                              const SizedBox(width: 8),
                              Text(
                                'EGP ${offer.price!.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.success,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Expandable Content
              SizeTransition(
                sizeFactor: _expandAnimation,
                axisAlignment: -1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 14),
                    Divider(color: AppColors.border.withOpacity(0.5)),
                    const SizedBox(height: 14),

                    if (offer.message.isNotEmpty) ...[
                      _buildInfoSection(
                        icon: Remix.file_text_line,
                        title: 'Description',
                        content: offer.message,
                      ),
                      const SizedBox(height: 12),
                    ],

                    const SizedBox(height: 16),

                    if (canAct)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: widget.onReject,
                              icon: Icon(Remix.close_line, size: 18),
                              label: const Text('Reject'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: const BorderSide(color: AppColors.error),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: widget.onAccept,
                              icon: Icon(Remix.check_line, size: 18),
                              label: const Text('Accept'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    else if (isPending && !widget.actionsEnabled)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: null,
                          icon: const Icon(Remix.check_double_line, size: 18),
                          label: const Text('Completed'),
                          style: ElevatedButton.styleFrom(
                            disabledBackgroundColor: AppColors.grey.withOpacity(
                              0.25,
                            ),
                            disabledForegroundColor: AppColors.grey,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              if (!_isExpanded)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Icon(
                      Remix.arrow_down_s_line,
                      size: 20,
                      color: AppColors.grey,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 14, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.grey,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                content,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.text,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return letters.isEmpty ? 'U' : letters;
  }
}

// ============================================
// OFFER STATUS BADGE
// ============================================

class _OfferStatusBadge extends StatelessWidget {
  final OfferStatus status;

  const _OfferStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _getBgColor(),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getIcon(), size: 12, color: _getColor()),
          const SizedBox(width: 4),
          Text(
            status.displayName,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: _getColor(),
            ),
          ),
        ],
      ),
    );
  }

  Color _getColor() {
    switch (status) {
      case OfferStatus.pending:
        return AppColors.warning;
      case OfferStatus.accepted:
        return AppColors.success;
      case OfferStatus.rejected:
        return AppColors.error;
      case OfferStatus.withdrawn:
        return AppColors.grey;
    }
  }

  Color _getBgColor() {
    return _getColor().withOpacity(0.12);
  }

  IconData _getIcon() {
    switch (status) {
      case OfferStatus.pending:
        return Remix.time_line;
      case OfferStatus.accepted:
        return Remix.check_line;
      case OfferStatus.rejected:
        return Remix.close_line;
      case OfferStatus.withdrawn:
        return Remix.arrow_go_back_line;
    }
  }
}

// ============================================
// SKELETON LOADING
// ============================================

class _SkeletonWidget extends StatelessWidget {
  final double height;
  final double? width;

  const _SkeletonWidget({required this.height, this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}

// ============================================
// REPORT OPTION
// ============================================

class _ReportOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ReportOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.error),
      title: Text(label),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
