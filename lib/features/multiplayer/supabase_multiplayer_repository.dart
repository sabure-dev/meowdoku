import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../game/domain/domain.dart';
import 'models/mp_models.dart';
import 'multiplayer_repository.dart';

/// Real online multiplayer backend powered by Supabase Postgres + Realtime.
class SupabaseMultiplayerRepository implements MultiplayerRepository {
  SupabaseMultiplayerRepository(this._client);

  final SupabaseClient _client;
  PlayerProfileSummary? _me;
  final Map<String, RealtimeChannel> _moveChannels =
      <String, RealtimeChannel>{};
  final Map<String, StreamController<CoopMoveEvent>> _moveControllers =
      <String, StreamController<CoopMoveEvent>>{};

  @override
  bool get isOnlineBackend => true;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  PlayerProfileSummary? get currentProfile => _me;

  static String _randomCode(String prefix, int digits) {
    final rng = Random();
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final suffix = List<String>.generate(
      digits,
      (_) => chars[rng.nextInt(chars.length)],
    ).join();
    return prefix.isEmpty ? suffix : '$prefix-$suffix';
  }

  @override
  Future<PlayerProfileSummary> ensureSignedIn({
    required String nickname,
    required String avatarSkinId,
    required String frameId,
    required int totalScore,
    required int completedCount,
    required int dailyStreak,
    String? avatarB64,
  }) async {
    var user = _client.auth.currentUser;
    if (user == null) {
      final res = await _client.auth.signInAnonymously();
      user = res.user;
    }
    final uid = user!.id;

    final existing = await _client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();

    if (existing == null) {
      final friendCode = _randomCode('MEOW', 4);
      final inserted = await _client
          .from('profiles')
          .insert(<String, Object?>{
            'id': uid,
            'friend_code': friendCode,
            'nickname': nickname,
            'avatar_skin_id': avatarSkinId,
            if (avatarB64 != null && avatarB64.isNotEmpty)
              'avatar_b64': avatarB64,
            'frame_id': frameId,
            'total_score': totalScore,
            'completed_count': completedCount,
            'daily_streak': dailyStreak,
          })
          .select()
          .single();
      _me = PlayerProfileSummary.fromMap(inserted, currentUserId: uid);
    } else {
      // Never let a freshly opened device overwrite an existing permanent
      // account's nickname or higher leaderboard score/streak!
      final existingNick = (existing['nickname'] as String? ?? '').trim();
      final mergedNick = (nickname.trim().isEmpty || nickname.trim() == 'Игрок') &&
              existingNick.isNotEmpty
          ? existingNick
          : nickname;
      final existingSkin = (existing['avatar_skin_id'] as String? ?? '').trim();
      final mergedSkin = avatarSkinId == 'cat' && existingSkin.isNotEmpty
          ? existingSkin
          : avatarSkinId;
      final existingFrame = (existing['frame_id'] as String? ?? '').trim();
      final mergedFrame = frameId == 'gold' && existingFrame.isNotEmpty
          ? existingFrame
          : frameId;
      final existingAvatarB64 = existing['avatar_b64'] as String?;
      final mergedAvatarB64 = (avatarB64 != null && avatarB64.isNotEmpty)
          ? avatarB64
          : existingAvatarB64;
      final existingScore = (existing['total_score'] as num?)?.toInt() ?? 0;
      final existingCompleted =
          (existing['completed_count'] as num?)?.toInt() ?? 0;
      final existingStreak = (existing['daily_streak'] as num?)?.toInt() ?? 0;
      final mergedScore = max(existingScore, totalScore);
      final mergedCompleted = max(existingCompleted, completedCount);
      final mergedStreak = max(existingStreak, dailyStreak);

      final updated = await _client
          .from('profiles')
          .update(<String, Object?>{
            'nickname': mergedNick,
            'avatar_skin_id': mergedSkin,
            'avatar_b64': mergedAvatarB64,
            'frame_id': mergedFrame,
            'total_score': mergedScore,
            'completed_count': mergedCompleted,
            'daily_streak': mergedStreak,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', uid)
          .select()
          .single();
      _me = PlayerProfileSummary.fromMap(updated, currentUserId: uid);
    }
    return _me!;
  }

  @override
  Future<void> syncProfile({
    required String nickname,
    required String avatarSkinId,
    required String frameId,
    required int totalScore,
    required int completedCount,
    required int dailyStreak,
    String? avatarB64,
  }) async {
    final uid = currentUserId;
    if (uid == null) return;
    final updated = await _client
        .from('profiles')
        .update(<String, Object?>{
          'nickname': nickname,
          'avatar_skin_id': avatarSkinId,
          'avatar_b64': ?avatarB64,
          'frame_id': frameId,
          'total_score': totalScore,
          'completed_count': completedCount,
          'daily_streak': dailyStreak,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', uid)
        .select()
        .single();
    _me = PlayerProfileSummary.fromMap(updated, currentUserId: uid);
  }

  @override
  Future<List<FriendRelation>> fetchFriendRelations() async {
    final uid = currentUserId;
    if (uid == null) return const <FriendRelation>[];

    final rows = await _client
        .from('friendships')
        .select('user_id, friend_id, status')
        .or('user_id.eq.$uid,friend_id.eq.$uid');

    if (rows.isEmpty) return const <FriendRelation>[];

    final statusByOther = <String, FriendRelationStatus>{};
    for (final row in rows) {
      final a = row['user_id'] as String;
      final b = row['friend_id'] as String;
      final rawStatus = row['status'] as String? ?? 'pending';
      final otherId = a == uid ? b : a;
      if (rawStatus == 'accepted') {
        statusByOther[otherId] = FriendRelationStatus.accepted;
      } else if (a == uid) {
        statusByOther[otherId] = FriendRelationStatus.pendingOutgoing;
      } else {
        statusByOther[otherId] = FriendRelationStatus.pendingIncoming;
      }
    }

    final profiles = await _client
        .from('profiles')
        .select()
        .inFilter('id', statusByOther.keys.toList(growable: false))
        .order('total_score', ascending: false);

    return profiles
        .map((m) {
          final p = PlayerProfileSummary.fromMap(m, currentUserId: uid);
          return FriendRelation(
            profile: p,
            status: statusByOther[p.id] ?? FriendRelationStatus.accepted,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<PlayerProfileSummary?> addFriendByCode(String code) async {
    final uid = currentUserId;
    if (uid == null) return null;
    final clean = code.trim().toUpperCase();
    final target = await _client
        .from('profiles')
        .select()
        .eq('friend_code', clean)
        .maybeSingle();
    if (target == null) return null;
    final friendId = target['id'] as String;
    if (friendId == uid) return null;

    await _client.from('friendships').upsert(<String, Object?>{
      'user_id': uid,
      'friend_id': friendId,
      'status': 'pending',
    });
    return PlayerProfileSummary.fromMap(target, currentUserId: uid);
  }

  @override
  Future<void> acceptFriend(String friendUserId) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client
        .from('friendships')
        .update(<String, Object?>{'status': 'accepted'})
        .eq('user_id', friendUserId)
        .eq('friend_id', uid);
  }

  @override
  Future<void> removeFriend(String friendUserId) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client
        .from('friendships')
        .delete()
        .or(
          'and(user_id.eq.$uid,friend_id.eq.$friendUserId),'
          'and(user_id.eq.$friendUserId,friend_id.eq.$uid)',
        );
  }

  @override
  Future<List<PlayerProfileSummary>> fetchLeaderboard({
    bool friendsOnly = false,
  }) async {
    final uid = currentUserId;
    if (friendsOnly) {
      final relations = await fetchFriendRelations();
      final accepted = relations
          .where((r) => r.status == FriendRelationStatus.accepted)
          .map((r) => r.profile);
      final combined = <PlayerProfileSummary>[
        ...accepted,
        ?_me,
      ]..sort((a, b) => b.totalScore.compareTo(a.totalScore));
      return combined;
    }

    final rows = await _client
        .from('profiles')
        .select()
        .order('total_score', ascending: false)
        .limit(50);

    return rows
        .map((m) => PlayerProfileSummary.fromMap(m, currentUserId: uid))
        .toList(growable: false);
  }

  @override
  Future<MultiplayerRoom> createRoom({
    required RoomMode mode,
    required Puzzle puzzle,
    int? campaignLevelId,
  }) async {
    final me = _me!;
    final code = _randomCode('', 6);

    await _client.from('rooms').insert(<String, Object?>{
      'code': code,
      'mode': mode.name,
      'host_id': me.id,
      'puzzle_json': puzzle.toJson(),
      'campaign_level_id': campaignLevelId,
      'status': RoomStatus.playing.name,
    });

    await _client.from('room_players').insert(<String, Object?>{
      'room_code': code,
      'user_id': me.id,
      'nickname': me.nickname,
      'avatar_skin_id': me.avatarSkinId,
      'frame_id': me.frameId,
      'found_count': 0,
      'mistakes': 0,
    });

    return _fetchRoom(code);
  }

  @override
  Future<MultiplayerRoom> advanceCampaignRoom({
    required String roomCode,
    required int expectedCurrentLevelId,
    required int nextLevelId,
    required Puzzle nextPuzzle,
  }) async {
    // Atomic guard: only advance if the room is still on expectedCurrentLevelId.
    // Prevents two friends clicking "Next" together from skipping a level (+2).
    await _client
        .from('rooms')
        .update(<String, Object?>{
          'puzzle_json': nextPuzzle.toJson(),
          'campaign_level_id': nextLevelId,
          'status': RoomStatus.playing.name,
          'winner_id': null,
        })
        .eq('code', roomCode)
        .eq('campaign_level_id', expectedCurrentLevelId);

    final uid = currentUserId;
    if (uid != null) {
      await _client
          .from('room_players')
          .update(<String, Object?>{
            'found_count': 0,
            'mistakes': 0,
            'elapsed_ms': null,
            'finished': false,
          })
          .eq('room_code', roomCode)
          .eq('user_id', uid);
    }

    return _fetchRoom(roomCode);
  }

  @override
  Future<MultiplayerRoom?> joinRoom(String code) async {
    final me = _me;
    if (me == null) return null;
    final clean = code.trim().toUpperCase();
    final roomRow = await _client
        .from('rooms')
        .select()
        .eq('code', clean)
        .maybeSingle();
    if (roomRow == null) return null;

    await _client.from('room_players').upsert(<String, Object?>{
      'room_code': clean,
      'user_id': me.id,
      'nickname': me.nickname,
      'avatar_skin_id': me.avatarSkinId,
      'frame_id': me.frameId,
    });
    return _fetchRoom(clean);
  }

  Future<MultiplayerRoom> _fetchRoom(String code) async {
    final roomRow = await _client
        .from('rooms')
        .select()
        .eq('code', code)
        .single();
    final puzzle = Puzzle.fromJson(
      roomRow['puzzle_json']! as Map<String, Object?>,
    );
    final playerRows = await _client
        .from('room_players')
        .select()
        .eq('room_code', code);

    return MultiplayerRoom(
      code: code,
      mode: RoomMode.fromName(roomRow['mode'] as String? ?? 'versus'),
      hostId: roomRow['host_id'] as String? ?? '',
      puzzle: puzzle,
      campaignLevelId: roomRow['campaign_level_id'] as int?,
      status: RoomStatus.fromName(roomRow['status'] as String? ?? 'playing'),
      winnerId: roomRow['winner_id'] as String?,
      players: playerRows
          .map((m) => RoomPlayerState.fromMap(m, puzzle.size))
          .toList(growable: false),
    );
  }

  @override
  Stream<MultiplayerRoom> watchRoom(String code) {
    return _client
        .from('room_players')
        .stream(primaryKey: <String>['room_code', 'user_id'])
        .eq('room_code', code)
        .asyncMap((_) => _fetchRoom(code));
  }

  @override
  Stream<CoopMoveEvent> watchCoopMoves(String code) {
    final existed = _moveControllers.containsKey(code);
    // Closed in disposeRoom(code).
    // ignore: close_sinks
    final controller = _moveControllers.putIfAbsent(
      code,
      StreamController<CoopMoveEvent>.broadcast,
    );
    if (existed) return controller.stream;

    final channel = _client.channel('room_moves_$code');
    channel.onBroadcast(
      event: 'move',
      callback: (payload) {
        final senderId = payload['senderId'] as String? ?? '';
        if (senderId == currentUserId) return;
        controller.add(CoopMoveEvent.fromMap(payload));
      },
    );
    channel.subscribe();
    _moveChannels[code] = channel;
    return controller.stream;
  }

  @override
  Future<void> sendCoopMove(String code, CoopMoveEvent move) async {
    final channel = _moveChannels[code] ?? _client.channel('room_moves_$code');
    _moveChannels[code] = channel;
    await channel.sendBroadcastMessage(
      event: 'move',
      payload: move.toMap(),
    );
  }

  @override
  Future<void> updateMyProgress({
    required String roomCode,
    required int foundCount,
    required int mistakes,
    int? elapsedMs,
    bool finished = false,
  }) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client
        .from('room_players')
        .update(<String, Object?>{
          'found_count': foundCount,
          'mistakes': mistakes,
          'elapsed_ms': ?elapsedMs,
          'finished': finished,
        })
        .eq('room_code', roomCode)
        .eq('user_id', uid);

    if (finished) {
      await _client
          .from('rooms')
          .update(<String, Object?>{
            'status': RoomStatus.finished.name,
            'winner_id': uid,
          })
          .eq('code', roomCode)
          .isFilter('winner_id', null);
    }
  }

  @override
  Future<void> disposeRoom(String code) async {
    await _moveControllers.remove(code)?.close();
    final channel = _moveChannels.remove(code);
    if (channel != null) {
      await _client.removeChannel(channel);
    }
  }
}
