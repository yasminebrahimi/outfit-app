import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'config.dart';

/// Thrown by Api calls. [code] is the API's "detail", e.g. "plan_limit_items".
class ApiError implements Exception {
  ApiError(this.status, this.code);
  final int? status;
  final String code;

  bool get isPlanLimit => status == 402;

  @override
  String toString() => friendlyError(code);
}

/// Turns API error codes into text for the user.
String friendlyError(String code) {
  switch (code) {
    case 'ml_endpoint_error':
      return 'The photo service is waking up. Try again in a minute.';
    case 'no_item_found':
      return "We couldn't find a clothing item in this photo. Try another one.";
    case 'image_too_large':
      return 'This photo is too large. Try another one.';
    case 'wrong_email_or_password':
      return 'Wrong email or password.';
    case 'email_taken':
      return 'This email already has an account. Log in instead.';
    case 'invalid_link':
    case 'link_not_found':
      return "That doesn't look like a shop link. Copy the link of the product page.";
    case 'link_unreadable':
    case 'link_no_image':
    case 'link_too_large':
      return "We couldn't read this shop's page. Try a screenshot of the product instead.";
    case 'cannot_wear_in_future':
      return "You can only mark days up to today as worn.";
    case 'already_planned':
      return 'This outfit is already on that day.';
    case 'category_missing':
      return 'Choose a category for this item first.';
    case 'network':
      return "Can't reach the server. Check your connection.";
    default:
      if (code.startsWith('plan_limit') || code.startsWith('free_')) {
        return "You've reached the free limit.";
      }
      return 'Something went wrong. Please try again.';
  }
}

/// Keeps the login token. Listen to it to react to log in / log out.
class AuthState extends ValueNotifier<String?> {
  AuthState() : super(null);
  final _store = const FlutterSecureStorage();
  static const _key = 'access_token';
  bool loaded = false;

  bool get loggedIn => value != null;

  Future<void> load() async {
    value = await _store.read(key: _key);
    loaded = true;
    notifyListeners();
  }

  Future<void> setToken(String token) async {
    await _store.write(key: _key, value: token);
    value = token;
  }

  Future<void> logout() async {
    await _store.delete(key: _key);
    value = null;
  }
}

final authProvider = Provider<AuthState>((ref) => AuthState());

class Api {
  Api(this.auth)
      : _dio = Dio(BaseOptions(
          baseUrl: apiUrl,
          connectTimeout: const Duration(seconds: 15),
          // background removal + studio look can take a while
          receiveTimeout: const Duration(seconds: 120),
        )) {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final token = auth.value;
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    }));
  }

  final AuthState auth;
  final Dio _dio;

  Future<T> _call<T>(Future<Response> Function() send) async {
    try {
      final r = await send();
      return r.data as T;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401) await auth.logout();
      final data = e.response?.data;
      final detail = data is Map && data['detail'] is String ? data['detail'] as String : null;
      throw ApiError(status, detail ?? (e.response == null ? 'network' : 'unknown'));
    }
  }

  // ---- auth ----
  Future<void> signup(String email, String password) async {
    final data = await _call<Map>(
        () => _dio.post('/auth/signup', data: {'email': email, 'password': password}));
    await auth.setToken(data['access_token'] as String);
  }

  Future<void> login(String email, String password) async {
    final data = await _call<Map>(
        () => _dio.post('/auth/login', data: {'email': email, 'password': password}));
    await auth.setToken(data['access_token'] as String);
  }

  Future<Map<String, dynamic>> me() async =>
      Map<String, dynamic>.from(await _call<Map>(() => _dio.get('/auth/me')));

  /// Deletes her account and everything in it.
  Future<void> deleteAccount() async {
    await _call(() => _dio.delete('/auth/me'));
    await auth.logout();
  }

  Future<Map<String, dynamic>> stats() async =>
      Map<String, dynamic>.from(await _call<Map>(() => _dio.get('/stats')));

  // ---- items ----
  /// Upload a photo: returns draft_id, own_photo_url and shop matches.
  Future<Map<String, dynamic>> matchItem(String path) async {
    final form = FormData.fromMap({'photo': await MultipartFile.fromFile(path, filename: 'photo.jpg')});
    return Map<String, dynamic>.from(await _call<Map>(() => _dio.post('/items/match', data: form)));
  }

  /// Download the chosen product photo on the phone and send it with the details.
  Future<Map<String, dynamic>> itemFromProduct(Map<String, dynamic> product) async {
    final bytes = await _downloadPhoto(product['image_url'] as String);
    final form = FormData.fromMap({
      'photo': MultipartFile.fromBytes(bytes, filename: 'product.jpg'),
      'product_url': product['product_url'],
      if (product['name'] != null) 'name': product['name'],
      if (product['brand'] != null) 'brand': product['brand'],
      if (product['price'] != null) 'price': product['price'].toString(),
      if (product['currency'] != null) 'currency': product['currency'],
    });
    return Map<String, dynamic>.from(await _call<Map>(() => _dio.post('/items/from-product', data: form)));
  }

  Future<Map<String, dynamic>> confirmItem({
    required String draftId,
    required String category,
    Map<String, dynamic>? match,
    Map<String, dynamic>? product, // from a shop link: keep its name, brand, price, link
  }) async {
    final body = <String, dynamic>{'draft_id': draftId, 'category': category};
    if (product != null) {
      body.addAll({
        'name': product['name'],
        'brand': product['brand'],
        'price': product['price'],
        'currency': product['currency'],
        'product_url': product['product_url'],
      });
    }
    if (match != null) {
      body.addAll({
        'use_match': true,
        'product_url': match['product_url'],
        'shop_image_url': match['image_url'],
        'name': match['title'],
        'brand': match['shop'],
        'price': match['price'],
        'currency': match['currency'],
      });
    }
    return Map<String, dynamic>.from(await _call<Map>(() => _dio.post('/items/confirm', data: body)));
  }

  Future<List<Map<String, dynamic>>> items() async {
    final list = await _call<List>(() => _dio.get('/items'));
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> deleteItem(String id) => _call(() => _dio.delete('/items/$id'));

  /// Download a product photo on the phone (the shop sees a normal visitor).
  Future<List<int>> _downloadPhoto(String url) async {
    try {
      final img = await Dio().get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes, receiveTimeout: const Duration(seconds: 30)),
      );
      final bytes = img.data ?? [];
      if (bytes.isEmpty) throw ApiError(null, 'link_no_image');
      return bytes;
    } on DioException {
      throw ApiError(null, 'link_no_image');
    }
  }

  // ---- wishlist ----
  Future<List<Map<String, dynamic>>> wishlist() async {
    final list = await _call<List>(() => _dio.get('/wishlist'));
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// [product] = what she picked on the shop page (image_url, name, brand, price, currency, product_url).
  Future<void> addWish(Map<String, dynamic> product, String category) async {
    final bytes = await _downloadPhoto(product['image_url'] as String);
    final form = FormData.fromMap({
      'photo': MultipartFile.fromBytes(bytes, filename: 'product.jpg'),
      'product_url': product['product_url'],
      'category': category,
      'image_url': product['image_url'],
      if (product['name'] != null) 'name': product['name'],
      if (product['brand'] != null) 'shop': product['brand'],
      if (product['price'] != null) 'price': product['price'].toString(),
      if (product['currency'] != null) 'currency': product['currency'],
    });
    await _call(() => _dio.post('/wishlist', data: form));
  }

  /// Which of her items go with a wish: count, outfits_unlocked, items (Premium), locked.
  Future<Map<String, dynamic>> goesWith(String wishId) async =>
      Map<String, dynamic>.from(await _call<Map>(() => _dio.get('/wishlist/$wishId/goes-with')));

  Future<void> deleteWish(String id) => _call(() => _dio.delete('/wishlist/$id'));

  /// She bought it: moves to the wardrobe (studio look if she has credits).
  Future<void> boughtWish(String id) => _call(() => _dio.post('/wishlist/$id/bought'));

  // ---- today ----
  /// Today's suggestion. shuffle 0 = the day's pick; 1, 2, … = another one (Premium).
  Future<Map<String, dynamic>> today({int shuffle = 0, double? temp, bool rain = false}) async =>
      Map<String, dynamic>.from(await _call<Map>(() => _dio.get('/today', queryParameters: {
            'shuffle': shuffle,
            if (temp != null) 'temp': temp.round(),
            'rain': rain,
          })));

  /// "I'm wearing this": saves it as an outfit and marks it worn today.
  Future<void> wearToday(List<String> itemIds) =>
      _call(() => _dio.post('/today/wear', data: {'item_ids': itemIds}));

  // ---- calendar ----
  /// Entries for one month, e.g. "2026-12". Each has id, date, status (planned | worn), outfit.
  Future<List<Map<String, dynamic>>> calendarMonth(String month) async {
    final list = await _call<List>(() => _dio.get('/calendar', queryParameters: {'month': month}));
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> addCalendarEntry({required String date, required String outfitId, String status = 'planned'}) =>
      _call(() => _dio.post('/calendar', data: {'date': date, 'outfit_id': outfitId, 'status': status}));

  Future<void> setCalendarStatus(String entryId, String status) =>
      _call(() => _dio.patch('/calendar/$entryId', data: {'status': status}));

  Future<void> deleteCalendarEntry(String entryId) => _call(() => _dio.delete('/calendar/$entryId'));

  // ---- outfits ----
  Future<List<Map<String, dynamic>>> outfits() async {
    final list = await _call<List>(() => _dio.get('/outfits'));
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> outfit(String id) async =>
      Map<String, dynamic>.from(await _call<Map>(() => _dio.get('/outfits/$id')));

  /// [canvas] = layout pieces for Canvas mode; leave null for Pick mode.
  Future<Map<String, dynamic>> createOutfit({
    String? name,
    required List<String> itemIds,
    List<Map<String, dynamic>>? canvas,
  }) async =>
      Map<String, dynamic>.from(await _call<Map>(() => _dio.post('/outfits', data: {
            'name': name,
            'item_ids': itemIds,
            if (canvas != null) 'canvas': canvas,
          })));

  Future<void> deleteOutfit(String id) => _call(() => _dio.delete('/outfits/$id'));

  Future<Map<String, dynamic>> item(String id) async =>
      Map<String, dynamic>.from(await _call<Map>(() => _dio.get('/items/$id')));

  Future<Map<String, dynamic>> updateItem(String id, Map<String, dynamic> changes) async =>
      Map<String, dynamic>.from(await _call<Map>(() => _dio.patch('/items/$id', data: changes)));

}

final apiProvider = Provider<Api>((ref) => Api(ref.watch(authProvider)));

/// The wardrobe. Call ref.invalidate(itemsProvider) after adding or deleting.
final itemsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(apiProvider).items(),
);

/// One item with its details (cost per wear included).
final itemProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
  (ref, id) => ref.watch(apiProvider).item(id),
);

/// Saved outfits. Call ref.invalidate(outfitsProvider) after saving or deleting.
final outfitsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(apiProvider).outfits(),
);

/// Wishlist. Call ref.invalidate(wishlistProvider) after changes.
final wishlistProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(apiProvider).wishlist(),
);

/// One month of the calendar, keyed by "YYYY-MM".
final calendarProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
  (ref, month) => ref.watch(apiProvider).calendarMonth(month),
);

/// What the user is adding: a photo from the phone, or a product picked on a shop's page.
class AddSource {
  const AddSource.photo(String path) : photoPath = path, product = null;

  /// Picked in the shop browser: image_url, name, brand, price, currency, product_url.
  const AddSource.product(Map<String, dynamic> this.product) : photoPath = null;

  final String? photoPath;
  final Map<String, dynamic>? product;
}

/// Something picked before the user had an account. Uploaded right after sign up.
class PendingAdd extends Notifier<AddSource?> {
  @override
  AddSource? build() => null;
  void set(AddSource? source) => state = source;
}

final pendingAddProvider = NotifierProvider<PendingAdd, AddSource?>(PendingAdd.new);
