import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static const String _keyToken = 'auth_token';
  static const String _keyUser = 'user_data';
  static const String _keyBranchId = 'selected_branch_id';

  final SharedPreferences _prefs;

  LocalStorage(this._prefs);

  static Future<LocalStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalStorage(prefs);
  }

  // Token
  String? getToken() {
    return _prefs.getString(_keyToken);
  }

  Future<bool> setToken(String token) {
    return _prefs.setString(_keyToken, token);
  }

  // User
  Map<String, dynamic>? getUser() {
    final jsonStr = _prefs.getString(_keyUser);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      return jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<bool> setUser(Map<String, dynamic> user) {
    return _prefs.setString(_keyUser, jsonEncode(user));
  }

  // Branch
  String? getSelectedBranchId() {
    return _prefs.getString(_keyBranchId);
  }

  Future<bool> setSelectedBranchId(String? branchId) {
    if (branchId == null || branchId.isEmpty || branchId == 'all') {
      return _prefs.remove(_keyBranchId);
    }
    return _prefs.setString(_keyBranchId, branchId);
  }

  // Clear on logout
  Future<bool> clearSession() async {
    await _prefs.remove(_keyToken);
    await _prefs.remove(_keyUser);
    return true;
  }
}
