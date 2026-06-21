import 'package:dio/dio.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/token_storage.dart';

class AuthRepository {
  final Dio _dio = ApiClient().dio;
  final TokenStorage _tokenStorage = TokenStorage();

  // Lưu hồ sơ người dùng vào Hive để hiển thị ở trang cá nhân.
  void _saveProfile(Map data) {
    final box = Hive.box('settings');
    if (data['name'] != null) box.put('userName', data['name']);
    if (data['username'] != null) box.put('userUsername', data['username']);
  }

  Future<String> register(String name, String username, String password,
      {String timezone = 'Asia/Ho_Chi_Minh'}) async {
    final resp = await _dio.post(ApiEndpoints.register, data: {
      'name': name,
      'username': username,
      'password': password,
      'timezone': timezone,
    });
    final token = resp.data['accessToken'] as String;
    await _tokenStorage.saveToken(token);
    _saveProfile(resp.data as Map);
    return token;
  }

  Future<String> login(String username, String password) async {
    final resp = await _dio.post(ApiEndpoints.login, data: {
      'username': username,
      'password': password,
    });
    final token = resp.data['accessToken'] as String;
    await _tokenStorage.saveToken(token);
    _saveProfile(resp.data as Map);
    return token;
  }

  /// Học thử không cần đăng ký — tạo tài khoản khách tạm thời để mọi luồng
  /// (khóa học, ôn tập, đồng bộ) hoạt động bình thường. Nhắc lưu tài khoản sau.
  Future<String> guestLogin() async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final token = await register('Khách', 'guest_$id', 'guest_$id');
    await Hive.box('settings').put('isGuest', true);
    return token;
  }

  bool get isGuest =>
      Hive.box('settings').get('isGuest', defaultValue: false) as bool;

  /// Lấy hồ sơ user hiện tại từ server (dùng khi đã đăng nhập sẵn từ trước).
  Future<void> fetchMe() async {
    try {
      final resp = await _dio.get(ApiEndpoints.me);
      _saveProfile(resp.data as Map);
    } catch (_) {
      // Offline / lỗi mạng → giữ giá trị đã lưu, bỏ qua.
    }
  }

  Future<bool> isLoggedIn() => _tokenStorage.hasToken();

  Future<void> logout() async {
    await _tokenStorage.deleteToken();
    final box = Hive.box('settings');
    await box.delete('userName');
    await box.delete('userUsername');
    await box.delete('isGuest');
  }
}
