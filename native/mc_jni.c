/*
 * MinecraftAllInOne - cubiomes JNI 桥
 *
 * 地形/群系/结构算法来自 cubiomes 与 cubiomes-bedrock（MIT License）
 *   Copyright (c) 2020 Cubitect
 *   https://github.com/Cubitect/cubiomes
 *   https://github.com/FragrantResult186/cubiomes-bedrock
 * 完整许可证见仓库 THIRD-PARTY-LICENSES/cubiomes-LICENSE.txt
 *
 * 真实 API（已核对 cubiomes-bedrock 源码）：
 *   void  setupGenerator(Generator*, int mc, uint32_t flags);
 *   void  applySeed(Generator*, int dim, uint64_t seed);
 *   int   getBiomeAt(const Generator*, int scale, int x, int y, int z);
 *   int  *allocCache(const Generator*, Range);
 *   int   genBiomes(const Generator*, int *cache, Range);
 *   int   getStructurePos(int type, int mc, uint64_t seed, int rx, int rz, Pos *pos);
 *   int   isViableStructurePos(int type, Generator*, int bx, int bz, uint32_t flags);
 *   const char *biome2str(int mc, int id);            // util.h
 *   void  initBiomeColors(unsigned char colors[256][3]);  // util.h
 *
 * struct Range { int scale; int x, z, sx, sz; int y, sy; };   // biomenoise.h
 * struct Pos   { int x, z; };                                 // util.h
 */
#include <jni.h>
#include <stdlib.h>
#include <string.h>
#include "generator.h"
#include "biomes.h"
#include "biomenoise.h"
#include "finders.h"
#include "util.h"

/* ── 全局状态 ── */
static Generator       g_gen;
static uint64_t        g_seed   = 0;
static int             g_mc     = MC_1_21;
static int             g_dim    = DIM_OVERWORLD;
static int             g_ready  = 0;
static unsigned char   g_colors[256][3];
static int             g_colors_ready = 0;

static void ensure_colors(void) {
    if (!g_colors_ready) {
        initBiomeColors(g_colors);
        g_colors_ready = 1;
    }
}

/* ══════════════════════════════════════════════
 *  init(mc, seed, dim) -> boolean
 * ══════════════════════════════════════════════ */
JNIEXPORT jboolean JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_init(
        JNIEnv *env, jclass clazz, jint mc, jlong seed, jint dim) {

    if (mc <= MC_UNDEF || mc > MC_NEWEST) return JNI_FALSE;
    if (dim != DIM_OVERWORLD && dim != DIM_NETHER && dim != DIM_END) {
        dim = DIM_OVERWORLD;
    }

    setupGenerator(&g_gen, mc, 0);
    applySeed(&g_gen, dim, (uint64_t) seed);

    g_mc    = mc;
    g_seed  = (uint64_t) seed;
    g_dim   = dim;
    g_ready = 1;
    ensure_colors();
    return JNI_TRUE;
}

/* ══════════════════════════════════════════════
 *  getBiomeAt(x, z, scale, y) -> int（-1 失败）
 * ══════════════════════════════════════════════ */
JNIEXPORT jint JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_getBiomeAt(
        JNIEnv *env, jclass clazz, jint x, jint z, jint scale, jint y) {

    if (!g_ready) return -1;
    if (scale != 1 && scale != 4 && scale != 16 && scale != 64 && scale != 256) {
        scale = 4;
    }
    return (jint) getBiomeAt(&g_gen, scale, x, y, z);
}

/* ══════════════════════════════════════════════
 *  genBiomes(x, z, w, h, scale, y) -> int[]
 * ══════════════════════════════════════════════ */
JNIEXPORT jintArray JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_genBiomes(
        JNIEnv *env, jclass clazz,
        jint x, jint z, jint w, jint h, jint scale, jint y) {

    if (!g_ready || w <= 0 || h <= 0 || w > 2048 || h > 2048) return NULL;
    if (scale != 1 && scale != 4 && scale != 16 && scale != 64 && scale != 256) {
        scale = 4;
    }

    const size_t n = (size_t) w * (size_t) h;
    jint *buf = (jint *) malloc(sizeof(jint) * n);
    if (!buf) return NULL;

    int ok = 0;

    if (0) {
        /* 占位：scale==1 也走 genBiomes（voronoi 采样快得多） */
    } else {
        Range r;
        r.scale = scale;
        r.x = x;  r.z = z;
        r.sx = w; r.sz = h;
        r.y = y;  r.sy = 0;

        int *cache = allocCache(&g_gen, r);
        if (cache) {
            /* ★ genBiomes 成功返回 0，失败返回非零（含 -1） */
            int err = genBiomes(&g_gen, cache, r);
            if (err == 0) {
                memcpy(buf, cache, sizeof(jint) * n);
                ok = 1;
            }
            free(cache);
        }
    }

    jintArray out = NULL;
    if (ok) {
        out = (*env)->NewIntArray(env, (jsize) n);
        if (out) (*env)->SetIntArrayRegion(env, out, 0, (jsize) n, buf);
    }
    free(buf);
    return out;
}

/* ══════════════════════════════════════════════
 *  getStructurePos(type, rx, rz) -> long[3] = {x, z, valid}
 * ══════════════════════════════════════════════ */
JNIEXPORT jlongArray JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_getStructurePos(
        JNIEnv *env, jclass clazz, jint type, jint rx, jint rz) {

    jlong res[3] = {0, 0, 0};

    if (g_ready) {
        Pos p;
        memset(&p, 0, sizeof(p));
        int ok = getStructurePos(type, g_mc, g_seed, rx, rz, &p);
        if (ok && p.x != 0 && p.z != 0) {
            res[0] = p.x;
            res[1] = p.z;
            res[2] = 1;
        }
    }

    jlongArray out = (*env)->NewLongArray(env, 3);
    if (out) (*env)->SetLongArrayRegion(env, out, 0, 3, res);
    return out;
}

/* ══════════════════════════════════════════════
 *  isViableStructure(type, bx, bz) -> boolean
 * ══════════════════════════════════════════════ */
JNIEXPORT jboolean JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_isViableStructure(
        JNIEnv *env, jclass clazz, jint type, jint bx, jint bz) {

    if (!g_ready) return JNI_FALSE;
    return isViableStructurePos(type, &g_gen, bx, bz, 0) ? JNI_TRUE : JNI_FALSE;
}

/* ══════════════════════════════════════════════
 *  findStructuresNearby(type, centerRx, centerRz, radius, maxCount)
 *      -> long[maxCount * 2] = [x1,z1, x2,z2, ...]
 *
 *  一次 JNI 调用扫描整个区域，避免 Kotlin/Dart 侧循环调用 441 次。
 *  未找到的位置填 0。返回实际找到的数量（通过 long[maxCount*2] 全 0 判断）。
 *
 *  radius 单位是 region（1 region = 512 格）
 * ══════════════════════════════════════════════ */
JNIEXPORT jlongArray JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_findStructuresNearby(
        JNIEnv *env, jclass clazz,
        jint type, jint centerRx, jint centerRz, jint radius, jint maxCount) {

    if (!g_ready || radius < 0 || radius > 64) return NULL;
    if (maxCount <= 0 || maxCount > 512) return NULL;

    const size_t n = (size_t) maxCount * 2;
    jlong *res = (jlong *) calloc(n, sizeof(jlong));
    if (!res) return NULL;

    int found = 0;

    /* 按距离中心由近到远扫描（环形），这样先找到的是最近的 */
    for (int ring = 0; ring <= radius && found < maxCount; ring++) {
        for (int dx = -ring; dx <= ring && found < maxCount; dx++) {
            for (int dz = -ring; dz <= ring && found < maxCount; dz++) {
                /* 只扫当前环的外圈 */
                if (ring > 0 && abs(dx) != ring && abs(dz) != ring) continue;

                Pos p;
                memset(&p, 0, sizeof(p));
                int ok = getStructurePos(type, g_mc, g_seed,
                                         centerRx + dx, centerRz + dz, &p);
                if (!ok || p.x == 0 || p.z == 0) continue;

                /* 去重（相邻 region 可能算出同一点） */
                int dup = 0;
                for (int k = 0; k < found; k++) {
                    if (res[k*2] == p.x && res[k*2+1] == p.z) { dup = 1; break; }
                }
                if (dup) continue;

                res[found*2]     = p.x;
                res[found*2 + 1] = p.z;
                found++;
            }
        }
    }

    jlongArray out = (*env)->NewLongArray(env, (jsize) n);
    if (out) (*env)->SetLongArrayRegion(env, out, 0, (jsize) n, res);
    free(res);
    return out;
}

/* ══════════════════════════════════════════════
 *  isSlimeChunk(cx, cz) -> boolean
 * ══════════════════════════════════════════════ */
JNIEXPORT jboolean JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_isSlimeChunk(
        JNIEnv *env, jclass clazz, jint cx, jint cz) {

    if (!g_ready || g_dim != DIM_OVERWORLD) return JNI_FALSE;

    uint64_t rnd = g_seed;
    rnd = rnd * (rnd * 0x5DEECE66DULL + 11) + (uint64_t)(int64_t) cx;
    rnd = rnd * (rnd * 0x5DEECE66DULL + 11) + (uint64_t)(int64_t) cz;
    return (((rnd >> 17) & 1) == 0) ? JNI_TRUE : JNI_FALSE;
}

/* ══════════════════════════════════════════════
 *  genHeights(x, z, w, h) -> float[w*h]
 *  生成地表高度（方块单位），用于 3D 地形
 *
 *  来源：cubiomes 的 mapApproxHeight()
 *    - MC 1.18+  : 用 BiomeNoise 的 NP_DEPTH
 *    - MC B1.8~1.17 : 用 SurfaceNoise
 *    - MC <=B1.7 : 用 SurfaceNoiseBeta
 *    - 下界      : 返回常量 127
 *    - 末地      : 用 mapEndSurfaceHeight
 *
 *  返回 NULL 表示失败（或该维度无高度概念）
 * ══════════════════════════════════════════════ */
JNIEXPORT jfloatArray JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_genHeights(
        JNIEnv *env, jclass clazz, jint x, jint z, jint w, jint h) {

    if (!g_ready || w <= 0 || h <= 0 || w > 1024 || h > 1024) return NULL;

    const size_t n = (size_t) w * (size_t) h;
    float *heights = (float *) malloc(sizeof(float) * n);
    if (!heights) return NULL;
    memset(heights, 0, sizeof(float) * n);

    /* SurfaceNoise 很大（几十个 PerlinNoise），放堆上 */
    SurfaceNoise *sn = NULL;
    if (g_gen.mc >= MC_B1_8 && g_gen.mc < MC_1_18) {
        sn = (SurfaceNoise *) malloc(sizeof(SurfaceNoise));
        if (sn) {
            initSurfaceNoise(sn, g_gen.dim, g_gen.seed);
        }
    }

    int err = mapApproxHeight(heights, NULL, &g_gen, sn, x, z, w, h);

    if (sn) free(sn);

    if (err != 0) {
        /* 非 0 表示该维度/版本不支持（如下界返回 127） */
        for (size_t i = 0; i < n; i++) heights[i] = (float) err;
    }

    jfloatArray out = (*env)->NewFloatArray(env, (jsize) n);
    if (out) (*env)->SetFloatArrayRegion(env, out, 0, (jsize) n, heights);
    free(heights);
    return out;
}

/* ══════════════════════════════════════════════
 *  genSlimeChunks(cx0, cz0, w, h) -> byte[w*h]
 *  批量算史莱姆区块（1=是，0=否）
 *  cx0/cz0 是起始 chunk 坐标，w/h 是 chunk 数量
 * ══════════════════════════════════════════════ */
JNIEXPORT jbyteArray JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_genSlimeChunks(
        JNIEnv *env, jclass clazz,
        jint cx0, jint cz0, jint w, jint h) {

    if (!g_ready || g_dim != DIM_OVERWORLD) return NULL;
    if (w <= 0 || h <= 0 || w > 2048 || h > 2048) return NULL;

    const size_t n = (size_t) w * (size_t) h;
    jbyte *buf = (jbyte *) calloc(n, 1);
    if (!buf) return NULL;

    for (int j = 0; j < h; j++) {
        for (int i = 0; i < w; i++) {
            uint64_t rnd = g_seed;
            rnd = rnd * (rnd * 0x5DEECE66DULL + 11) + (uint64_t)(int64_t)(cx0 + i);
            rnd = rnd * (rnd * 0x5DEECE66DULL + 11) + (uint64_t)(int64_t)(cz0 + j);
            buf[j * w + i] = (((rnd >> 17) & 1) == 0) ? 1 : 0;
        }
    }

    jbyteArray out = (*env)->NewByteArray(env, (jsize) n);
    if (out) (*env)->SetByteArrayRegion(env, out, 0, (jsize) n, buf);
    free(buf);
    return out;
}

/* ══════════════════════════════════════════════
 *  biomeName(id) -> String
 * ══════════════════════════════════════════════ */
JNIEXPORT jstring JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_biomeName(
        JNIEnv *env, jclass clazz, jint id) {

    const char *name = biome2str(g_ready ? g_mc : MC_1_21, (int) id);
    return (*env)->NewStringUTF(env, name ? name : "unknown");
}

/* ══════════════════════════════════════════════
 *  biomeColor(id) -> int (ARGB)
 * ══════════════════════════════════════════════ */
JNIEXPORT jint JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_biomeColor(
        JNIEnv *env, jclass clazz, jint id) {

    ensure_colors();
    if (id < 0 || id > 255) return (jint) 0xFF888888;

    const unsigned char *c = g_colors[id];
    /* 有颜色就用，全 0 表示没定义 */
    if (c[0] == 0 && c[1] == 0 && c[2] == 0) {
        return (jint) 0xFF888888;
    }
    return (jint)(0xFF000000u | ((jint)c[0] << 16) | ((jint)c[1] << 8) | (jint)c[2]);
}

/* ══════════════════════════════════════════════
 *  版本列表
 * ══════════════════════════════════════════════ */
/* cubiomes-bedrock 支持的版本（枚举实际项，已核对 biomes.h）
 * 注意：1.15 不存在（无地形变化）
 *       1.21.5 / 1.21.6 的枚举名是 MC_1_21_50 / MC_1_21_60
 *       还有 MC_26_20 ~ MC_26_60（未来版本，MC_NEWEST = MC_26_60） */
static const struct { int id; const char *name; } kVersions[] = {
    { MC_1_7,     "1.7"    },
    { MC_1_8,     "1.8"    },
    { MC_1_9,     "1.9"    },
    { MC_1_10,    "1.10"   },
    { MC_1_11,    "1.11"   },
    { MC_1_12,    "1.12"   },
    { MC_1_13,    "1.13"   },
    { MC_1_14,    "1.14"   },
    { MC_1_16,    "1.16"   },
    { MC_1_17,    "1.17"   },
    { MC_1_18,    "1.18"   },
    { MC_1_19,    "1.19"   },
    { MC_1_20,    "1.20"   },
    { MC_1_21,    "1.21"   },
    { MC_1_21_50, "1.21.5" },
    { MC_1_21_60, "1.21.6" },
    { MC_26_20,   "26.20"  },
    { MC_26_30,   "26.30"  },
    { MC_26_40,   "26.40"  },
    { MC_26_50,   "26.50"  },
    { MC_26_60,   "26.60"  },
};
#define NVERS ((jint)(sizeof(kVersions)/sizeof(kVersions[0])))

JNIEXPORT jint JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_versionCount(
        JNIEnv *env, jclass clazz) { return NVERS; }

JNIEXPORT jstring JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_versionName(
        JNIEnv *env, jclass clazz, jint i) {
    if (i < 0 || i >= NVERS) return NULL;
    return (*env)->NewStringUTF(env, kVersions[i].name);
}

JNIEXPORT jint JNICALL
Java_com_cloudylynx_minecraftallinone_NativeMc_versionId(
        JNIEnv *env, jclass clazz, jint i) {
    if (i < 0 || i >= NVERS) return -1;
    return (jint) kVersions[i].id;
}
