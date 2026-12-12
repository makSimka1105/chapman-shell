pragma Singleton
import QtQuick
import Quickshell
import qs.core
import qs.services

Singleton {
    readonly property real cornerRadius: Math.max(0, Appearance.value("geometry.corner_radius"))
    readonly property real windowGap: Math.max(0, Appearance.value("geometry.gap"))
    readonly property real glassOpacity: Appearance.value("glass.opacity")
    readonly property real radiusScale: Math.max(0.2, Math.min(3, cornerRadius / 22))
    readonly property real gapScale: Math.max(0.2, Math.min(4, windowGap / 20))

    readonly property real styleSpacing: Math.max(0.8, Math.min(5.6, Settings.get("style.spacing") ?? 1)) * gapScale
    readonly property real styleRadius: Math.max(0.4, Math.min(1.6, Settings.get("style.radius") ?? 1)) * radiusScale

    readonly property real radiusHairline: 1.5 * styleRadius
    readonly property real radiusThin: 3 * styleRadius
    readonly property real radiusBar: 4 * styleRadius
    readonly property real radiusChip: 12 * styleRadius
    readonly property real radiusBadge: 13 * styleRadius
    readonly property real radiusRow: 14 * styleRadius
    readonly property real radiusMedia: 16 * styleRadius
    readonly property real radiusBackButton: 17 * styleRadius
    readonly property real radiusCard: 18 * styleRadius
    readonly property real radiusPanel: 26 * styleRadius
    readonly property real radiusScreen: 18 * styleRadius

    readonly property real spacingHairline: 2 * styleSpacing
    readonly property real spacingTight: 3 * styleSpacing
    readonly property real spacingSnug: 4 * styleSpacing
    readonly property real spacingCompact: 5 * styleSpacing
    readonly property real spacingSmall: 6 * styleSpacing
    readonly property real spacingMid: 7 * styleSpacing
    readonly property real spacingItem: 8 * styleSpacing
    readonly property real spacingRelaxed: 10 * styleSpacing
    readonly property real spacingMedium: 12 * styleSpacing
    readonly property real spacingLarge: 14 * styleSpacing

    readonly property real hitAreaMargin: -6
    readonly property real marginTight: 6
    readonly property real marginInner: 10
    readonly property real marginMedium: 12
    readonly property real marginRow: 14
    readonly property real marginWide: 16
    readonly property real marginPanel: 18
    readonly property real searchWidth: 716
    readonly property real marginLarge: 20
    readonly property real marginField: 24
    readonly property real marginScreen: 32
    readonly property real homeInsetVertical: 32.5

    function lockClock(screenHeight: real): int { return Math.round(screenHeight * 0.26); }

    readonly property int fontMicro: 10
    readonly property int fontCaption: 11
    readonly property int fontSmall: 12
    readonly property int fontBody: 13
    readonly property int fontMedium: 14
    readonly property int fontLabel: 15
    readonly property int fontSubtitle: 16
    readonly property int fontIcon: 18
    readonly property int fontHeading: 20
    readonly property int fontLarge: 22
    readonly property string fontClockFamily: "Noto Serif Display"
    readonly property int fontDisplay: 24

    readonly property int durationShakeStep: Math.round(80 / motionSpeed)
    readonly property int durationHover: Math.round(120 / motionSpeed)
    readonly property int durationQuick: Math.round(150 / motionSpeed)
    readonly property int durationFast: Math.round(160 / motionSpeed)
    readonly property int durationNormal: Math.round(200 / motionSpeed)
    readonly property int durationPress: Math.round(220 / motionSpeed)
    readonly property int durationFocus: Math.round(230 / motionSpeed)
    readonly property int durationMove: Math.round(260 / motionSpeed)
    readonly property int durationSlow: Math.round(300 / motionSpeed)
    readonly property int durationLong: Math.round(400 / motionSpeed)
    readonly property int durationEntrance: Math.round(460 / motionSpeed)
    readonly property int durationReveal: Math.round(520 / motionSpeed)
    readonly property int durationRing: Math.round(900 / motionSpeed)

    readonly property real motionSpeed: Math.max(0.1, IslandConfig.data.motion.speed)
    readonly property real overshootScale: IslandConfig.data.motion.overshoot
    readonly property real islandDetachGap: IslandConfig.data.motion.detachGap
    readonly property real overshootMild: 1 * overshootScale
    readonly property real overshootSoft: 1.2 * overshootScale
    readonly property real overshootMedium: 1.4 * overshootScale
    readonly property real overshootStrong: 1.5 * overshootScale
    readonly property real overshootSnappy: 3 * overshootScale

    readonly property real listRowHeight: 42
    readonly property real pageHeaderHeight: 44
    readonly property real trackHeight: 8
    readonly property real themesWidth: 1000
    readonly property real themesHeight: 290
    readonly property real themeCardWidth: 200
    readonly property real themeCardHeight: 96
    readonly property real themeDot: 18
    readonly property real wallpaperThumbWidth: 192
    readonly property real wallpaperThumbHeight: 108

    readonly property real sliderHeight: 24
    readonly property real sliderKnob: 16
    readonly property real choiceHeight: 6 * settingsCompact
    readonly property real settingsWidth: 1100
    readonly property real settingsHeight: 720
    readonly property real settingsSidebarWidth: 240
    readonly property real settingsCompact: 5 * styleSpacing
    readonly property real settingsRowHeight: 9 * settingsCompact
    readonly property real settingsControlWidth: 32 * settingsCompact
    readonly property real settingsPageWidth: 720
    readonly property real sidebarItemHeight: 38
    readonly property real sidebarCaptionHeight: 20
    readonly property real settingsGroupGap: 12
    readonly property real settingsSegmentWidth: 56
    readonly property real settingsSegmentHeight: 25
    readonly property real settingsSwatchSize: 18
    readonly property real settingsSwatchRing: 5
    readonly property real settingsTileWidth: 148
    readonly property real settingsTilePreviewHeight: 58
    readonly property real settingsHeaderGlyph: 46
    readonly property real headerIconSize: 64
    readonly property real settingsPercentWidth: 40

    readonly property real iconButtonSize: 30
    readonly property real segmentWidth: 128
    readonly property real segmentHeight: 5 * settingsCompact
    readonly property real dropdownWidth: 150
    readonly property real dropdownRowHeight: 34
    readonly property real widgetRowHeight: 48
    readonly property real settingsValueWidth: 64
}
