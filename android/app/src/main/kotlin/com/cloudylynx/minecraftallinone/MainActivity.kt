package com.cloudylynx.minecraftallinone

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.cloudylynx.minecraftallinone/native"

    // cubiomes 不是线程安全的，所有 native 调用串行化
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)

        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()

                val task = Runnable {
                    val (ok, value) = try {
                        true to handle(call.method, args)
                    } catch (t: Throwable) {
                        false to (t.message ?: "native error")
                    }
                    main.post {
                        if (ok) result.success(value)
                        else result.error("NATIVE", value as? String ?: "error", null)
                    }
                }

                if (call.method == "versionList") {
                    main.post { result.success(buildVersionList()) }
                } else {
                    worker.execute(task)
                }
            }
    }

    private fun handle(m: String, a: Map<*, *>): Any? {
        fun i(k: String, d: Int = 0) = (a[k] as? Number)?.toInt() ?: d
        fun l(k: String, d: Long = 0L) = (a[k] as? Number)?.toLong() ?: d

        return when (m) {
            "init" -> NativeMc.init(i("mc"), l("seed"), i("dim"))
            "getBiomeAt" -> NativeMc.getBiomeAt(i("x"), i("z"), i("scale", 4), i("y", 63))
            "genBiomes" -> NativeMc.genBiomes(
                i("x"), i("z"), i("w"), i("h"), i("scale", 4), i("y", 63)
            )
            "biomeName" -> NativeMc.biomeName(i("id"))
            "biomeColor" -> NativeMc.biomeColor(i("id"))
            "getStructurePos" -> NativeMc.getStructurePos(i("type"), i("rx"), i("rz"))
            "findStructuresNearby" -> NativeMc.findStructuresNearby(
                i("type"), i("centerRx"), i("centerRz"), i("radius", 10), i("maxCount", 64)
            )
            "isViableStructure" -> NativeMc.isViableStructure(i("type"), i("bx"), i("bz"))
            "isSlimeChunk" -> NativeMc.isSlimeChunk(i("cx"), i("cz"))
            "genSlimeChunks" -> NativeMc.genSlimeChunks(
                i("cx0"), i("cz0"), i("w"), i("h")
            )
            "genHeights" -> NativeMc.genHeights(i("x"), i("z"), i("w"), i("h"))
            else -> throw IllegalArgumentException("unknown method: $m")
        }
    }

    private fun buildVersionList(): List<Map<String, Any>> {
        val n = NativeMc.versionCount()
        return (0 until n).map {
            mapOf("name" to (NativeMc.versionName(it) ?: "?"), "id" to NativeMc.versionId(it))
        }
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }
}
