/// 生物群系中文名映射
///
/// 键是 cubiomes 的 biome2str() 返回值（小写英文），
/// 值是中文名。查不到时回退到英文。
const Map<String, String> kBiomeNamesZh = {
  // ── 海洋 ──
  'ocean': '海洋',
  'deep_ocean': '深海',
  'warm_ocean': '暖水海洋',
  'lukewarm_ocean': '温水海洋',
  'deep_lukewarm_ocean': '深层温水海洋',
  'cold_ocean': '冷水海洋',
  'deep_cold_ocean': '深层冷水海洋',
  'frozen_ocean': '冻洋',
  'deep_frozen_ocean': '深层冻洋',

  // ── 平原/森林 ──
  'plains': '平原',
  'sunflower_plains': '向日葵平原',
  'forest': '森林',
  'flower_forest': '繁花森林',
  'birch_forest': '白桦森林',
  'dark_forest': '黑森林',
  'taiga': '针叶林',
  'snowy_taiga': '积雪针叶林',
  'old_growth_pine_taiga': '原始松木针叶林',
  'old_growth_spruce_taiga': '原始云杉针叶林',
  'jungle': '丛林',
  'sparse_jungle': '稀疏丛林',
  'bamboo_jungle': '竹林',
  'mangrove_swamp': '红树林沼泽',

  // ── 干旱 ──
  'desert': '沙漠',
  'savanna': '热带草原',
  'savanna_plateau': '热带高原',
  'windswept_savanna': '风袭热带草原',
  'badlands': '恶地',
  'eroded_badlands': '风蚀恶地',
  'wooded_badlands': '疏林恶地',

  // ── 寒冷 ──
  'snowy_plains': '雪原',
  'ice_spikes': '冰刺之地',
  'snowy_beach': '积雪沙滩',
  'snowy_slopes': '积雪山坡',
  'grove': '雪林',
  'frozen_peaks': '冰封山峰',
  'jagged_peaks': '尖峭山峰',
  'stony_peaks': '裸岩山峰',
  'meadow': '草甸',

  // ── 山地 ──
  'windswept_hills': '风袭丘陵',
  'windswept_gravelly_hills': '风袭砂砾丘陵',
  'windswept_forest': '风袭森林',
  'stony_shore': '石岸',
  'stony_peaks ': '裸岩山峰',

  // ── 河流/沼泽 ──
  'river': '河流',
  'frozen_river': '冻河',
  'swamp': '沼泽',

  // ── 沙滩 ──
  'beach': '沙滩',

  // ── 蘑菇 ──
  'mushroom_fields': '蘑菇岛',

  // ── 下界 ──
  'nether_wastes': '下界荒地',
  'soul_sand_valley': '灵魂沙峡谷',
  'crimson_forest': '绯红森林',
  'warped_forest': '诡异森林',
  'basalt_deltas': '玄武岩三角洲',

  // ── 末地 ──
  'the_end': '末地',
  'small_end_islands': '末地小岛',
  'end_midlands': '末地内陆',
  'end_highlands': '末地高地',
  'end_barrens': '末地荒岛',

  // ── 洞穴/深暗 ──
  'deep_dark': '深暗之域',
  'dripstone_caves': '溶洞',
  'lush_caves': '繁茂洞穴',

  // ── 1.20+ ──
  'cherry_grove': '樱花树林',
  'pale_garden': '苍白之园',
};

/// 把英文群系名翻成中文（查不到返回原值）
String biomeZh(String en) {
  final k = en.toLowerCase().trim();
  return kBiomeNamesZh[k] ?? en;
}
