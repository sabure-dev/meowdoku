import 'dart:async';
import 'dart:math';

import '../game/domain/domain.dart';
import 'models/mp_models.dart';
import 'multiplayer_repository.dart';

/// Local preview implementation used when Supabase credentials are not supplied.
class LocalDemoMultiplayerRepository implements MultiplayerRepository {
  LocalDemoMultiplayerRepository();

  static const String _meId = 'local_me';
  PlayerProfileSummary? _me;
  final List<FriendRelation> _relations = <FriendRelation>[
    const FriendRelation(
      profile: PlayerProfileSummary(
        id: 'demo_anna',
        friendCode: 'MEOW-2048',
        nickname: 'Аня',
        avatarSkinId: 'ginger_cat',
        frameId: 'sunset',
        totalScore: 1480,
        completedCount: 19,
        dailyStreak: 7,
      ),
      status: FriendRelationStatus.accepted,
    ),
    const FriendRelation(
      profile: PlayerProfileSummary(
        id: 'demo_max',
        friendCode: 'MEOW-7712',
        nickname: 'Макс',
        avatarSkinId: 'calico',
        frameId: 'mint',
        totalScore: 960,
        completedCount: 12,
        dailyStreak: 3,
      ),
      status: FriendRelationStatus.pendingIncoming,
    ),
  ];

  final Map<String, MultiplayerRoom> _rooms = <String, MultiplayerRoom>{};
  final Map<String, StreamController<MultiplayerRoom>> _roomStreams =
      <String, StreamController<MultiplayerRoom>>{};
  final Map<String, StreamController<CoopMoveEvent>> _moveStreams =
      <String, StreamController<CoopMoveEvent>>{};
  final Map<String, Timer> _botTimers = <String, Timer>{};

  @override
  bool get isOnlineBackend => false;

  @override
  String? get currentUserId => _meId;

  @override
  PlayerProfileSummary? get currentProfile => _me;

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
    _me = PlayerProfileSummary(
      id: _meId,
      friendCode: 'MEOW-4821',
      nickname: nickname,
      avatarSkinId: avatarSkinId,
      frameId: frameId,
      totalScore: totalScore,
      completedCount: completedCount,
      dailyStreak: dailyStreak,
      avatarB64: avatarB64,
      isMe: true,
    );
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
    await ensureSignedIn(
      nickname: nickname,
      avatarSkinId: avatarSkinId,
      frameId: frameId,
      totalScore: totalScore,
      completedCount: completedCount,
      dailyStreak: dailyStreak,
      avatarB64: avatarB64,
    );
  }

  @override
  Future<List<FriendRelation>> fetchFriendRelations() async {
    return List<FriendRelation>.from(_relations);
  }

  @override
  Future<PlayerProfileSummary?> addFriendByCode(String code) async {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty || clean == 'MEOW-4821') return null;
    if (_relations.any((r) => r.profile.friendCode == clean)) return null;
    final friend = PlayerProfileSummary(
      id: 'demo_${clean.toLowerCase()}',
      friendCode: clean,
      nickname: 'Друг $clean',
      avatarSkinId: 'british',
      frameId: 'lavender',
      totalScore: 540,
      completedCount: 7,
      dailyStreak: 2,
    );
    _relations.add(
      FriendRelation(
        profile: friend,
        status: FriendRelationStatus.pendingOutgoing,
      ),
    );
    return friend;
  }

  @override
  Future<void> acceptFriend(String friendUserId) async {
    final idx = _relations.indexWhere((r) => r.profile.id == friendUserId);
    if (idx < 0) return;
    _relations[idx] = FriendRelation(
      profile: _relations[idx].profile,
      status: FriendRelationStatus.accepted,
    );
  }

  @override
  Future<void> removeFriend(String friendUserId) async {
    _relations.removeWhere((r) => r.profile.id == friendUserId);
  }

  @override
  Future<List<PlayerProfileSummary>> fetchLeaderboard({
    bool friendsOnly = false,
  }) async {
    final accepted = _relations
        .where((r) => r.status == FriendRelationStatus.accepted)
        .map((r) => r.profile);

    final list = <PlayerProfileSummary>[
      ?_me,
      ...accepted,
      if (!friendsOnly) ...const <PlayerProfileSummary>[
        PlayerProfileSummary(
          id: 'demo_lisa',
          friendCode: 'MEOW-9001',
          nickname: 'Лиза',
          avatarSkinId: 'british',
          frameId: 'rainbow',
          totalScore: 2890,
          completedCount: 38,
          dailyStreak: 14,
        ),
        PlayerProfileSummary(
          id: 'demo_artem',
          friendCode: 'MEOW-3141',
          nickname: 'Артём',
          avatarSkinId: 'cat',
          frameId: 'gold',
          totalScore: 2150,
          completedCount: 27,
          dailyStreak: 9,
        ),
      ],
    ]..sort((a, b) => b.totalScore.compareTo(a.totalScore));
    return list;
  }

  @override
  Future<MultiplayerRoom> createRoom({
    required RoomMode mode,
    required Puzzle puzzle,
    int? campaignLevelId,
  }) async {
    final me = _me!;
    final code = 'CAT${100 + Random().nextInt(900)}';
    final room = MultiplayerRoom(
      code: code,
      mode: mode,
      hostId: me.id,
      puzzle: puzzle,
      campaignLevelId: campaignLevelId,
      status: RoomStatus.playing,
      players: <RoomPlayerState>[
        RoomPlayerState(
          userId: me.id,
          nickname: me.nickname,
          avatarSkinId: me.avatarSkinId,
          frameId: me.frameId,
          foundCount: 0,
          totalPets: puzzle.size,
          mistakes: 0,
        ),
        RoomPlayerState(
          userId: 'demo_anna',
          nickname: 'Аня (демо)',
          avatarSkinId: 'ginger_cat',
          frameId: 'sunset',
          foundCount: 0,
          totalPets: puzzle.size,
          mistakes: 0,
        ),
      ],
    );
    _rooms[code] = room;
    _roomStreams[code] = StreamController<MultiplayerRoom>.broadcast();
    _moveStreams[code] = StreamController<CoopMoveEvent>.broadcast();
    _startDemoPacing(code, mode, puzzle);
    return room;
  }

  @override
  Future<MultiplayerRoom> advanceCampaignRoom({
    required String roomCode,
    required int expectedCurrentLevelId,
    required int nextLevelId,
    required Puzzle nextPuzzle,
  }) async {
    final current = _rooms[roomCode]!;
    // Atomic guard: ignore duplicate advance if already moved past expected level.
    if (current.campaignLevelId != expectedCurrentLevelId) {
      return current;
    }
    _botTimers.remove(roomCode)?.cancel();
    final updated = MultiplayerRoom(
      code: current.code,
      mode: current.mode,
      hostId: current.hostId,
      puzzle: nextPuzzle,
      campaignLevelId: nextLevelId,
      status: RoomStatus.playing,
      players: current.players
          .map(
            (p) => RoomPlayerState(
              userId: p.userId,
              nickname: p.nickname,
              avatarSkinId: p.avatarSkinId,
              frameId: p.frameId,
              foundCount: 0,
              totalPets: nextPuzzle.size,
              mistakes: 0,
            ),
          )
          .toList(growable: false),
    );
    _rooms[roomCode] = updated;
    _roomStreams[roomCode]?.add(updated);
    _startDemoPacing(roomCode, updated.mode, nextPuzzle);
    return updated;
  }

  void _startDemoPacing(String code, RoomMode mode, Puzzle puzzle) {
    var botStep = 0;
    _botTimers[code] = Timer.periodic(const Duration(seconds: 7), (timer) {
      final current = _rooms[code];
      if (current == null || current.status == RoomStatus.finished) {
        timer.cancel();
        return;
      }
      if (botStep >= puzzle.size) {
        timer.cancel();
        return;
      }
      if (mode == RoomMode.coop) {
        final coord = puzzle.solutionCoords[botStep];
        _moveStreams[code]?.add(
          CoopMoveEvent(
            row: coord.row,
            col: coord.col,
            kind: CoopMoveKind.placePet,
            senderId: 'demo_anna',
            senderName: 'Аня',
          ),
        );
      } else {
        final players = current.players.map((p) {
          if (p.userId != 'demo_anna') return p;
          final nextCount = (p.foundCount + 1).clamp(0, puzzle.size);
          return p.copyWith(
            foundCount: nextCount,
            finished: nextCount == puzzle.size,
            elapsedMs: (botStep + 1) * 7000,
          );
        }).toList(growable: false);
        final botWon = players.any((p) => p.userId == 'demo_anna' && p.finished);
        _rooms[code] = MultiplayerRoom(
          code: code,
          mode: mode,
          hostId: current.hostId,
          puzzle: current.puzzle,
          campaignLevelId: current.campaignLevelId,
          status: botWon ? RoomStatus.finished : current.status,
          winnerId: botWon ? 'demo_anna' : current.winnerId,
          players: players,
        );
        _roomStreams[code]?.add(_rooms[code]!);
      }
      botStep++;
    });
  }

  @override
  Future<MultiplayerRoom?> joinRoom(String code) async {
    return _rooms[code.trim().toUpperCase()];
  }

  @override
  Stream<MultiplayerRoom> watchRoom(String code) {
    return _roomStreams
        .putIfAbsent(code, StreamController<MultiplayerRoom>.broadcast)
        .stream;
  }

  @override
  Stream<CoopMoveEvent> watchCoopMoves(String code) {
    return _moveStreams
        .putIfAbsent(code, StreamController<CoopMoveEvent>.broadcast)
        .stream;
  }

  @override
  Future<void> sendCoopMove(String code, CoopMoveEvent move) async {}

  @override
  Future<void> updateMyProgress({
    required String roomCode,
    required int foundCount,
    required int mistakes,
    int? elapsedMs,
    bool finished = false,
  }) async {
    final current = _rooms[roomCode];
    if (current == null) return;
    final players = current.players.map((p) {
      if (p.userId != _meId) return p;
      return p.copyWith(
        foundCount: foundCount,
        mistakes: mistakes,
        elapsedMs: elapsedMs,
        finished: finished,
      );
    }).toList(growable: false);

    final winner = current.winnerId ?? (finished ? _meId : null);
    _rooms[roomCode] = MultiplayerRoom(
      code: current.code,
      mode: current.mode,
      hostId: current.hostId,
      puzzle: current.puzzle,
      campaignLevelId: current.campaignLevelId,
      status: winner != null ? RoomStatus.finished : current.status,
      winnerId: winner,
      players: players,
    );
    _roomStreams[roomCode]?.add(_rooms[roomCode]!);
  }

  @override
  Future<void> disposeRoom(String code) async {
    _botTimers.remove(code)?.cancel();
    await _roomStreams.remove(code)?.close();
    await _moveStreams.remove(code)?.close();
    _rooms.remove(code);
  }
}
