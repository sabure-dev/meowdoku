import 'dart:ui' show Offset;

import '../settings/app_settings_controller.dart';
import 'cat_house_catalog.dart';

/// Growth stage (`0..3`) of the magical cat-tree in the **Оранжерея / Садик**,
/// powered directly by total completed Meowdoku levels!
int catTreeStageForLevels(int completedCount) {
  if (completedCount >= 30) return 3; // Grand cat-tree (cats sit on branches!)
  if (completedCount >= 15) return 2; // Blooming tree
  if (completedCount >= 5) return 1; // Young sapling
  return 0; // Cute two-leaf sprout
}

/// Returns `(currentThreshold, nextThreshold)` for tree growth progress bar.
(int, int?) catTreeProgressBounds(int completedCount) {
  if (completedCount >= 30) return (30, null);
  if (completedCount >= 15) return (15, 30);
  if (completedCount >= 5) return (5, 15);
  return (0, 5);
}

/// Compact serializable snapshot of a player's **Кото-дом** shared with
/// friends via Supabase `profiles.room_snapshot`.
class CatHouseSnapshot {
  const CatHouseSnapshot({
    this.windowId = 'win_sunny',
    this.rugId = 'rug_cream',
    this.bedId = 'bed_box',
    this.bowlId = 'bowl_basic',
    this.accessoryId = 'acc_none',
    this.toys = const <String>{'toy_yarn'},
    this.plants = const <String>{},
    this.catNames = const <String, String>{},
    this.catAccessories = const <String, String>{},
    this.furnitureOffsets = const <String, Offset>{},
    this.treeStage = 0,
    this.likes = 0,
  });

  final String windowId;
  final String rugId;
  final String bedId;
  final String bowlId;
  final String accessoryId;
  final Set<String> toys;
  final Set<String> plants;
  final Map<String, String> catNames;
  final Map<String, String> catAccessories;
  final Map<String, Offset> furnitureOffsets;
  final int treeStage;
  final int likes;

  factory CatHouseSnapshot.fromSettings(AppSettingsController s) {
    return CatHouseSnapshot(
      windowId: s.equippedItemFor(RoomSlot.window),
      rugId: s.equippedItemFor(RoomSlot.rug),
      bedId: s.equippedItemFor(RoomSlot.bed),
      bowlId: s.equippedItemFor(RoomSlot.bowl),
      accessoryId: s.equippedItemFor(RoomSlot.accessory),
      toys: Set<String>.of(s.equippedToys),
      plants: Set<String>.of(s.equippedPlants),
      catNames: Map<String, String>.of(s.catNames),
      catAccessories: Map<String, String>.of(s.catAccessories),
      furnitureOffsets: Map<String, Offset>.of(s.furnitureLayout),
      treeStage: catTreeStageForLevels(s.completedLevels.length),
    );
  }

  factory CatHouseSnapshot.fromJson(
    Map<String, Object?> json, {
    int likes = 0,
  }) {
    Set<String> parseSet(Object? raw, Set<String> fallback) {
      if (raw is List) {
        return raw.whereType<String>().where((e) => e.isNotEmpty).toSet();
      }
      return fallback;
    }

    Map<String, String> parseMap(Object? raw) {
      if (raw is Map) {
        final out = <String, String>{};
        for (final e in raw.entries) {
          if (e.value is String && (e.value as String).isNotEmpty) {
            out['${e.key}'] = e.value as String;
          }
        }
        return out;
      }
      return const <String, String>{};
    }

    Map<String, Offset> parseOffsets(Object? raw) {
      if (raw is Map) {
        final out = <String, Offset>{};
        for (final e in raw.entries) {
          final v = e.value;
          if (v is List && v.length == 2 && v[0] is num && v[1] is num) {
            out['${e.key}'] = Offset(
              (v[0] as num).toDouble(),
              (v[1] as num).toDouble(),
            );
          }
        }
        return out;
      }
      return const <String, Offset>{};
    }

    final acc = json['accessory'] as String? ?? 'acc_none';
    return CatHouseSnapshot(
      windowId: json['window'] as String? ?? 'win_sunny',
      rugId: json['rug'] as String? ?? 'rug_cream',
      bedId: json['bed'] as String? ?? 'bed_box',
      bowlId: json['bowl'] as String? ?? 'bowl_basic',
      accessoryId: acc == 'acc_scarf' ? 'acc_none' : acc,
      toys: parseSet(json['toys'], const <String>{'toy_yarn'}),
      plants: parseSet(json['plants'], const <String>{}),
      catNames: parseMap(json['catNames']),
      catAccessories: parseMap(json['catAccessories']),
      furnitureOffsets: parseOffsets(json['layout']),
      treeStage: (json['treeStage'] as num?)?.toInt().clamp(0, 3) ?? 0,
      likes: likes,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'window': windowId,
    'rug': rugId,
    'bed': bedId,
    'bowl': bowlId,
    'accessory': accessoryId == 'acc_scarf' ? 'acc_none' : accessoryId,
    'toys': toys.toList(growable: false),
    'plants': plants.toList(growable: false),
    'catNames': catNames,
    'catAccessories': catAccessories,
    'layout': <String, List<double>>{
      for (final e in furnitureOffsets.entries)
        e.key: <double>[e.value.dx, e.value.dy],
    },
    'treeStage': treeStage,
  };
}
