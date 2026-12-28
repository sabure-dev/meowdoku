import 'package:flutter_test/flutter_test.dart';
import 'package:meowdoku/features/game/domain/domain.dart';
import 'package:meowdoku/features/multiplayer/local_demo_multiplayer_repository.dart';
import 'package:meowdoku/features/multiplayer/models/mp_models.dart';

void main() {
  test('LocalDemoMultiplayerRepository handles friend requests, campaign rooms and leaderboard',
      () async {
    final repo = LocalDemoMultiplayerRepository();
    final me = await repo.ensureSignedIn(
      nickname: 'Тестер',
      avatarSkinId: 'cat',
      frameId: 'gold',
      totalScore: 1200,
      completedCount: 15,
      dailyStreak: 4,
    );
    expect(me.friendCode, startsWith('MEOW-'));

    // Incoming demo request from Max can be accepted.
    var relations = await repo.fetchFriendRelations();
    final incoming = relations.firstWhere(
      (r) => r.status == FriendRelationStatus.pendingIncoming,
    );
    await repo.acceptFriend(incoming.profile.id);
    relations = await repo.fetchFriendRelations();
    expect(
      relations
          .firstWhere((r) => r.profile.id == incoming.profile.id)
          .status,
      FriendRelationStatus.accepted,
    );

    // Sending request by code creates pendingOutgoing, then removable.
    final added = await repo.addFriendByCode('MEOW-5555');
    expect(added, isNotNull);
    await repo.removeFriend(added!.id);
    relations = await repo.fetchFriendRelations();
    expect(relations.any((r) => r.profile.id == added.id), isFalse);

    final global = await repo.fetchLeaderboard(friendsOnly: false);
    expect(global.first.totalScore >= global.last.totalScore, isTrue);

    // Sequential campaign room advances to next level cleanly.
    final p1 = PuzzleGenerator().generate(id: 1, size: 5);
    final p2 = PuzzleGenerator().generate(id: 2, size: 5);
    final room = await repo.createRoom(
      mode: RoomMode.coop,
      puzzle: p1,
      campaignLevelId: 1,
    );
    expect(room.campaignLevelId, 1);

    final nextRoom = await repo.advanceCampaignRoom(
      roomCode: room.code,
      expectedCurrentLevelId: 1,
      nextLevelId: 2,
      nextPuzzle: p2,
    );
    expect(nextRoom.campaignLevelId, 2);
    expect(nextRoom.status, RoomStatus.playing);

    // Duplicate click from the second friend with stale expectedCurrentLevelId=1
    // must NOT jump to level 3 — both friends stay on level 2!
    final p3 = PuzzleGenerator().generate(id: 3, size: 5);
    final duplicate = await repo.advanceCampaignRoom(
      roomCode: room.code,
      expectedCurrentLevelId: 1,
      nextLevelId: 3,
      nextPuzzle: p3,
    );
    expect(duplicate.campaignLevelId, 2);

    await repo.disposeRoom(room.code);
  });

  test('DailyChallenge generates identical valid unique puzzle for same date',
      () {
    final day = DateTime(2026, 12, 28);
    final a = DailyChallenge.forDate(day);
    final b = DailyChallenge.forDate(day);

    expect(a.id, b.id);
    expect(a.regions, b.regions);
    expect(a.solution, b.solution);
    expect(PuzzleSolver.hasUniqueSolution(a.regions), isTrue);
    expect(PuzzleRules.isSolved(a, a.solutionCoords), isTrue);
  });
}
