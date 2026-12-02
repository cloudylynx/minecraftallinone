import 'package:flutter/material.dart';

/// Minecraft 结构类型（对应 cubiomes 的 StructureType 枚举）
///
/// 序号必须和 C 枚举顺序完全一致
class McStructure {
  final int id;
  final String enName;
  final String zhName;
  final IconData icon;

  const McStructure(this.id, this.enName, this.zhName, this.icon);

  static const all = <McStructure>[
    McStructure(0,  'Feature',           '地物',       Icons.grass),
    McStructure(1,  'Desert Pyramid',    '沙漠神殿',    Icons.account_balance),
    McStructure(2,  'Jungle Temple',     '丛林神庙',    Icons.holiday_village),
    McStructure(4,  'Swamp Hut',         '沼泽小屋',    Icons.cottage),
    McStructure(5,  'Igloo',             '雪屋',       Icons.ac_unit),
    McStructure(6,  'Village',           '村庄',       Icons.holiday_village),
    McStructure(7,  'Ocean Ruin',        '海底废墟',    Icons.waves),
    McStructure(8,  'Shipwreck',         '沉船',       Icons.sailing),
    McStructure(9,  'Monument',          '海底神殿',    Icons.water),
    McStructure(10, 'Woodland Mansion',  '林地府邸',    Icons.castle),
    McStructure(11, 'Pillager Outpost',  '掠夺者前哨',   Icons.visibility),
    McStructure(12, 'Ruined Portal',     '废弃传送门',   Icons.blur_circular),
    McStructure(13, 'Ruined Portal (N)', '废弃传送门(下界)', Icons.blur_circular),
    McStructure(14, 'Ancient City',      '远古城市',    Icons.temple_buddhist),
    McStructure(15, 'Buried Treasure',   '埋藏的宝藏',   Icons.diamond),
    McStructure(16, 'Mineshaft',         '废弃矿井',    Icons.construction),
    McStructure(17, 'Ravine',            '峡谷',       Icons.terrain),
    McStructure(18, 'Lava Lake',         '岩浆湖',     Icons.local_fire_department),
    McStructure(19, 'Stronghold',        '要塞',       Icons.fort),
    McStructure(20, 'Desert Well',       '沙漠水井',    Icons.water_drop),
    McStructure(21, 'Geode',             '紫水晶晶洞',   Icons.diamond_outlined),
    McStructure(22, 'Dungeon',           '地牢',       Icons.grid_on),
    McStructure(23, 'Nether Fortress',   '下界要塞',    Icons.castle),
    McStructure(24, 'Bastion',           '堡垒遗迹',    Icons.shield),
    McStructure(25, 'End City',          '末地城',     Icons.location_city),
    McStructure(26, 'End Gateway',       '末地折跃门',   Icons.door_front_door),
    McStructure(27, 'End Island',        '末地岛屿',    Icons.landscape),
    McStructure(28, 'Trail Ruins',       '考古遗迹',    Icons.history_edu),
    McStructure(29, 'Trial Chambers',    '试炼密室',    Icons.meeting_room),
    McStructure(30, 'Abandoned Camp',    '废弃营地',    Icons.cabin),
  ];

  /// 按 id 查（找不到返回 null）
  static McStructure? byId(int id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }
}
