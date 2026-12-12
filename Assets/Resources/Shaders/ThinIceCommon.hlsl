// SHARED PIECES OF THE THIN ICE SHADERS (PORTED FROM materiales/*.gdshader). NO TEXTURES: EVERYTHING COMES FROM NOISE.
#ifndef THIN_ICE_COMMON
#define THIN_ICE_COMMON

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

// SET BY Ambience.cs (GODOT: Environment ambient_light_color * energy, fog colour and density)
float3 _TI_Ambient;
float3 _TI_FogColor;
float _TI_FogDensity;

// GODOT IS RIGHT-HANDED WITH THE ROWS GOING TO +Z; THE UNITY BOARD GOES TO -Z. THE NOISE USES GODOT COORDINATES
// SO THE PATTERNS LOOK THE SAME
float3 GodotPos(float3 ws) { return float3(ws.x, ws.y, -ws.z); }

float Azar(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float Azar3(float3 p) { return frac(sin(dot(p, float3(12.9898, 78.233, 37.719))) * 43758.5453); }

float Ruido(float2 p)
{
    float2 i = floor(p);
    float2 f = frac(p);
    f = f * f * (3.0 - 2.0 * f);
    return lerp(lerp(Azar(i), Azar(i + float2(1, 0)), f.x), lerp(Azar(i + float2(0, 1)), Azar(i + float2(1, 1)), f.x), f.y);
}

float Capas(float2 p) { return Ruido(p) * 0.55 + Ruido(p * 2.1 + 7.3) * 0.3 + Ruido(p * 4.7 + 1.9) * 0.15; }

// GLSL mod (ALWAYS POSITIVE), NOT HLSL fmod
float ModG(float x, float y) { return x - y * floor(x / y); }

// GODOT LIGHTING: THE BOARD LIGHTS (MAIN WITH SHADOW + ADDITIONAL DIRECTIONALS) AND A FLAT AMBIENT COLOUR
half4 ShadeBoard(float3 posWS, float3 normalWS, float3 albedo, float metallic, float roughness, float3 emission)
{
    InputData input = (InputData)0;
    input.positionWS = posWS;
    input.normalWS = normalize(normalWS);
    input.viewDirectionWS = GetWorldSpaceNormalizeViewDir(posWS);
    input.shadowCoord = TransformWorldToShadowCoord(posWS);
    input.fogCoord = 0;
    input.vertexLighting = 0;
    input.bakedGI = _TI_Ambient;
    input.normalizedScreenSpaceUV = 0;
    input.shadowMask = 1;

    SurfaceData s = (SurfaceData)0;
    s.albedo = albedo;
    s.metallic = metallic;
    s.specular = 0;
    s.smoothness = 1.0 - roughness;
    s.occlusion = 1;
    s.emission = emission;
    s.alpha = 1;
    s.normalTS = float3(0, 0, 1);
    return UniversalFragmentPBR(input, s);
}

#endif
