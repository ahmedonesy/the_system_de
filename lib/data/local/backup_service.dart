import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database_service.dart';
import 'media_storage_service.dart';

class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  /// Exports SQLite DB, manifest, and optional user recordings into a `.zip` file.
  Future<File> exportBackupZip({bool includeRecordings = true}) async {
    final db = DatabaseService.instance;
    final dbPath = await db.getDatabasePath();
    await db.close();

    final archive = Archive();

    final manifest = jsonEncode({
      'app': 'ARISE • THE SYSTEM DE',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'includesRecordings': includeRecordings,
    });
    final manifestBytes = utf8.encode(manifest);
    archive.addFile(
      ArchiveFile('manifest.json', manifestBytes.length, manifestBytes),
    );

    final dbFile = File(dbPath);
    if (await dbFile.exists()) {
      final bytes = await dbFile.readAsBytes();
      archive.addFile(
        ArchiveFile(DatabaseService.dbFileName, bytes.length, bytes),
      );
    }

    if (includeRecordings) {
      final recDir = await MediaStorageService.instance.getRecordingsDirectory();
      if (await recDir.exists()) {
        await for (final entity in recDir.list(recursive: true)) {
          if (entity is File) {
            final rel = p.relative(entity.path, from: recDir.path);
            final bytes = await entity.readAsBytes();
            archive.addFile(
              ArchiveFile('recordings/$rel', bytes.length, bytes),
            );
          }
        }
      }
    }

    final encoded = ZipEncoder().encode(archive);
    final docs = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(docs.path, 'arise_backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final outFile = File(p.join(backupDir.path, 'arise_backup_$stamp.zip'));
    await outFile.writeAsBytes(encoded, flush: true);

    // Re-open database cleanly
    await db.database;
    return outFile;
  }

  Future<void> restoreBackupZip(File zipFile) async {
    final bytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    final dbEntry = archive.files.where(
      (f) => f.isFile && p.basename(f.name) == DatabaseService.dbFileName,
    );

    if (dbEntry.isEmpty) {
      throw Exception('Invalid ARISE backup ZIP: database file not found.');
    }

    final db = DatabaseService.instance;
    final dbPath = await db.getDatabasePath();
    await db.close();

    final dbBytes = dbEntry.first.content as List<int>;
    await File(dbPath).writeAsBytes(dbBytes, flush: true);

    final recDir = await MediaStorageService.instance.getRecordingsDirectory();
    for (final file in archive.files) {
      if (!file.isFile) continue;
      if (file.name.startsWith('recordings/')) {
        final rel = file.name.substring('recordings/'.length);
        if (rel.contains('..')) continue;
        final target = File(p.join(recDir.path, rel));
        await target.parent.create(recursive: true);
        await target.writeAsBytes(file.content as List<int>, flush: true);
      }
    }

    await db.database;
  }
}
