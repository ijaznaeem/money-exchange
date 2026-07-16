import 'package:flutter/services.dart';
import 'database.dart';

class BackupService {
  BackupService._();
  static const _channel = MethodChannel(
    'com.akmalexchange.akmal_money_transfer/backup',
  );

  static Future<bool> restoreIfNeeded() async =>
      await _invokeBool('restoreIfNeeded');

  static Future<void> scheduleDaily() async {
    await _invokeBool('scheduleDaily');
  }

  static Future<String> createBackup() async {
    await AppDatabase.instance.checkpointAndClose();
    try {
      return await _channel.invokeMethod<String>('createBackup') ?? '';
    } finally {
      await AppDatabase.instance.database;
    }
  }

  static Future<Map<String, Object?>> latestBackup() async {
    final value = await _channel.invokeMapMethod<String, Object?>(
      'latestBackup',
    );
    return value ?? {'exists': false};
  }

  static Future<bool> restoreLatest() async {
    await AppDatabase.instance.checkpointAndClose();
    try {
      return await _channel.invokeMethod<bool>('restoreLatest') ?? false;
    } finally {
      await AppDatabase.instance.database;
    }
  }

  static Future<void> setLocalSchedule(int hours) async {
    await _channel.invokeMethod<bool>('scheduleLocal', {'hours': hours});
  }

  static Future<int> localSchedule() async =>
      await _channel.invokeMethod<int>('localSchedule') ?? 24;

  static Future<void> requestCloudBackup() async {
    await _channel.invokeMethod<bool>('requestCloudBackup');
  }

  static Future<bool> needsStorageAccess() async =>
      _invokeBool('needsStorageAccess');

  static Future<void> requestStorageAccess() async {
    await _invokeBool('requestStorageAccess');
  }

  static Future<bool> _invokeBool(String method) async {
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}
