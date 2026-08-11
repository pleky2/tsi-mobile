import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:gql/ast.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../constants/api_constants.dart';
import 'data/mock_account_resolvers.dart';
import 'data/mock_auth_resolvers.dart';
import 'data/mock_cart_resolvers.dart';
import 'data/mock_catalog_resolvers.dart';
import 'data/mock_checkout_resolvers.dart';
import 'data/mock_home_resolvers.dart';
import 'data/mock_store_config_resolvers.dart';

/// Everything a resolver needs to answer one operation.
class MockRequest {
  /// The GraphQL operation name, e.g. `getCustomerOrders`.
  final String operationName;

  /// Variables the caller passed with the operation.
  final Map<String, dynamic> variables;

  /// The raw `Authorization` header, if the caller attached one.
  ///
  /// The app sends a guest cart session token or a customer access token here,
  /// so resolvers can tell the two apart via [isAuthenticated].
  final String? authorization;

  const MockRequest({
    required this.operationName,
    required this.variables,
    this.authorization,
  });

  /// The bearer token without its `Bearer ` prefix.
  String? get token {
    final header = authorization;
    if (header == null || header.isEmpty) return null;
    const prefix = 'Bearer ';
    return header.startsWith(prefix)
        ? header.substring(prefix.length)
        : header;
  }

  /// Whether the caller presented a logged-in customer's access token.
  ///
  /// Guest cart session tokens are UUIDs issued by `createCartToken`; customer
  /// tokens issued by the mock login are prefixed to be distinguishable.
  bool get isAuthenticated => token?.startsWith(kMockCustomerTokenPrefix) ?? false;

  /// Reads [name] from [variables], falling back to [fallback].
  T? variable<T>(String name, [T? fallback]) {
    final value = variables[name];
    return value is T ? value : fallback;
  }

  /// Reads an int variable that may arrive as an int, a numeric string, or an
  /// IRI path such as `/api/shop/products/12`.
  int? intVariable(String name) => parseMockId(variables[name]);
}

/// Prefix that marks a mock customer access token (as opposed to a guest
/// cart session token).
const String kMockCustomerTokenPrefix = 'mock-customer-token-';


/// Resolves one operation into the `data` map the app would receive.
typedef MockResolver = FutureOr<Map<String, dynamic>> Function(MockRequest request);

/// Extracts a numeric id from an int, a numeric string, or an IRI path
/// such as `/api/shop/customer-orders/577`.
int? parseMockId(dynamic raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  final text = raw.toString();
  if (text.isEmpty) return null;
  final direct = int.tryParse(text);
  if (direct != null) return direct;
  final segments = text.split('/').where((s) => s.isNotEmpty);
  for (final segment in segments.toList().reversed) {
    final parsed = int.tryParse(segment);
    if (parsed != null) return parsed;
  }
  return null;
}

/// All mock resolvers, keyed by GraphQL operation name.
///
/// Split across `data/mock_*_resolvers.dart` by domain; each file owns the
/// operations its feature issues.
Map<String, MockResolver> _buildResolvers() => {
      ...storeConfigResolvers,
      ...homeResolvers,
      ...catalogResolvers,
      ...cartResolvers,
      ...authResolvers,
      ...checkoutResolvers,
      ...accountResolvers,
    };

final Map<String, MockResolver> mockResolvers = _buildResolvers();

/// A terminal [Link] that answers every operation from [mockResolvers]
/// instead of going to the network.
///
/// Install it in place of the `HttpLink` when [useMockData] is set; see
/// `GraphQLClientProvider`.
class MockLink extends Link {
  const MockLink();

  @override
  Stream<Response> request(Request request, [NextLink? forward]) async* {
    final operationName = _operationNameOf(request);
    final variables = request.variables;

    if (mockLatency > Duration.zero) {
      await Future<void>.delayed(mockLatency);
    }

    if (operationName == null) {
      yield _errorResponse(
        request,
        'Mock layer could not determine an operation name. Name every '
        'operation in lib/core/graphql/*.dart so it can be resolved.',
      );
      return;
    }

    final resolver = mockResolvers[operationName];
    if (resolver == null) {
      debugPrint('🧪 [Mock] no resolver for "$operationName"');
      yield _errorResponse(
        request,
        'No mock resolver registered for operation "$operationName".',
      );
      return;
    }

    try {
      final data = await resolver(
        MockRequest(
          operationName: operationName,
          variables: variables,
          authorization: _authorizationOf(request),
        ),
      );
      debugPrint('🧪 [Mock] $operationName → ${data.keys.join(', ')}');
      yield Response(
        data: data,
        response: {'data': data},
        context: request.context,
      );
    } catch (error, stackTrace) {
      debugPrint('🧪 [Mock] $operationName threw: $error\n$stackTrace');
      yield _errorResponse(request, 'Mock resolver failed: $error');
    }
  }

  Response _errorResponse(Request request, String message) => Response(
        errors: [GraphQLError(message: message)],
        response: {
          'errors': [
            {'message': message},
          ],
        },
        context: request.context,
      );

  /// The app never passes `operationName` explicitly, so read it off the
  /// document's operation definition.
  String? _operationNameOf(Request request) {
    final explicit = request.operation.operationName;
    if (explicit != null && explicit.isNotEmpty) return explicit;

    for (final definition in request.operation.document.definitions) {
      if (definition is OperationDefinitionNode) {
        final name = definition.name?.value;
        if (name != null && name.isNotEmpty) return name;
      }
    }
    return null;
  }

  String? _authorizationOf(Request request) {
    final headers = request.context.entry<HttpLinkHeaders>()?.headers;
    return headers?['Authorization'] ?? headers?['authorization'];
  }
}
