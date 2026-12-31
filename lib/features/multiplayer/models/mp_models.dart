import 'dart:convert';
import 'dart:typed_data';

import '../../game/domain/domain.dart';

/// Supported multiplayer game modes.
enum RoomMode {
  coop('Кооп', 'Решайте одно поле вместе в реальном времени'),
  versus('Гонка', 'Кто быстрее и чище решит одинаковый уровень');

  const RoomMode(this.labelRu, this.descriptionRu);

  final String labelRu;
  final String descriptionRu;

  static RoomMode fromName(String value) {
    return RoomMode.values.firstWhere(
      (m) => m.name == value,
      orElse: () => RoomMode.versus,
    );
  }
}

/// Lifecycle state of a multiplayer room.
enum RoomStatus {
  waiting,
  playing,
  finished;

  static RoomStatus fromName(String value) {
    return RoomStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => RoomStatus.waiting,
    );
  }
}

/// Public profile summary used in Friends lists and Leaderboards.
class PlayerProfileSummary {
  const PlayerProfileSummary({
    required this.id,
    required this.friendCode,
    required this.nickname,
    required this.avatarSkinId,
    required this.frameId,
    required this.totalScore,
    required this.completedCount,
    required this.dailyStreak,
    this.avatarB64,
    this.avatarBytes,
    this.isMe = false,
  });

  static Uint8List? _decodeAvatar(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  factory PlayerProfileSummary.fromMap(
    Map<String, Object?> map, {
    String? currentUserId,
  }) {
    final id = map['id']! as String;
    final avatarB64 = map['avatar_b64'] as String?;
    return PlayerProfileSummary(
      id: id,
      friendCode: map['friend_code'] as String? ?? 'MEOW-0000',
      nickname: map['nickname'] as String? ?? 'Игрок',
      avatarSkinId: map['avatar_skin_id'] as String? ?? 'cat',
      frameId: map['frame_id'] as String? ?? 'gold',
      totalScore: map['total_score'] as int? ?? 0,
      completedCount: map['completed_count'] as int? ?? 0,
      dailyStreak: map['daily_streak'] as int? ?? 0,
      avatarB64: avatarB64,
      avatarBytes: _decodeAvatar(avatarB64),
      isMe: currentUserId != null && id == currentUserId,
    );
  }

  final String id;
  final String friendCode;
  final String nickname;
  final String avatarSkinId;
  final String frameId;
  final int totalScore;
  final int completedCount;
  final int dailyStreak;
  final String? avatarB64;
  final Uint8List? avatarBytes;
  final bool isMe;
}

/// Live participant state inside a Co-op or Versus room.
class RoomPlayerState {
  const RoomPlayerState({
    required this.userId,
    required this.nickname,
    required this.avatarSkinId,
    required this.frameId,
    required this.foundCount,
    required this.totalPets,
    required this.mistakes,
    this.elapsedMs,
    this.finished = false,
  });

  factory RoomPlayerState.fromMap(Map<String, Object?> map, int totalPets) {
    return RoomPlayerState(
      userId: map['user_id']! as String,
      nickname: map['nickname'] as String? ?? 'Игрок',
      avatarSkinId: map['avatar_skin_id'] as String? ?? 'cat',
      frameId: map['frame_id'] as String? ?? 'gold',
      foundCount: map['found_count'] as int? ?? 0,
      totalPets: totalPets,
      mistakes: map['mistakes'] as int? ?? 0,
      elapsedMs: map['elapsed_ms'] as int?,
      finished: map['finished'] as bool? ?? false,
    );
  }

  final String userId;
  final String nickname;
  final String avatarSkinId;
  final String frameId;
  final int foundCount;
  final int totalPets;
  final int mistakes;
  final int? elapsedMs;
  final bool finished;

  RoomPlayerState copyWith({
    int? foundCount,
    int? mistakes,
    int? elapsedMs,
    bool? finished,
  }) {
    return RoomPlayerState(
      userId: userId,
      nickname: nickname,
      avatarSkinId: avatarSkinId,
      frameId: frameId,
      foundCount: foundCount ?? this.foundCount,
      totalPets: totalPets,
      mistakes: mistakes ?? this.mistakes,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      finished: finished ?? this.finished,
    );
  }
}

/// Status of a friendship edge relative to the current user.
enum FriendRelationStatus { accepted, pendingIncoming, pendingOutgoing }

/// Friend row paired with its request status.
class FriendRelation {
  const FriendRelation({
    required this.profile,
    required this.status,
  });

  final PlayerProfileSummary profile;
  final FriendRelationStatus status;
}

/// Active Co-op or Versus room.
class MultiplayerRoom {
  const MultiplayerRoom({
    required this.code,
    required this.mode,
    required this.hostId,
    required this.puzzle,
    required this.status,
    required this.players,
    this.campaignLevelId,
    this.winnerId,
  });

  final String code;
  final RoomMode mode;
  final String hostId;
  final Puzzle puzzle;
  final RoomStatus status;
  final List<RoomPlayerState> players;

  /// Non-null when playing sequential campaign levels together.
  final int? campaignLevelId;

  final String? winnerId;
}

/// Action broadcast between players in Co-op mode.
enum CoopMoveKind {
  placePet,
  removePet,
  toggleCross,
  setCross,
  syncBoard,
  ping,
  reaction,
}

class CoopMoveEvent {
  const CoopMoveEvent({
    required this.row,
    required this.col,
    required this.kind,
    required this.senderId,
    required this.senderName,
    this.value,
    this.boardState,
    this.message,
  });

  factory CoopMoveEvent.fromMap(Map<String, Object?> map) {
    final kindStr = map['kind'] as String? ?? 'toggleCross';
    final kind = CoopMoveKind.values.firstWhere(
      (k) => k.name == kindStr,
      orElse: () => CoopMoveKind.toggleCross,
    );
    final rawState = map['boardState'];
    return CoopMoveEvent(
      row: map['row'] as int? ?? 0,
      col: map['col'] as int? ?? 0,
      kind: kind,
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ?? 'Друг',
      value: map['value'] as bool?,
      boardState: rawState is Map
          ? Map<String, Object?>.from(rawState)
          : null,
      message: map['message'] as String?,
    );
  }

  final int row;
  final int col;
  final CoopMoveKind kind;
  final String senderId;
  final String senderName;

  /// Desired boolean state for [CoopMoveKind.setCross] (`true` = X, `false` = empty).
  final bool? value;

  /// Full board snapshot for [CoopMoveKind.syncBoard] (used by undo/redo/restart).
  final Map<String, Object?>? boardState;

  /// Short emoji/text payload for [CoopMoveKind.reaction].
  final String? message;

  Map<String, Object?> toMap() => <String, Object?>{
    'row': row,
    'col': col,
    'kind': kind.name,
    'senderId': senderId,
    'senderName': senderName,
    'value': ?value,
    'boardState': ?boardState,
    'message': ?message,
  };
}
