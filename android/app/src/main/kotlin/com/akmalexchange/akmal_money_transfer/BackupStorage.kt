package com.akmalexchange.akmal_money_transfer

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

object BackupStorage {
    private const val backupName = "akmal_exchange_latest.backup.zip"
    private const val relativeFolder = "Documents/Akmal Currency Exchange/"
    private val databaseNames = listOf("akmal_exchange.db", "akmal_exchange.db-wal", "akmal_exchange.db-shm")

    @Suppress("DEPRECATION")
    private fun publicFolder(): File = File(
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS),
        "Akmal Currency Exchange"
    )

    private fun directBackup(): File? = publicFolder().listFiles()
        ?.filter { it.isFile && it.name.startsWith("akmal_exchange_latest.backup") }
        ?.maxByOrNull { it.lastModified() }

    fun createBackup(context: Context): String {
        val database = context.getDatabasePath("akmal_exchange.db")
        require(database.exists()) { "Database does not exist" }
        SQLiteDatabase.openDatabase(database.absolutePath, null, SQLiteDatabase.OPEN_READWRITE).use { db ->
            db.rawQuery("PRAGMA wal_checkpoint(FULL)", null).use { cursor -> cursor.moveToFirst() }
        }
        val temporary = File(context.cacheDir, backupName)
        ZipOutputStream(FileOutputStream(temporary)).use { zip ->
            databaseNames.forEach { name ->
                val source = File(database.parentFile, name)
                if (source.exists()) {
                    zip.putNextEntry(ZipEntry(name))
                    FileInputStream(source).use { it.copyTo(zip) }
                    zip.closeEntry()
                }
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && Environment.isExternalStorageManager()) {
            val folder = publicFolder()
            folder.mkdirs()
            folder.listFiles()?.filter { it.name.startsWith("akmal_exchange_latest.backup") }?.forEach { it.delete() }
            temporary.copyTo(File(folder, backupName), overwrite = true)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = context.contentResolver
            findBackupUri(context)?.let { resolver.delete(it, null, null) }
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, backupName)
                put(MediaStore.MediaColumns.MIME_TYPE, "application/zip")
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativeFolder)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = resolver.insert(MediaStore.Files.getContentUri("external"), values)
                ?: error("Could not create backup file")
            resolver.openOutputStream(uri, "w")!!.use { output -> FileInputStream(temporary).use { it.copyTo(output) } }
            values.clear()
            values.put(MediaStore.MediaColumns.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        } else {
            val folder = publicFolder()
            folder.mkdirs()
            temporary.copyTo(File(folder, backupName), overwrite = true)
        }
        temporary.delete()
        return "Documents/Akmal Currency Exchange/$backupName"
    }

    fun restoreIfNeeded(context: Context): Boolean {
        val restoreMarker = File(context.noBackupFilesDir, "local_backup_restore_checked")
        if (restoreMarker.exists()) return false
        val database = context.getDatabasePath("akmal_exchange.db")
        val input = backupInput(context)
        var restored = false
        if (input != null) {
            databaseNames.forEach { File(database.parentFile, it).delete() }
            database.parentFile?.mkdirs()
            input.use { stream ->
                ZipInputStream(stream).use { zip ->
                    var entry = zip.nextEntry
                    while (entry != null) {
                        if (entry.name in databaseNames) {
                            FileOutputStream(File(database.parentFile, entry.name)).use { zip.copyTo(it) }
                        }
                        zip.closeEntry()
                        entry = zip.nextEntry
                    }
                }
            }
            restored = database.exists()
        }
        restoreMarker.parentFile?.mkdirs()
        restoreMarker.writeText(System.currentTimeMillis().toString())
        return restored
    }

    fun restoreLatest(context: Context): Boolean {
        val database = context.getDatabasePath("akmal_exchange.db")
        val input = backupInput(context) ?: return false
        databaseNames.forEach { File(database.parentFile, it).delete() }
        database.parentFile?.mkdirs()
        input.use { stream ->
            ZipInputStream(stream).use { zip ->
                var entry = zip.nextEntry
                while (entry != null) {
                    if (entry.name in databaseNames) {
                        FileOutputStream(File(database.parentFile, entry.name)).use { zip.copyTo(it) }
                    }
                    zip.closeEntry()
                    entry = zip.nextEntry
                }
            }
        }
        return database.exists()
    }

    fun latestBackupInfo(context: Context): Map<String, Any?> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && Environment.isExternalStorageManager()) {
            val file = directBackup()
            return mapOf(
                "exists" to (file != null),
                "modified" to file?.lastModified(),
                "size" to file?.length(),
                "path" to (file?.absolutePath ?: publicFolder().absolutePath)
            )
        }
        val uri = findBackupUri(context)
        if (uri != null) {
            context.contentResolver.query(uri, arrayOf(MediaStore.MediaColumns.DATE_MODIFIED, MediaStore.MediaColumns.SIZE), null, null, null)?.use {
                if (it.moveToFirst()) return mapOf("exists" to true, "modified" to it.getLong(0) * 1000, "size" to it.getLong(1), "path" to relativeFolder + backupName)
            }
        }
        val file = File(publicFolder(), backupName)
        return mapOf("exists" to file.exists(), "modified" to if (file.exists()) file.lastModified() else null, "size" to if (file.exists()) file.length() else null, "path" to file.absolutePath)
    }

    private fun backupInput(context: Context) = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && Environment.isExternalStorageManager()) {
            directBackup()?.inputStream()
        } else {
            findBackupUri(context)?.let { context.contentResolver.openInputStream(it) }
        }
    } else {
        File(publicFolder(), backupName).takeIf { it.exists() }?.inputStream()
    }

    private fun findBackupUri(context: Context): Uri? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val collection = MediaStore.Files.getContentUri("external")
        val selection = "${MediaStore.MediaColumns.DISPLAY_NAME} LIKE ? AND ${MediaStore.MediaColumns.RELATIVE_PATH}=?"
        context.contentResolver.query(collection, arrayOf(MediaStore.MediaColumns._ID), selection, arrayOf("akmal_exchange_latest.backup%", relativeFolder), "${MediaStore.MediaColumns.DATE_MODIFIED} DESC")?.use {
            if (it.moveToFirst()) return Uri.withAppendedPath(collection, it.getLong(0).toString())
        }
        return null
    }
}

class DatabaseBackupWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result = try {
        BackupStorage.createBackup(applicationContext)
        Result.success()
    } catch (_: Exception) {
        Result.retry()
    }
}
