// Windows adapter for qs.components.effects.Mask.  Upstream uses a custom
// shader effect; Qt 6's MultiEffect provides the same alpha-mask behavior for
// `layer.effect: Mask { maskSource: ... }`.
import QtQuick
import QtQuick.Effects

MultiEffect {
    maskEnabled: true
    maskThresholdMin: 0.5
    maskSpreadAtMin: 0.5
}
