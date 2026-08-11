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

/// Company name
const String companyName = 'Your Company Name';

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
