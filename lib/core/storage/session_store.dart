import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'user_store.dart';

class SessionRecord {
  final int? id;
  final String exerciseId;
  final String exerciseName;
  final int reps;
  final int goodReps;
  final int seconds;
  final DateTime date;

  const SessionRecord({
    this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.reps,
    required this.goodReps,
    required this.seconds,
    required this.date,
  });

  int get score => reps == 0 ? 0 : (goodReps * 100 / reps).round();
}

class SessionStore {
  static Database? _db;

  /// screens listen to this and reload when a new session is saved
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      '$dir/formcheck.db',
      version: 1,
      onCreate: (db, version) => db.execute('''
        CREATE TABLE sessions(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_email TEXT NOT NULL,
          exercise_id TEXT NOT NULL,
          exercise_name TEXT NOT NULL,
          reps INTEGER NOT NULL,
          good_reps INTEGER NOT NULL,
          seconds INTEGER NOT NULL,
          created_at INTEGER NOT NULL
        )
      '''),
    );
    _db = db;
    return db;
  }

  static Future<void> save(SessionRecord s) async {
    final db = await _open();
    final email = await UserStore.currentEmail();
    await db.insert('sessions', {
      'user_email': email,
      'exercise_id': s.exerciseId,
      'exercise_name': s.exerciseName,
      'reps': s.reps,
      'good_reps': s.goodReps,
      'seconds': s.seconds,
      'created_at': s.date.millisecondsSinceEpoch,
    });
    changes.value++;
  }

  /// all sessions of the logged-in user, newest first
  static Future<List<SessionRecord>> all() async {
    final db = await _open();
    final email = await UserStore.currentEmail();
    final rows = await db.query(
      'sessions',
      where: 'user_email = ?',
      whereArgs: [email],
      orderBy: 'created_at DESC',
    );
    return rows
        .map((r) => SessionRecord(
              id: r['id'] as int,
              exerciseId: r['exercise_id'] as String,
              exerciseName: r['exercise_name'] as String,
              reps: r['reps'] as int,
              goodReps: r['good_reps'] as int,
              seconds: r['seconds'] as int,
              date: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
            ))
        .toList();
  }
}