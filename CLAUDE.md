# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Flutter storefront app (package name `bagisto_flutter`) for a [Bagisto](https://bagisto.com) backend, talking to it over a single GraphQL endpoint. Targets Android (min SDK 22) and iOS (min 15.5); desktop/web folders exist but are not maintained targets. Toolchain per [README.md](README.md): Flutter 3.38.9 / Dart 3.10.8.

## Commands

The repo is pinned to Flutter 3.38.9 via FVM (`.fvmrc`); the SDK constraint is `^3.10.8`, so a system Flutter older than that will not resolve. **Prefix every command with `fvm`** (`fvm flutter test`, `fvm flutter analyze`, …) unless your system Flutter already matches.

```sh
flutter pub get                       # install deps
flutter run                           # run on connected device/emulator
flutter analyze                       # lint (flutter_lints via analysis_options.yaml)
flutter test                          # all unit + widget tests
flutter test test/cart_page_test.dart # single file
flutter test test/cart_page_test.dart --plain-name "substring of test name"
flutter gen-l10n                      # regenerate lib/l10n/app_localizations*.dart from .arb
flutter build apk --release
flutter build ipa --release
```

E2E (Maestro, Android flows only):

```sh
maestro test maestro/flows/android/full_app_flow.yaml --config maestro/config.yaml --device emulator-5554
```

`maestro/config.yaml` holds all env vars *and* the UI labels/tap-points flows match on — update selectors there, not inside individual flows. [lib/driver_main.dart](lib/driver_main.dart) is the `flutter_driver`-enabled entrypoint used by the "attached" flows.

## Architecture

Feature-first layering under `lib/`:

- `lib/core/` — cross-cutting: `graphql/` (client factory + all query strings), `theme/`, `locale/`, `currency/`, `wishlist/`, `notifications/`, `error/`, `navigation/`, `channel/`, `constants/`.
- `lib/features/<feature>/` — `data/{models,repository}`, sometimes `domain/{models,services}`, and `presentation/{bloc,pages,widgets,helpers,utils}`. Features: home, category, product, cart, checkout, account, auth, search, splash.

State management is **flutter_bloc** (`Bloc` for event-driven flows, `Cubit` for simple settings like theme/locale/currency/wishlist). Events/states live in the same file as their bloc and extend `Equatable`. There is no DI container — repositories are wired through `MultiRepositoryProvider` and blocs through `MultiBlocProvider` in [lib/main.dart](lib/main.dart); page-scoped blocs are created at their `Navigator.push` site.

### GraphQL layer

All network access goes through [`GraphQLClientProvider`](lib/core/graphql/graphql_client.dart); never construct a `GraphQLClient` inline.

- `buildClient({token})` — plain client, `noCache` policies, used inside repositories for per-call auth.
- `client` / `authenticatedClient(token)` — `ValueNotifier`-wrapped, `networkOnly`, Hive-backed store, for app-level providers and `graphql_flutter` widgets.

`X-STOREFRONT-KEY` is a static header; `X-CHANNEL`, `X-LOCALE` and `X-CURRENCY` are attached **per request** by `LoggingHttpClient` reading SharedPreferences, so changing locale/currency needs no client rebuild — but does need `GraphQLClientProvider.clearCache()` plus re-dispatching `RefreshHome`/`LoadCategories`/`LoadCart` (see the `LocaleCubit`/`CurrencyCubit` listeners in main.dart).

Query and mutation documents are string constants grouped in classes (`ProductQueries`, `CartMutations`, `FilterQueries`, …) across [lib/core/graphql/](lib/core/graphql/) — `queries.dart`, `account_queries.dart`, `auth_mutations.dart`, `checkout_queries.dart`. Add new operations there rather than inlining `gql(...)` in repositories.

Never guess a Bagisto operation's shape. In order of preference: the `bagisto-api-shop` skill (`.claude/skills/bagisto-api-shop/`, one reference page per storefront area — cart, checkout, product-listing, account, …), the `bagisto-mcp` MCP server (`search_api_docs` / `get_doc`), or the API-reference LLM mirror from <https://api-docs.bagisto.com/llms-full.txt> (~4 MB; fetch on demand). Note: `llms-full.txt` at the repo root (gitignored) currently holds the Bagisto **developer docs** export (devdocs.bagisto.com — package/extension development, events, GraphQL package setup), not the API reference — useful when designing custom backend extensions. Note the API has two surfaces (Shop and Admin) — this app is Shop-only.

### Mock backend

`useMockData` in [api_constants.dart](lib/core/constants/api_constants.dart) defaults to **true**: every GraphQL operation is answered in-process by [`MockLink`](lib/core/mock/mock_link.dart) instead of the network, so the app is fully usable without a Bagisto server. Point it at a real backend with `--dart-define=USE_MOCK=false`.

- `MockLink` replaces the terminal `HttpLink` inside `GraphQLClientProvider._terminalLink()`. Auth links still sit in front of it, so resolvers read the `Authorization` header to tell a guest cart session from a signed-in customer.
- Operations dispatch by **name**, resolved from the document AST (the app never sets `operationName`). Resolvers live in `lib/core/mock/data/mock_*_resolvers.dart`, one file per domain, merged into `mockResolvers`. An unregistered operation returns a GraphQL error naming it — that error is the signal to add a resolver.
- Two operations in [queries.dart](lib/core/graphql/queries.dart) **share the name `GetProductById`** (one takes `$urlKey`, one `$id`), so that resolver handles both variable shapes.
- Mutable state (cart, wishlist, compare, addresses, orders, the logged-in customer) lives in [`MockStore`](lib/core/mock/mock_store.dart), a singleton that resets on app restart. Cart/coupon/order flows really mutate it, so add-to-cart → checkout → order history behaves end to end. Coupons: `WELCOME10`, `SAVE20`, `FREESHIP`.
- Any email signs in except those in `mockRejectedEmails`; sign-up rejects `mockTakenEmails`. Signing in seeds addresses, wishlist, compare and two past orders.
- **Ship-from store ("Pilih Toko")**: physical add-to-cart (simple/configurable/grouped/bundle) requires an `inventorySourceId` — a custom extension modeled on Bagisto's core Inventory Sources (NOT in the stock Shop API; the four mutations declare the variable, downloadable/booking do not). Stores + per-variant boolean availability live in [mock_inventory_sources.dart](lib/core/mock/data/mock_inventory_sources.dart), served by the `ProductInventorySources` query (active sources only, priority order). Same product from two stores = two cart lines (`MockStore` merge key includes the source). Cart items echo `inventorySourceId`/`inventorySourceName`; order items carry them in `additional`.
- **Indonesian address model**: the address form ([add_address_page.dart](lib/features/account/presentation/pages/add_address_page.dart)) is locked to Indonesia (`country: "ID"`) and collects label (Rumah/Kantor/custom), nama penerima (one field, split into `firstName`/`lastName` by `splitRecipientName`; a one-word name gets `-` as last name, hidden again on display), nomor HP (validated/normalised to `08…` by `indonesian_phone.dart`), Provinsi → Kota → Kecamatan → Kelurahan pickers, kode pos (pre-filled from kelurahan), alamat lengkap (`address1`), catatan (`address2`). Provinsi/kota travel in the stock `state`/`city` fields; **`label`, `district`, `subDistrict` are a custom extension** (NOT stock Shop API) on `createAddUpdateCustomerAddressInput`, `createCheckoutAddressInput` (`billing*`/`shipping*` prefixed) and the address types. The hierarchy comes from another extension query, `indonesiaRegions(level: RegionLevel!, parentId: Int): [{id, name, code?, postcode?}]` — fixture in [mock_indonesia_regions.dart](lib/core/mock/data/mock_indonesia_regions.dart); province `code` is sent as `state` when present (matches Bagisto `country_states`), else the name. Whether stock Bagisto seeds Indonesian provinces is unverified locally, so the app never depends on `countryStates`.
- **Mock mode replaces the cache**, because `QueryManager` re-reads the cache after every response to build the result, and normalization is hostile to fixtures: it keys objects by `id`/`_id` (merging unrelated fixtures that share one), needs a `__typename` matching each `fragment ... on Product` condition, and hardcodes `returnPartialData => false` so one missing selected field blanks an entire object. `_MockPassThroughCache` in [graphql_client.dart](lib/core/graphql/graphql_client.dart) stores whole responses keyed by `Request` instead. If node fields ever come back null while the resolver looks right, that layer is the first place to check.
- **Two known mismatches with the documented Bagisto API** (pre-existing, verified against the official docs — the mock tolerates both so the app still works, but a compliant server would not):
  - `ProductListState.buildFilterString()` in [product_list_bloc.dart](lib/features/category/presentation/bloc/product_list_bloc.dart) emits the REST-only compound `price: "min,max"`. GraphQL takes separate `price_from` / `price_to` keys.
  - The app sends `sortKey: NEWEST` and `BEST_SELLING` ([home_repository.dart](lib/features/home/data/repository/home_repository.dart), `home_bloc.dart`). The documented `ProductSortKeys` enum is `TITLE`, `PRICE`, `CREATED_AT`, `UPDATED_AT` (default `TITLE`).
- [api-contract/](api-contract/) is the generated JSON contract for the backend team — every operation's variables and a parseable response example. Regenerate with `fvm flutter test test/api_contract_generator_test.dart` after changing a query or fixture; never edit those files by hand.
- [test/mock_backend_smoke_test.dart](test/mock_backend_smoke_test.dart) drives the real repositories against the mock stack (browse, cart, configurable variant pricing, login, checkout → order) and asserts every operation named in `lib/core/graphql/` has a resolver, so a new query without one fails there rather than on a screen.

### Auth ↔ cart token model

Two different Bearer tokens flow through the same header:

- Guest: a `sessionToken` UUID from the `createCartToken` mutation.
- Logged-in: the Sanctum access token from login, persisted by `AuthStorage` in SharedPreferences under `auth_token`.

`_AppWithAuthCartSync` in [lib/main.dart](lib/main.dart) watches `AuthBloc` and bridges transitions: login → `OnUserLoggedIn` (swap the cart token, merge guest cart) and wishlist reload; logout → `OnUserLoggedOut` (reset cart, new guest session) and wishlist clear. `CartRepository.updateToken(...)` owns the token; it builds its own authed client per call via `_authedClient`. Account/order endpoints 500 rather than 401 when called unauthenticated — always route them through an authenticated client.

### App bootstrap order

`main()` sequences: Firebase init (optional — the app runs fully without it) → Hive store for GraphQL cache → SharedPreferences + `CurrencyFormatter.initialize` → `ChannelBootstrapService.bootstrap()` (fetches channel `channelId`, caches supported locales/currencies, seeds defaults) → FCM init → `runApp`. Every step is individually try/caught so a failure degrades rather than blocks startup.

### Notifications and deep links

`MainShell.navigatorKey` is a `GlobalKey<MainShellState>` used as the app-wide navigation anchor; the notification handlers in main.dart read its `currentContext` and retry after 1s when the tree isn't mounted yet. FCM payloads are dispatched on `notificationType` (or `type`): `category`, `product` (by `productUrlKey`, falling back to fetch-by-`productId`), and `order`/`order_status` (IDs may arrive as bare numbers or IRIs like `/api/shop/customer-orders/577` — `_extractNumericId` normalizes them).

### Errors and localization

Repositories/blocs surface user-facing text via `ErrorMapper.getUserMessage(e)`, which localizes outside the widget tree using a locale set through `ErrorMapper.updateLocale`. Localization uses ARB files in [lib/l10n/](lib/l10n/) with `app_en.arb` as template; **the generated `app_localizations*.dart` files are committed** — regenerate and commit them when ARB files change. Note some locales (nl, ru, tr, uk) have generated Dart without a matching `.arb` in the repo.

## Testing conventions

Tests in [test/](test/) use no mocking package. The pattern is hand-written fakes: subclass the real repository/bloc, override the methods under test, and expose a `seed*` helper to force state (see `_TestCartBloc`, `_SeededOrdersBloc`, `_FakeAccountRepository`). Widget tests call `SharedPreferences.setMockInitialValues({...})` in `setUp` and wrap the subject in the same `MultiBlocProvider` + `AppLocalizations.delegate` scaffolding the app uses.

## Configuration touchpoints

- [lib/core/constants/api_constants.dart](lib/core/constants/api_constants.dart) — `bagistoEndpoint`, `storefrontKey`, `channelCode`, `channelId`. Tracked with placeholder values; it is normally dirty in a working copy, so check `git diff` before committing it.
- [lib/core/theme/app_theme.dart](lib/core/theme/app_theme.dart) — `AppColors` (primary/neutral scales), `AppTextStyles`, and light/dark `ThemeData`.
- Firebase: `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`, plus `lib/core/notifications/firebase_options.dart`.
- Further detail in [Configuration_guide.md](Configuration_guide.md) and [Docs/](Docs/).

## Release convention

`pubspec.yaml` version is `<x.y.z>+<xyz>` (build number is the version with dots stripped, e.g. `2.4.6+246`), with a matching entry added to [CHANGELOG.md](CHANGELOG.md).
