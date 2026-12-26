import 'dart:convert';

import 'package:http/http.dart' as http;

/// Decoded metadata derived locally from any valid 15-character Indian GSTIN.
class DecodedGstin {
  const DecodedGstin({
    required this.gstin,
    required this.stateCode,
    required this.stateName,
    required this.pan,
    required this.entityType,
    required this.isChecksumValid,
  });

  final String gstin;
  final String stateCode;
  final String stateName;
  final String pan;
  final String entityType;
  final bool isChecksumValid;
}

class GstLookupResult {
  const GstLookupResult({
    required this.success,
    required this.gstin,
    required this.message,
    this.fromLiveApi = false,
    this.fromLocalDirectory = false,
    this.legalName = '',
    this.tradeName = '',
    this.pan = '',
    this.stateCode = '',
    this.stateName = '',
    this.entityType = '',
    this.address = '',
    this.city = '',
    this.pincode = '',
    this.status = '',
  });

  final bool success;
  final bool fromLiveApi;
  final bool fromLocalDirectory;
  final String gstin;
  final String message;
  final String legalName;
  final String tradeName;
  final String pan;
  final String stateCode;
  final String stateName;
  final String entityType;
  final String address;
  final String city;
  final String pincode;
  final String status;
}

class GstLookupService {
  GstLookupService._();

  static final RegExp _gstinPattern = RegExp(
    r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$',
  );

  static const String _chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  static const Map<String, String> stateCodes = {
    '01': 'Jammu & Kashmir',
    '02': 'Himachal Pradesh',
    '03': 'Punjab',
    '04': 'Chandigarh',
    '05': 'Uttarakhand',
    '06': 'Haryana',
    '07': 'Delhi',
    '08': 'Rajasthan',
    '09': 'Uttar Pradesh',
    '10': 'Bihar',
    '11': 'Sikkim',
    '12': 'Arunachal Pradesh',
    '13': 'Nagaland',
    '14': 'Manipur',
    '15': 'Mizoram',
    '16': 'Tripura',
    '17': 'Meghalaya',
    '18': 'Assam',
    '19': 'West Bengal',
    '20': 'Jharkhand',
    '21': 'Odisha',
    '22': 'Chhattisgarh',
    '23': 'Madhya Pradesh',
    '24': 'Gujarat',
    '26': 'Dadra & Nagar Haveli and Daman & Diu',
    '27': 'Maharashtra',
    '28': 'Andhra Pradesh (Old)',
    '29': 'Karnataka',
    '30': 'Goa',
    '31': 'Lakshadweep',
    '32': 'Kerala',
    '33': 'Tamil Nadu',
    '34': 'Puducherry',
    '35': 'Andaman & Nicobar Islands',
    '36': 'Telangana',
    '37': 'Andhra Pradesh',
    '38': 'Ladakh',
    '97': 'Other Territory',
  };

  static const Map<String, String> _entityCodes = {
    'C': 'Company',
    'P': 'Proprietorship',
    'H': 'Hindu Undivided Family (HUF)',
    'F': 'Firm / LLP',
    'A': 'Association of Persons (AOP)',
    'T': 'Trust',
    'B': 'Body of Individuals (BOI)',
    'L': 'Local Authority',
    'J': 'Artificial Juridical Person',
    'G': 'Government',
  };

  static String normalize(String input) =>
      input.replaceAll(RegExp(r'\s+'), '').toUpperCase();

  /// Computes the official Indian GSTIN Mod-36 check character for the first 14 chars.
  static String? computeCheckChar(String first14) {
    if (first14.length != 14) return null;
    int sum = 0;
    for (int i = 0; i < 14; i++) {
      final codePoint = _chars.indexOf(first14[i]);
      if (codePoint < 0) return null;
      final factor = (i % 2 == 0) ? 1 : 2;
      final product = codePoint * factor;
      sum += (product ~/ 36) + (product % 36);
    }
    final checkCode = (36 - (sum % 36)) % 36;
    return _chars[checkCode];
  }

  static bool hasValidFormat(String rawGstin) {
    final g = normalize(rawGstin);
    if (!_gstinPattern.hasMatch(g)) return false;
    return stateCodes.containsKey(g.substring(0, 2));
  }

  static bool hasValidChecksum(String rawGstin) {
    final g = normalize(rawGstin);
    if (g.length != 15) return false;
    final expected = computeCheckChar(g.substring(0, 14));
    return expected != null && expected == g[14];
  }

  static String? validateGstin(String rawGstin, {bool allowEmpty = true}) {
    final g = normalize(rawGstin);
    if (g.isEmpty) return allowEmpty ? null : 'Enter a 15-character GSTIN';
    if (g.length != 15) return 'GSTIN must be exactly 15 characters (${g.length}/15)';
    final stateCode = g.substring(0, 2);
    if (!stateCodes.containsKey(stateCode)) {
      return 'Invalid state code "$stateCode"';
    }
    if (!_gstinPattern.hasMatch(g)) {
      return 'Invalid format (expected e.g. 03AABCS1429B1Z5)';
    }
    if (!hasValidChecksum(g)) {
      return 'GSTIN checksum mismatch — please verify the last digit';
    }
    return null;
  }

  static DecodedGstin? decode(String rawGstin) {
    final g = normalize(rawGstin);
    if (!hasValidFormat(g)) return null;
    final stateCode = g.substring(0, 2);
    final pan = g.substring(2, 12);
    final entityCode = pan[3];
    return DecodedGstin(
      gstin: g,
      stateCode: stateCode,
      stateName: stateCodes[stateCode] ?? 'Unknown',
      pan: pan,
      entityType: _entityCodes[entityCode] ?? 'Business Entity',
      isChecksumValid: hasValidChecksum(g),
    );
  }

  /// Sample/local GST directory so users can test GST auto-fill immediately
  /// before configuring a paid live GST API key.
  static final Map<String, Map<String, String>> _sampleDirectory = {
    '24AABCG1234A1Z6': {
      'legalName': 'Gujarat Agro Chem Pvt. Ltd.',
      'tradeName': 'Gujarat Agro Chem',
      'address': 'Plot 42, GIDC Industrial Estate, Ankleshwar',
      'city': 'Ankleshwar',
      'pincode': '393002',
    },
    '03AAACS5678B1Z7': {
      'legalName': 'Sahib Pesticides & Fertilizers',
      'tradeName': 'Sahib Agro',
      'address': 'Focal Point Phase V, Industrial Area',
      'city': 'Ludhiana',
      'pincode': '141010',
    },
    '27AAACH1111C1Z8': {
      'legalName': 'Hindustan Petroleum Specialties Ltd.',
      'tradeName': 'HPCL Specialties',
      'address': '17 Jamshedji Tata Road, Churchgate',
      'city': 'Mumbai',
      'pincode': '400020',
    },
    '06AABCR9876D1Z9': {
      'legalName': 'Sharda Cropchem North India Depot',
      'tradeName': 'Sharda Cropchem',
      'address': 'Sector 12, HSIIDC Industrial Area',
      'city': 'Karnal',
      'pincode': '132001',
    },
  };

  /// Fixes the last check character of a 14-char prefix (handy for tests & seed data).
  static String withValidCheckDigit(String first14) {
    final norm = normalize(first14);
    final c = computeCheckChar(norm);
    return c == null ? norm : '$norm$c';
  }

  /// Fetches supplier details by GSTIN:
  /// 1) Validates format & Mod-36 checksum.
  /// 2) If [apiUrlTemplate] is configured (contains `{gstin}`), queries the live HTTP API.
  /// 3) Otherwise checks the built-in sample directory and returns decoded State, PAN, and Entity Type.
  static Future<GstLookupResult> fetchByGstin(
    String rawGstin, {
    String apiUrlTemplate = '',
    String apiKey = '',
    http.Client? client,
  }) async {
    final g = normalize(rawGstin);
    final formatErr = validateGstin(g, allowEmpty: false);
    if (formatErr != null) {
      return GstLookupResult(
        success: false,
        gstin: g,
        message: formatErr,
      );
    }

    final decoded = decode(g)!;
    final trimmedUrl = apiUrlTemplate.trim();

    if (trimmedUrl.isNotEmpty) {
      try {
        final resolvedUrl = trimmedUrl.contains('{gstin}')
            ? trimmedUrl.replaceAll('{gstin}', Uri.encodeComponent(g))
            : '${trimmedUrl.endsWith('/') ? trimmedUrl : '$trimmedUrl/'}${Uri.encodeComponent(g)}';
        final headers = <String, String>{
          'Accept': 'application/json',
        };
        if (apiKey.trim().isNotEmpty) {
          headers['Authorization'] = 'Bearer ${apiKey.trim()}';
          headers['x-api-key'] = apiKey.trim();
        }
        final httpClient = client ?? http.Client();
        final response = await httpClient
            .get(Uri.parse(resolvedUrl), headers: headers)
            .timeout(const Duration(seconds: 12));
        if (client == null) httpClient.close();

        if (response.statusCode == 200) {
          final parsed = parseApiResponse(response.body, decoded);
          if (parsed != null) return parsed;
          return GstLookupResult(
            success: false,
            gstin: g,
            pan: decoded.pan,
            stateCode: decoded.stateCode,
            stateName: decoded.stateName,
            entityType: decoded.entityType,
            message:
                'GST API responded, but no supplier name was found in the JSON.',
          );
        }
        return GstLookupResult(
          success: false,
          gstin: g,
          pan: decoded.pan,
          stateCode: decoded.stateCode,
          stateName: decoded.stateName,
          entityType: decoded.entityType,
          message: 'GST API returned HTTP ${response.statusCode}. Check URL/key in Settings.',
        );
      } catch (e) {
        return GstLookupResult(
          success: false,
          gstin: g,
          pan: decoded.pan,
          stateCode: decoded.stateCode,
          stateName: decoded.stateName,
          entityType: decoded.entityType,
          message: 'Could not reach GST API: ${e.toString()}',
        );
      }
    }

    // No external API configured — check built-in sample directory first
    final sample = _findSampleMatch(g);
    if (sample != null) {
      return GstLookupResult(
        success: true,
        fromLocalDirectory: true,
        gstin: g,
        legalName: sample['legalName'] ?? '',
        tradeName: sample['tradeName'] ?? '',
        pan: decoded.pan,
        stateCode: decoded.stateCode,
        stateName: decoded.stateName,
        entityType: decoded.entityType,
        address: sample['address'] ?? '',
        city: sample['city'] ?? '',
        pincode: sample['pincode'] ?? '',
        status: 'Active',
        message:
            'Matched local GST directory & verified checksum. Configure a live GST API URL in Settings for portal lookup.',
      );
    }

    // Valid GSTIN decoded locally even without an external API key
    return GstLookupResult(
      success: true,
      gstin: g,
      pan: decoded.pan,
      stateCode: decoded.stateCode,
      stateName: decoded.stateName,
      entityType: decoded.entityType,
      message:
          'GSTIN verified! Decoded State (${decoded.stateName}), PAN (${decoded.pan}), and Entity (${decoded.entityType}). Enter business name manually or configure a GST API URL in Settings for auto-fill.',
    );
  }

  static Map<String, String>? _findSampleMatch(String g) {
    // Allow matching exact 14-char prefix + valid check digit as well
    final prefix = g.substring(0, 14);
    for (final entry in _sampleDirectory.entries) {
      if (entry.key == g || entry.key.substring(0, 14) == prefix) {
        return entry.value;
      }
    }
    return null;
  }

  /// Parses common Indian GST lookup JSON response shapes (GSTINCheck, AppyFlow,
  /// ClearTax, MastersIndia, or simple custom proxy JSON).
  static GstLookupResult? parseApiResponse(
    String rawBody,
    DecodedGstin decoded,
  ) {
    final root = jsonDecode(rawBody);
    if (root is! Map<String, dynamic>) return null;

    // Unwrap common nesting keys: data / taxpayerInfo / result
    Map<String, dynamic> obj = root;
    for (final key in const ['data', 'taxpayerInfo', 'result']) {
      final child = obj[key];
      if (child is Map<String, dynamic>) {
        obj = child;
      }
    }

    String pickStr(List<String> keys) {
      for (final k in keys) {
        final v = obj[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
      }
      return '';
    }

    final legalName = pickStr(['lgnm', 'legalName', 'legal_name', 'name']);
    final tradeName = pickStr(['tradeNam', 'tradeName', 'trade_name']);
    if (legalName.isEmpty && tradeName.isEmpty) return null;

    String address = pickStr(['address', 'adr']);
    String city = pickStr(['city', 'dst']);
    String pincode = pickStr(['pincode', 'pncd', 'pin']);
    String stateName = pickStr(['stj', 'state', 'stateName']);

    final pradr = obj['pradr'];
    if (pradr is Map<String, dynamic>) {
      if (address.isEmpty && pradr['adr'] is String) {
        address = (pradr['adr'] as String).trim();
      }
      final addr = pradr['addr'];
      if (addr is Map<String, dynamic>) {
        final parts = <String>[
          if ((addr['bno'] ?? '').toString().trim().isNotEmpty)
            addr['bno'].toString().trim(),
          if ((addr['flno'] ?? '').toString().trim().isNotEmpty)
            addr['flno'].toString().trim(),
          if ((addr['bnm'] ?? '').toString().trim().isNotEmpty)
            addr['bnm'].toString().trim(),
          if ((addr['st'] ?? '').toString().trim().isNotEmpty)
            addr['st'].toString().trim(),
          if ((addr['loc'] ?? '').toString().trim().isNotEmpty)
            addr['loc'].toString().trim(),
        ];
        if (address.isEmpty && parts.isNotEmpty) {
          address = parts.join(', ');
        }
        if (city.isEmpty && (addr['dst'] ?? '').toString().trim().isNotEmpty) {
          city = addr['dst'].toString().trim();
        }
        if (pincode.isEmpty &&
            (addr['pncd'] ?? '').toString().trim().isNotEmpty) {
          pincode = addr['pncd'].toString().trim();
        }
        if (stateName.isEmpty &&
            (addr['stcd'] ?? '').toString().trim().isNotEmpty) {
          stateName = addr['stcd'].toString().trim();
        }
      }
    }

    final status = pickStr(['sts', 'status']);

    return GstLookupResult(
      success: true,
      fromLiveApi: true,
      gstin: decoded.gstin,
      legalName: legalName.isEmpty ? tradeName : legalName,
      tradeName: tradeName,
      pan: decoded.pan,
      stateCode: decoded.stateCode,
      stateName: stateName.isEmpty ? decoded.stateName : stateName,
      entityType: decoded.entityType,
      address: address,
      city: city,
      pincode: pincode,
      status: status.isEmpty ? 'Active' : status,
      message: 'Fetched live taxpayer details from GST API.',
    );
  }
}
