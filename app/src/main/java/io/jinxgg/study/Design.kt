package io.jinxgg.study

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.text.font.*
import androidx.compose.ui.unit.*

val Night = Color(0xFF151521)
val SurfaceInk = Color(0xFF252538)
val Sand = Color(0xFFFFCF96)
val Paper = Color(0xFFFFF3DF)
val Mist = Color(0xFFC7C4D8)
val Mint = Color(0xFFA3E3CC)
val Palette = darkColorScheme(primary = Sand, background = Night, onBackground = Paper,
    surface = SurfaceInk, onSurface = Paper, onPrimary = Night, onSurfaceVariant = Mist)
val Round = RoundedCornerShape(22.dp)

@Composable
fun Dunes(stops: Int = 0, reached: Int = 0, theme: String = "") {
    Canvas(Modifier.fillMaxWidth().height(110.dp).clip(Round)) {
        val w = size.width
        val h = size.height
        val sky = when (theme) {
            "patrol" -> Color(0xFF303578)
            "survival" -> Color(0xFFA47856)
            "water-share" -> Color(0xFF367780)
            "council-fire" -> Color(0xFF963F46)
            "worm" -> Color(0xFFA85F31)
            else -> Color(0xFF805465)
        }
        drawRect(Brush.verticalGradient(listOf(Color(0xFF282945),sky,Color(0xFFFBAD77))))
        repeat(40) {
            drawCircle(Paper.copy(alpha = .55f), if (it % 4 == 0) 1.dp.toPx() else .55.dp.toPx(),
                Offset(w * ((it*37+9)%100)/100, h * ((it*19+3)%65)/100))
        }
        val sun = Offset(.74f*w,(if (theme == "patrol") .34f else .5f)*h)
        drawCircle(Brush.radialGradient(listOf(Sand.copy(.5f),Color.Transparent),sun,.56f*h),.56f*h,sun)
        drawCircle(Sand,.255f*h,sun)
        val stars = listOf(.09f to .41f,.19f to .25f,.26f to .32f,.28f to .13f,.34f to .18f,.33f to .34f,.39f to .4f,.22f to .45f)
            .map { Offset(it.first*w,it.second*h) }
        (stars + stars.first()).zipWithNext().forEach { (a,b) -> drawLine(Paper.copy(.55f),a,b,1.dp.toPx()) }
        stars.forEach { drawCircle(Paper,2.dp.toPx(),it) }
        fun ridge(start: Float, y1: Float, y2: Float, end: Float, color: Long) {
            drawPath(Path().apply {
                moveTo(0f,h*start)
                cubicTo(w*.37f,h*y1,w*.62f,h*y2,w,h*end)
                lineTo(w,h); lineTo(0f,h); close()
            }, Color(color))
        }
        ridge(.63f,.22f,1.08f,.51f,0xFFDE956A)
        ridge(.52f,1.17f,.36f,.69f,0xFF9D5750)
        ridge(.94f,.33f,1.25f,.65f,0xFF4A3348)
        ridge(.74f,1.19f,.89f,.83f,0xFF292639)
        if (stops > 0) {
            val trail = (0..stops).map { Offset(w*(.08f+.84f*it/stops),h*(if (it%2 == 0) .80f else .69f)) }
            trail.zipWithNext().forEachIndexed { index,(a,b) ->
                drawLine(if (index < reached) Mint else Paper.copy(.45f),a,b,2.dp.toPx())
            }
            trail.forEachIndexed { index,p ->
                drawCircle(Night,if (index == reached) 9.dp.toPx() else 6.dp.toPx(),p)
                drawCircle(if (index <= reached) Mint else Mist,if (index == reached) 6.dp.toPx() else 3.dp.toPx(),p)
            }
        }
    }
}

@Composable
fun Heading(text: String) {
    Text(text, fontFamily = FontFamily.Serif, fontSize = 31.sp, lineHeight = 36.sp, color = Paper)
}
@Composable
fun Label(text: String) {
    Text(text.uppercase(), fontSize = 12.sp, fontWeight = FontWeight.Bold,
        letterSpacing = 1.6.sp, color = Sand)
}
@Composable
fun Panel(content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.fillMaxWidth().background(SurfaceInk,Round).padding(20.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),content = content)
}
@Composable
fun Action(title: String, enabled: Boolean = true, onClick: () -> Unit) {
    Button(onClick, Modifier.fillMaxWidth().heightIn(min = 54.dp), enabled = enabled,
        shape = RoundedCornerShape(16.dp)) { Text(title,fontSize = 17.sp) }
}
@Composable
fun Choice(text: String, onClick: () -> Unit) {
    OutlinedButton(onClick,Modifier.fillMaxWidth().heightIn(min = 52.dp),
        shape = RoundedCornerShape(16.dp),border = BorderStroke(1.dp,Color(0xFF5C596F))) {
        Text(text,color = Paper,fontSize = 17.sp)
    }
}

@Composable
private fun displayFont(): FontFamily {
    val assets = androidx.compose.ui.platform.LocalContext.current.assets
    return remember(assets) {
        FontFamily(android.graphics.Typeface.createFromAsset(assets, "SandsDisplay.ttf"))
    }
}

@Composable
fun Wordmark(modifier: Modifier = Modifier) {
    Text("MUAD’DIB", modifier = modifier, color = Sand, fontFamily = displayFont(), fontSize = 21.sp,
        letterSpacing = 1.5.sp, maxLines = 1, softWrap = false)
}

@Composable
fun DisplayTitle(title: String) {
    Text(title.uppercase(), color = Paper, fontFamily = displayFont(), fontSize = 24.sp,
        lineHeight = 32.sp, letterSpacing = 1.sp)
}
