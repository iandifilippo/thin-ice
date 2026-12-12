// BOARD TILE (PORTED 1:1 FROM materiales/losa.gdshader). TOP: PACKED SNOW (OR CLEAR ICE WITH Cristal = 1).
// SIDES: ICE THAT DARKENS DOWNWARDS AS IF IT HAD DEPTH. CRACKS (Grieta = 1) WHEN ONLY ONE LANDING IS LEFT.
Shader "ThinIce/Losa"
{
    Properties
    {
        _ColorCara ("Top colour", Color) = (0.74, 0.8, 0.88, 1)
        _ColorLado ("Side colour (top)", Color) = (0.62, 0.84, 0.97, 1)
        _ColorFondo ("Side colour (bottom)", Color) = (0.07, 0.24, 0.42, 1)
        _Cristal ("Clear ice", Range(0, 1)) = 0
        _Escarcha ("Sparkles", Range(0, 2)) = 1
        _Alto ("Plate height", Float) = 0.3
        _LuzPropia ("Self light", Range(0, 1)) = 0.03
        _Grieta ("Cracked", Range(0, 1)) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" "Queue" = "Geometry" }
        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        CBUFFER_START(UnityPerMaterial)
        float4 _ColorCara, _ColorLado, _ColorFondo;
        float _Cristal, _Escarcha, _Alto, _LuzPropia, _Grieta;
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

            // VORONOI CELLS: DISTANCE TO THE EDGE BETWEEN TWO CELLS (THE CRACKS GO THERE)
            float BordeCeldas(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float2 mejor = 0;
                float2 cel = 0;
                float d1 = 8.0;
                for (int y = -1; y <= 1; y++)
                for (int x = -1; x <= 1; x++)
                {
                    float2 g = float2(x, y);
                    float2 o = float2(Azar(i + g), Azar(i + g + 17.0));
                    float2 r = g + o - f;
                    float d = dot(r, r);
                    if (d < d1) { d1 = d; mejor = r; cel = g; }
                }
                float borde = 8.0;
                for (int y2 = -2; y2 <= 2; y2++)
                for (int x2 = -2; x2 <= 2; x2++)
                {
                    float2 g = cel + float2(x2, y2);
                    float2 o = float2(Azar(i + g), Azar(i + g + 17.0));
                    float2 r = g + o - f;
                    if (dot(mejor - r, mejor - r) > 0.0001)
                        borde = min(borde, dot(0.5 * (mejor + r), normalize(r - mejor)));
                }
                return borde;
            }

            half4 frag(Vary i) : SV_Target
            {
                float arriba = smoothstep(0.55, 0.95, i.normalLocal.y);
                float3 gp = GodotPos(i.posWS);
                float2 p = gp.xz;

                // ---- TOP ----
                float n = Capas(p * 3.0);
                float3 nieve = _ColorCara.rgb * (0.88 + n * 0.16);
                float2 orilla = 0.48 - abs(i.posLocal.xz);
                nieve *= 0.9 + 0.1 * smoothstep(0.0, 0.08, min(orilla.x, orilla.y));
                float hondo = Capas(p * 1.6 + 3.0);
                float3 hielo = lerp(_ColorFondo.rgb * 1.5, _ColorLado.rgb, hondo * 0.85);
                float3 cara = lerp(nieve, hielo, _Cristal);

                // ---- SIDE ----
                // MEASURED IN WORLD UNITS: A TALL COLUMN KEEPS ONE EVEN COLOUR AND ONLY DARKENS IN ITS LAST HALF UNIT
                float y01 = saturate(i.posLocal.y / _Alto + 0.5);
                float desdeAbajo = y01 * _Alto, desdeArriba = (1.0 - y01) * _Alto;
                float3 lado = lerp(_ColorFondo.rgb, _ColorLado.rgb, pow(saturate(desdeAbajo / min(_Alto, 0.5)), 0.8));
                lado = lerp(lado, _ColorCara.rgb, (1.0 - smoothstep(0.0, 0.042, desdeArriba)) * 0.6);

                float3 albedo = lerp(lado, cara, arriba);

                float trazo = 0.0;
                if (_Grieta > 0.0)
                {
                    float2 q = p * 2.4 + float2(Ruido(p * 7.0), Ruido(p * 7.0 + 5.0)) * 0.3;
                    float b = BordeCeldas(q);
                    float tramo = smoothstep(0.22, 0.4, Ruido(p * 2.3 + 9.0));
                    float centro = (1.0 - smoothstep(0.0, 0.03, b)) * tramo;
                    float filo = (1.0 - smoothstep(0.028, 0.075, b)) * tramo;
                    trazo = filo * arriba * _Grieta;
                    albedo = lerp(albedo, albedo * 0.7 + float3(0.22, 0.25, 0.27), arriba * _Grieta * 0.6);
                    albedo = lerp(albedo, float3(0.95, 0.98, 1.0), (filo - centro) * arriba * _Grieta);
                    albedo = lerp(albedo, float3(0.02, 0.06, 0.12), centro * arriba * _Grieta);
                }

                // SPARKLES THAT LIGHT UP DEPENDING ON WHERE THE CAMERA LOOKS FROM (TOP ONLY)
                float3 viewWS = GetWorldSpaceNormalizeViewDir(i.posWS);
                float3 viewVS = mul((float3x3)UNITY_MATRIX_V, viewWS);
                float2 celda = floor(p * 40.0);
                float chispa = step(0.985, Azar(celda)) * step(0.82, frac(Azar(celda + 3.1) * 7.0 + dot(viewVS, float3(2.3, 1.7, 3.1))));
                float destello = chispa * arriba * _Escarcha * (1.0 - _Cristal * 0.6);

                float rough = lerp(lerp(0.72, 0.12, _Cristal), 0.38, 1.0 - arriba);
                float fresnel = pow(1.0 - saturate(dot(normalize(i.normalWS), viewWS)), 4.0);
                float3 emission = albedo * _LuzPropia + destello * 1.6 + float3(0.6, 0.85, 1.0) * trazo * 0.45 + _ColorLado.rgb * fresnel * 0.15 * (1.0 - arriba);
                return ShadeBoard(i.posWS, i.normalWS, albedo, 0.0, rough, emission);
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
