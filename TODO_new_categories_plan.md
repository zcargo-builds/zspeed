# Plan: Add New Categories (لحوم وبروتينات / ملابس / بيع وشراء / أجهزة إلكترونية)

## Goal
Add 4 new top-level customer “categories” to the app and make them route to the correct vendor browsing experience.

## Current findings (repo)
- Home page “categories” are currently hard-coded as `ServiceCategory` cards in:
  - `lib/features/home/view/home_screen.dart`
- Vendor types are represented by the enum `VendorType` in:
  - `lib/core/enums/user_enums.dart`
- `CustomerApp` uses `vendorType` to instantiate the browsing flow.
- After extending `VendorType`, Flutter’s analyzer reports **non-exhaustive switch** errors across multiple files (admin/customer/restaurant owner flows). These must be updated wherever `switch (vendorType)` exists.

## Implementation plan (no hardcoding beyond what exists today)
### Step 1) Extend vendor type enum
File: `lib/core/enums/user_enums.dart`
- Add enum values for the new top-level categories:
  - `meatAndProteins`
  - `clothes`
  - `buyAndSell`
  - `electronics`
- Update `VendorTypeX.label` for display.
- Ensure `VendorType.values` continues to work for filters/chips.

### Step 2) Add new Home cards
File: `lib/features/home/view/home_screen.dart`
- Add 4 new `ServiceCategory` entries to `_services` with Arabic titles:
  - لحوم وبروتينات
  - ملابس
  - بيع وشراء
  - أجهزة إلكترونية
- Provide icons/colors and reuse `assets/images/food_placeholder.jpg` (unless dedicated images exist).

### Step 3) Route taps from Home cards
File: `lib/features/home/view/home_screen.dart`
- Update `_handleServiceTap(ServiceCategory service)`:
  - Map each new card label to the corresponding `VendorType`.
- Keep existing routing for food/groceries/pharmacy/bookstores/furniture/transport.

### Step 4) Fix exhaustiveness errors introduced by new VendorType
Because the enum is used in multiple `switch` statements, every switch that matches `VendorType` must be updated.
- Files already flagged by analyzer (examples observed during exploration):
  - `lib/features/admin/view/admin_vendors_view.dart`
  - `lib/features/customer/view/item_profile_page.dart`
  - `lib/features/restaurant_owner/services/menu_excel_service.dart`
  - `lib/features/restaurant_owner/view/restaurant_application_form.dart`
  - `lib/features/restaurant_owner/widgets/add_edit_item_dialog.dart`
- For each flagged file:
  - Add `case` branches for the 4 new vendor types (or add a `default:` case where appropriate).
  - Decide behavior per feature:
    - Some flows might treat them like “market-like” vendors for item stock/warning.
    - Some flows might not support cuisine/section dropdowns yet; in that case, show a sensible fallback UI and prevent crashes.

### Step 5) Confirm browse/data layer supports new vendor types
After the UI compiles:
- Verify `RestaurantBrowseCubit` / repositories query Firestore using `vendorType` keys matching the new enum `name` values.
- If Firestore stores vendorType as strings, ensure stored vendor docs use keys exactly matching the enum `name`:
  - `meatAndProteins`, `clothes`, `buyAndSell`, `electronics`.
- If the backend expects a different mapping, introduce mapping layer (recommended) rather than relying on raw enum names.

## Data/Backend considerations
- If you already have vendors in Firestore for these categories:
  - ensure their stored `vendorType` matches the new keys.
- If not:
  - add a seed/migration script to create/update vendor types/sections/categories as the backend expects.

## Testing checklist
1. `flutter analyze` must pass.
2. Run app and open Home:
   - confirm 4 new cards appear.
   - tapping each card loads the correct browse view.
3. Open admin/vendor management screens:
   - verify vendor type filter chips show the new types.
4. Open restaurant owner flows (menu Excel, item add/edit, application form) to ensure no runtime crashes.

## Follow-up once compile passes
- Manual browse test for each new category.
- Add Firestore data if required.

