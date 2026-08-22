/// Indonesian region hierarchy served by the `indonesiaRegions` query.
///
/// ⚠️ Custom extension — NOT part of the stock Bagisto Shop API. The real
/// backend owns the full dataset (≈ 34 provinsi, 500 kota/kabupaten, 7 000
/// kecamatan, 80 000 kelurahan); this fixture is a small, internally
/// consistent subset so the address form is demo-able end to end.
///
/// Ids follow BPS-style codes (provinsi 2 digits, kota 4, kecamatan 6,
/// kelurahan 10). Province `code` values match the ISO-3166-2 codes Bagisto
/// uses in `country_states` for Indonesia and the `mockStatesByCountryId`
/// fixture, so `state` round-trips either way.
library;

/// One fixture row: `{id, name, code?, postcode?, parentId?}`.
typedef MockRegion = Map<String, dynamic>;

const List<MockRegion> mockIndonesiaProvinces = [
  {'id': 31, 'name': 'DKI Jakarta', 'code': 'JK'},
  {'id': 32, 'name': 'Jawa Barat', 'code': 'JB'},
  {'id': 35, 'name': 'Jawa Timur', 'code': 'JI'},
  {'id': 51, 'name': 'Bali', 'code': 'BA'},
];

const List<MockRegion> mockIndonesiaCities = [
  {'id': 3171, 'parentId': 31, 'name': 'Jakarta Selatan'},
  {'id': 3173, 'parentId': 31, 'name': 'Jakarta Pusat'},
  {'id': 3273, 'parentId': 32, 'name': 'Kota Bandung'},
  {'id': 3275, 'parentId': 32, 'name': 'Kota Bekasi'},
  {'id': 3578, 'parentId': 35, 'name': 'Kota Surabaya'},
  {'id': 3573, 'parentId': 35, 'name': 'Kota Malang'},
  {'id': 5171, 'parentId': 51, 'name': 'Kota Denpasar'},
  {'id': 5103, 'parentId': 51, 'name': 'Kabupaten Badung'},
];

const List<MockRegion> mockIndonesiaDistricts = [
  {'id': 317101, 'parentId': 3171, 'name': 'Kebayoran Baru'},
  {'id': 317104, 'parentId': 3171, 'name': 'Setiabudi'},
  {'id': 317301, 'parentId': 3173, 'name': 'Menteng'},
  {'id': 317305, 'parentId': 3173, 'name': 'Tanah Abang'},
  {'id': 327301, 'parentId': 3273, 'name': 'Coblong'},
  {'id': 327312, 'parentId': 3273, 'name': 'Sukajadi'},
  {'id': 327501, 'parentId': 3275, 'name': 'Bekasi Selatan'},
  {'id': 327504, 'parentId': 3275, 'name': 'Bekasi Utara'},
  {'id': 357801, 'parentId': 3578, 'name': 'Gubeng'},
  {'id': 357810, 'parentId': 3578, 'name': 'Tegalsari'},
  {'id': 357301, 'parentId': 3573, 'name': 'Klojen'},
  {'id': 357302, 'parentId': 3573, 'name': 'Lowokwaru'},
  {'id': 517101, 'parentId': 5171, 'name': 'Denpasar Selatan'},
  {'id': 517103, 'parentId': 5171, 'name': 'Denpasar Barat'},
  {'id': 510301, 'parentId': 5103, 'name': 'Kuta'},
  {'id': 510305, 'parentId': 5103, 'name': 'Kuta Utara'},
];

const List<MockRegion> mockIndonesiaSubDistricts = [
  {'id': 3171011001, 'parentId': 317101, 'name': 'Senayan', 'postcode': '12190'},
  {'id': 3171011002, 'parentId': 317101, 'name': 'Gandaria Utara', 'postcode': '12140'},
  {'id': 3171041001, 'parentId': 317104, 'name': 'Kuningan Timur', 'postcode': '12950'},
  {'id': 3171041002, 'parentId': 317104, 'name': 'Karet Semanggi', 'postcode': '12930'},
  {'id': 3173011001, 'parentId': 317301, 'name': 'Menteng', 'postcode': '10310'},
  {'id': 3173011002, 'parentId': 317301, 'name': 'Gondangdia', 'postcode': '10350'},
  {'id': 3173051001, 'parentId': 317305, 'name': 'Bendungan Hilir', 'postcode': '10210'},
  {'id': 3173051002, 'parentId': 317305, 'name': 'Karet Tengsin', 'postcode': '10220'},
  {'id': 3273011001, 'parentId': 327301, 'name': 'Dago', 'postcode': '40135'},
  {'id': 3273011002, 'parentId': 327301, 'name': 'Lebak Siliwangi', 'postcode': '40132'},
  {'id': 3273121001, 'parentId': 327312, 'name': 'Pasteur', 'postcode': '40161'},
  {'id': 3273121002, 'parentId': 327312, 'name': 'Sukawarna', 'postcode': '40164'},
  {'id': 3275011001, 'parentId': 327501, 'name': 'Pekayon Jaya', 'postcode': '17148'},
  {'id': 3275011002, 'parentId': 327501, 'name': 'Marga Jaya', 'postcode': '17141'},
  {'id': 3275041001, 'parentId': 327504, 'name': 'Harapan Jaya', 'postcode': '17124'},
  {'id': 3275041002, 'parentId': 327504, 'name': 'Kaliabang Tengah', 'postcode': '17125'},
  {'id': 3578011001, 'parentId': 357801, 'name': 'Gubeng', 'postcode': '60281'},
  {'id': 3578011002, 'parentId': 357801, 'name': 'Airlangga', 'postcode': '60286'},
  {'id': 3578101001, 'parentId': 357810, 'name': 'Tegalsari', 'postcode': '60262'},
  {'id': 3578101002, 'parentId': 357810, 'name': 'Dr. Soetomo', 'postcode': '60264'},
  {'id': 3573011001, 'parentId': 357301, 'name': 'Klojen', 'postcode': '65111'},
  {'id': 3573011002, 'parentId': 357301, 'name': 'Oro-oro Dowo', 'postcode': '65119'},
  {'id': 3573021001, 'parentId': 357302, 'name': 'Lowokwaru', 'postcode': '65141'},
  {'id': 3573021002, 'parentId': 357302, 'name': 'Dinoyo', 'postcode': '65144'},
  {'id': 5171011001, 'parentId': 517101, 'name': 'Sanur', 'postcode': '80228'},
  {'id': 5171011002, 'parentId': 517101, 'name': 'Renon', 'postcode': '80226'},
  {'id': 5171031001, 'parentId': 517103, 'name': 'Dauh Puri', 'postcode': '80113'},
  {'id': 5171031002, 'parentId': 517103, 'name': 'Pemecutan', 'postcode': '80119'},
  {'id': 5103011001, 'parentId': 510301, 'name': 'Kuta', 'postcode': '80361'},
  {'id': 5103011002, 'parentId': 510301, 'name': 'Legian', 'postcode': '80361'},
  {'id': 5103051001, 'parentId': 510305, 'name': 'Canggu', 'postcode': '80351'},
  {'id': 5103051002, 'parentId': 510305, 'name': 'Kerobokan', 'postcode': '80361'},
];

/// Rows for one level, filtered by parent. Provinces ignore [parentId].
/// Unknown levels return an empty list — the resolver turns that into a
/// GraphQL error so a typo in the enum value is visible.
List<Map<String, dynamic>> mockIndonesiaRegions(String level, int? parentId) {
  List<MockRegion> rows;
  switch (level) {
    case 'PROVINCE':
      rows = mockIndonesiaProvinces;
    case 'CITY':
      rows = mockIndonesiaCities;
    case 'DISTRICT':
      rows = mockIndonesiaDistricts;
    case 'SUB_DISTRICT':
      rows = mockIndonesiaSubDistricts;
    default:
      return const [];
  }
  return [
    for (final row in rows)
      if (level == 'PROVINCE' || row['parentId'] == parentId)
        {
          'id': row['id'],
          'name': row['name'],
          'code': row['code'],
          'postcode': row['postcode'],
        },
  ];
}

/// Whether [level] is a valid `RegionLevel` value.
bool isMockIndonesiaRegionLevel(String? level) => const {
  'PROVINCE',
  'CITY',
  'DISTRICT',
  'SUB_DISTRICT',
}.contains(level);
