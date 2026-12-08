
    /**
     * Said after the welcome when the magnitude filter hides part of the catalogue, so the tour's opening numbers
     * match the dots on show (the app opens at M6.3+). Empty at M6.0, where every quake is shown.
     */
    fun shownWords(quakes: List<Quake>, minMag: Double): String {
        if (minMag <= 6.0 + 1e-6) return ""
        val shown = quakes.count { it.mag >= minMag }
        if (shown == quakes.size) return ""
        return String.format(
            Locale.US,
            " Now the %,d of magnitude %.1f or more are on show; lower the magnitude slider to see them all.",
            shown, minMag,
        )
    }
