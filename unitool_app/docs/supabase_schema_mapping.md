# Supabase Schema Mapping

## `items` -> `ToolModel` / `AddItemModel`

- `id` -> `ToolModel.id`
- `owner_id` -> `ToolModel.ownerId`
- `title`, `description`, `category`, `condition`, `location`
- `price` -> rental or sale price
- `listing_type` -> `rent` or `sale`
- `rental_period` -> rent listings only
- `deposit` -> rent listings only
- `quantity` -> database default only; the app treats sale listings as a single item
- `availability_date`
- `available`
- `image_paths` -> first image displayed as `ToolModel.imageUrl`
- `profiles!owner_id(...)` -> owner name, university, faculty, avatar

## `rentals`

- `item_id`
- `renter_id` / `borrower_id`
- `owner_id` / `lender_id`
- `start_date`, `end_date`
- `price`, `total_price`
- `status`

Used by checkout, orders history, notifications, and conversation creation.

## `purchases`

- `item_id`
- `buyer_id`
- `seller_id`
- `price`, `total_price`
- `status`

Used by sale checkout, orders history, notifications, and conversation creation.

## `conversations`

- `id`
- `created_at`, `updated_at`

The current live schema screenshot shows conversations as participant-scoped,
without item or transaction foreign keys. The app stores transaction context on
notifications where the live schema supports it.

## `conversation_participants`

- `conversation_id`
- `user_id`

Each conversation has exactly the two transaction participants.

## `messages`

- `id`
- `conversation_id`
- `sender_id`
- `content`
- `status`: `sent` or `read`
- `created_at`

## `notifications`

- `id`
- `user_id`
- `actor_id`
- `item_id`
- `rental_id`
- `type`
- `content`
- `is_read`
- `created_at`
