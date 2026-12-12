// THE BLOCK (PORTED 1:1 FROM materiales/metal.gdshader): SOLID BRUSHED STEEL, LIGHTER AND WORN ON THE EDGES,
// AN ENGRAVED GLOWING BAND NEAR EACH END, AND A MADE-UP STUDIO REFLECTION SO IT LOOKS HEAVY AT NIGHT.
Shader "ThinIce/Metal"
{
    Properties
    {
        _ColorClaro ("Edge wear", Color) = (0.78, 0.82, 0.88, 1)
        _ColorOscuro ("Metal", Color) = (0.25, 0.27, 0.31, 1)
        _Medio ("Half size", Vector) = (0.5, 1, 0.5, 0)
        _Aspereza ("Roughness", Range(0, 1)) = 0.36
        _ColorGrabado ("Engraving", Color) = (0.45, 0.85, 1, 1)
        _FuerzaGrabado ("Engraving strength", Range(0, 4)) = 1.2
        _FuerzaReflejo ("Reflection strength", Range(0, 2)) = 0.9
        _ColorHorizonte ("Horizon in the reflection", Color) = (0.35, 0.75, 0.9, 1)
        _Destello ("Flash (prism)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" "Queue" = "Geometry" }
        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        CBUFFER_START(UnityPerMaterial)
        float4 _ColorClaro, _ColorOscuro, _Medio, _ColorGrabado, _ColorHorizonte;
        float _Aspereza, _FuerzaGrabado, _FuerzaReflejo, _Destello;
        CBUFFER_END
        ENDHLSL

        HLSLINCLUDE
        #include "ThinIceCommon.hlsl"
        ENDHLSL

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            #pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
            #pragma multi_compile _ _FORWARD_PLUS

            struct Attr { float4 positionOS : POSITION; float3 normalOS : NORMAL; };
            struct Vary
            {
                float4 positionCS : SV_POSITION;
                float3 posLocal : TEXCOORD0;
                float3 normalLocal : TEXCOORD1;
                float3 posWS : TEXCOORD2;
                float3 normalWS : TEXCOORD3;
            };

            Vary vert(Attr v)
            {
                Vary o;
                o.posLocal = v.positionOS.xyz;
                o.normalLocal = v.normalOS;
                o.posWS = TransformObjectToWorld(v.positionOS.xyz);
                o.normalWS = TransformObjectToWorldNormal(v.normalOS);
                o.positionCS = TransformWorldToHClip(o.posWS);
                return o;
            }

            half4 frag(Vary i) : SV_Target
            {
                float3 medio = _Medio.xyz;
                float3 pl = i.posLocal;
                float3 d = medio - abs(pl);
                float3 a = abs(i.normalLocal);
                float lejos = a.x > 0.5 ? min(d.y, d.z) : (a.y > 0.5 ? min(d.x, d.z) : min(d.x, d.y));
                float filo = 1.0 - smoothstep(0.0, 0.09, lejos);

                float rayas = Ruido(float2(pl.x * 90.0 + pl.z * 90.0, pl.y * 3.0)) * 0.5
                    + Ruido(float2(pl.x * 260.0 - pl.z * 200.0, pl.y * 6.0)) * 0.5;
                float mancha = Ruido(pl.xy * 3.0 + pl.zz * 2.0);

                float3 base = _ColorOscuro.rgb * (0.85 + mancha * 0.3 + rayas * 0.12);
                float3 albedo = lerp(base, _ColorClaro.rgb, filo * 0.75);
                float rough = clamp(_Aspereza + (rayas - 0.5) * 0.12 + mancha * 0.1 - filo * 0.18, 0.08, 1.0);

                // ENGRAVING: A LINE AROUND THE PIECE NEAR EACH END (ALONG THE LONG AXIS)
                float largo = max(medio.x, max(medio.y, medio.z));
                float eje = medio.y >= largo - 0.001 ? pl.y : (medio.x >= largo - 0.001 ? pl.x : pl.z);
                float banda = abs(abs(eje) - (largo - 0.16));
                float linea = 1.0 - smoothstep(0.008, 0.016, banda);
                float3 L = medio.y >= largo - 0.001 ? float3(0, 1, 0) : (medio.x >= largo - 0.001 ? float3(1, 0, 0) : float3(0, 0, 1));
                float lado = 1.0 - smoothstep(0.5, 0.9, abs(dot(i.normalLocal, L)));
                float3 emission = _ColorGrabado.rgb * linea * _FuerzaGrabado * lado;

                // STUDIO REFLECTION: LIGHT SKY ABOVE, A BRIGHT BAND ON THE HORIZON AND DARK GROUND
                float3 n = normalize(i.normalWS);
                float3 viewWS = GetWorldSpaceNormalizeViewDir(i.posWS);
                float3 r = reflect(-viewWS, n);
                float cielo = smoothstep(-0.6, 0.9, r.y);
                float franja = exp(-pow((r.y + 0.08) * 5.0, 2.0));
                float luzArriba = pow(saturate(r.y), 6.0);
                float3 entorno = lerp(float3(0.07, 0.09, 0.12), float3(0.3, 0.36, 0.46), cielo) + _ColorHorizonte.rgb * franja * 0.7 + 0.6 * luzArriba;
                float borde = pow(1.0 - saturate(dot(n, viewWS)), 2.0);
                float lisura = 1.0 - rough;
                emission += entorno * albedo * _FuerzaReflejo * (0.55 + borde * 0.8) * (0.4 + lisura) * (1.0 - linea);
                albedo = lerp(albedo, 0.02, linea * 0.8);
                emission += float3(1.0, 0.85, 0.4) * _Destello;
                return ShadeBoard(i.posWS, i.normalWS, albedo, 0.8, rough, emission);
            }
            ENDHLSL
        }

        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode" = "ShadowCaster" }
            ZWrite On ZTest LEqual ColorMask 0
            HLSLPROGRAM
            #pragma vertex ShadowVert
            #pragma fragment NullFrag
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
            #include "ThinIceShadow.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode" = "DepthOnly" }
            ZWrite On ColorMask R
            HLSLPROGRAM
            #pragma vertex DepthVert
            #pragma fragment NullFrag
            #include "ThinIceShadow.hlsl"
            ENDHLSL
        }
    }
}
