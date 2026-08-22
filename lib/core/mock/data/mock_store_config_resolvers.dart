import '../mock_link.dart';
import 'mock_indonesia_regions.dart';

/// Locales the mock channel advertises. Codes match `AppLocalizations
/// .supportedLocales` so the language picker resolves them.
const List<Map<String, dynamic>> mockLocales = [
  {
    'id': '/api/shop/locales/1',
    '_id': 1,
    'code': 'en',
    'name': 'English',
    'direction': 'ltr',
  },
  {
    'id': '/api/shop/locales/2',
    '_id': 2,
    'code': 'fr',
    'name': 'Français',
    'direction': 'ltr',
  },
  {
    'id': '/api/shop/locales/3',
    '_id': 3,
    'code': 'de',
    'name': 'Deutsch',
    'direction': 'ltr',
  },
  {
    'id': '/api/shop/locales/4',
    '_id': 4,
    'code': 'es',
    'name': 'Español',
    'direction': 'ltr',
  },
  {
    'id': '/api/shop/locales/5',
    '_id': 5,
    'code': 'it',
    'name': 'Italiano',
    'direction': 'ltr',
  },
  {
    'id': '/api/shop/locales/6',
    '_id': 6,
    'code': 'ar',
    'name': 'العربية',
    'direction': 'rtl',
  },
  {
    'id': '/api/shop/locales/7',
    '_id': 7,
    'code': 'id',
    'name': 'Bahasa Indonesia',
    'direction': 'ltr',
  },
];

/// Currencies the mock channel advertises.
///
/// `USD` is the base currency; prices in the catalog fixtures are quoted in it.
const List<Map<String, dynamic>> mockCurrencies = [
  {
    'id': '/api/shop/currencies/1',
    '_id': 1,
    'code': 'USD',
    'name': 'US Dollar',
    'symbol': r'$',
  },
  {
    'id': '/api/shop/currencies/2',
    '_id': 2,
    'code': 'EUR',
    'name': 'Euro',
    'symbol': '€',
  },
  {
    'id': '/api/shop/currencies/3',
    '_id': 3,
    'code': 'IDR',
    'name': 'Indonesian Rupiah',
    'symbol': 'Rp',
  },
];

/// Countries offered in address forms.
const List<Map<String, dynamic>> mockCountries = [
  {
    'id': '/api/shop/countries/1',
    '_id': 1,
    'code': 'US',
    'name': 'United States',
  },
  {
    'id': '/api/shop/countries/2',
    '_id': 2,
    'code': 'ID',
    'name': 'Indonesia',
  },
  {
    'id': '/api/shop/countries/3',
    '_id': 3,
    'code': 'GB',
    'name': 'United Kingdom',
  },
  {
    'id': '/api/shop/countries/4',
    '_id': 4,
    'code': 'DE',
    'name': 'Germany',
  },
  {
    'id': '/api/shop/countries/5',
    '_id': 5,
    'code': 'SG',
    'name': 'Singapore',
  },
];

/// States per country `_id`. Countries absent from this map have no states,
/// which the address form treats as a free-text state field.
const Map<int, List<Map<String, dynamic>>> mockStatesByCountryId = {
  1: [
    {
      'id': '/api/shop/country-states/1',
      '_id': 1,
      'code': 'CA',
      'defaultName': 'California',
      'countryCode': 'US',
      'countryId': '1',
    },
    {
      'id': '/api/shop/country-states/2',
      '_id': 2,
      'code': 'NY',
      'defaultName': 'New York',
      'countryCode': 'US',
      'countryId': '1',
    },
    {
      'id': '/api/shop/country-states/3',
      '_id': 3,
      'code': 'TX',
      'defaultName': 'Texas',
      'countryCode': 'US',
      'countryId': '1',
    },
    {
      'id': '/api/shop/country-states/4',
      '_id': 4,
      'code': 'WA',
      'defaultName': 'Washington',
      'countryCode': 'US',
      'countryId': '1',
    },
  ],
  2: [
    {
      'id': '/api/shop/country-states/10',
      '_id': 10,
      'code': 'JK',
      'defaultName': 'DKI Jakarta',
      'countryCode': 'ID',
      'countryId': '2',
    },
    {
      'id': '/api/shop/country-states/11',
      '_id': 11,
      'code': 'JB',
      'defaultName': 'Jawa Barat',
      'countryCode': 'ID',
      'countryId': '2',
    },
    {
      'id': '/api/shop/country-states/12',
      '_id': 12,
      'code': 'JI',
      'defaultName': 'Jawa Timur',
      'countryCode': 'ID',
      'countryId': '2',
    },
    {
      'id': '/api/shop/country-states/13',
      '_id': 13,
      'code': 'BA',
      'defaultName': 'Bali',
      'countryCode': 'ID',
      'countryId': '2',
    },
  ],
  4: [
    {
      'id': '/api/shop/country-states/20',
      '_id': 20,
      'code': 'BE',
      'defaultName': 'Berlin',
      'countryCode': 'DE',
      'countryId': '4',
    },
    {
      'id': '/api/shop/country-states/21',
      '_id': 21,
      'code': 'BY',
      'defaultName': 'Bayern',
      'countryCode': 'DE',
      'countryId': '4',
    },
  ],
};

/// Wraps [nodes] in the Relay-style connection shape the app parses.
Map<String, dynamic> mockConnection(
  List<Map<String, dynamic>> nodes, {
  int? totalCount,
  bool hasNextPage = false,
  String? endCursor,
}) {
  return {
    'totalCount': totalCount ?? nodes.length,
    'pageInfo': {
      'hasNextPage': hasNextPage,
      'hasPreviousPage': false,
      'startCursor': nodes.isEmpty ? null : 'cursor-0',
      'endCursor': endCursor ?? 'cursor-${nodes.length}',
    },
    'edges': [
      for (var i = 0; i < nodes.length; i++)
        {'cursor': 'cursor-$i', 'node': nodes[i]},
    ],
  };
}

final Map<String, MockResolver> storeConfigResolvers = {
  'getChannelByID': (request) => {
        'channel': {
          'id': '/api/shop/channels/1',
          '_id': 1,
          'code': 'default',
          'hostname': 'https://mock.tsi-mobile.local',
          'theme': 'default',
          'timezone': 'Asia/Jakarta',
          'homeSeo': null,
          'logoUrl': null,
          'faviconUrl': null,
          'locales': mockConnection(mockLocales),
          'currencies': mockConnection(mockCurrencies),
          'defaultLocale': mockLocales.first,
          'baseCurrency': mockCurrencies.first,
        },
      },
  'getLocales': (request) => {'locales': mockConnection(mockLocales)},
  'allCurrency': (request) => {'currencies': mockConnection(mockCurrencies)},
  'countries': (request) => {'countries': mockConnection(mockCountries)},
  'countryStates': (request) {
    final countryId = request.intVariable('countryId');
    final states = mockStatesByCountryId[countryId] ?? const [];
    return {'countryStates': mockConnection(states)};
  },

  // Indonesian region hierarchy — custom extension, see
  // AccountQueries.getIndonesiaRegions. Plain list, no connection wrapper.
  'indonesiaRegions': (request) {
    final level = request.variable<String>('level');
    if (!isMockIndonesiaRegionLevel(level)) {
      throw StateError(
        'indonesiaRegions: unknown level "$level" — expected one of '
        'PROVINCE, CITY, DISTRICT, SUB_DISTRICT',
      );
    }
    final parentId = request.intVariable('parentId');
    if (level != 'PROVINCE' && parentId == null) {
      throw StateError('indonesiaRegions: parentId is required for $level');
    }
    return {'indonesiaRegions': mockIndonesiaRegions(level!, parentId)};
  },
};
