import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

enum LoginStatus { success, noAccount, wrongPassword }

class LoginResult {
  final LoginStatus status;
  final String? name;
  const LoginResult(this.status, [this.name]);
}

class UserProfile {
  final String name;
  final String email;
  final String goal;
  const UserProfile(
      {required this.name, required this.email, required this.goal});
}

class UserStore {
  static const _usersKey = 'formcheck_users';
  static const _currentKey = 'formcheck_current_user';

  static Future<Map<String, dynamic>> _readUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw == null) return {};
    return Map<String, dynamic>.from(jsonDecode(raw));
  }

  static Future<bool> emailExists(String email) async {
    final users = await _readUsers();
    return users.containsKey(email.trim().toLowerCase());
  }

  static Future<void> register({
    required String name,
    required String email,
    required String password,
    required String goal,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final users = await _readUsers();
    users[email.trim().toLowerCase()] = {
      'name': name.trim(),
      'password': password,
      'goal': goal,
    };
    await prefs.setString(_usersKey, jsonEncode(users));
  }

  static Future<LoginResult> login(String email, String password) async {
    final users = await _readUsers();
    final key = email.trim().toLowerCase();
    final user = users[key];
    if (user == null) return const LoginResult(LoginStatus.noAccount);
    if (user['password'] != password) {
      return const LoginResult(LoginStatus.wrongPassword);
    }
    // remember who is logged in, so sessions are saved per user
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentKey, key);
    return LoginResult(LoginStatus.success, user['name'] as String);
  }

  static Future<String> currentEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currentKey) ?? 'guest';
  }

  /// name of the saved login, or null if nobody is logged in
  static Future<String?> savedLoginName() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_currentKey);
    if (key == null) return null;
    final users = await _readUsers();
    final user = users[key];
    return user == null ? null : user['name'] as String;
  }

  /// full details of the logged-in user, or null if nobody is logged in
  static Future<UserProfile?> currentProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_currentKey);
    if (key == null) return null;
    final users = await _readUsers();
    final user = users[key];
    if (user == null) return null;
    return UserProfile(
      name: user['name'] as String,
      email: key,
      goal: (user['goal'] as String?) ?? 'Stay active',
    );
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentKey);
  }
}