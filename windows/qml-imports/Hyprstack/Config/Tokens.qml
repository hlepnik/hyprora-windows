pragma Singleton

import QtQuick

// Windows adapter for the upstream Hyprstack Tokens attached type.
// Values are taken from shell/plugin/src/Hyprstack/Config/tokens.hpp,
// appearanceconfig.hpp/cpp, anim.cpp and fontbuilder.cpp. FontBuilder's
// immutable chain is reproduced in QML using Qt.font() and variableAxes.
QtObject {
    id: root

    readonly property real scale: 1.0

    function makeFont(family, pointSize, weight, italic, axes) {
        const size = pointSize > 0 ? Math.trunc(pointSize) : 1;
        const f = Qt.font({
            family: family,
            pointSize: size,
            weight: weight,
            italic: italic === true
        });
        const allAxes = Object.assign({}, axes || {});
        allAxes["opsz"] = size;
        allAxes["wght"] = weight;
        f.variableAxes = allAxes;
        return f;
    }

    function copySpec(spec) {
        return {
            family: spec.family,
            size: spec.size,
            weight: spec.weight,
            italic: spec.italic,
            letterSpacing: spec.letterSpacing || 0,
            letterSpacingAbsolute: spec.letterSpacingAbsolute !== false,
            stretch: spec.stretch || 1,
            capitalization: spec.capitalization || 0,
            vaxes: Object.assign({}, spec.vaxes || {})
        };
    }

    function makeBuilder(spec) {
        const b = {
            family: function(family) {
                const s = copySpec(spec);
                s.family = family;
                return makeBuilder(s);
            },
            size: function(pointSize) {
                const s = copySpec(spec);
                s.size = pointSize > 0 ? Math.trunc(pointSize) : 1;
                s.vaxes["opsz"] = s.size;
                return makeBuilder(s);
            },
            weight: function(weight) {
                const s = copySpec(spec);
                s.weight = weight;
                s.vaxes["wght"] = weight;
                return makeBuilder(s);
            },
            italic: function(on) {
                const s = copySpec(spec);
                s.italic = on !== false;
                return makeBuilder(s);
            },
            stretch: function(stretch) {
                const s = copySpec(spec);
                s.stretch = stretch;
                return makeBuilder(s);
            },
            letterSpacing: function(spacing, absolute) {
                const s = copySpec(spec);
                s.letterSpacing = spacing;
                s.letterSpacingAbsolute = absolute !== false;
                return makeBuilder(s);
            },
            capitalisation: function(cap) {
                const s = copySpec(spec);
                s.capitalization = cap;
                return makeBuilder(s);
            },
            vaxis: function(tag, value) {
                const s = copySpec(spec);
                s.vaxes[tag] = value;
                return makeBuilder(s);
            },
            vaxes: function(axes) {
                const s = copySpec(spec);
                if (axes) {
                    for (const key of Object.keys(axes))
                        s.vaxes[key] = axes[key];
                }
                return makeBuilder(s);
            },
            fill: function(value) {
                return b.vaxis("FILL", value);
            },
            grade: function(value) {
                return b.vaxis("GRAD", value);
            },
            width: function(value) {
                return b.vaxis("wdth", value);
            },
            scale: function(factor) {
                const s = copySpec(spec);
                s.size = Math.trunc(spec.size * factor);
                if (s.size <= 0)
                    s.size = 1;
                s.vaxes["opsz"] = s.size;
                return makeBuilder(s);
            },
            build: function() {
                const f = makeFont(spec.family, spec.size, spec.weight, spec.italic, spec.vaxes);
                try {
                    if (spec.letterSpacing)
                        f.letterSpacing = spec.letterSpacingAbsolute
                            ? spec.letterSpacing
                            : spec.letterSpacing * 100;
                    if (spec.stretch !== 1)
                        f.stretch = spec.stretch;
                    if (spec.capitalization)
                        f.capitalization = spec.capitalization;
                } catch (e) {
                    // Value-type properties not present in this Qt build are optional.
                }
                return f;
            }
        };
        return b;
    }

    function baseSpec(family, size, weight, vaxes, italic) {
        const s = {
            family: family,
            size: size,
            weight: weight,
            italic: italic === true,
            letterSpacing: 0,
            letterSpacingAbsolute: true,
            stretch: 1,
            capitalization: 0,
            vaxes: Object.assign({}, vaxes || {})
        };
        return makeBuilder(s);
    }

    function makeStyle(family, sizes, weights, vaxes, italic) {
        const l = baseSpec(family, sizes[0], weights[0], vaxes, italic);
        const m = baseSpec(family, sizes[1], weights[1], vaxes, italic);
        const s = baseSpec(family, sizes[2], weights[2], vaxes, italic);
        return {
            large: l.build(),
            medium: m.build(),
            small: s.build(),
            builders: {
                large: l,
                medium: m,
                small: s
            }
        };
    }

    function makeIconStyle() {
        const family = "Material Symbols Rounded";
        const vaxes = { "ROND": 25 };
        const xl = baseSpec(family, Math.trunc(48 / 1.33), 400, vaxes, false);
        const l = baseSpec(family, Math.trunc(32 / 1.33), 400, vaxes, false);
        const m = baseSpec(family, Math.trunc(24 / 1.33), 400, vaxes, false);
        const s = baseSpec(family, Math.trunc(20 / 1.33), 400, vaxes, false);
        return {
            extraLarge: xl.build(),
            large: l.build(),
            medium: m.build(),
            small: s.build(),
            builders: {
                extraLarge: xl,
                large: l,
                medium: m,
                small: s
            },
            size: function(pointSize) {
                return baseSpec(family, pointSize, 400, vaxes, false).size(pointSize);
            }
        };
    }

    readonly property var rounding: ({
        extraSmall: 4,
        small: 8,
        medium: 12,
        large: 16,
        largeIncreased: 20,
        extraLarge: 28,
        extraLargeIncreased: 32,
        extraExtraLarge: 48,
        full: 9999
    })

    readonly property var spacing: ({
        extraSmall: 4,
        small: 8,
        medium: 12,
        large: 16,
        largeIncreased: 20,
        extraLarge: 28,
        extraLargeIncreased: 32,
        extraExtraLarge: 48
    })

    readonly property var padding: ({
        extraSmall: 4,
        small: 8,
        medium: 12,
        large: 16,
        largeIncreased: 20,
        extraLarge: 28,
        extraLargeIncreased: 32,
        extraExtraLarge: 48
    })

    readonly property var sizes: ({
        bar: {
            innerWidth: 40 * scale,
            windowPreviewSize: 400 * scale,
            trayMenuWidth: 300 * scale,
            batteryWidth: 250 * scale,
            networkWidth: 320 * scale,
            audioWidth: 320 * scale,
            kbLayoutWidth: 320 * scale
        },
        dashboard: {
            mediaProgressSweep: 180
        },
        sidebar: {
            width: 430 * scale
        },
        session: {
            button: 80 * scale
        },
        utilities: {
            width: 430 * scale,
            toastWidth: 430 * scale
        },
        launcher: {
            itemWidth: 600 * scale,
            itemHeight: 57 * scale
        },
        osd: {
            sliderWidth: 30 * scale,
            sliderHeight: 150 * scale
        }
    })

    readonly property var anim: ({
        durations: {
            small: 200,
            normal: 400,
            large: 600,
            extraLarge: 1000,
            expressiveFastSpatial: 350,
            expressiveDefaultSpatial: 500,
            expressiveSlowSpatial: 650,
            expressiveFastEffects: 150,
            expressiveDefaultEffects: 200,
            expressiveSlowEffects: 300
        },
        emphasized: { type: Easing.BezierSpline, bezierCurve: [0.05, 0, 0.1333333333, 0.06, 0.1666666667, 0.4, 0.2083333333, 0.82, 0.25, 1, 1, 1] },
        emphasizedAccel: { type: Easing.BezierSpline, bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1] },
        emphasizedDecel: { type: Easing.BezierSpline, bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1] },
        standard: { type: Easing.BezierSpline, bezierCurve: [0.2, 0, 0, 1, 1, 1] },
        standardAccel: { type: Easing.BezierSpline, bezierCurve: [0.3, 0, 1, 1, 1, 1] },
        standardDecel: { type: Easing.BezierSpline, bezierCurve: [0, 0, 0, 1, 1, 1] },
        expressiveFastSpatial: { type: Easing.BezierSpline, bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] },
        expressiveDefaultSpatial: { type: Easing.BezierSpline, bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] },
        expressiveSlowSpatial: { type: Easing.BezierSpline, bezierCurve: [0.39, 1.29, 0.35, 0.98, 1, 1] },
        expressiveFastEffects: { type: Easing.BezierSpline, bezierCurve: [0.31, 0.94, 0.34, 1, 1, 1] },
        expressiveDefaultEffects: { type: Easing.BezierSpline, bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1] },
        expressiveSlowEffects: { type: Easing.BezierSpline, bezierCurve: [0.34, 0.88, 0.34, 1, 1, 1] }
    })

    readonly property var font: {
        const sans = "Google Sans Flex";
        const rond = { "ROND": 25 };
        return {
            headline: makeStyle(sans, [32, 28, 24], [500, 500, 500], rond, false),
            title: makeStyle(sans, [22, 16, 14], [500, 500, 500], rond, false),
            body: makeStyle(sans, [16, 14, 12], [400, 400, 400], rond, false),
            label: makeStyle(sans, [14, 12, 11], [500, 500, 400], rond, false),
            mono: makeStyle("Consolas", [16, 14, 12], [400, 400, 400], {}, false),
            icon: makeIconStyle(),
            clock: baseSpec(sans, 14, 400, rond, false),
            workspaces: "sans-serif"
        };
    }
}
