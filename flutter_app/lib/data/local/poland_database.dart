import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/coach_models.dart';
import 'poland_entities.dart';

class PolandDatabase {
  PolandDatabase._();

  static final PolandDatabase instance = PolandDatabase._();
  static bool forceMemoryStore = false;
  static const String _dbName = 'poland_learning_db.sqlite';
  static const int _dbVersion = 3;
  static const String _webStorageKey = 'poland_web_db_v3';

  bool get _useMemoryStore => kIsWeb || forceMemoryStore;

  Database? _db;

  // Web/memory persistence backing store (loaded lazily from SharedPreferences)
  bool _webLoaded = false;
  UserProfileEntity? _webProfile;
  final Map<String, LessonProgressEntity> _webLessonProgress = {};
  final Map<String, UnitTimedChallengeEntity> _webTimedChallenges = {};
  final Map<String, MistakeEntity> _webMistakes = {};
  final Map<String, DailyQuestEntity> _webDailyQuests = {};
  final Map<String, SocialMemberEntity> _webSocialMembers = {};
  final Map<String, ReviewWordScheduleEntity> _webReviewSchedules = {};
  final Map<String, String> _webCoachSettingsByAccount = {};
  final Map<String, CoachConversation> _webCoachConversations = {};
  final Map<String, CoachChatMessage> _webCoachMessages = {};

  Future<void> _ensureWebLoaded() async {
    if (_webLoaded) return;
    _webLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_webStorageKey) ??
          prefs.getString('poland_web_db_v2') ??
          prefs.getString('poland_web_db_v1');
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;

      final profileMap = decoded['profile'] as Map<String, dynamic>?;
      if (profileMap != null) {
        _webProfile = UserProfileEntity.fromMap(profileMap);
      }

      for (final item in (decoded['lessonProgress'] as List<dynamic>? ?? const [])) {
        final e = LessonProgressEntity.fromMap(Map<String, dynamic>.from(item as Map));
        _webLessonProgress[e.lessonId] = e;
      }
      for (final item in (decoded['timedChallenges'] as List<dynamic>? ?? const [])) {
        final e = UnitTimedChallengeEntity.fromMap(Map<String, dynamic>.from(item as Map));
        _webTimedChallenges[e.unitId] = e;
      }
      for (final item in (decoded['mistakes'] as List<dynamic>? ?? const [])) {
        final e = MistakeEntity.fromMap(Map<String, dynamic>.from(item as Map));
        _webMistakes[e.mistakeKey] = e;
      }
      for (final item in (decoded['dailyQuests'] as List<dynamic>? ?? const [])) {
        final e = DailyQuestEntity.fromMap(Map<String, dynamic>.from(item as Map));
        _webDailyQuests[e.id] = e;
      }
      for (final item in (decoded['socialMembers'] as List<dynamic>? ?? const [])) {
        final e = SocialMemberEntity.fromMap(Map<String, dynamic>.from(item as Map));
        _webSocialMembers[e.id] = e;
      }
      for (final item in (decoded['reviewSchedules'] as List<dynamic>? ?? const [])) {
        final e = ReviewWordScheduleEntity.fromMap(Map<String, dynamic>.from(item as Map));
        if (e.wordKey.isNotEmpty) _webReviewSchedules[e.wordKey] = e;
      }
      final settingsMap = decoded['coachSettingsByAccount'] as Map<String, dynamic>?;
      if (settingsMap != null) {
        for (final entry in settingsMap.entries) {
          _webCoachSettingsByAccount[entry.key] = entry.value.toString();
        }
      }
      for (final item in (decoded['coachConversations'] as List<dynamic>? ?? const [])) {
        final c = CoachConversation.fromMap(Map<String, dynamic>.from(item as Map));
        _webCoachConversations[c.id] = c;
      }
      for (final item in (decoded['coachMessages'] as List<dynamic>? ?? const [])) {
        final m = CoachChatMessage.fromMap(Map<String, dynamic>.from(item as Map));
        _webCoachMessages[m.id] = m;
      }
    } catch (_) {}
  }

  Future<void> _persistWeb() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = {
        'profile': _webProfile?.toMap(),
        'lessonProgress': _webLessonProgress.values.map((e) => e.toMap()).toList(),
        'timedChallenges': _webTimedChallenges.values.map((e) => e.toMap()).toList(),
        'mistakes': _webMistakes.values.map((e) => e.toMap()).toList(),
        'dailyQuests': _webDailyQuests.values.map((e) => e.toMap()).toList(),
        'socialMembers': _webSocialMembers.values.map((e) => e.toMap()).toList(),
        'reviewSchedules': _webReviewSchedules.values.map((e) => e.toMap()).toList(),
        'coachSettingsByAccount': _webCoachSettingsByAccount,
        'coachConversations': _webCoachConversations.values.map((e) => e.toMap()).toList(),
        'coachMessages': _webCoachMessages.values.map((e) => e.toMap()).toList(),
      };
      await prefs.setString(_webStorageKey, jsonEncode(payload));
    } catch (_) {}
  }

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final path = p.join(dbDir, _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE user_profile (
            id INTEGER PRIMARY KEY,
            displayName TEXT NOT NULL,
            friendCode TEXT NOT NULL,
            activeCourseId TEXT NOT NULL,
            totalXp INTEGER NOT NULL,
            weeklyXp INTEGER NOT NULL,
            leagueTier TEXT NOT NULL,
            streakDays INTEGER NOT NULL,
            lastActiveEpochDay INTEGER NOT NULL,
            hearts INTEGER NOT NULL,
            maxHearts INTEGER NOT NULL,
            gems INTEGER NOT NULL,
            streakFreezes INTEGER NOT NULL,
            doubleXpUntilMillis INTEGER NOT NULL,
            lastFreeHeartRecoveryDay INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE lesson_progress (
            lessonId TEXT PRIMARY KEY,
            courseId TEXT NOT NULL,
            completions INTEGER NOT NULL,
            isGolden INTEGER NOT NULL,
            lastCompletedMillis INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE unit_timed_challenge (
            unitId TEXT PRIMARY KEY,
            bestSecondsLeft INTEGER NOT NULL,
            completions INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE mistakes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            mistakeKey TEXT NOT NULL UNIQUE,
            courseId TEXT NOT NULL,
            promptFa TEXT NOT NULL,
            targetText TEXT NOT NULL,
            correctAnswer TEXT NOT NULL,
            userWrongAnswer TEXT NOT NULL,
            grammarTipFa TEXT NOT NULL,
            createdAtMillis INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE daily_quests (
            id TEXT PRIMARY KEY,
            titleFa TEXT NOT NULL,
            subtitleFa TEXT NOT NULL,
            targetCount INTEGER NOT NULL,
            currentCount INTEGER NOT NULL,
            rewardGems INTEGER NOT NULL,
            claimed INTEGER NOT NULL,
            dateEpochDay INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE social_members (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            friendCode TEXT NOT NULL,
            weeklyXp INTEGER NOT NULL,
            streakDays INTEGER NOT NULL,
            isFriend INTEGER NOT NULL,
            isCurrentUser INTEGER NOT NULL,
            avatarColorHex INTEGER NOT NULL,
            lastNudgedEpochDay INTEGER NOT NULL
          )
        ''');

        await _createCoachTables(db);
        await _createReviewTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          try {
            await db.execute(
              'ALTER TABLE user_profile ADD COLUMN lastFreeHeartRecoveryDay INTEGER NOT NULL DEFAULT 0',
            );
          } catch (_) {}
          await _createCoachTables(db);
        }
        if (oldVersion < 3) {
          await _createReviewTables(db);
        }
      },
    );
    return _db!;
  }

  Future<void> _createReviewTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS review_word_schedules (
        wordKey TEXT PRIMARY KEY,
        courseId TEXT NOT NULL,
        cefrLevel TEXT NOT NULL,
        targetText TEXT NOT NULL,
        meaningFa TEXT NOT NULL,
        pronunciationFa TEXT NOT NULL,
        grammarTipFa TEXT NOT NULL,
        sourceLessonId TEXT NOT NULL,
        sourceLessonTitleFa TEXT NOT NULL,
        intervalDays INTEGER NOT NULL,
        learnedEpochDay INTEGER NOT NULL,
        lastReviewedEpochDay INTEGER NOT NULL,
        dueDateEpochDay INTEGER NOT NULL,
        isGolden INTEGER NOT NULL,
        reviewCount INTEGER NOT NULL,
        mistakeCount INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_review_course_due
      ON review_word_schedules(courseId, dueDateEpochDay)
    ''');
  }

  Future<void> _createCoachTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS coach_settings (
        accountKey TEXT PRIMARY KEY,
        settingsJson TEXT NOT NULL,
        updatedAtMs INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS coach_conversations (
        id TEXT PRIMARY KEY,
        accountKey TEXT NOT NULL,
        courseId TEXT NOT NULL,
        title TEXT NOT NULL,
        contextEnabled INTEGER NOT NULL,
        cefrLevel TEXT NOT NULL,
        unitId TEXT NOT NULL,
        lessonId TEXT NOT NULL,
        thinkingDefault INTEGER NOT NULL,
        createdAtMs INTEGER NOT NULL,
        updatedAtMs INTEGER NOT NULL,
        lastMessage TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_coach_conv_account
      ON coach_conversations(accountKey, updatedAtMs DESC)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS coach_messages (
        id TEXT PRIMARY KEY,
        conversationId TEXT NOT NULL,
        accountKey TEXT NOT NULL,
        role TEXT NOT NULL,
        content TEXT NOT NULL,
        thinkingContent TEXT NOT NULL,
        thinkingEnabled INTEGER NOT NULL,
        modelUsed TEXT NOT NULL,
        providerUsed TEXT NOT NULL,
        createdAtMs INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_coach_msg_conv
      ON coach_messages(conversationId, createdAtMs ASC)
    ''');
  }

  // --- Profile ---
  Future<UserProfileEntity?> getProfile() async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      return _webProfile;
    }
    final db = await database;
    final rows = await db.query('user_profile', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;
    return UserProfileEntity.fromMap(rows.first);
  }

  Future<void> upsertProfile(UserProfileEntity profile) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webProfile = profile;
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.insert(
      'user_profile',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Lesson Progress ---
  Future<List<LessonProgressEntity>> getAllLessonProgress() async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      return _webLessonProgress.values.toList();
    }
    final db = await database;
    final rows = await db.query('lesson_progress');
    return rows.map(LessonProgressEntity.fromMap).toList();
  }

  Future<LessonProgressEntity?> getLessonProgress(String lessonId) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      return _webLessonProgress[lessonId];
    }
    final db = await database;
    final rows = await db.query(
      'lesson_progress',
      where: 'lessonId = ?',
      whereArgs: [lessonId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return LessonProgressEntity.fromMap(rows.first);
  }

  Future<void> upsertLessonProgress(LessonProgressEntity item) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webLessonProgress[item.lessonId] = item;
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.insert(
      'lesson_progress',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Marks every untouched lesson in [lessonIds] as completed at Stage 1 (`completions = 1`,
  /// `isGolden = false`). Lessons that already have `completions >= 1` (including Golden 4/4)
  /// are never modified or downgraded.
  Future<int> markLessonsCompletedStageOneIfUntouched({
    required String courseId,
    required List<String> lessonIds,
    required int nowMillis,
  }) async {
    if (lessonIds.isEmpty) return 0;
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      var inserted = 0;
      for (final id in lessonIds) {
        final existing = _webLessonProgress[id];
        if (existing == null || existing.completions <= 0) {
          _webLessonProgress[id] = LessonProgressEntity(
            lessonId: id,
            courseId: courseId,
            completions: 1,
            isGolden: false,
            lastCompletedMillis: nowMillis,
          );
          inserted++;
        }
      }
      if (inserted > 0) await _persistWeb();
      return inserted;
    }
    final db = await database;
    var inserted = 0;
    await db.transaction((txn) async {
      for (final id in lessonIds) {
        final rows = await txn.query(
          'lesson_progress',
          columns: ['completions'],
          where: 'lessonId = ?',
          whereArgs: [id],
          limit: 1,
        );
        final prev = rows.isEmpty ? 0 : (rows.first['completions'] as int? ?? 0);
        if (prev <= 0) {
          await txn.insert(
            'lesson_progress',
            LessonProgressEntity(
              lessonId: id,
              courseId: courseId,
              completions: 1,
              isGolden: false,
              lastCompletedMillis: nowMillis,
            ).toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          inserted++;
        }
      }
    });
    return inserted;
  }

  // --- Timed Challenges ---
  Future<List<UnitTimedChallengeEntity>> getAllTimedChallenges() async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      return _webTimedChallenges.values.toList();
    }
    final db = await database;
    final rows = await db.query('unit_timed_challenge');
    return rows.map(UnitTimedChallengeEntity.fromMap).toList();
  }

  Future<UnitTimedChallengeEntity?> getTimedChallenge(String unitId) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      return _webTimedChallenges[unitId];
    }
    final db = await database;
    final rows = await db.query(
      'unit_timed_challenge',
      where: 'unitId = ?',
      whereArgs: [unitId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UnitTimedChallengeEntity.fromMap(rows.first);
  }

  Future<void> upsertTimedChallenge(UnitTimedChallengeEntity item) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webTimedChallenges[item.unitId] = item;
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.insert(
      'unit_timed_challenge',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Mistakes ---
  Future<List<MistakeEntity>> getAllMistakes() async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      final list = _webMistakes.values.toList()
        ..sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));
      return list;
    }
    final db = await database;
    final rows = await db.query('mistakes', orderBy: 'createdAtMillis DESC');
    return rows.map(MistakeEntity.fromMap).toList();
  }

  Future<void> upsertMistake(MistakeEntity mistake) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webMistakes[mistake.mistakeKey] = mistake;
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.insert(
      'mistakes',
      mistake.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteMistakeByKey(String mistakeKey) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webMistakes.remove(mistakeKey);
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.delete('mistakes', where: 'mistakeKey = ?', whereArgs: [mistakeKey]);
  }

  Future<void> clearAllMistakes() async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webMistakes.clear();
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.delete('mistakes');
  }

  // --- Daily Quests ---
  Future<List<DailyQuestEntity>> getQuestsForDay(int epochDay) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      return _webDailyQuests.values
          .where((q) => q.dateEpochDay == epochDay)
          .toList();
    }
    final db = await database;
    final rows = await db.query(
      'daily_quests',
      where: 'dateEpochDay = ?',
      whereArgs: [epochDay],
    );
    return rows.map(DailyQuestEntity.fromMap).toList();
  }

  Future<bool> claimDailyBox(DailyQuestEntity quest) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      final q = _webDailyQuests[quest.id];
      final profile = _webProfile;
      if (profile == null || q == null || q.claimed || q.currentCount < q.targetCount ||
          q.rewardGems != quest.rewardGems) return false;
      _webDailyQuests[q.id] = q.copyWith(claimed: true);
      _webProfile = profile.copyWith(gems: profile.gems + q.rewardGems);
      await _persistWeb();
      return true;
    }
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.rawUpdate(
        'UPDATE daily_quests SET claimed=1 WHERE id=? AND claimed=0 '
        'AND currentCount>=targetCount AND rewardGems=?',
        [quest.id, quest.rewardGems],
      );
      if (rows != 1) return false;
      final credited = await txn.rawUpdate(
        'UPDATE user_profile SET gems=gems+? WHERE id=1', [quest.rewardGems],
      );
      if (credited != 1) throw StateError('Missing reward profile');
      return true;
    });
  }

  Future<void> upsertQuests(List<DailyQuestEntity> quests) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      for (final q in quests) {
        _webDailyQuests[q.id] = q;
      }
      await _persistWeb();
      return;
    }
    final db = await database;
    final batch = db.batch();
    for (final q in quests) {
      batch.insert('daily_quests', q.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  // --- Social Members ---
  Future<List<SocialMemberEntity>> getAllSocialMembers() async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      final list = _webSocialMembers.values.toList()
        ..sort((a, b) => b.weeklyXp.compareTo(a.weeklyXp));
      return list;
    }
    final db = await database;
    final rows = await db.query('social_members', orderBy: 'weeklyXp DESC');
    return rows.map(SocialMemberEntity.fromMap).toList();
  }

  Future<void> upsertSocialMember(SocialMemberEntity member) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webSocialMembers[member.id] = member;
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.insert(
      'social_members',
      member.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> replaceSocialMembers(List<SocialMemberEntity> members) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webSocialMembers
        ..clear()
        ..addEntries(members.map((m) => MapEntry(m.id, m)));
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('social_members');
      for (final m in members) {
        await txn.insert(
          'social_members',
          m.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  // --- Exponential Spaced-Repetition Word Schedules ---
  Future<List<ReviewWordScheduleEntity>> getAllReviewSchedules() async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      final list = _webReviewSchedules.values.toList()
        ..sort((a, b) {
          final cmp = a.dueDateEpochDay.compareTo(b.dueDateEpochDay);
          if (cmp != 0) return cmp;
          return a.wordKey.compareTo(b.wordKey);
        });
      return list;
    }
    final db = await database;
    final rows = await db.query(
      'review_word_schedules',
      orderBy: 'dueDateEpochDay ASC, wordKey ASC',
    );
    return rows.map(ReviewWordScheduleEntity.fromMap).toList();
  }

  Future<void> upsertReviewSchedules(List<ReviewWordScheduleEntity> items) async {
    if (items.isEmpty) return;
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      for (final item in items) {
        _webReviewSchedules[item.wordKey] = item;
      }
      await _persistWeb();
      return;
    }
    final db = await database;
    final batch = db.batch();
    for (final item in items) {
      batch.insert(
        'review_word_schedules',
        item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Inserts newly learned words WITHOUT overwriting words that are already
  /// progressing through the exponential ladder (e.g., interval 4/8/16/Golden).
  Future<int> insertReviewSchedulesIfAbsent(List<ReviewWordScheduleEntity> items) async {
    if (items.isEmpty) return 0;
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      var inserted = 0;
      for (final item in items) {
        if (!_webReviewSchedules.containsKey(item.wordKey)) {
          _webReviewSchedules[item.wordKey] = item;
          inserted++;
        }
      }
      if (inserted > 0) await _persistWeb();
      return inserted;
    }
    final db = await database;
    var inserted = 0;
    await db.transaction((txn) async {
      for (final item in items) {
        final rowId = await txn.insert(
          'review_word_schedules',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        if (rowId != 0) inserted++;
      }
    });
    return inserted;
  }

  // =========================================================================
  // PER-ACCOUNT ISOLATED SMART COACH STORAGE (Settings + Conversations + Messages)
  // =========================================================================
  Future<CoachUserSettings> getCoachSettings(String accountKey) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      final raw = _webCoachSettingsByAccount[accountKey];
      if (raw == null || raw.isEmpty) return CoachUserSettings.defaults();
      try {
        return CoachUserSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        return CoachUserSettings.defaults();
      }
    }
    final db = await database;
    final rows = await db.query(
      'coach_settings',
      where: 'accountKey = ?',
      whereArgs: [accountKey],
      limit: 1,
    );
    if (rows.isEmpty) return CoachUserSettings.defaults();
    try {
      return CoachUserSettings.fromJson(
        jsonDecode(rows.first['settingsJson'] as String) as Map<String, dynamic>,
      );
    } catch (_) {
      return CoachUserSettings.defaults();
    }
  }

  Future<void> saveCoachSettings(String accountKey, CoachUserSettings settings) async {
    final encoded = jsonEncode(settings.toJson());
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webCoachSettingsByAccount[accountKey] = encoded;
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.insert(
      'coach_settings',
      {
        'accountKey': accountKey,
        'settingsJson': encoded,
        'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<CoachConversation>> listCoachConversations(String accountKey) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      final list = _webCoachConversations.values
          .where((c) => c.accountKey == accountKey)
          .toList()
        ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
      return list;
    }
    final db = await database;
    final rows = await db.query(
      'coach_conversations',
      where: 'accountKey = ?',
      whereArgs: [accountKey],
      orderBy: 'updatedAtMs DESC',
    );
    return rows.map((r) => CoachConversation.fromMap(r, fallbackAccountKey: accountKey)).toList();
  }

  Future<void> upsertCoachConversation(CoachConversation conv) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webCoachConversations[conv.id] = conv;
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.insert(
      'coach_conversations',
      conv.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> replaceCoachConversations(String accountKey, List<CoachConversation> convs) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webCoachConversations.removeWhere((_, c) => c.accountKey == accountKey);
      for (final c in convs) {
        _webCoachConversations[c.id] = c;
      }
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('coach_conversations', where: 'accountKey = ?', whereArgs: [accountKey]);
      for (final c in convs) {
        await txn.insert(
          'coach_conversations',
          c.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> deleteCoachConversation(String accountKey, String convId) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webCoachConversations.removeWhere((id, c) => id == convId && c.accountKey == accountKey);
      _webCoachMessages.removeWhere((_, m) => m.conversationId == convId && m.accountKey == accountKey);
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'coach_messages',
        where: 'conversationId = ? AND accountKey = ?',
        whereArgs: [convId, accountKey],
      );
      await txn.delete(
        'coach_conversations',
        where: 'id = ? AND accountKey = ?',
        whereArgs: [convId, accountKey],
      );
    });
  }

  Future<List<CoachChatMessage>> listCoachMessages(String accountKey, String convId) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      final list = _webCoachMessages.values
          .where((m) => m.accountKey == accountKey && m.conversationId == convId)
          .toList()
        ..sort((a, b) => a.createdAtMs.compareTo(b.createdAtMs));
      return list;
    }
    final db = await database;
    final rows = await db.query(
      'coach_messages',
      where: 'conversationId = ? AND accountKey = ?',
      whereArgs: [convId, accountKey],
      orderBy: 'createdAtMs ASC',
    );
    return rows.map((r) => CoachChatMessage.fromMap(r, fallbackAccountKey: accountKey)).toList();
  }

  Future<void> upsertCoachMessage(CoachChatMessage msg) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webCoachMessages[msg.id] = msg;
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.insert(
      'coach_messages',
      msg.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> replaceCoachMessages(String accountKey, String convId, List<CoachChatMessage> msgs) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webCoachMessages.removeWhere((_, m) => m.accountKey == accountKey && m.conversationId == convId);
      for (final m in msgs) {
        _webCoachMessages[m.id] = m;
      }
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'coach_messages',
        where: 'conversationId = ? AND accountKey = ?',
        whereArgs: [convId, accountKey],
      );
      for (final m in msgs) {
        await txn.insert(
          'coach_messages',
          m.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Clears active-account learning tables on account switch / logout so User B
  /// NEVER sees or inherits User A's progress, mistakes, or hearts.
  Future<void> clearActiveAccountLearningData() async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webProfile = null;
      _webLessonProgress.clear();
      _webTimedChallenges.clear();
      _webMistakes.clear();
      _webDailyQuests.clear();
      _webSocialMembers.clear();
      _webReviewSchedules.clear();
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('user_profile');
      await txn.delete('lesson_progress');
      await txn.delete('unit_timed_challenge');
      await txn.delete('mistakes');
      await txn.delete('daily_quests');
      await txn.delete('social_members');
      await txn.delete('review_word_schedules');
    });
  }

  Future<void> clearCoachDataForAccount(String accountKey) async {
    if (_useMemoryStore) {
      await _ensureWebLoaded();
      _webCoachSettingsByAccount.remove(accountKey);
      _webCoachConversations.removeWhere((_, c) => c.accountKey == accountKey);
      _webCoachMessages.removeWhere((_, m) => m.accountKey == accountKey);
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('coach_settings', where: 'accountKey = ?', whereArgs: [accountKey]);
      await txn.delete('coach_conversations', where: 'accountKey = ?', whereArgs: [accountKey]);
      await txn.delete('coach_messages', where: 'accountKey = ?', whereArgs: [accountKey]);
    });
  }

  Future<void> wipeAllUserData() async {
    if (_useMemoryStore) {
      _webLoaded = true;
      _webProfile = null;
      _webLessonProgress.clear();
      _webTimedChallenges.clear();
      _webMistakes.clear();
      _webDailyQuests.clear();
      _webSocialMembers.clear();
      _webReviewSchedules.clear();
      _webCoachSettingsByAccount.clear();
      _webCoachConversations.clear();
      _webCoachMessages.clear();
      await _persistWeb();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('user_profile');
      await txn.delete('lesson_progress');
      await txn.delete('unit_timed_challenge');
      await txn.delete('mistakes');
      await txn.delete('daily_quests');
      await txn.delete('social_members');
      await txn.delete('review_word_schedules');
      await txn.delete('coach_settings');
      await txn.delete('coach_conversations');
      await txn.delete('coach_messages');
    });
  }
}
