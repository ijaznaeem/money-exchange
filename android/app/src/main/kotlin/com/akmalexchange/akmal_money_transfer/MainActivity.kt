package com.akmalexchange.akmal_money_transfer

import android.os.Bundle
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import android.app.backup.BackupManager
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit

class MainActivity : FlutterActivity() {
    private val channelName = "com.akmalexchange.akmal_money_transfer/backup"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "createBackup" -> result.success(BackupStorage.createBackup(applicationContext))
                    "restoreIfNeeded" -> result.success(BackupStorage.restoreIfNeeded(applicationContext))
                    "restoreLatest" -> result.success(BackupStorage.restoreLatest(applicationContext))
                    "latestBackup" -> result.success(BackupStorage.latestBackupInfo(applicationContext))
                    "needsStorageAccess" -> result.success(
                        Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && !Environment.isExternalStorageManager()
                    )
                    "requestStorageAccess" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                            startActivity(Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION).apply {
                                data = Uri.parse("package:$packageName")
                            })
                        }
                        result.success(true)
                    }
                    "scheduleDaily" -> {
                        val preferences = getSharedPreferences("backup_settings", MODE_PRIVATE)
                        if (!preferences.contains("local_interval_hours")) {
                            val request = PeriodicWorkRequestBuilder<DatabaseBackupWorker>(24, TimeUnit.HOURS).build()
                            WorkManager.getInstance(applicationContext).enqueueUniquePeriodicWork(
                                "akmal_daily_database_backup",
                                ExistingPeriodicWorkPolicy.UPDATE,
                                request
                            )
                            preferences.edit().putInt("local_interval_hours", 24).apply()
                        }
                        result.success(true)
                    }
                    "scheduleLocal" -> {
                        val hours = call.argument<Int>("hours") ?: 24
                        if (hours <= 0) {
                            WorkManager.getInstance(applicationContext).cancelUniqueWork("akmal_daily_database_backup")
                        } else {
                            val request = PeriodicWorkRequestBuilder<DatabaseBackupWorker>(hours.toLong(), TimeUnit.HOURS).build()
                            WorkManager.getInstance(applicationContext).enqueueUniquePeriodicWork(
                                "akmal_daily_database_backup",
                                ExistingPeriodicWorkPolicy.UPDATE,
                                request
                            )
                        }
                        getSharedPreferences("backup_settings", MODE_PRIVATE).edit().putInt("local_interval_hours", hours).apply()
                        result.success(true)
                    }
                    "localSchedule" -> result.success(
                        getSharedPreferences("backup_settings", MODE_PRIVATE).getInt("local_interval_hours", 24)
                    )
                    "requestCloudBackup" -> {
                        BackupManager(applicationContext).dataChanged()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("BACKUP_ERROR", error.message, null)
            }
        }
    }
}
