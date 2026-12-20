package ir.mestra.app

import android.graphics.*
import kotlin.math.min
import kotlin.random.Random

internal object OraLandscape {
    fun draw(day: Int, done: Boolean, width: Int, height: Int): Bitmap {
        val aspect = (width.toFloat() / height.coerceAtLeast(1)).coerceIn(.35f, 3f)
        val w = min(448f, 448f * aspect)
        val h = min(448f, 448f / aspect)
        val image = Bitmap.createBitmap(w.toInt(), h.toInt(), Bitmap.Config.ARGB_8888)
        val c = Canvas(image)
        val p = Paint(Paint.ANTI_ALIAS_FLAG)
        val unit = min(w,h)
        val mode = (day + if (done) 1 else 0) % 3
        val colors = when (mode) {
            0 -> listOf("#112048","#8071D9","#FBB3CC","#584798","#342B70")
            1 -> listOf("#502957","#EF876B","#FFDF93","#B45350","#762F51")
            else -> listOf("#082743","#157798","#9EEFCF","#27657D","#12415D")
        }.map { Color.parseColor(it) }
        val clamp = Shader.TileMode.CLAMP
        val r = .13f * unit
        c.clipPath(Path().apply { addRoundRect(0f,0f,w,h,r,r,Path.Direction.CW) })
        p.shader = LinearGradient(0f,0f,0f,.74f*h,colors.take(3).toIntArray(),null,clamp)
        c.drawPaint(p)
        p.shader = null
        val rng = Random(day)
        p.color = 0xAAFFFFFF.toInt()
        repeat(23) {
            c.drawCircle(w*rng.nextFloat(), h*(.21f+.31f*rng.nextFloat()), unit*(.001f+.004f*rng.nextFloat()),p)
        }
        val x = .78f*w
        val y = h*(if (mode == 1) .51f else .33f)
        p.shader = RadialGradient(x,y,.23f*unit,0xBBFFF3BD.toInt(),0x00FFF3BD,clamp)
        c.drawPaint(p)
        p.shader = null
        p.color = 0xFFFFF3D0.toInt()
        c.drawCircle(x,y,unit*(if (mode == 1) .13f else .06f),p)
        repeat(3) { i ->
            val base = (.61f + .11f*i)*h
            p.color = if (i == 2) 0xFF101A38.toInt() else colors[3+i]
            val ridge = Path().apply {
                moveTo(0f,h)
                lineTo(0f,base-.12f*h)
                if (mode == 1) {
                    cubicTo(.26f*w,base-.09f*h, .45f*w,base+.24f*h, w,base-.15f*h)
                } else {
                    for (j in 1..8) lineTo(w*j/8f,base-h*.19f*rng.nextFloat())
                }
                lineTo(w,h)
                close()
            }
            c.drawPath(ridge,p)
        }
        if (mode == 2) repeat(16) {
            val tx = (if (it%2 == 0) .02f else .76f)*w + .21f*w*rng.nextFloat()
            val ty = h*.80f
            val a = (.09f+.18f*rng.nextFloat())*unit
            c.drawPath(Path().apply {
                moveTo(tx,ty-a)
                lineTo(tx-a*.22f,ty)
                lineTo(tx+a*.22f,ty)
                close()
            },p)
        }
        val cx = w*.46f
        val cy = h*.49f
        val radius = unit*.207f
        c.translate(cx,cy)
        c.scale(radius,radius)
        p.shader = RadialGradient(0f,0f,1.48f,0xBBD8F8FF.toInt(),0x00D8F8FF,clamp)
        c.drawCircle(0f,0f,1.48f,p)
        p.shader = RadialGradient(-.36f,-.5f,1.58f,
            intArrayOf(Color.WHITE,0xFFF2F6FF.toInt(),0xFF9CAAE8.toInt(),0xFFC9FFF3.toInt()),
            floatArrayOf(0f,.57f,.87f,1f),clamp)
        c.drawCircle(0f,0f,1f,p)
        p.shader = null
        c.rotate(-8f)
        p.color = 0xFF131A39.toInt()
        p.strokeCap = Paint.Cap.ROUND
        for (eye in listOf(-.06f,.49f)) {
            p.strokeWidth = if (done) .11f else .21f
            p.style = Paint.Style.STROKE
            if (done) c.drawArc(eye-.15f,-.15f,eye+.15f,.23f,200f,140f,false,p)
            else c.drawLine(eye,-.23f,eye,.16f,p)
        }
        return image
    }
}
