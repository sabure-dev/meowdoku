import 'package:flutter_test/flutter_test.dart';
import 'package:meowdoku/features/game/domain/domain.dart';
import 'package:meowdoku/features/multiplayer/local_demo_multiplayer_repository.dart';
import 'package:meowdoku/features/multiplayer/models/mp_models.dart';

void main() {
  test('LocalDemoMultiplayerRepository handles friends, leaderboard and rooms',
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

    final added = await repo.addFriendByCode('MEOW-5555');
    expect(added, isNotNull);

    final friends = await repo.fetchFriends();
    expect(friends.any((f) => f.friendCode == 'MEOW-5555'), isTrue);

    final global = await repo.fetchLeaderboard(friendsOnly: false);
    expect(global.first.totalScore >= global.last.totalScore, isTrue);

    final friendsBoard = await repo.fetchLeaderboard(friendsOnly: true);
    expect(friendsBoard.any((p) => p.isMe), isTrue);

    final puzzle = PuzzleGenerator().generate(id: 99, size: 5);
    final room = await repo.createRoom(mode: RoomMode.versus, puzzle: puzzle);
    expect(room.code, isNotEmpty);
    expect(room.players.length, 2);

    await repo.disposeRoom(room.code);
  });
}
