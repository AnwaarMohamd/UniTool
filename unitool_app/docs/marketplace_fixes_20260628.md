# Marketplace Checkout & Return Flow Fixes

## Date: 2026-06-28

## Summary
Fixed critical issues in the marketplace checkout flow, return rental flow, and My Tools refresh mechanism.

---

## 1. Rental Checkout Flow

### Problem
Rental checkout was failing due to missing database functions and incorrect table references.

### Solution
- **Checkout Repository** (`lib/features/checkout/data/repos/checkout_repository.dart`):
  - `processRentalPayment()` correctly inserts into `rentals` table
  - Creates conversation via `MessagingRepository`
  - Sends notification via `NotificationRepository`
  - Marks item as unavailable after rental

- **Checkout Cubit** (`lib/features/checkout/presentation/cubit/checkout_cubit.dart`):
  - `confirmRentalAndPay()` orchestrates the rental payment flow
  - Validates dates before processing
  - Emits proper states: `CheckoutPaymentLoading`, `CheckoutPaymentSuccess`, `CheckoutPaymentError`

- **Rental Period Popup** (`lib/features/checkout/presentation/widgets/rent_period_popup.dart`):
  - Shows date pickers for start/end dates
  - Calculates rental price based on period (hour/day/week/month/semester)
  - Navigates to `StripeCheckoutScreen` for payment
  - Shows success dialog with "Message Owner" button

### Database Support
- Migration `20260628_marketplace_checkout_fixes.sql` creates `return_rental()` RPC function
- Function accepts `(p_rental_id uuid, p_user_id uuid)` as called by Flutter
- Falls back to manual DB updates if RPC is not available

---

## 2. Purchase Flow (Buy Now)

### Problem
Purchase flow was trying to insert into non-existent tables or tables with wrong schema.

### Solution
- **Checkout Repository** (`lib/features/checkout/data/repos/checkout_repository.dart`):
  - `processPurchase()` tries tables in order: `purchases`, `transactions`, `orders`
  - Handles `PostgrestException` gracefully when table doesn't exist
  - Creates conversation and sends notification after successful purchase

- **Database Migration** (`supabase/migrations/20260627_marketplace_fixes.sql`):
  - Creates `purchases` table with correct schema
  - Sets up RLS policies:
    - Buyers can view their purchases
    - Sellers can view their sales
    - Buyers can create purchases
  - Adds indexes on `buyer_id`, `seller_id`, `item_id`

### Fallback Strategy
If `purchases` table doesn't exist, the code automatically tries `transactions` then `orders`, ensuring backward compatibility with different database schemas.

---

## 3. Return Rental Flow

### Problem
Return rental was failing due to missing RPC function and incorrect column names.

### Solution
- **Orders History Repository** (`lib/features/orders_history/data/repos/orders_history_repository.dart`):
  - `returnRental()` calls `return_rental` RPC with `(rental_id, user_id)`
  - Falls back to `_manualReturnRental()` if RPC doesn't exist (PGRST202 error)
  - Manual fallback:
    - Fetches rental by `id` with OR filter on `borrower_id`/`renter_id`
    - Updates rental status to `returned`
    - Sets item `available = true`

- **Database Migration** (`supabase/migrations/20260628_marketplace_checkout_fixes.sql`):
  - Creates `return_rental(p_rental_id uuid, p_user_id uuid)` function
  - Validates that caller is borrower or renter
  - Updates rental status and item availability atomically
  - Returns JSON with success flag

### Column Compatibility
The rentals table supports both naming conventions:
- `borrower_id` / `lender_id` (original)
- `renter_id` / `owner_id` (aliases added in migration)

---

## 4. My Tools Refresh

### Problem
After creating/editing a tool, the My Tools screen didn't refresh automatically.

### Solution
- **My Tools Cubit** (`lib/features/my_tools/presentation/cubit/my_tools_cubit.dart`):
  - Added static callback: `static void Function()? onItemChanged`
  - Callback is set when `MyToolsScreen` is created

- **My Tools Screen** (`lib/features/my_tools/presentation/my_tools_screen.dart`):
  - Sets callback in BlocProvider: `MyToolsCubit.onItemChanged = cubit.loadTools`

- **Add Item Cubit** (`lib/features/add_item/presentation/cubit/add_item_cubit.dart`):
  - Calls `MyToolsCubit.onItemChanged?.call()` after successful item creation/update
  - Triggers immediate refresh of My Tools list

### Flow
```
User creates/edits tool
    ↓
AddItemCubit.submitListing() succeeds
    ↓
MyToolsCubit.onItemChanged?.call()
    ↓
MyToolsCubit.loadTools() executes
    ↓
My Tools screen refreshes with new data
```

---

## 5. Orders History Display

### Problem
Orders history wasn't showing purchases because the `purchases` table might not exist in all environments.

### Solution
- **Orders History Repository** (`lib/features/orders_history/data/repos/orders_history_repository.dart`):
  - `_fetchPurchases()` tries multiple tables: `purchases`, `transactions`, `orders`
  - Returns empty list if none exist (graceful degradation)
  - `_isPaidRental()` checks both `status` and `payment_status` columns
  - Supports multiple status values: `active`, `completed`, `complete`, `confirmed`, `paid`, `succeeded`

---

## 6. Checkout State Management

### States
- `CheckoutInitial` - Initial state
- `CheckoutPriceCalculated` - Rental price calculated with dates
- `CheckoutPaymentLoading` - Payment processing
- `CheckoutPaymentSuccess` - Payment completed
- `CheckoutPaymentError` - Payment failed with error message

### UI Handling
- **Rent Period Popup**: Listens for `CheckoutPaymentSuccess` to show success dialog
- **Stripe Checkout Screen**: Shows error dialog on `CheckoutPaymentError`
- **Bottom Bar Widget**: Shows success dialog with "Open Chat" button for purchases

---

## 7. Reusable Dialogs

### Success Dialog
- Used for: rental confirmation, purchase success, tool deletion
- Consistent styling across app
- Customizable button text and callback

### Error Dialog
- Used for: payment failures, return failures, validation errors
- Shows friendly error messages
- "Review Details" button for checkout errors

---

## Testing Checklist

### Rental Checkout
- [ ] Select start date → end date auto-adjusts if needed
- [ ] Price calculates correctly based on rental period
- [ ] "Continue to Payment" button enabled only when dates selected
- [ ] Payment processes successfully
- [ ] Success dialog shows with "Message Owner" button
- [ ] Conversation created with correct `transaction_id` and `transaction_type`
- [ ] Notification sent to item owner

### Purchase Flow
- [ ] Click "Buy Now" on sale item
- [ ] Payment processes successfully
- [ ] Success dialog shows with "Open Chat" button
- [ ] Item marked as unavailable
- [ ] Purchase record created in `purchases` table
- [ ] Conversation created with `transaction_type = 'sale'`

### Return Rental
- [ ] Go to Orders & Rentals screen
- [ ] Click "Return" on active rental
- [ ] Confirmation dialog appears
- [ ] Rental status changes to `returned`
- [ ] Item becomes available again
- [ ] Success dialog shows

### My Tools Refresh
- [ ] Create new tool from Add Item screen
- [ ] Navigate back to My Tools
- [ ] New tool appears in list automatically
- [ ] Edit existing tool
- [ ] Changes reflected in My Tools list

### Error States
- [ ] Network error during payment → error dialog shows
- [ ] RLS violation → friendly error message
- [ ] Missing table → graceful fallback to next table
- [ ] RPC not found → falls back to manual update

---

## Database Migrations Required

### 1. `20260627_marketplace_fixes.sql`
- Creates `purchases` table
- Adds RLS policies for purchases
- Adds column aliases to `rentals` table
- Creates `return_rental()` RPC function
- Creates `release_expired_rental_items()` function
- Adds trigger to mark items unavailable on rental

### 2. `20260628_marketplace_checkout_fixes.sql`
- Recreates `return_rental()` with correct signature
- Recreates `release_expired_rental_items()` function

---

## Known Issues & Future Improvements

1. **Static Callback Pattern**: `MyToolsCubit.onItemChanged` is a static variable that can be overwritten if multiple MyToolsScreens exist. Consider using an event bus or provider pattern for better scalability.

2. **Table Fallback**: The code tries `purchases`, `transactions`, `orders` in sequence. This is intentional for backward compatibility but could be simplified once the schema is stable.

3. **Error Messages**: Some error messages are technical (e.g., "Exception: ..."). Consider creating a user-friendly error mapping layer.

4. **Dialog Consistency**: While dialogs are reusable, some screens still use inline `AlertDialog` (e.g., delete confirmation in My Tools). Consider migrating to reusable confirmation dialog.

---

## Files Modified

### Flutter Code
1. `lib/features/checkout/data/repos/checkout_repository.dart` - Fixed purchase/rental insertion logic
2. `lib/features/checkout/presentation/cubit/checkout_cubit.dart` - Added validation and state management
3. `lib/features/checkout/presentation/widgets/rent_period_popup.dart` - Improved rental flow UI
4. `lib/features/checkout/presentation/screens/stripe_checkout_screen.dart` - Enhanced error handling
5. `lib/features/orders_history/data/repos/orders_history_repository.dart` - Added table fallback logic
6. `lib/features/orders_history/presentation/screens/my_orders_and_rentals_screen.dart` - Improved return flow
7. `lib/features/my_tools/presentation/cubit/my_tools_cubit.dart` - Added refresh callback
8. `lib/features/my_tools/presentation/my_tools_screen.dart` - Set up refresh callback
9. `lib/features/add_item/presentation/cubit/add_item_cubit.dart` - Trigger refresh after submit
10. `lib/features/product_datails/ui/widgets/bottom_bar_widget.dart` - Enhanced purchase flow

### Database Migrations
1. `supabase/migrations/20260627_marketplace_fixes.sql` - Core marketplace fixes
2. `supabase/migrations/20260628_marketplace_checkout_fixes.sql` - Checkout-specific fixes

---

## Deployment Notes

1. **Apply migrations in order**: Run `20260627_marketplace_fixes.sql` first, then `20260628_marketplace_checkout_fixes.sql`
2. **Test in staging**: Verify all flows work before deploying to production
3. **Monitor RPC calls**: Check Supabase logs for `return_rental` function calls
4. **Verify RLS policies**: Ensure policies are correctly applied to `purchases` table
5. **Check column existence**: Verify `renter_id`/`owner_id` aliases exist in `rentals` table

---

## Related Tasks
- Task 1782490751670: Focus chain for marketplace fixes
- Share Hub priority fix (documented in CHANGES_SUMMARY.md)