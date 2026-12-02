package com.cloudylynx.minecraftallinone

import android.graphics.Color
import android.os.Bundle
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.View
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity

/**
 * 纯 Kotlin 版（不含 Flutter）
 *
 * 这是「如果不用 Flutter 怎么做」的参考实现。
 * 主项目用的是 Flutter + MethodChannel。
 *
 * 地形算法来自 cubiomes (c) 2020 Cubitect，MIT License
 */
class KotlinMainActivity : AppCompatActivity() {

    private lateinit var mapView: BiomeMapView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // ① 初始化 cubiomes
        val ok = NativeMc.init(
            mc = 30,               // MC_1_21 (具体 id 由 versionId 查)
            seed = 0L,
            dim = NativeMc.DIM_OVERWORLD,
        )
        if (!ok) {
            Toast.makeText(this, "初始化失败", Toast.LENGTH_LONG).show()
            return
        }

        // ② 建地图视图
        mapView = BiomeMapView(this)
        setContentView(mapView)

        // ③ 手势：拖动 + 缩放
        val gd = GestureDetector(this, object : GestureDetector.SimpleOnGestureListener() {
            override fun onScroll(
                e1: MotionEvent?, e2: MotionEvent, dx: Float, dy: Float
            ): Boolean {
                mapView.panBy(-dx / mapView.zoom, -dy / mapView.zoom)
                return true
            }
        })
        mapView.setOnTouchListener { _, ev -> gd.onTouchEvent(ev) }

        // ④ 找村庄
        mapView.postDelayed({
            val hits = NativeMc.findStructuresNearby(
                type = 6,        // Village
                centerRx = 0, centerRz = 0,
                radius = 10, maxCount = 48,
            )
            if (hits != null) {
                for (i in 0 until hits.size / 2) {
                    val x = hits[i * 2]
                    val z = hits[i * 2 + 1]
                    if (x != 0L || z != 0L) {
                        mapView.addMark(x.toInt(), z.toInt(), "村庄")
                    }
                }
                mapView.invalidate()
            }
        }, 500)
    }

    /** 极简地图视图（对照 Flutter 版 CustomPainter） */
    private class BiomeMapView(ctx: android.content.Context) : View(ctx) {
        var zoom = 4f
            private set
        private var cx = 0.0
        private var cz = 0.0
        private var cells: IntArray? = null
        private var cw = 0
        private var ch = 0
        private var ox = 0
        private var oz = 0
        private val marks = mutableListOf<Triple<Int, Int, String>>()

        fun panBy(dx: Double, dz: Double) {
            cx += dx
            cz += dz
            reload()
        }

        fun addMark(x: Int, z: Int, label: String) {
            marks.add(Triple(x, z, label))
        }

        private fun reload() {
            val w = (width / zoom).toInt().coerceIn(1, 512)
            val h = (height / zoom).toInt().coerceIn(1, 512)
            ox = (cx - w / 2).toInt()
            oz = (cz - h / 2).toInt()
            cw = w
            ch = h
            cells = NativeMc.genBiomes(
                x = ox, z = oz, w = w, h = h, scale = 4, y = 63
            )
            invalidate()
        }

        override fun onSizeChanged(w: Int, h: Int, ow: Int, oh: Int) {
            super.onSizeChanged(w, h, ow, oh)
            reload()
        }

        override fun onDraw(canvas: android.graphics.Canvas) {
            canvas.drawColor(Color.parseColor("#101418"))
            val c = cells ?: return

            val paint = android.graphics.Paint()
            for (j in 0 until ch) {
                for (i in 0 until cw) {
                    val id = c[j * cw + i]
                    if (id < 0) continue
                    paint.color = NativeMc.biomeColor(id)
                    val px = ((ox + i) - cx + cw / 2.0).toFloat() * zoom
                    val py = ((oz + j) - cz + ch / 2.0).toFloat() * zoom
                    canvas.drawRect(px, py, px + zoom, py + zoom, paint)
                }
            }

            // 画结构标记
            val mp = android.graphics.Paint().apply { color = Color.RED }
            for ((mx, mz, _) in marks) {
                val px = (mx / 4.0 - cx + cw / 2.0).toFloat() * zoom
                val py = (mz / 4.0 - cz + ch / 2.0).toFloat() * zoom
                canvas.drawCircle(px, py, 6f, mp)
            }
        }
    }
}
