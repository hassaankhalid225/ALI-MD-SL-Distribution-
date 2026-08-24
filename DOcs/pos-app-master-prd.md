# Product Requirement Document (PRD)
## Project: Local-First Flutter POS & Billing Desktop Application
### Version 2.0 — Master Production Blueprint for AI Code-Generation (Claude Code)

---

## 1. Document Control & Metadata

| Field | Value |
| :--- | :--- |
| Document Title | Master PRD — Point of Sale (POS) & Billing Desktop Application |
| Prepared For | Claude Code / Cursor / Cline (autonomous developer agent handoff) |
| Target Platform | Windows Desktop (native `.exe`), architected to also allow Web/Mobile builds later |
| Framework | Flutter (Desktop-enabled) |
| UI Design Language | shadcn/ui-inspired — Zinc/Slate palette, minimalist, high-contrast, flat |
| State Management | Riverpod (`flutter_riverpod` + `riverpod_generator`) |
| Local Persistence | Isar (embedded NoSQL object database) |
| Printing Engine | `pdf` + `printing` packages |
| Interface Language | English only (no localization required) |
| Data Strategy | 100% Local-First — fully offline, zero cloud dependency |
| Source Reference | Derived from a screen-recorded walkthrough of an existing reference POS system (voice-narrated by a senior dev), consolidated with prior specification drafts `pos-app-specification-v3.md` and `pos-app-prd.md` |
| Deliverable Standard | Production-ready, not a prototype. Full null-safety, error handling, loading/empty states, and modular architecture required |

---

## 2. Executive Summary & Product Vision

Build an elite, zero-latency **Point of Sale (POS) and Billing Application** for Windows Desktop that replaces slow, cluttered legacy POS software with a fast, keyboard-and-mouse-optimized, visually modern interface (Vercel/shadcn aesthetic).

The app must run **fully offline**. Every category, product, client, and invoice is stored in a local embedded database on the machine — no internet connection, login server, or cloud sync required. The primary design goal is **checkout speed**: a cashier should be able to search a product, add it to cart, adjust price/quantity via a fast numeric-pad overlay, attach or register a client without losing cart state, and print an invoice — all within a handful of clicks/keystrokes.

This document is written to be handed directly to an AI coding agent (Claude Code) as the single source of truth. It intentionally avoids pasting real code — instead it describes architecture, data models, UI behavior, and logic in unambiguous detail so the agent can generate clean, idiomatic Flutter code from scratch.

---

## 3. Goals & Success Criteria

* **Speed**: Category filter and product-add actions must feel instant (<100ms perceived latency).
* **Reliability**: No data loss — every cart mutation, client registration, and invoice must persist correctly to local storage with no page/state resets during normal navigation.
* **Professional UI**: The interface must look and feel like a modern SaaS dashboard (shadcn-style), not a dated enterprise POS.
* **Offline-first**: The app must fully function with the machine's network cable unplugged.
* **Print fidelity**: Two invoice formats (A4 laser and 80mm thermal) must render correctly and print cleanly from the same underlying invoice data.
* **Maintainability**: Feature-first modular folder structure so any single feature (POS, Client, Product, Billing) can be edited in isolation without breaking others.

---

## 4. Technology Stack & Environment Setup

| Layer | Choice | Notes |
| :--- | :--- | :--- |
| Framework | Flutter (stable channel), Windows desktop support enabled via `flutter config --enable-windows-desktop` | Minimum launch window size `1280x800`, hard minimum resizable bound `1024x768` |
| Language | Dart (null-safety enforced everywhere) | No `dynamic` typing except where truly unavoidable |
| State Management | `flutter_riverpod` (v2.x) + `riverpod_generator` + `riverpod_annotation` | Use `@riverpod` code-gen notifiers, not legacy `StateNotifierProvider` boilerplate |
| Routing | `go_router` | Modular route definitions per feature, deep-linkable shell routes for a persistent side navigation rail |
| Local Database | `isar` + `isar_flutter_libs` | Async, type-safe, indexed, relation-capable local NoSQL store. Database file lives in the OS application-support directory (`AppData/Local` equivalent via `path_provider`) |
| PDF/Print | `pdf` (document generation) + `printing` (native print dialog / preview) | Used to render both invoice templates from one shared data model |
| Fonts | Inter or similar geometric sans-serif, bundled locally (no network font fetch) | Monospace font (e.g. JetBrains Mono / Roboto Mono) reserved for the calculator display and money figures |
| Icons | `lucide_icons` or Material Symbols (outlined style) to match the shadcn aesthetic | Consistent 1.5–2px stroke weight |
| Code Generation | `build_runner` for Isar schemas and Riverpod generators | Document this as a required dev step (`dart run build_runner build --delete-conflicting-outputs`) |
| Testing | `flutter_test` + `mocktail` for controller/unit tests; `integration_test` for the checkout flow | See Section 15 |

---

## 5. Modular Folder Structure (Feature-First Architecture)

The codebase must be strictly modular. Each feature is self-contained with its own `data/` and `presentation/` boundaries so the agent (or a human dev later) can touch one feature without side effects on another.

```text
lib/
├── main.dart                        # Entry point: sets desktop window bounds, boots Isar, wraps app in ProviderScope
├── app.dart                         # MaterialApp.router setup, theme wiring, GoRouter injection
├── app_router.dart                  # Centralized route table (Shell route + feature sub-routes)
│
├── core/                            # Cross-cutting, reusable, feature-agnostic code
│   ├── database/
│   │   ├── isar_service.dart        # Isar.open(), schema registration, singleton provider
│   │   └── seed_service.dart        # First-run bootstrapper (see Section 12)
│   ├── theme/
│   │   ├── app_colors.dart          # Zinc/Slate color tokens (light + dark)
│   │   ├── app_theme.dart           # ThemeData (Material 3, shadcn-mapped component themes)
│   │   ├── app_typography.dart      # Text style scale (display/heading/body/caption/mono)
│   │   └── app_radii_shadows.dart   # Shared BorderRadius + BoxShadow constants
│   ├── widgets/
│   │   ├── calculator_dialog.dart   # Numeric-pad overlay (Section 9)
│   │   ├── app_button.dart          # Variants: primary, outline, ghost, destructive, icon
│   │   ├── app_dialog_shell.dart    # Standard modal container (header/body/actions)
│   │   ├── app_text_field.dart      # Styled input with label/error/helper text
│   │   ├── app_badge.dart           # Small pill badge (used for stock/category tags)
│   │   ├── empty_state.dart         # Reusable "no data" placeholder widget
│   │   └── loading_indicator.dart   # Reusable skeleton/spinner widget
│   ├── utils/
│   │   ├── currency_formatter.dart  # NumberFormat-based currency string helper
│   │   ├── date_formatter.dart      # DD-MM-YYYY HH:MM helpers
│   │   ├── invoice_number_generator.dart # INV-YYYYMMDD-XXXX sequence logic
│   │   └── printer_helper.dart      # Wraps `printing` package calls for preview/print/save-PDF
│   └── extensions/
│       └── build_context_extensions.dart # theme/media-query shorthand getters
│
├── features/
│   │
│   ├── pos/                         # Cashier dashboard — the main screen
│   │   ├── data/
│   │   │   └── models/
│   │   │       ├── cart_item.dart           # Freezed immutable cart line model
│   │   │       └── pos_checkout_state.dart  # Freezed immutable overall checkout state
│   │   └── presentation/
│   │       ├── controllers/
│   │       │   └── pos_controller.dart      # @riverpod Notifier — all cart mutations (Section 11)
│   │       ├── screens/
│   │       │   └── pos_dashboard_screen.dart # Split-screen layout (Section 8.1)
│   │       └── widgets/
│   │           ├── category_bar.dart        # Horizontal capsule filter
│   │           ├── product_grid.dart        # Responsive product card grid
│   │           ├── product_card.dart        # Single product card w/ hover scale animation
│   │           ├── cart_panel.dart          # Right-side checkout panel shell
│   │           ├── cart_item_row.dart       # Single cart row (price/qty tappable)
│   │           ├── order_summary_card.dart  # Subtotal/tax/discount/total + action buttons
│   │           └── client_selector_header.dart # Search + quick-add trigger
│   │
│   ├── client/                      # Customer database management
│   │   ├── data/
│   │   │   ├── models/client_model.dart      # Isar @collection schema
│   │   │   └── repositories/client_repository.dart # CRUD + search queries
│   │   └── presentation/
│   │       ├── controllers/client_controller.dart
│   │       └── widgets/
│   │           ├── client_search_field.dart
│   │           ├── client_dropdown_results.dart
│   │           ├── client_selected_banner.dart
│   │           └── register_client_dialog.dart
│   │
│   ├── product/                     # Catalog + category management (admin/back-office)
│   │   ├── data/
│   │   │   ├── models/product_model.dart
│   │   │   ├── models/category_model.dart
│   │   │   └── repositories/
│   │   │       ├── product_repository.dart
│   │   │       └── category_repository.dart
│   │   └── presentation/
│   │       ├── controllers/
│   │       │   ├── product_controller.dart
│   │       │   └── category_controller.dart
│   │       └── screens/
│   │           ├── product_management_screen.dart # Table/list CRUD screen for admins
│   │           └── category_management_screen.dart
│   │
│   └── billing/                     # Invoice generation, history, printing
│       ├── data/
│       │   ├── models/
│       │   │   ├── invoice_model.dart        # Isar @collection schema
│       │   │   └── invoice_item_model.dart   # Embedded object
│       │   └── repositories/invoice_repository.dart
│       └── presentation/
│           ├── controllers/
│           │   └── invoice_history_controller.dart
│           ├── screens/
│           │   └── invoice_history_screen.dart # Searchable past-invoice archive
│           ├── widgets/
│           │   ├── invoice_search_bar.dart
│           │   └── invoice_list_tile.dart
│           └── templates/
│               ├── a4_invoice_template.dart    # `pdf` widget tree — classic layout
│               └── thermal_receipt_template.dart # `pdf` widget tree — 80mm layout
│
└── shared_navigation/
    └── app_shell.dart                # Persistent side nav rail: POS / Products / Clients / Invoices / Settings
```

**Rule for the coding agent**: no feature folder may import internal files from another feature folder directly. Cross-feature communication happens only through `core/` providers/services or through explicitly exported repository interfaces.

---

## 6. Primary User & Roles

For v1, assume a **single-operator model** (one cashier/admin user, no login screen, no multi-account permissions). The app opens directly into the POS dashboard. A lightweight **Settings** screen (Section 8.5) allows configuring shop name, tax rate, currency symbol, and default invoice template — this stands in for "admin" capability without building a full auth system.

*(Optional future scope, not required for v1: PIN-based operator switching and role-based permission gating — flag this as a "Phase 2" note in the codebase but do not implement it now.)*

---

## 7. Core User Journeys

```
[ App Launches Directly to POS Dashboard ]
        │
        ├──► [ Browse Catalog ] → Filter by Category → Tap Product Card → Added to Cart
        │
        ├──► [ Adjust Cart ] → Tap Price or Qty chip → Numeric Calculator Overlay → Confirm → Totals Recalculate Instantly
        │
        ├──► [ Attach Client ] → Search existing client OR Quick-Add inline (cart state fully preserved) 
        │
        └──► [ Checkout ] → Review Summary (Subtotal/Tax/Discount/Total) → Choose Template (A4 or Thermal)
                              → "Proceed to Print" → Invoice committed to DB → Print Preview opens → Print/Save PDF
```

**Secondary journeys:**
* **Invoice Lookup**: Navigate to Invoice History → search by invoice number, client name, or date range → open PDF preview → reprint.
* **Catalog Management**: Navigate to Products/Categories screen → add/edit/delete products and categories → changes reflect live in the POS grid.
* **Settings Adjustment**: Navigate to Settings → change shop name, tax %, currency symbol, default print template → persisted immediately.

---

## 8. Functional Specifications by Module

### 8.1. Dual-Panel POS Dashboard (Main Screen)

* **Layout**: Responsive split view, minimum supported width `1024px`, target `1280px+`.
  * **Left Panel (~60% width)**: Category filter bar + product grid.
  * **Right Panel (~40% width)**: Client header + scrollable cart + sticky order summary card.
* **Resize behavior**: Panels use `Expanded`/`Flexible` flex ratios so the split adapts smoothly on window resize; never allow panel content to overflow or clip.
* **Keyboard shortcuts** (production nicety): `Esc` closes any open dialog; `Enter` confirms the calculator dialog if focused.

### 8.2. Category Selection Bar
* Horizontal scrollable row of capsule buttons. First capsule is always **"All"**.
* Active capsule: filled with the Primary Accent color and contrasting text; inactive: outline style with muted text.
* Selecting a category triggers an immediate, client-side filter of the already-loaded product list (no DB round-trip needed if products are cached in a Riverpod provider — see Section 11).
* Must support mouse-wheel horizontal scroll and trackpad swipe.

### 8.3. Product Grid & Product Card
* Responsive grid (`GridView` with a `SliverGridDelegateWithMaxCrossAxisExtent`, ~180px card width) so column count adapts to window size.
* Each card shows: Product Name (bold, 1–2 line clamp), Unit Price (formatted currency, muted color), and an optional category tag badge.
* Hover state: subtle scale-up (e.g. `1.0 → 1.03`) with a soft shadow lift, animated over ~120ms — pure visual feedback, no layout shift of siblings.
* Tap behavior: calls `posController.addProductToCart(product)`. If the product already exists in the cart, its quantity increments by 1 instead of duplicating a row.
* Empty state: if the selected category has zero products, show a centered "No products in this category" placeholder with an icon.

### 8.4. Active Checkout / Cart Panel

**A. Client Lookup & Quick-Add Header**
* Search input filters registered clients from Isar as the user types (debounced ~200ms), matching against name OR phone number.
* Results render in a dropdown/overlay list showing Name + Phone per row; tapping a row selects that client and collapses the dropdown into a "Selected Client" banner (Name, Phone, and an `X` button to clear selection).
* A `+` icon button beside the search field opens the **Register New Customer** modal:
  * Fields: Name (required, non-empty validation) and Phone Number (required, numeric keyboard, uniqueness validated against the Isar `phoneNumber` index — show inline error if a duplicate is submitted).
  * Buttons: `Cancel` (no mutation) and `Register` (validates → persists → auto-selects the new client as active → closes modal).
  * **Critical**: this entire flow must never rebuild/reset the POS screen's cart provider — cart items persist untouched throughout.

**B. Scrollable Cart List**
* Each row: Product Name · **Unit Price chip (tappable)** · **Quantity chip (tappable)** · Line Subtotal (read-only, computed) · Remove icon button.
* Tapping the Price chip opens the Calculator Dialog in **Price Mode** (decimals allowed).
* Tapping the Quantity chip opens the Calculator Dialog in **Integer Mode** (decimal key visually present but disabled/no-op).
* Remove icon instantly deletes that line from the cart state.
* Empty cart state: centered placeholder ("Cart is empty — tap a product to begin") with a subtle icon, replacing the list area.

**C. Order Summary Card (sticky, bottom of right panel)**
* Rows: Gross Subtotal, Tax (configurable %, default 5.0%), Discount (tappable field opening the calculator in Price Mode), Net Total Payable (bold, largest font).
* Formulas — see Section 11.B.
* Buttons:
  * **Clear** (outline/destructive-adjacent style): resets cart, client, and discount to a fresh empty transaction. Should prompt a lightweight confirmation if the cart is non-empty (avoid accidental data loss).
  * **Proceed to Print** (primary, full-width): disabled/greyed out while the cart is empty. On tap: generates the invoice number, persists the `DBInvoice` record (with embedded line-item snapshots), then opens the print preview.

### 8.5. Settings Screen (new module — required for production-readiness)
* Fields: Shop Name, Shop Phone/Address (used in invoice headers), Tax Rate (%), Currency Symbol, Default Invoice Template (A4 vs Thermal).
* Persist to a small dedicated Isar `AppSettings` singleton collection (or a simple key-value settings box).
* These values must feed directly into both invoice templates and the order summary tax calculation — no hardcoded shop details in the print templates.

### 8.6. Product & Category Management Screens (new module — required for production-readiness)
* Since products/categories cannot only come from a hardcoded seed, provide a simple back-office CRUD screen:
  * Category list with Add/Edit/Delete (delete blocked or cascades with confirmation if products reference it).
  * Product table/list with Add/Edit/Delete, fields: Name, Price, SKU (optional), Category (dropdown).
  * Standard form validation matching the styling used elsewhere (outline inputs, inline error text).

### 8.7. Invoice History Screen
* Searchable/filterable list of past invoices (by invoice number, client name, or date range).
* Tapping a row opens a high-fidelity print-preview of that invoice's PDF (regenerated on demand from the stored invoice data — do not store raw PDF bytes, store structured data and re-render).
* A "Reprint" button re-triggers the OS print dialog for that invoice.

---

## 9. Custom Numeric Calculator Dialog — Full Behavioral Spec

This is the most interaction-critical widget in the app; it must feel like a physical POS numeric pad.

**Visual Layout**
* Centered dialog, fixed width `320px`, corner radius `12px`, card-surface background, thin `1px` border.
* Header: contextual title — `"Modify Product Price"` or `"Adjust Quantity"` (or `"Apply Discount"` when reused for the discount field).
* Display screen: muted-background box, right-aligned text, monospace font, size `24pt`, showing the live input string.
* Keypad grid (4 columns × 4 rows):
  * Row 1: `7` `8` `9` `⌫`
  * Row 2: `4` `5` `6` `C`
  * Row 3: `1` `2` `3` `.`
  * Row 4: `0` `00` *(blank spacer)* `✓`
* Footer: a full-width `Cancel` text button styled in the Destructive color.

**Behavioral Rules**
1. Internal state: `_displayValue` (String, initialized to the current value passed in, e.g. `"1"` or `"3.50"`) and `_shouldResetOnNextPress` (bool, `true` on open).
2. First numeric key press after opening **replaces** the display value entirely rather than appending (mirrors a real POS terminal), then flips `_shouldResetOnNextPress` to `false` for subsequent presses.
3. **Integer Mode** (used for Quantity): the `.` key is rendered but inert — tapping it (mouse or any bound keyboard `.`/`,` key) performs no mutation.
4. **Decimal Mode** (used for Price and Discount): `.` appends only if the current string doesn't already contain a decimal point; a second `.` press is ignored.
5. Leading-zero guard: if `_displayValue == "0"` and the user presses `0` or `00`, do not append redundant zeros (stay at `"0"`).
6. `⌫` (Backspace): removes the last character; if the resulting string is empty, reset to `"0"` and set `_shouldResetOnNextPress = true`.
7. `C` (Clear): resets to `"0"`, `_shouldResetOnNextPress = true`.
8. `✓` (Confirm): attempt `double.tryParse(_displayValue)`. On success, `Navigator.pop(context, parsedValue)`. On failure (should be rare given the input guards), pop with the original value passed into the dialog so nothing breaks downstream.
9. `Cancel`: `Navigator.pop(context, null)` — the calling widget must treat `null` as "no change."
10. The dialog must expose a constructor parameter (e.g. `isInteger: bool`) so callers can toggle Integer vs Decimal mode, and an `initialValue` parameter to pre-fill the display.

---

## 10. UI/UX Design System (shadcn-Inspired Zinc/Slate Theme)

### Color Tokens (Light / Dark)
| Token | Light | Dark |
| :--- | :--- | :--- |
| App Background | `#FAFAFA` | `#09090B` |
| Card/Surface | `#FFFFFF` | `#18181B` |
| Border/Divider | `#E4E4E7` | `#27272A` |
| Primary Accent | `#18181B` | `#FAFAFA` |
| Secondary/Muted BG | `#F4F4F5` | `#27272A` |
| Text Primary | `#09090B` | `#FAFAFA` |
| Text Muted | `#71717A` | `#A1A1AA` |
| Destructive | `#EF4444` | `#EF4444` |

### Layout Rules
* Border radius: `8px` standard (inputs, buttons, cards); `12px` for modals/dialogs.
* Border thickness: max `1px`, always using the Border/Divider token — never rely on drop shadows for definition.
* Shadows: minimal — near-zero blur, 2–5% opacity spreads only, to preserve a flat, clean look.
* Typography scale: Display (28–32pt, semi-bold) for key totals; Heading (18–20pt, semi-bold) for section titles; Body (14pt, regular) for general text; Caption/Muted (12pt) for helper text; Monospace (money figures, calculator display).
* Buttons: four variants — Primary (filled, high-contrast), Outline (bordered, transparent fill), Ghost (no border/fill, hover-only background), Destructive (red-accented, used for delete/clear/cancel).
* Provide both Light and Dark theme `ThemeData` objects; default to system brightness with a manual toggle available in Settings.

---

## 11. State Management (Riverpod) — POS Controller Specification

### A. Immutable State Shape
The POS checkout state (a single `@freezed` class, e.g. `PosCheckoutState`) holds:
* `cartItems`: `List<CartItem>` — each `CartItem` holds `product` (the source `DBProduct`), `overridePrice` (double, defaults to the product's catalog price), and `quantity` (int).
* `selectedClient`: `DBClient?` — nullable.
* `discount`: `double` — defaults to `0.0`.
* `taxRate`: `double` — sourced from the persisted app Settings (default `0.05`).

### B. Calculation Formulas
```
CartItem Subtotal   = overridePrice × quantity
Gross Subtotal       = Σ (CartItem Subtotal) for all cartItems
Tax Amount            = Gross Subtotal × taxRate
Net Total Payable    = Gross Subtotal + Tax Amount − discount
```
All calculation getters must be pure/derived from state (no separate mutable "total" field) so recalculation is automatic and can't drift out of sync.

### C. Controller Mutations (`PosController`, `@riverpod` class)
* `addProductToCart(DBProduct product)` — if a matching product already exists in `cartItems`, return a new list with that item's quantity incremented by 1; otherwise append a new `CartItem` with `overridePrice = product.price`, `quantity = 1`. State updates must always produce a **new** immutable list/object (no in-place mutation).
* `updateProductPrice(int productId, double newPrice)` — maps over `cartItems`, replacing the matching item's `overridePrice`.
* `updateProductQuantity(int productId, int newQty)` — if `newQty <= 0`, remove that item entirely; otherwise update its `quantity`.
* `removeProduct(int productId)` — filters the item out of `cartItems`.
* `selectClient(DBClient client)` / `removeSelectedClient()` — sets/nulls `selectedClient`.
* `setDiscount(double amount)` — clamps so discount never exceeds `Gross Subtotal`.
* `clearCart()` — resets `cartItems` to `[]`, `selectedClient` to `null`, `discount` to `0.0`.

### D. Supporting Providers
* `productCatalogProvider` — async provider streaming/watching all products from Isar (with category joins), cached client-side for instant category filtering.
* `categoryListProvider` — async provider of all categories.
* `clientSearchProvider` (family, keyed by query string) — debounced Isar search.
* `appSettingsProvider` — watches the persisted settings record; feeds `taxRate`, shop info, and default template into both the POS controller and the invoice templates.

---

## 12. Local Database Schema (Isar)

### 12.1 `DBCategory`
| Field | Type | Constraints |
| :--- | :--- | :--- |
| id | Id (auto) | Primary key |
| name | String | Unique index, trimmed, case-insensitive comparison |
| description | String? | Optional |

### 12.2 `DBProduct`
| Field | Type | Constraints |
| :--- | :--- | :--- |
| id | Id (auto) | Primary key |
| name | String | Unique index, case-insensitive |
| price | double | ≥ 0.0 |
| sku | String? | Optional, indexed |
| category | IsarLink\<DBCategory\> | Many-to-one link |

### 12.3 `DBClient`
| Field | Type | Constraints |
| :--- | :--- | :--- |
| id | Id (auto) | Primary key |
| name | String | Indexed |
| phoneNumber | String | Unique index |
| email | String? | Optional |
| address | String? | Optional |
| createdAt | DateTime | Non-null, set on creation |

### 12.4 `DBInvoice`
| Field | Type | Constraints |
| :--- | :--- | :--- |
| id | Id (auto) | Primary key |
| invoiceNumber | String | Unique index, format `INV-YYYYMMDD-XXXX` (daily sequential counter) |
| issueDate | DateTime | Indexed |
| subtotal | double | Non-null |
| discount | double | Default `0.0` |
| tax | double | Non-null |
| totalAmount | double | Non-null |
| templateStyle | String | `"classic"` or `"thermal"` |
| client | IsarLink\<DBClient\> | Many-to-one link |
| items | `List<DBInvoiceItem>` (embedded) | See below |

### 12.5 `DBInvoiceItem` (embedded, not a standalone collection)
| Field | Type | Notes |
| :--- | :--- | :--- |
| productName | String | Snapshot at time of sale (preserves history even if the product is later renamed/deleted) |
| unitPrice | double | The negotiated/override price used |
| quantity | int | Units sold |
| totalPrice | double | `unitPrice × quantity`, pre-computed and stored |

### 12.6 `AppSettings` (singleton collection or simple key-value store)
| Field | Type | Notes |
| :--- | :--- | :--- |
| shopName | String | Used in both invoice headers |
| shopContact | String? | Phone/address block |
| taxRatePercent | double | Default `5.0` |
| currencySymbol | String | Default `"$"` |
| defaultTemplate | String | `"classic"` or `"thermal"` |
| themeMode | String | `"system"` / `"light"` / `"dark"` |

---

## 13. Invoice Document Formats & Print Engine

Both templates render from the **same** `DBInvoice` data model — never maintain duplicate formatting logic.

### A. Classic A4 Laser Invoice
* Page: A4, portrait.
* Header: Shop Name (left) + Invoice Meta box (right: Invoice #, Date/Time, "Cashier" label — hardcode "Cashier" text since no multi-user login exists yet).
* Client Info panel: thin-bordered box with Name / Phone / Address.
* Item table: columns `#`, `Product`, `Unit Price`, `Qty`, `Total`; subtle zebra row striping.
* Summary block (bottom-right): Subtotal, Tax (show actual %), Discount, **Net Payable** (bold/larger).
* Footer: centered "Thank you for your business!" + thin accent rule.

### B. 80mm Thermal Receipt
* Fixed 80mm width, continuous/variable length.
* Header: centered bold shop name, phone, dashed divider.
* Meta lines: `Date/Time: DD-MM-YYYY HH:MM`, `Invoice: INV-XXXX`, `Client: Name (Phone)`.
* Item rows: Line 1 = product name; Line 2 = `Qty × UnitPrice` (left) and row total (right); dotted separators between items.
* Summary: right-aligned Subtotal/Tax/Discount/Total.
* Footer: QR code encoding the invoice number (for lookup) + "Keep this receipt as proof of purchase!"

### C. Print Controller Behavior
* "Proceed to Print" triggers: (1) persist invoice to Isar → (2) build the PDF document object via the selected template function → (3) open the `printing` package's print/preview layout, which itself offers native Print / Save-as-PDF options.
* Reprinting from Invoice History regenerates the PDF fresh from stored structured data (do not cache raw PDF bytes in the DB).
* PDFs must contain only static content — no embedded scripts or interactive elements.

---

## 14. Non-Functional Requirements

1. **Window behavior**: launches at `1280x800`; minimum resizable bound locked at `1024x768` to prevent clipped/overlapping UI.
2. **Performance**: category filtering, product-add, and cart recalculation must complete in **under 100ms** perceived latency; product catalog loads should be cached client-side after first fetch to avoid repeated DB round-trips on every keystroke/filter.
3. **Local storage location**: Isar database file stored in the platform's application-support directory (via `path_provider`), never in a user-visible/synced folder like Documents or Desktop.
4. **Data integrity**: invoice line items are always **snapshotted** (product name/price copied at sale time), so later edits to the product catalog never retroactively alter historical invoices.
5. **No network calls**: the entire app must function with networking fully disabled; do not introduce any package that silently requires connectivity (e.g. remote font fetching, analytics pings).
6. **Error handling**: every DB write (client registration, invoice commit, product/category CRUD) must be wrapped in try/catch with a user-visible error toast/snackbar on failure — never fail silently.
7. **Loading & empty states**: every async list (products, clients, invoice history) must have explicit loading (skeleton/spinner) and empty (friendly placeholder) states — no blank screens.

---

## 15. Testing & Quality Assurance

* **Unit tests**: `PosController` mutation logic (add/update/remove/clear), calculation formulas (Section 11.B), invoice number generator sequencing.
* **Widget tests**: Calculator Dialog behavior (integer-mode decimal lock, leading-zero guard, backspace-to-empty reset).
* **Integration test**: full happy-path checkout — add 2+ products, adjust one price and one quantity via the calculator, register a new client inline, verify cart is untouched, proceed to print, verify the invoice persists and appears in Invoice History.
* **Manual QA checklist** (acceptance criteria):
  * [ ] Category click updates the grid instantly with no visible flicker.
  * [ ] Product card tap adds to cart or increments existing quantity.
  * [ ] Quantity calculator: decimal key is inert; keyboard `.`/`,` also produces no effect.
  * [ ] Price calculator: accepts one decimal point, blocks a second.
  * [ ] Editing price/quantity immediately updates Subtotal, Tax, and Net Total.
  * [ ] Registering a client via the `+` modal does not clear or reorder existing cart items.
  * [ ] Duplicate phone number registration is blocked with a clear inline error.
  * [ ] Invoice preview correctly switches between Classic (A4) and Thermal (80mm) layouts with correct sizing/margins.
  * [ ] Cold boot on a fresh machine (empty DB) auto-seeds categories, products, and the default "Walk-in Customer" client.
  * [ ] Settings changes (tax rate, shop name, currency symbol) reflect immediately in the order summary and next printed invoice.

---

## 16. First-Run Bootstrapper & Seed Data

On app launch, the database service checks whether `DBCategory`/`DBProduct` collections are empty. If so, it seeds:

* **Beverages**: Orange Juice ($3.50), Mineral Water ($1.50), Espresso ($2.75)
* **Snacks**: Salted Crisps ($2.00), Chocolate Bar ($1.80), Fruit Mix ($4.20)
* **Grains**: Premium Rice ($12.50), Organic Flour ($6.00), Oatmeal ($4.50)
* **Default Client**: "Walk-in Customer", phone `0000000000` (allows instant checkout without forced registration)
* **Default Settings**: Shop Name "My Store", Tax Rate `5.0%`, Currency `$`, Default Template `classic`, Theme `system`

---

## 17. Out of Scope for v1 (explicitly deferred)

To keep the initial build production-ready rather than sprawling, the following are **not** required now — the agent should leave clean extension points (e.g. a `role` field placeholder is *not* needed, but modular structure should not actively block these later):

* Multi-user login / PIN-based operator accounts / role permissions.
* Cloud sync or multi-device data merge.
* Barcode scanner hardware integration (SKU field exists in the schema for future use, but no scanner listener is wired up in v1).
* Inventory/stock-quantity tracking and low-stock alerts.
* Sales analytics/reporting dashboards.
* Multi-currency or multi-language support.

---

## 18. Developer Handoff Prompt (paste this to Claude Code alongside this file)

> **PROMPT FOR CLAUDE CODE**:
> "Act as a senior Flutter engineer. Build a fully functional, production-ready POS & Billing Windows Desktop application exactly as specified in `pos-app-master-prd.md`. Do not skip sections — read the entire document before writing code.
>
> 1. Scaffold a Flutter project with Windows desktop enabled, window bounds per Section 14.
> 2. Implement the exact Feature-First folder structure from Section 5 — zero circular dependencies between features.
> 3. Implement all Isar schemas from Section 12, generate code via `build_runner`, and implement the first-run seed bootstrapper from Section 16.
> 4. Build the shadcn-inspired Zinc/Slate theme (Section 10) as reusable `ThemeData` + shared widgets in `core/`.
> 5. Build the dual-panel POS dashboard (Section 8.1–8.4) with fully working category filtering, product grid, cart panel, client selector, and order summary.
> 6. Build the Calculator Dialog exactly per the behavioral rules in Section 9 — pay special attention to integer-mode decimal locking and the reset-on-first-press behavior.
> 7. Implement the Riverpod `PosController` per Section 11 with the exact mutation and calculation logic described — use immutable state updates throughout.
> 8. Implement the inline Client Registration flow (Section 8.4-A) with uniqueness validation and guaranteed cart-state preservation.
> 9. Build the Product/Category management screens and the Settings screen (Sections 8.5–8.6) so the app is usable without touching raw seed data.
> 10. Build both PDF invoice templates (Section 13) sharing one data model, wired into the `printing` package for preview/print.
> 11. Build the Invoice History screen (Section 8.7) with search and reprint capability.
> 12. Write the unit/widget/integration tests outlined in Section 15.
> 13. Ensure exhaustive null-safety, try/catch error handling with user-facing feedback, and loading/empty states everywhere data is fetched asynchronously.
> 14. Deliver clean, idiomatic, well-commented Dart code — no placeholder TODOs left in critical paths."

---

*End of document.*
