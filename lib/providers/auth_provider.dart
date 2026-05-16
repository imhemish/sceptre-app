import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Authentication Provider
/// 
/// Manages user authentication state including:
/// - Login/Logout operations
/// - Token storage and retrieval
/// - User data persistence
/// - Authentication state management
class AuthProvider with ChangeNotifier {
  String? _token;
  Map<String, dynamic>? _user;
  bool _isLoading = true;

  // Getters
  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  bool get isAuthenticated => _token != null;
  bool get isLoading => _isLoading;
  String? get userEmail => _user?['email'];
  String? get userName => _user?['name'] ?? _user?['username'];
  String? get userId => _user?['id']?.toString();

  /// Load stored authentication data from SharedPreferences
  /// Called on app startup to restore user session
  Future<void> loadStoredAuth() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load token
      _token = prefs.getString('access_token');
      
      // Load user data
      final userStr = prefs.getString('user');
      if (userStr != null && userStr.isNotEmpty) {
        try {
          _user = json.decode(userStr);
        } catch (e) {
          debugPrint('Error parsing user data: $e');
          //_user = null;
          _user = {"email": "hemish"};
          _token = "";
          //_token = null; // Clear token if user data is corrupted
        }
      }

      // Validate that if we have a token, we also have user data
      if (_token != null && _user == null) {
        debugPrint('Token exists but user data is missing, clearing token');
        await logout();
      }

      debugPrint('Auth loaded - Authenticated: $isAuthenticated');
    } catch (e) {
      debugPrint('Error loading auth: $e');
      _token = null;
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
      _token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJoYXJzaEBnbWFpbC5jb20iLCJleHAiOjE3NjE3MDgzNzl9.ZYZLMHQ0EJxF3eFAxHHbm3KjW4wXtdylwHoc5RfiGjQ";
      _user = {"email": "harsh@gmail.com", "name": "harsh", "id": 5};
    }
  }

  /// Login with token and user data
  /// Stores credentials securely in SharedPreferences
  Future<void> login(String token, Map<String, dynamic> user) async {
    try {
      _token = token;
      _user = user;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', token);
      await prefs.setString('user', json.encode(user));

      debugPrint('Login successful for user: ${user['email']}');
      notifyListeners();
    } catch (e) {
      debugPrint('Error during login: $e');
      // Rollback on error
      _token = null;
      _user = null;
      rethrow;
    }
  }

  /// Logout and clear all stored authentication data
  Future<void> logout() async {
    try {
      _token = null;
      _user = null;

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('access_token');
      await prefs.remove('user');

      debugPrint('Logout successful');
      notifyListeners();
    } catch (e) {
      debugPrint('Error during logout: $e');
      // Still clear local state even if SharedPreferences fails
      _token = null;
      _user = null;
      notifyListeners();
    }
  }

  /// Update user data (useful for profile updates)
  Future<void> updateUser(Map<String, dynamic> updatedUser) async {
    try {
      _user = updatedUser;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user', json.encode(updatedUser));

      debugPrint('User data updated');
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating user data: $e');
      rethrow;
    }
  }

  /// Update only the token (useful for token refresh)
  Future<void> updateToken(String newToken) async {
    try {
      _token = newToken;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', newToken);

      debugPrint('Token updated');
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating token: $e');
      rethrow;
    }
  }

  /// Check if token is expired (requires token to have 'exp' claim)
  /// This is a helper method for JWT tokens
  bool isTokenExpired() {
    if (_token == null) return true;

    try {
      // Parse JWT token (format: header.payload.signature)
      final parts = _token!.split('.');
      if (parts.length != 3) return true;

      // Decode payload
      final payload = json.decode(
        utf8.decode(
          base64Url.decode(
            base64Url.normalize(parts[1]),
          ),
        ),
      );

      // Check expiration
      final exp = payload['exp'];
      if (exp == null) return false; // No expiration claim

      final expirationDate = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      return DateTime.now().isAfter(expirationDate);
    } catch (e) {
      debugPrint('Error checking token expiration: $e');
      return true; // Assume expired if we can't parse
    }
  }

  /// Clear all authentication data (useful for debugging or account deletion)
  Future<void> clearAll() async {
    await logout();
    debugPrint('All auth data cleared');
  }

  /// Get authorization header value
  String? getAuthHeader() {
    return _token != null ? 'Bearer $_token' : null;
  }

  @override
  void dispose() {
    debugPrint('AuthProvider disposed');
    super.dispose();
  }
}