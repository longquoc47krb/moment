# Third-party notices

## Vitro (Liquid Glass shader)

`shaders/liquid_glass.frag` is a GLSL port of the glass material and refraction
shader from Vitro, https://github.com/itshedimisawi/vitro
(Apache License 2.0, Copyright the Vitro authors).

Changes made: Jetpack Compose / AGSL replaced by a Flutter fragment shader used
through `ImageFilter.shader` (Impeller only); a single rounded rectangle per
pass (no shape blending, no shadow pass); the blur runs in the engine before
the shader. Material constants are kept as in Vitro. The Dart wrapper is
`lib/core/glass/liquid_glass_layer.dart`.
