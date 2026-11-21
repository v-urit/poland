package com.example.ui.components

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.sp
import com.example.ui.theme.VazirmatnFontFamily

/**
 * Crisp, compact, high-legibility vocalized Persian pronunciation subtitle (تلفظ با اِعراب کامل َ ِ ُ ّ).
 * Always enforces RTL layout direction and generous lineHeight so diacritics never clip vertically.
 */
@Composable
fun PronunciationSubtitle(
    pronunciation: String,
    modifier: Modifier = Modifier,
    fontSize: TextUnit = 12.sp,
    color: Color = MaterialTheme.colorScheme.onSecondaryContainer,
    textAlign: TextAlign = TextAlign.Start,
    fontWeight: FontWeight = FontWeight.Medium
) {
    if (pronunciation.isBlank()) return
    val safeLineHeight = (fontSize.value + 8.5f).sp
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
        Text(
            text = pronunciation,
            fontFamily = VazirmatnFontFamily,
            fontSize = fontSize,
            lineHeight = safeLineHeight,
            fontWeight = fontWeight,
            color = color,
            textAlign = textAlign,
            modifier = modifier
        )
    }
}
