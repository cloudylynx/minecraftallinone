package com.cloudylynx.minecraftallinone

/**
 * cubiomes JNI 桥
 *
 * 地形/群系/结构算法来自 cubiomes 与 cubiomes-bedrock（MIT License）
 *   Copyright (c) 2020 Cubitect
 *   https://github.com/Cubitect/cubiomes
 *   https://github.com/FragrantResult186/cubiomes-bedrock
 *
 * 所有坐标单位：
 *   scale=1   方块
 *   scale=4   chunk×4（默认，Minecraft 的群系尺度）
 *   scale=16  chunk
 *   scale=64  region×4
 *   scale=256 region
 */
object NativeMc {

    init {
        System.loadLibrary("mcjni")
    }

    // ── 生命周期 ──
    external fun init(mc: Int, seed: Long, dim: Int): Boolean

    // ── 群系 ──
    external fun getBiomeAt(x: Int, z: Int, scale: Int, y: Int): Int
    external fun genBiomes(x: Int, z: Int, w: Int, h: Int, scale: Int, y: Int): IntArray?
    external fun biomeName(id: Int): String
    external fun biomeColor(id: Int): Int

    // ── 结构 ──
    external fun getStructurePos(type: Int, rx: Int, rz: Int): LongArray
    external fun findStructuresNearby(
        type: Int, centerRx: Int, centerRz: Int, radius: Int, maxCount: Int
    ): LongArray?
    external fun isViableStructure(type: Int, bx: Int, bz: Int): Boolean

    // ── 史莱姆 ──
    external fun isSlimeChunk(cx: Int, cz: Int): Boolean
    external fun genSlimeChunks(cx0: Int, cz0: Int, w: Int, h: Int): ByteArray?
    external fun genHeights(x: Int, z: Int, w: Int, h: Int): FloatArray?

    // ── 版本 ──
    external fun versionCount(): Int
    external fun versionName(i: Int): String?
    external fun versionId(i: Int): Int

    // ── 常量 ──
    const val DIM_NETHER = -1
    const val DIM_OVERWORLD = 0
    const val DIM_END = 1
}
