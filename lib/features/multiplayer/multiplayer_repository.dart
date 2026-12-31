import '../game/domain/domain.dart';
import 'models/mp_models.dart';

/// Abstraction over Supabase Realtime backend and local demo preview fallback.
abstract class MultiplayerRepository {
  bool get isOnlineBackend;

  String? get currentUserId;

  PlayerProfileSummary? get currentProfile;

  Future<PlayerProfileSummary> ensureSignedIn({
    required String nickname,
    required String avatarSkinId,
    required String frameId,
    required int totalScore,
    required int completedCount,
    required int dailyStreak,
    String? avatarB64,
  });

  Future<void> syncProfile({
    required String nickname,
    required String avatarSkinId,
    required String frameId,
    required int totalScore,
    required int completedCount,
    required int dailyStreak,
    String? avatarB64,
  });

  Future<List<FriendRelation>> fetchFriendRelations();

  Future<PlayerProfileSummary?> addFriendByCode(String code);

  Future<void> acceptFriend(String friendUserId);

  Future<void> removeFriend(String friendUserId);

  Future<List<PlayerProfileSummary>> fetchLeaderboard({
    bool friendsOnly = false,
  });

  Future<MultiplayerRoom> createRoom({
    required RoomMode mode,
    required Puzzle puzzle,
    int? campaignLevelId,
  });

  Future<MultiplayerRoom?> joinRoom(String code);

  Future<MultiplayerRoom> advanceCampaignRoom({
    required String roomCode,
    required int expectedCurrentLevelId,
    required int nextLevelId,
    required Puzzle nextPuzzle,
  });

  Stream<MultiplayerRoom> watchRoom(String code);

  Stream<CoopMoveEvent> watchCoopMoves(String code);

  Future<void> sendCoopMove(String code, CoopMoveEvent move);

  Future<void> updateMyProgress({
    required String roomCode,
    required int foundCount,
    required int mistakes,
    int? elapsedMs,
    bool finished = false,
  });

  Future<void> disposeRoom(String code);
}
