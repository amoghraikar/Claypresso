import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

class ApiResponse<T> {
  final bool success;
  final T? data;
  final String? error;
  final int statusCode;

  ApiResponse({
    required this.success,
    this.data,
    this.error,
    required this.statusCode,
  });
}

class ApiService {
  static const _keyBaseUrl = 'claypresso_base_url';
  static const _keyToken = 'claypresso_admin_token';
  static const _keyUser = 'claypresso_admin_user';

  /// Live production storefront & backend API URL.
  static const String defaultBaseUrl = 'https://claypressoblr.vercel.app';

  String baseUrl = defaultBaseUrl;
  String? token;
  Map<String, dynamic>? currentUser;

  static const _secureStorage = FlutterSecureStorage();
  static final ApiService instance = ApiService._();
  ApiService._();

  // Persistent HTTP keep-alive client eliminates repeated TCP/TLS handshakes
  // on every click (saves ~400-900ms per tap on mobile networks).
  final http.Client _client = http.Client();

  // Short-lived in-memory cache for static category metadata.
  List<dynamic>? _cachedCategories;
  DateTime? _categoriesCachedAt;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_keyBaseUrl) ?? defaultBaseUrl;

    // Read JWT from encrypted Keystore/Keychain; migrate legacy plaintext key if present
    try {
      token = await _secureStorage.read(key: _keyToken);
      if (token == null || token!.isEmpty) {
        final legacyToken = prefs.getString(_keyToken);
        if (legacyToken != null && legacyToken.isNotEmpty) {
          token = legacyToken;
          await _secureStorage.write(key: _keyToken, value: legacyToken);
          await prefs.remove(_keyToken);
        }
      }
    } catch (_) {
      token = prefs.getString(_keyToken);
    }

    final userRaw = prefs.getString(_keyUser);
    if (userRaw != null && userRaw.isNotEmpty) {
      try {
        currentUser = jsonDecode(userRaw) as Map<String, dynamic>;
      } catch (_) {
        currentUser = null;
      }
    }
  }

  Future<void> setBaseUrl(String newUrl) async {
    final cleaned = newUrl.trim().replaceAll(RegExp(r'/+$'), '');
    baseUrl = cleaned.isEmpty ? defaultBaseUrl : cleaned;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseUrl, baseUrl);
  }

  Future<void> saveSession(String newToken, Map<String, dynamic> user) async {
    token = newToken;
    currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUser, jsonEncode(user));
    await prefs.remove(_keyToken);
    try {
      await _secureStorage.write(key: _keyToken, value: newToken);
    } catch (_) {
      await prefs.setString(_keyToken, newToken);
    }
  }

  Future<void> clearSession() async {
    token = null;
    currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUser);
    try {
      await _secureStorage.delete(key: _keyToken);
    } catch (_) {}
  }

  Map<String, String> _headers() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<ApiResponse<dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    try {
      var uri = Uri.parse('$baseUrl$path');
      if (query != null && query.isNotEmpty) {
        uri = uri.replace(queryParameters: query);
      }

      http.Response res;
      switch (method) {
        case 'POST':
          res = await _client
              .post(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 15));
          break;
        case 'PATCH':
          res = await _client
              .patch(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 15));
          break;
        case 'PUT':
          res = await _client
              .put(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 15));
          break;
        case 'DELETE':
          res = await _client
              .delete(uri, headers: _headers())
              .timeout(const Duration(seconds: 15));
          break;
        default:
          res = await _client
              .get(uri, headers: _headers())
              .timeout(const Duration(seconds: 15));
      }

      Map<String, dynamic> decoded = {};
      if (res.body.isNotEmpty) {
        try {
          decoded = jsonDecode(res.body) as Map<String, dynamic>;
        } catch (_) {
          return ApiResponse(
            success: false,
            error: 'Unexpected response from server (${res.statusCode}).',
            statusCode: res.statusCode,
          );
        }
      }

      if (res.statusCode >= 200 && res.statusCode < 300 && decoded['success'] != false) {
        return ApiResponse(
          success: true,
          data: decoded.containsKey('data') ? decoded['data'] : decoded,
          statusCode: res.statusCode,
        );
      }

      return ApiResponse(
        success: false,
        error: decoded['error']?.toString() ?? 'Request failed (${res.statusCode}).',
        statusCode: res.statusCode,
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        error: 'Cannot reach store server at $baseUrl. Check Wi-Fi or Server URL.',
        statusCode: 0,
      );
    }
  }

  // ── AUTH & SETUP ──────────────────────────────────────────────────────────
  Future<ApiResponse<dynamic>> getSetupStatus() => _request('GET', '/api/admin/setup');

  Future<ApiResponse<dynamic>> getGoogleAuthStatus() =>
      _request('GET', '/api/auth/google/status');

  Future<ApiResponse<dynamic>> googleSignInAdmin(String idToken) async {
    final res = await _request('POST', '/api/auth/google/mobile', body: {
      'idToken': idToken,
    });
    if (res.success && res.data is Map<String, dynamic>) {
      final data = res.data as Map<String, dynamic>;
      final user = data['user'] as Map<String, dynamic>?;
      final jwt = data['token']?.toString();
      if (user == null || user['role'] != 'ADMIN') {
        return ApiResponse(
          success: false,
          error: 'This Google account does not have owner access.',
          statusCode: 403,
        );
      }
      if (jwt != null) {
        await saveSession(jwt, user);
      }
    }
    return res;
  }

  Future<ApiResponse<dynamic>> login(String email, String password) async {
    final res = await _request('POST', '/api/auth/login', body: {
      'email': email.trim().toLowerCase(),
      'password': password,
      'remember': true,
    });
    if (res.success && res.data is Map<String, dynamic>) {
      final data = res.data as Map<String, dynamic>;
      final user = data['user'] as Map<String, dynamic>?;
      final jwt = data['token']?.toString();
      if (user == null || user['role'] != 'ADMIN') {
        return ApiResponse(
          success: false,
          error: 'This app is strictly for Studio Owner accounts only.',
          statusCode: 403,
        );
      }
      if (jwt != null) {
        await saveSession(jwt, user);
      }
    }
    return res;
  }

  Future<ApiResponse<dynamic>> ownerSignUp({
    required String name,
    required String email,
    String? phone,
    required String password,
    String? inviteCode,
  }) async {
    final res = await _request('POST', '/api/admin/setup', body: {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone?.trim() ?? '',
      'password': password,
      'inviteCode': inviteCode?.trim() ?? '',
    });
    if (res.success && res.data is Map<String, dynamic>) {
      final data = res.data as Map<String, dynamic>;
      final user = data['user'] as Map<String, dynamic>?;
      final jwt = data['token']?.toString();
      if (user != null && jwt != null) {
        await saveSession(jwt, user);
      }
    }
    return res;
  }

  Future<void> logout() async {
    await _request('POST', '/api/auth/logout');
    await clearSession();
  }

  Future<ApiResponse<dynamic>> getMe() => _request('GET', '/api/auth/me');

  // ── DASHBOARD & ANALYTICS ─────────────────────────────────────────────────
  Future<ApiResponse<dynamic>> getDashboard() => _request('GET', '/api/admin/dashboard');

  // ── ORDERS ────────────────────────────────────────────────────────────────
  Future<ApiResponse<dynamic>> getOrders({String? status}) {
    final query = (status != null && status.isNotEmpty && status != 'ALL')
        ? {'status': status}
        : null;
    return _request('GET', '/api/admin/orders', query: query);
  }

  Future<ApiResponse<dynamic>> getOrderDetail(String id) =>
      _request('GET', '/api/admin/orders/$id');

  Future<ApiResponse<dynamic>> updateOrder(
    String id, {
    String? orderStatus,
    String? paymentStatus,
    String? courier,
    String? trackingNumber,
  }) =>
      _request('PATCH', '/api/admin/orders/$id', body: {
        if (orderStatus != null && orderStatus.isNotEmpty) 'orderStatus': orderStatus,
        if (paymentStatus != null && paymentStatus.isNotEmpty) 'paymentStatus': paymentStatus,
        if (courier != null && courier.isNotEmpty) 'courier': courier,
        if (trackingNumber != null && trackingNumber.isNotEmpty) 'trackingNumber': trackingNumber,
      });

  // ── PRODUCTS & INVENTORY ──────────────────────────────────────────────────
  Future<ApiResponse<dynamic>> getCategories({bool forceRefresh = false}) async {
    final cached = _cachedCategories;
    final cachedAt = _categoriesCachedAt;
    if (!forceRefresh &&
        cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < const Duration(minutes: 5)) {
      return ApiResponse(success: true, data: cached, statusCode: 200);
    }
    final res = await _request('GET', '/api/categories');
    if (res.success && res.data is List) {
      _cachedCategories = res.data as List<dynamic>;
      _categoriesCachedAt = DateTime.now();
    }
    return res;
  }

  Future<ApiResponse<dynamic>> getProducts({String? search, String? category}) =>
      _request('GET', '/api/admin/products', query: {
        'limit': '100',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (category != null && category.trim().isNotEmpty && category != 'all')
          'category': category.trim(),
      });

  Future<ApiResponse<dynamic>> getProductDetail(String id) =>
      _request('GET', '/api/admin/products/$id');

  /// Uploads a real camera or gallery photo file to POST /api/upload (folder=products)
  /// with explicit image/* Content-Type so backend magic-byte & MIME validation succeeds.
  Future<ApiResponse<String>> uploadProductImage(String filePath) async {
    try {
      final uri = Uri.parse('$baseUrl/api/upload');
      final request = http.MultipartRequest('POST', uri);
      if (token != null && token!.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields['folder'] = 'products';

      final ext = p.extension(filePath).toLowerCase();
      MediaType contentType;
      switch (ext) {
        case '.png':
          contentType = MediaType('image', 'png');
          break;
        case '.webp':
          contentType = MediaType('image', 'webp');
          break;
        case '.gif':
          contentType = MediaType('image', 'gif');
          break;
        default:
          contentType = MediaType('image', 'jpeg');
          break;
      }

      final safeFilename =
          (ext == '.jpg' || ext == '.jpeg' || ext == '.png' || ext == '.webp' || ext == '.gif')
              ? p.basename(filePath)
              : 'photo.jpg';

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          filePath,
          filename: safeFilename,
          contentType: contentType,
        ),
      );

      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final body = await streamed.stream.bytesToString();
      final decoded = jsonDecode(body) as Map<String, dynamic>;

      if (streamed.statusCode >= 200 &&
          streamed.statusCode < 300 &&
          decoded['success'] == true) {
        final data = decoded['data'] as Map<String, dynamic>?;
        final url = data?['url']?.toString() ?? '';
        if (url.isNotEmpty) {
          return ApiResponse(success: true, data: url, statusCode: streamed.statusCode);
        }
      }

      return ApiResponse(
        success: false,
        error: decoded['error']?.toString() ?? 'Photo upload failed (${streamed.statusCode}).',
        statusCode: streamed.statusCode,
      );
    } catch (_) {
      return ApiResponse(
        success: false,
        error: 'Could not upload photo to $baseUrl. Check your connection and try again.',
        statusCode: 0,
      );
    }
  }

  Future<ApiResponse<dynamic>> createProduct(Map<String, dynamic> payload) =>
      _request('POST', '/api/admin/products', body: payload);

  Future<ApiResponse<dynamic>> updateProduct(String id, Map<String, dynamic> payload) =>
      _request('PUT', '/api/admin/products/$id', body: payload);

  Future<ApiResponse<dynamic>> deleteProduct(String id) =>
      _request('DELETE', '/api/admin/products/$id');

  Future<ApiResponse<dynamic>> adjustStock(String productId, int newStock, {String reason = 'Mobile app update'}) =>
      _request('POST', '/api/admin/inventory/adjust', body: {
        'productId': productId,
        'newStock': newStock,
        'reason': reason,
      });

  // ── CUSTOM ORDERS ─────────────────────────────────────────────────────────
  Future<ApiResponse<dynamic>> getCustomOrders({String? status}) =>
      _request('GET', '/api/admin/custom-orders', query: {
        if (status != null && status.isNotEmpty && status != 'all') 'status': status,
      });

  Future<ApiResponse<dynamic>> sendCustomQuote(
    String customOrderId, {
    required double price,
    required int productionDays,
    String? notes,
  }) =>
      _request('POST', '/api/admin/custom-orders/$customOrderId/quote', body: {
        'price': price,
        'productionDays': productionDays,
        'notes': notes ?? '',
      });

  // ── DISCOUNTS, REVIEWS, CUSTOMERS ─────────────────────────────────────────
  Future<ApiResponse<dynamic>> getDiscounts() => _request('GET', '/api/admin/discounts');

  Future<ApiResponse<dynamic>> createDiscount(Map<String, dynamic> payload) =>
      _request('POST', '/api/admin/discounts', body: payload);

  Future<ApiResponse<dynamic>> getReviews({String? status}) =>
      _request('GET', '/api/admin/reviews', query: {
        if (status != null && status != 'all') 'status': status,
      });

  Future<ApiResponse<dynamic>> moderateReview(String id, String status) =>
      _request('PATCH', '/api/admin/reviews/$id', body: {'status': status});

  Future<ApiResponse<dynamic>> getCustomers({String? search}) =>
      _request('GET', '/api/admin/customers', query: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      });

  // ── SETTINGS, OWNER ACCOUNT, TEAM ─────────────────────────────────────────
  Future<ApiResponse<dynamic>> getSettings() => _request('GET', '/api/admin/settings');

  Future<ApiResponse<dynamic>> saveSettings(Map<String, dynamic> payload) =>
      _request('POST', '/api/admin/settings', body: payload);

  Future<ApiResponse<dynamic>> getOwnerAccount() => _request('GET', '/api/admin/account');

  Future<ApiResponse<dynamic>> updateOwnerAccount(Map<String, dynamic> payload) async {
    final res = await _request('PATCH', '/api/admin/account', body: payload);
    if (res.success && res.data is Map<String, dynamic>) {
      final user = (res.data as Map<String, dynamic>)['user'] as Map<String, dynamic>?;
      if (user != null && token != null) {
        await saveSession(token!, user);
      }
    }
    return res;
  }

  Future<ApiResponse<dynamic>> getTeam() => _request('GET', '/api/admin/team');

  Future<ApiResponse<dynamic>> addTeamMember(Map<String, dynamic> payload) =>
      _request('POST', '/api/admin/team', body: payload);

  Future<ApiResponse<dynamic>> removeTeamMember(String id) =>
      _request('DELETE', '/api/admin/team/$id');
}
