/// Minecraft 结构类型（对应 cubiomes 的 StructureType 枚举）
///
/// 序号必须和 C 枚举顺序完全一致
class McStructure {
  final int id;
  final String enName;
  final String zhName;

  const McStructure(this.id, this.enName, this.zhName);

  static const all = <McStructure>[
    McStructure(0,  'Feature',        '地物'),
    McStructure(1,  'Desert Pyramid', '沙漠神殿'),
    McStructure(2,  'Jungle Temple',  '丛林神庙'),
    McStructure(4,  'Swamp Hut',      '沼泽小屋'),
    McStructure(5,  'Igloo',          '雪屋'),
    McStructure(6,  'Village',        '村庄'),
    McStructure(7,  'Ocean Ruin',     '海底废墟'),
    McStructure(8,  'Shipwreck',      '沉船'),
    McStructure(9,  'Monument',       '海底神殿'),
    McStructure(10, 'Woodland Mansion', '林地府邸'),
    McStructure(11, 'Pillager Outpost', '掠夺者前哨'),
    McStructure(12, 'Ruined Portal',  '废弃传送门'),
    McStructure(13, 'Ruined Portal (N)', '废弃传送门(下界)'),
    McStructure(14, 'Ancient City',   '远古城市'),
    McStructure(15, 'Buried Treasure', '埋藏的宝藏'),
    McStructure(16, 'Mineshaft',      '废弃矿井'),
    McStructure(17, 'Ravine',         '峡谷'),
    McStructure(18, 'Lava Lake',      '岩浆湖'),
    McStructure(19, 'Stronghold',     '要塞'),
    McStructure(20, 'Desert Well',    '沙漠水井'),
    McStructure(21, 'Geode',          '紫水晶晶洞'),
    McStructure(22, 'Dungeon',        '地牢'),
    McStructure(23, 'Nether Fortress', '下界要塞'),
    McStructure(24, 'Bastion',        '堡垒遗迹'),
    McStructure(25, 'End City',       '末地城'),
    McStructure(26, 'End Gateway',    '末地折跃门'),
    McStructure(27, 'End Island',     '末地岛屿'),
    McStructure(28, 'Trail Ruins',    '考古遗迹'),
    McStructure(29, 'Trial Chambers', '试炼密室'),
    McStructure(30, 'Abandoned Camp', '废弃营地'),
  ];
}
