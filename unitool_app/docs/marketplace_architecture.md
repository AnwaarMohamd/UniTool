# UniTool Marketplace Architecture

```text
Flutter UI
  Home / Browse All / Product Details / Checkout / Orders / Notifications / Chat
        |
        v
Presentation State
  HomeCubit, DiscoverCubit, CheckoutCubit, OrdersHistoryCubit, StreamBuilder realtime views
        |
        v
Repositories
  HomeRepository
  DiscoverRepository -> DiscoverRemoteDataSource
  CheckoutRepository
  MessagingRepository
  NotificationRepository
  OrdersHistoryRepository
  AddItemRepository -> AddItemRemoteDataSource
        |
        v
Supabase
  Auth + profiles
  items + storage.item-images
  rentals + purchases
  conversations + conversation_participants + messages
  notifications
  Realtime: messages, notifications, conversations, conversation_participants
```

## Messaging Flow

1. Rental or purchase succeeds in `CheckoutRepository`.
2. A `rentals` or `purchases` row is inserted.
3. `MessagingRepository.getOrCreateConversationWith` creates or reuses the item-scoped conversation.
4. Conversation participants are inserted for both users.
5. The success UI exposes `Message Owner` or `Message Seller`.
6. `ChatScreen` streams `messages` in realtime and marks received messages as read.

## Notification Flow

Notifications are persisted in `notifications` and streamed by `NotificationRepository`.

Supported types include:

- `item_added`, `item_updated`, `item_removed`
- `rental_request`, `rental_approved`, `rental_rejected`, `rental_completed`
- `purchase_received`, `purchase_confirmed`, `purchase_completed`
- `new_message`, `conversation_started`
- account-level fallback types

## Navigation

Bottom navigation is:

1. Home
2. Rentals & Orders
3. Add Item
4. Notifications
5. Profile

Browse All remains accessible from Home and owns the advanced Supabase-backed filter sheet.
