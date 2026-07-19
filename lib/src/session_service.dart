import 'package:shared_preferences/shared_preferences.dart';

import 'database.dart';

class SessionService {
  static const _userIdKey = 'session_user_id';
  static const _nameKey = 'session_user_name';
  static const _usernameKey = 'session_username';

  static Future<void> save(AppUser user) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_userIdKey, user.id);
    await preferences.setString(_nameKey, user.name);
    await preferences.setString(_usernameKey, user.username);
  }

  static Future<AppUser?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final id = preferences.getInt(_userIdKey);
    final name = preferences.getString(_nameKey);
    final username = preferences.getString(_usernameKey);
    if (id == null || name == null || username == null) return null;
    return AppUser(id: id, name: name, username: username);
  }

  static Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_userIdKey);
    await preferences.remove(_nameKey);
    await preferences.remove(_usernameKey);
  }
}
