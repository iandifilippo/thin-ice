// NIGHT LAKE WATER (PORTED 1:1 FROM materiales/agua.gdshader): DARK AND CALM, SOFT MOVING LIGHT, SMALL SPARKLES,
// THE AURORA REFLECTED FAR AWAY. WITH BrilloPropio > 0 IT IS LAVA (CRUST WITH GLOWING VEINS).
// LIT ONLY BY ITS OWN COLD MOON LIGHT (GODOT: THE SCENE LIGHT ON LAYER 1), WITH THE SCENE FOG.
Shader "ThinIce/Agua"
{
    Properties
    {
        _ColorProfundo ("Deep", Color) = (0.02, 0.07, 0.15, 1)
        _ColorClaro ("Light", Color) = (0.06, 0.21, 0.33, 1)
        _ColorLuz ("Light pattern", Color) = (0.45, 0.72, 0.85, 1)
        _ColorCielo ("Sky tint", Color) = (0.07, 0.13, 0.26, 1)
        _MezclaCielo ("Sky mix", Float) = 0.7
        _Velocidad ("Speed", Float) = 0.3
        _AlturaOla ("Wave height", Float) = 0.03
        _TamanoOla ("Wave size", Float) = 0.8
        _FuerzaEntramado ("Light pattern strength", Float) = 0.16
        _FuerzaDestellos ("Sparkles", Float) = 0.5
        _DistanciaDetalle ("Detail distance", Float) = 30
        _ColorAurora ("Aurora", Color) = (0.2, 1, 0.6, 1)
        _ColorAuroraAlto ("Aurora high", Color) = (0.5, 0.3, 1, 1)
        _FuerzaAurora ("Aurora strength", Float) = 0
        _BrilloPropio ("Lava glow", Float) = 0
        _LuzDir ("Moon direction (to the light)", Vector) = (0.4, 0.35, 0.85, 0)
        _LuzColor ("Moon colour", Color) = (0.7, 0.82, 1, 1)
        _LuzFuerza ("Moon energy", Float) = 0.35
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" "Queue" = "Geometry" }
        HLSLINCLUDE
        #include "ThinIceCommon.hlsl"
        CBUFFER_START(UnityPerMaterial)
            float4 _ColorProfundo, _ColorClaro, _ColorLuz, _ColorCielo, _ColorAurora, _ColorAuroraAlto, _LuzDir, _LuzColor;
            float _MezclaCielo, _Velocidad, _AlturaOla, _TamanoOla, _FuerzaEntramado, _FuerzaDestellos, _DistanciaDetalle;
            float _FuerzaAurora, _BrilloPropio, _LuzFuerza;
        CBUFFER_END

        struct Attr { float4 positionOS : POSITION; };
        struct Vary { float4 positionCS : SV_POSITION; float3 posWS : TEXCOORD0; float3 gp : TEXCOORD1; };

        float Ola(float2 p, float t)
        {
            return sin(p.x * 1.1 + t) * 0.5 + sin(p.y * 1.4 - t * 1.1) * 0.5 + sin((p.x + p.y) * 0.7 + t * 0.6) * 0.4;
        }

        float Entramado(float2 p, float t)
        {
            float a = Ruido(p * 0.45 + float2(t * 0.15, -t * 0.1));
            float b = Ruido(p * 0.9 - float2(t * 0.08, t * 0.12) + 7.0);
            return smoothstep(0.35, 0.9, a * 0.6 + b * 0.4);
        }

        Vary vert(Attr v)
        {
            Vary o;
            float3 ws = TransformObjectToWorld(v.positionOS.xyz);
            float3 gp = GodotPos(ws);
            ws.y += Ola(gp.xz * _TamanoOla, _Time.y * _Velocidad) * _AlturaOla;
            o.posWS = ws;
            o.gp = gp;
            o.positionCS = TransformWorldToHClip(ws);
            return o;
        }

        ENDHLSL

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            half4 frag(Vary i) : SV_Target
            {
                float T = _Time.y;
                float3 pm = i.gp;
                float2 p = pm.xz * _TamanoOla;
                float t = T * _Velocidad;
                float e = 0.05;
                float dx = Ola(p + float2(e, 0), t) - Ola(p - float2(e, 0), t);
                float dz = Ola(p + float2(0, e), t) - Ola(p - float2(0, e), t);
                // GODOT NORMAL_MAP (0.5 - dx*0.7, 0.5 - dz*0.7, 1): BACK IN UNITY WORLD SPACE (Z FLIPPED)
                float3 nMap = normalize(float3(-dx * 1.4, 1.0, dz * 1.4));

                float3 viewWS = GetWorldSpaceNormalizeViewDir(i.posWS);
                float dist = distance(i.posWS, GetCameraPositionWS());
                float fresnel = pow(1.0 - saturate(viewWS.y), 3.0);
                float h = Ola(p, t) * 0.25 + 0.5;
                float3 base = lerp(_ColorProfundo.rgb, _ColorClaro.rgb, saturate(h * 0.5 + fresnel * 0.7));
                float3 albedo = lerp(base, _ColorCielo.rgb * 0.6, saturate(_MezclaCielo * (0.15 + fresnel)));

                float cerca = 1.0 - smoothstep(_DistanciaDetalle * 0.5, _DistanciaDetalle, dist);
                float fino = Ruido(pm.xz * 7.0 + float2(T * 0.2, -T * 0.15)) * Ruido(pm.xz * 9.0 - float2(T * 0.1, T * 0.25) + 3.0);
                float destello = smoothstep(0.66, 0.82, fino) * (0.6 + 0.4 * sin(T * 1.7 + pm.x * 3.0 + pm.z * 2.0));
                float3 emission = _ColorLuz.rgb * (Entramado(p, t) * _FuerzaEntramado + destello * _FuerzaDestellos) * cerca;

                float lejos = smoothstep(10.0, 40.0, dist);
                float franja = Ruido(float2(pm.x * 0.12 + T * 0.01, pm.z * 0.03)) * 0.7 + Ruido(float2(pm.x * 0.3, pm.z * 0.05 + 3.0)) * 0.3;
                float onda = 0.75 + 0.25 * sin(pm.z * 0.6 + Ola(p, t) * 1.5);
                float3 tono = lerp(_ColorAurora.rgb, _ColorAuroraAlto.rgb, smoothstep(0.3, 0.9, franja));
                emission += tono * lejos * smoothstep(0.3, 0.85, franja) * onda * _FuerzaAurora;

                if (_BrilloPropio > 0.0)
                {
                    float2 q = pm.xz * 0.32;
                    float n = Ruido(q + float2(T * 0.05, T * 0.03)) * 0.65 + Ruido(q * 2.3 - float2(T * 0.07, -T * 0.04) + 5.0) * 0.35;
                    float vena = 1.0 - smoothstep(0.0, 0.055, abs(n - 0.5));
                    float pozo = smoothstep(0.6, 0.76, n);
                    float calor = max(vena, pozo);
                    float pulso = 0.8 + 0.2 * sin(T * 1.6 + n * 12.0);
                    // DARK BASALT CRUST, RED-ORANGE CRACKS; ONLY THE THIN VEINS GET A HOT YELLOW CORE
                    float3 costra = float3(0.018, 0.006, 0.005);
                    float3 caliente = float3(1.0, 0.13, 0.015);
                    float3 blanco = float3(1.0, 0.45, 0.08);
                    albedo = lerp(costra, caliente * 0.4, calor);
                    emission = (lerp(caliente, blanco, vena * 0.45) * calor * 3.0 * pulso + caliente * 0.05) * _BrilloPropio * cerca
                        + caliente * 0.25 * _BrilloPropio * (1.0 - cerca);
                }

                // DIFFUSE ONLY (GODOT: light_specular = 0) FROM THE MOON, PLUS THE FLAT AMBIENT
                float ndl = saturate(dot(nMap, normalize(_LuzDir.xyz)));
                float3 col = albedo * (_TI_Ambient + _LuzColor.rgb * _LuzFuerza * ndl) + emission;
                // EXPONENTIAL FOG LIKE GODOT: FAR WATER MELTS INTO THE HORIZON
                float fog = 1.0 - exp(-dist * _TI_FogDensity);
                col = lerp(col, _TI_FogColor, fog);
                return half4(col, 1);
            }
            ENDHLSL
        }

        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode" = "DepthOnly" }
            ZWrite On ColorMask R
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment DepthFrag
            half4 DepthFrag(Vary i) : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
