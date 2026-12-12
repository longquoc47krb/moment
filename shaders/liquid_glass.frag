// Liquid Glass backdrop shader for Flutter (Impeller).
//
// Ported to GLSL from Vitro (https://github.com/itshedimisawi/vitro),
// Copyright the Vitro authors, licensed under the Apache License 2.0.
// Changes: one rounded rectangle per pass (the whole filtered area), no shape
// blending, no shadow pass (the widget draws its own), blur is done by the
// engine before this shader runs. Material constants are Vitro's.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;        // set by the engine: size of the backdrop texture (px)
uniform float uRadius;     // corner radius (px)
uniform float uBevel;      // refractionHeight (px): how far in the rim bends light
uniform float uDepth;      // refractionAmount (px): pull at the outline
uniform float uDispersion; // colour fringing
uniform float uSaturation;
uniform float uBrightness; // "veil" of the material
uniform float uHighlight;
uniform float uDensity;    // device pixel ratio
uniform vec2 uLight;       // unit vector the light comes from
uniform float uDark;       // 0 light glass, 1 dark glass
uniform vec4 uTint;        // rgb + strength
uniform float uRadiusBottom; // corner radius of the lower corners (px)
uniform sampler2D uTexture;

out vec4 fragColor;

const float LightVeil = 1.32;
const float LightFade = 1.34;
const float LightWash = 0.58;
const float DarkGain = 0.08;
const float DarkVivid = 0.18;
const float DarkLift = 0.19;
const float DarkShade = 1.0;
const float DarkKnee = 0.33;
const float DarkRimGain = 0.35;
const float DarkRimLift = 0.12;
const float LightRim = 0.91;
const float LightRimVivid = 0.2;
const float DarkRimVivid = 0.58;
const float RimFloor = 0.11;

vec3 seen(vec2 p) {
  vec2 q = clamp(p, vec2(0.5), uSize - 0.5) / uSize;
#ifdef IMPELLER_TARGET_OPENGLES
  q.y = 1.0 - q.y;
#endif
  return texture(uTexture, q).rgb;
}

float radiusAt(float y) {
  return min(y < 0.0 ? uRadius : uRadiusBottom, min(uSize.x, uSize.y) * 0.5);
}

void main() {
  vec2 coord = FlutterFragCoord().xy;
  vec2 halfSize = uSize * 0.5;
  vec2 p0 = coord - halfSize;
  float r = radiusAt(p0.y);
  vec2 q = abs(p0) - halfSize + r;
  float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;

  float cover = clamp(0.5 - sd, 0.0, 1.0);

  // Outward normal of the outline.
  vec2 s = vec2(p0.x < 0.0 ? -1.0 : 1.0, p0.y < 0.0 ? -1.0 : 1.0);
  vec2 dir;
  if (q.x > 0.0 && q.y > 0.0) {
    dir = normalize(q) * s;
  } else {
    dir = q.x > q.y ? vec2(s.x, 0.0) : vec2(0.0, s.y);
  }

  // Content is pulled toward the centre: fully at the outline, easing to nothing at the bevel.
  float inset = max(-sd, 0.0);
  float slope = 1.0 - clamp(inset / max(uBevel, 1.0), 0.0, 1.0);
  vec2 shift = -dir * uDepth * slope * slope * slope;

  float fringe = 2.0 * uDispersion;
  vec3 color;
  if (fringe == 0.0 || slope == 0.0) {
    color = seen(coord + shift);
  } else {
    color = vec3(
      seen(coord + shift * (1.0 - fringe)).r,
      seen(coord + shift).g,
      seen(coord + shift * (1.0 + fringe)).b
    );
  }

  vec3 weights = vec3(0.2126, 0.7152, 0.0722);
  color = max(mix(vec3(dot(color, weights)), color, uSaturation), 0.0);

  float facing = dot(dir, uLight);
  float rim = 1.0 - smoothstep(0.75 * uDensity, 1.25 * uDensity, inset);
  float edge = rim * (RimFloor + (1.0 - RimFloor) * abs(facing)) * uHighlight;

  // Both materials are worked out and mixed, so glass can change from one to the other.
  float veil = uBrightness;
  float luma = min(dot(color, weights), 1.0);
  vec3 pale = color * (1.0 + veil);
  vec3 deep = pale;
  if (veil >= 0.0) {
    pale = mix(color, vec3(luma), LightWash * veil) + veil * (LightVeil - LightFade * luma);
    float lift = DarkLift * pow(1.0 - luma, 16.0);
    float shade = DarkShade * pow(max(luma - DarkKnee, 0.0), 1.5);
    vec3 vivid = max(mix(vec3(luma), color, 1.0 + DarkVivid * veil), 0.0);
    deep = max(vivid * (1.0 + DarkGain * veil) + veil * (lift - shade), 0.0);
  }

  vec3 paleSeen = min(pale, 1.0);
  float paleLit = clamp(dot(paleSeen, weights), 0.02, 1.0);
  vec3 paleVivid = max(mix(vec3(paleLit), paleSeen, 1.0 + LightRimVivid * edge), 0.0);
  pale += paleVivid * (1.0 + LightRim * edge * (1.0 - paleLit) / paleLit) - paleSeen;
  vec3 deepSeen = min(deep, 1.0);
  float deepLit = clamp(dot(deepSeen, weights), 0.02, 1.0);
  vec3 deepVivid = max(mix(vec3(deepLit), deepSeen, 1.0 + DarkRimVivid * edge), 0.0);
  deep += max(deepVivid * (1.0 + edge * (DarkRimGain + DarkRimLift / deepLit)) - deepSeen, 0.0);

  color = mix(pale, deep, uDark);
  color = mix(color, uTint.rgb, uTint.a);
  color = clamp(color, 0.0, 1.0);
  fragColor = vec4(color * cover, cover);
}
