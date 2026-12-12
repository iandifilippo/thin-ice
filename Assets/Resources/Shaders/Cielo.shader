// POLAR NIGHT SKY (PORTED 1:1 FROM materiales/cielo.gdshader): DEEP GRADIENT, STARS, A MILKY BAND AND TWO
// AURORA CURTAINS (WAVY LINE WITH FINE RAYS GOING UP). EVERY PACK SETS ITS OWN AURORA COLOURS.
Shader "ThinIce/Cielo"
{
    Properties
    {
        _ColorArriba ("Top", Color) = (0.01, 0.02, 0.05, 1)
        _ColorHorizonte ("Horizon", Color) = (0.03, 0.12, 0.16, 1)
        _ColorAurora ("Aurora", Color) = (0.15, 1, 0.6, 1)
        _ColorAuroraAlto ("Aurora high", Color) = (0.45, 0.25, 1, 1)
        _FuerzaAurora ("Aurora strength", Range(0, 3)) = 1
        _GiroAurora ("Aurora turn", Float) = 0
        _CantidadEstrellas ("Star threshold", Float) = 0.9965
        _BrilloEstrellas ("Star brightness", Float) = 0.9
    }
    SubShader
    {
        Tags { "Queue" = "Background" "RenderType" = "Background" "PreviewType" = "Skybox" "RenderPipeline" = "UniversalPipeline" }
        Cull Off ZWrite Off
        Pass
        {
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float4 _ColorArriba, _ColorHorizonte, _ColorAurora, _ColorAuroraAlto;
                float _FuerzaAurora, _GiroAurora, _CantidadEstrellas, _BrilloEstrellas;
            CBUFFER_END

            struct Attr { float4 positionOS : POSITION; };
            struct Vary { float4 positionCS : SV_POSITION; float3 dir : TEXCOORD0; };

            float Azar3(float3 p) { return frac(sin(dot(p, float3(12.9898, 78.233, 37.719))) * 43758.5453); }
            float Azar2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
            float ModG(float x, float y) { return x - y * floor(x / y); }

            // NOISE THAT REPEATS IN X EVERY periodo: NO SEAM GOING AROUND THE SKY
            float RuidoC(float2 p, float periodo)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                f = f * f * (3.0 - 2.0 * f);
                float x0 = ModG(i.x, periodo);
                float x1 = ModG(i.x + 1.0, periodo);
                return lerp(lerp(Azar2(float2(x0, i.y)), Azar2(float2(x1, i.y)), f.x), lerp(Azar2(float2(x0, i.y + 1.0)), Azar2(float2(x1, i.y + 1.0)), f.x), f.y);
            }

            float3 Cortina(float3 d, float az, float desfase, float baseAlto)
            {
                float t = _Time.y * 0.04;
                float base = baseAlto + 0.07 * sin(az * 2.0 + desfase + t * 3.0) + 0.05 * (RuidoC(float2(az * 3.0 + desfase + t * 2.0, 0.0), 12.0) - 0.5);
                float sobre = d.y - base;
                if (sobre < -0.02) return 0;
                float rayos = RuidoC(float2(az * 40.0 + desfase * 13.0 + t * 6.0, 0.0), 480.0) * 0.6 + RuidoC(float2(az * 110.0 - t * 4.0, 1.0), 1320.0) * 0.4;
                rayos = pow(rayos, 1.6);
                float abajo = smoothstep(-0.02, 0.015, sobre);
                float sube = exp(-max(sobre, 0.0) * 5.5);
                float zona = smoothstep(0.25, 0.7, RuidoC(float2(az * 1.3 + desfase + t, 3.0), 6.0));
                float3 col = lerp(_ColorAurora.rgb, _ColorAuroraAlto.rgb, smoothstep(0.0, 0.25, sobre));
                return col * abajo * sube * (0.25 + rayos) * zona;
            }

            Vary vert(Attr v)
            {
                Vary o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                o.dir = v.positionOS.xyz;
                return o;
            }

            half4 frag(Vary i) : SV_Target
            {
                float3 d = normalize(i.dir);
                d.z = -d.z;   // GODOT COORDINATES (THE BOARD ROWS GO TO +Z THERE)
                float alto = saturate(d.y);
                float3 color = lerp(_ColorHorizonte.rgb, _ColorArriba.rgb, pow(alto, 0.45));
                color = lerp(color, _ColorArriba.rgb * 0.6, smoothstep(0.0, -0.3, d.y));

                float az = atan2(d.x, d.z) * 0.1591549 + 0.5 + _GiroAurora;

                float via = exp(-pow(dot(d, normalize(float3(0.3, 0.55, -0.78))) * 4.0, 2.0));
                float polvo = RuidoC(float2(az * 60.0, d.y * 30.0), 60.0);
                color += float3(0.08, 0.1, 0.16) * via * (0.4 + polvo * 0.6) * step(0.0, d.y);

                float3 celda = floor(d * 220.0);
                float r = Azar3(celda);
                if (r > _CantidadEstrellas && d.y > 0.02)
                {
                    float titila = 0.65 + 0.35 * sin(_Time.y * 1.3 + r * 80.0);
                    color += float3(0.85, 0.92, 1.0) * _BrilloEstrellas * titila * (0.4 + via * 0.6);
                }

                if (d.y > 0.0)
                {
                    float3 aurora = Cortina(d, az, 0.0, 0.16) + Cortina(d, az + 0.37, 2.3, 0.27) * 0.6;
                    color += aurora * _FuerzaAurora * smoothstep(0.0, 0.06, d.y);
                }
                color += _ColorAurora.rgb * 0.05 * exp(-abs(d.y) * 12.0) * _FuerzaAurora;
                return half4(color, 1);
            }
            ENDHLSL
        }
    }
}
