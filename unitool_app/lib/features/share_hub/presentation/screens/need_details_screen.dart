import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:animate_do/animate_do.dart';
import 'package:remixicon/remixicon.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/helpers/success_dialog.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/helpers/error_dialog.dart';
import 'package:unitool_app/shared/widgets/payment_success_dialog.dart';
import 'package:unitool_app/features/share_hub/presentation/cubit/share_hub_cubit.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_request.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_offer.dart';
import 'package:unitool_app/features/checkout/data/repos/checkout_repository.dart';
import 'package:unitool_app/features/checkout/presentation/screens/stripe_checkout_screen.dart';
import 'package:unitool_app/features/messaging/presentation/chat_screen.dart';
import 'package:unitool_app/features/messaging/data/messaging_repository.dart';
import 'package:unitool_app/features/messaging/data/conversation_model.dart';
import 'package:unitool_app/features/notifications/data/notification_repository.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class NeedDetailsScreen extends StatefulWidget {
  final String needId;

  const NeedDetailsScreen({
    super.key,
    required this.needId,
  });

  @override
  State<NeedDetailsScreen> createState() => _NeedDetailsScreenState();
}

class _NeedDetailsScreenState extends State<NeedDetailsScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final _messagingRepository = MessagingRepository();
  final _notificationRepository = NotificationRepository();
  bool _isLiked = false;
  bool _isSaved = false;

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
    final state = cubit.state;
    if (mounted) {
      setState(() {
        _isLiked = state.likedRequests.contains(widget.needId);
      });
    }
  }

  Future<void> _makeOffer() async {
    final cubit = context.read<ShareHubCubit>();
    final request = cubit.state.selectedRequest;
    if (request == null) return;

    // Show offer creation dialog
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => _OfferCreationDialog(needId: widget.needId),
    );

    if (result != null && mounted) {
      try {
        await cubit.createOffer(
          needId: widget.needId,
          price: result['price'] as double?,
          offerType: result['offerType'] == 'Rental' ? OfferType.rental : OfferType.sale,
          productName: result['productName'] as String,
          productDescription: result['productDescription'] as String? ?? '',
          productImages: result['productImages'] as List<String>? ?? [],
        );

        if (mounted) {
          showSuccessDialog(
            context,
            title: 'Offer Created!',
            message: 'Your offer has been submitted successfully. The need owner will review it.',
            buttonText: 'OK',
          );
        }
      } catch (e) {
        if (mounted) {
          showErrorDialog(
            context,
            title: 'Error',
            message: 'Failed to create offer: $e',
          );
        }
      }
    }
  }

  Future<void> _toggleLike() async {
    await context.read<ShareHubCubit>().toggleLike(widget.needId);
    final cubit = context.read<ShareHubCubit>();
    if (mounted) {
      setState(() => _isLiked = cubit.state.likedRequests.contains(widget.needId));
    }
  }

  Future<void> _toggleSave() async {
    final cubit = context.read<ShareHubCubit>();
    if (_isSaved) {
      await cubit.unsaveNeed(widget.needId);
    } else {
      await cubit.saveNeed(widget.needId);
    }
    if (mounted) setState(() => _isSaved = !_isSaved);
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
    // Show confirmation popup first
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirm Purchase'),
        content: Text(
          'You are about to purchase "${offer.productName}" for ${offer.price != null ? 'EGP ${offer.price!.toStringAsFixed(2)}' : 'agreed price'}.\n\n'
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
      // Accept the offer (rejects others)
      await context.read<ShareHubCubit>().acceptOffer(widget.needId, offer.id);

      // Send notification to offer sender
      try {
        await _notificationRepository.createNotification(
          userId: offer.userId,
          type: 'offer_accepted',
          content: 'Your "${offer.productName}" offer has been accepted! The buyer will contact you.',
          actorId: Supabase.instance.client.auth.currentUser?.id,
          itemId: widget.needId,
        );
      } catch (_) {}

      // Show payment confirmation popup (similar to rental flow)
      if (mounted) {
        final paymentConfirmed = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (paymentCtx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Complete Payment'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Item: ${offer.productName}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  'Amount: EGP ${offer.price?.toStringAsFixed(2) ?? '0.00'}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.success),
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reject Offer?'),
        content: Text(
          'Reject "${offer.productName}" from ${offer.userName}? They will be notified.',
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
        await context
            .read<ShareHubCubit>()
            .updateOfferStatus(offer.id, OfferStatus.rejected);

        // Send notification to offer sender
        try {
          await _notificationRepository.createNotification(
            userId: offer.userId,
            type: 'offer_rejected',
            content: 'Your "${offer.productName}" offer was not selected. Keep looking for other opportunities!',
            actorId: Supabase.instance.client.auth.currentUser?.id,
            itemId: widget.needId,
          );
        } catch (_) {}

        if (mounted) {
          showSuccessDialog(
            context,
            title: 'Offer Rejected',
            message: 'The offer has been rejected and the student has been notified.',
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
              title: offer.productName,
              description: offer.productDescription,
              price: offer.price ?? 0,
              rentalPeriod: 'Purchase',
              condition: 'N/A',
              imageUrl: offer.productImages.isNotEmpty ? offer.productImages.first : 'https://placehold.co/600x400/png',
              category: request.category,
              location: request.userUniversity,
              available: true,
              ownerName: offer.userName ?? 'Unknown',
              ownerUniversity: offer.userUniversity,
              ownerAvatar: 'https://ui-avatars.com/api/?name=${offer.userName ?? 'User'}',
            ),
            shareHubOffer: offer,
            totalDue: offer.price ?? 0,
          ),
        ),
      );

      if (result == null || !mounted) return;

      // Update request status to accepted
      await context
          .read<ShareHubCubit>()
          .repo
          .updateRequest(widget.needId, {'status': 'accepted'});

      // Send notification to seller
      try {
        await _notificationRepository.createNotification(
          userId: offer.userId,
          type: 'payment_received',
          content: 'Payment received for "${offer.productName}". Please proceed.',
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

  Future<void> _openChat(
      String conversationId, ShareHubOffer offer, ShareHubRequest request) async {
    if (!mounted) return;

    try {
      await _messagingRepository.sendMessage(
        conversationId: conversationId,
        content: 'You are now discussing this item: ${offer.productName}',
      );
    } catch (_) {}

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: conversationId,
          title: offer.userName,
          avatarUrl: null,
          paymentSuccessful: true,
          productInfo: ProductChatInfo(
            productName: offer.productName,
            productPrice: offer.price ?? 0,
            productImage: offer.productImages.isNotEmpty ? offer.productImages.first : null,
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
                  Text('Need not found',
                      style: TextStyle(color: AppColors.grey, fontSize: 16)),
                ],
              ),
            );
          }

          final isOwner = _isCurrentUserOwner(request);
          final offers = state.offers;
          final isAccepted = request.status == RequestStatus.accepted ||
              request.status == RequestStatus.completed;

          return CustomScrollView(
            slivers: [
              _buildSliverAppBar(request),
              SliverToBoxAdapter(child: _buildNeedContent(request, isOwner, isAccepted)),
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
              if (!isOwner && !isAccepted)
                SliverToBoxAdapter(child: _buildMakeOfferButton()),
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
            child: Icon(
              Remix.share_line,
              size: 18,
              color: AppColors.text,
            ),
          ),
          onPressed: () {
            showSuccessDialog(
              context,
              title: 'Share',
              message: 'Share feature coming soon!',
              buttonText: 'OK',
            );
          },
        ),
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Remix.more_2_line,
              size: 18,
              color: AppColors.text,
            ),
          ),
          onPressed: _reportNeed,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildNeedContent(
      ShareHubRequest request, bool isOwner, bool isAccepted) {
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
                if (isAccepted)
                  _PremiumBadge(
                    label: 'Accepted',
                    color: AppColors.success,
                    icon: Remix.check_double_line,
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
                  colors: [
                    Colors.white,
                    AppColors.primary.withOpacity(0.03),
                  ],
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
                    icon: _isLiked ? Remix.heart_fill : Remix.heart_line,
                    value: '${request.likesCount}',
                    label: 'Likes',
                    color: AppColors.error,
                    isActive: _isLiked,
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
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: _isSaved ? Remix.bookmark_fill : Remix.bookmark_line,
                    value: _isSaved ? 'Saved' : 'Save',
                    label: '',
                    color: AppColors.primary,
                    isActive: _isSaved,
                    onTap: _toggleSave,
                  ),
                ),
              ],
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
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: Remix.global_line,
                    label: 'University',
                    value: request.userUniversity,
                  ),
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: Remix.group_line,
                    label: 'Offers Received',
                    value: '${request.offersCount} offer(s)',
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
                  colors: [
                    Colors.white,
                    AppColors.primary.withOpacity(0.03),
                  ],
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
                            colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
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
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Remix.time_line,
                                  size: 13,
                                  color: AppColors.grey,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _formatDate(request.createdAt),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.grey,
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
                color: Colors.black.withOpacity(0.04),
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
      List<ShareHubOffer> offers, bool isOwner, bool isAccepted) {
    final acceptedOffer = offers.where((o) => o.status == OfferStatus.accepted).firstOrNull;
    final pendingOrRelevant = isOwner
        ? offers
        : offers.where((o) => o.status == OfferStatus.accepted || o.status == OfferStatus.pending).toList();

    final cards = <Widget>[];

    if (acceptedOffer != null) {
      cards.add(
        SliverToBoxAdapter(
          child: _buildAcceptedBanner(acceptedOffer, isOwner),
        ),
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
            child: isOwner
                ? _OwnerOfferCard(
                    offer: offer,
                    onAccept: () => _acceptOffer(offer),
                    onReject: () => _rejectOffer(offer),
                  )
                : _BuyerOfferCard(
                    offer: offer,
                    isPaymentCompleted: isAcceptedCard,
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
            border: Border.all(
              color: AppColors.success.withOpacity(0.25),
            ),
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
                          ? 'You accepted "${acceptedOffer.productName}". Proceed to arrange payment.'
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

  Widget _buildMakeOfferButton() {
    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: child,
            );
          },
          child: SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: _makeOffer,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                shadowColor: AppColors.primary.withOpacity(0.3),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Remix.add_circle_line, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    'Make an Offer',
                    style: TextStyle(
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
            Icon(
              icon,
              size: 22,
              color: isActive ? color : AppColors.grey,
            ),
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
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.grey,
                ),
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
// BUYER (NON-OWNER) OFFER CARD - BLURRED
// ============================================

class _BuyerOfferCard extends StatelessWidget {
  final ShareHubOffer offer;
  final bool isPaymentCompleted;

  const _BuyerOfferCard({
    required this.offer,
    this.isPaymentCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final shouldShowBlur = !isPaymentCompleted;
    final isCurrentUser = Supabase.instance.client.auth.currentUser?.id == offer.userId;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: offer.status == OfferStatus.accepted
                ? AppColors.success.withOpacity(0.4)
                : AppColors.border,
            width: offer.status == OfferStatus.accepted ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Main content
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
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
                              Icon(Remix.school_line, size: 12, color: AppColors.grey),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  offer.userUniversity,
                                  style: TextStyle(fontSize: 11, color: AppColors.grey),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (offer.status == OfferStatus.accepted)
                      _OfferStatusBadge(status: offer.status),
                  ],
                ),
                const SizedBox(height: 14),

                // Offer Type & Price Row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: offer.offerType == OfferType.sale
                            ? AppColors.primary.withOpacity(0.1)
                            : AppColors.accent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            offer.offerType == OfferType.sale
                                ? Remix.shopping_bag_line
                                : Remix.calendar_line,
                            size: 13,
                            color: offer.offerType == OfferType.sale
                                ? AppColors.primary
                                : AppColors.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            offer.offerType.displayName,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: offer.offerType == OfferType.sale
                                  ? AppColors.primary
                                  : AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Remix.time_line, size: 12, color: AppColors.grey),
                    const SizedBox(width: 4),
                    Text(
                      _formatRelativeTime(offer.createdAt),
                      style: TextStyle(fontSize: 11, color: AppColors.grey),
                    ),
                    const Spacer(),
                    if (offer.price != null && !shouldShowBlur)
                      Text(
                        'EGP ${offer.price!.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AppColors.success,
                        ),
                      ),
                  ],
                ),

                // Product name
                const SizedBox(height: 8),
                if (!shouldShowBlur)
                  Text(
                    offer.productName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),

            // Blur overlay for non-accepted offers
            if (shouldShowBlur && !isCurrentUser)
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: _blurFilter(),
                    child: Container(
                      color: Colors.white.withOpacity(0.3),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Remix.lock_line,
                              size: 28,
                              color: AppColors.accent,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Available after\npayment is completed',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accent,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // If it's the current user's own offer, show their own status
            if (isCurrentUser && shouldShowBlur)
              Positioned(
                top: 8,
                right: 8,
                child: _OfferStatusBadge(status: offer.status),
              ),
          ],
        ),
      ),
    );
  }

  ImageFilter _blurFilter() {
    // Use a moderate blur effect
    return ImageFilter.blur(sigmaX: 6, sigmaY: 6);
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return letters.isEmpty ? 'U' : letters;
  }

  String _formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}

// ============================================
// OWNER OFFER CARD
// ============================================

class _OwnerOfferCard extends StatefulWidget {
  final ShareHubOffer offer;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _OwnerOfferCard({
    required this.offer,
    required this.onAccept,
    required this.onReject,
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
                            Icon(Remix.school_line, size: 12, color: AppColors.grey),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                offer.userUniversity,
                                style: TextStyle(fontSize: 11, color: AppColors.grey),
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
                    child: offer.productImages.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              offer.productImages.first,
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
                          offer.productName,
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
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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

                    if (offer.productDescription.isNotEmpty) ...[
                      _buildInfoSection(
                        icon: Remix.file_text_line,
                        title: 'Description',
                        content: offer.productDescription,
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (offer.productImages.length > 1) ...[
                      _buildInfoSection(
                        icon: Remix.image_line,
                        title: 'Images (${offer.productImages.length})',
                        content: 'Tap to view all images',
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (offer.message != null && offer.message!.isNotEmpty) ...[
                      _buildInfoSection(
                        icon: Remix.message_line,
                        title: 'Note',
                        content: offer.message!,
                      ),
                    ],

                    const SizedBox(height: 16),

                    if (isPending)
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
                                padding: const EdgeInsets.symmetric(vertical: 14),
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
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                        ],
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

// ============================================
// OFFER CREATION DIALOG
// ============================================

class _OfferCreationDialog extends StatefulWidget {
  final String needId;

  const _OfferCreationDialog({required this.needId});

  @override
  State<_OfferCreationDialog> createState() => _OfferCreationDialogState();
}

class _OfferCreationDialogState extends State<_OfferCreationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _productNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  OfferType _selectedOfferType = OfferType.sale;
  String? _selectedImagePath;
  bool _isUploading = false;

  @override
  void dispose() {
    _productNameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (picked != null) {
        setState(() => _selectedImagePath = picked.path);
      }
    } catch (_) {}
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final result = <String, dynamic>{
      'productName': _productNameController.text.trim(),
      'productDescription': _descriptionController.text.trim(),
      'offerType': _selectedOfferType == OfferType.sale ? 'Sale' : 'Rental',
    };

    final priceText = _priceController.text.trim();
    if (priceText.isNotEmpty) {
      result['price'] = double.tryParse(priceText) ?? 0.0;
    }

    // Pass image path (will be uploaded server-side)
    if (_selectedImagePath != null) {
      result['productImages'] = [_selectedImagePath];
    }

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Create Offer',
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Offer Type Selector
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTypeChip(
                        label: 'Sale',
                        icon: Remix.shopping_bag_line,
                        isSelected: _selectedOfferType == OfferType.sale,
                        onTap: () => setState(() => _selectedOfferType = OfferType.sale),
                      ),
                    ),
                    Expanded(
                      child: _buildTypeChip(
                        label: 'Rental',
                        icon: Remix.calendar_line,
                        isSelected: _selectedOfferType == OfferType.rental,
                        onTap: () => setState(() => _selectedOfferType = OfferType.rental),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Product Name
              TextFormField(
                controller: _productNameController,
                decoration: InputDecoration(
                  labelText: 'Product/Service Name',
                  hintText: 'What are you offering?',
                  prefixIcon: Icon(Remix.edit_line, size: 20),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a product name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Description',
                  hintText: 'Describe your offer...',
                  prefixIcon: Icon(Remix.file_text_line, size: 20),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Price
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Price (EGP)',
                  hintText: '0.00',
                  prefixIcon: Icon(Remix.money_dollar_circle_line, size: 20),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    final price = double.tryParse(value);
                    if (price == null || price < 0) {
                      return 'Please enter a valid price';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Image Picker
              GestureDetector(
                onTap: _isUploading ? null : _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 120,
                  decoration: BoxDecoration(
                    color: _selectedImagePath != null ? Colors.grey.shade100 : AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _selectedImagePath != null ? AppColors.primary : AppColors.border,
                      width: 1.5,
                      strokeAlign: BorderSide.strokeAlignInside,
                    ),
                  ),
                  child: _selectedImagePath != null
                      ? Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(_selectedImagePath!),
                                width: double.infinity,
                                height: 120,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedImagePath = null),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 4,
                              left: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Remix.image_line, size: 12, color: Colors.white),
                                    SizedBox(width: 4),
                                    Text('1 image', style: TextStyle(fontSize: 10, color: Colors.white)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Remix.image_add_line, size: 28, color: AppColors.grey),
                            const SizedBox(height: 6),
                            Text(
                              'Add Image (optional)',
                              style: TextStyle(fontSize: 12, color: AppColors.grey),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text('Submit Offer'),
        ),
      ],
    );
  }

  Widget _buildTypeChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : AppColors.text,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
