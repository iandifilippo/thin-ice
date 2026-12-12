// SHADOW CASTER AND DEPTH PASSES SHARED BY THE BOARD SHADERS
#ifndef THIN_ICE_SHADOW
#define THIN_ICE_SHADOW
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"

float3 _LightDirection;
float3 _LightPosition;

struct ShadowAttr { float4 positionOS : POSITION; float3 normalOS : NORMAL; };
struct ShadowVary { float4 positionCS : SV_POSITION; };

ShadowVary ShadowVert(ShadowAttr v)
{
    ShadowVary o;
    float3 posWS = TransformObjectToWorld(v.positionOS.xyz);
    float3 nWS = TransformObjectToWorldNormal(v.normalOS);
#if _CASTING_PUNCTUAL_LIGHT_SHADOW
    float3 lightDir = normalize(_LightPosition - posWS);
#else
    float3 lightDir = _LightDirection;
#endif
    float4 cs = TransformWorldToHClip(ApplyShadowBias(posWS, nWS, lightDir));
#if UNITY_REVERSED_Z
    cs.z = min(cs.z, UNITY_NEAR_CLIP_VALUE);
#else
    cs.z = max(cs.z, UNITY_NEAR_CLIP_VALUE);
#endif
    o.positionCS = cs;
    return o;
}

ShadowVary DepthVert(ShadowAttr v)
{
    ShadowVary o;
    o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
    return o;
}

half4 NullFrag(ShadowVary i) : SV_Target { return 0; }
#endif
