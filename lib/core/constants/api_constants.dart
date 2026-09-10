/// Bagisto storefront GraphQL endpoint.
///
/// The documented shop path is `/api/graphql` (the admin API lives at
/// `/api/admin/graphql`, and `/api/graphiql` serves the playground):
/// https://api-docs.bagisto.com/api/graphql-api/introduction.html
const String bagistoEndpoint = 'https://your-bagisto-domain.com/api/graphql';

/// Storefront key for Bagisto API
const String storefrontKey = 'your_storefront_key_here';

/// Default channel code used by request headers.
const String channelCode = 'default';

/// Default Bagisto channel ID used during app bootstrap.
const int channelId = 1;

/// Customer group assigned to new sign-ups (`createCustomerInput.customerGroupId`,
/// a `String` in the schema). Bagisto seeds `1 = Guest`, `2 = General`,
/// `3 = Wholesale`; `General` is the group for registered customers.
const String defaultCustomerGroupId = '2';

/// Company name
const String companyName = 'Kawanshop TSI';

/// Google OAuth **web** client ID, passed to `GoogleSignIn.initialize()` as
/// `serverClientId` — required on Android (google_sign_in 7.x) for the
/// account's `idToken`, which the `createCustomerSocialLogin` extension
/// verifies server-side. Set it at build time:
///
/// ```sh
/// flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=1234-abc.apps.googleusercontent.com
/// ```
///
/// Empty (the default) leaves the plugin's own default lookup in place.
const String googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue: '',
);

/// Serve every GraphQL operation from the in-app mock layer instead of the
/// network, so the app is fully usable while the backend is not ready.
///
/// Defaults to `true`. Point the app at a real Bagisto server with:
///
/// ```sh
/// flutter run --dart-define=USE_MOCK=false
/// ```
///
/// See `lib/core/mock/mock_link.dart` for the resolvers.
const bool useMockData = bool.fromEnvironment('USE_MOCK', defaultValue: true);

/// Simulated latency for mock responses, so loading shimmers still appear.
const Duration mockLatency = Duration(milliseconds: 180);
