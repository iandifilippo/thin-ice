// GODOT UNSHADED MATERIALS: SOLID COLOUR, THE ROUND SOFT MOTE (efectos.gd textura_redonda) OR THE WATER RING (_material_aro).
// _Shape 0 = SOLID, 1 = MOTE, 2 = RING, 3 = SOFT ROUND SHADOW. BLENDING AND CULLING ARE PROPERTIES SO ONE SHADER COVERS THEM ALL.
Shader "ThinIce/Unlit"
{
    Properties
    {
        _BaseColor ("Colour", Color) = (1, 1, 1, 1)
        _Shape ("Shape", Float) = 0
        [Enum(UnityEngine.Rendering.BlendMode)] _SrcBlend ("Src", Float) = 5
        [Enum(UnityEngine.Rendering.BlendMode)] _DstBlend ("Dst", Float) = 10
        [Enum(UnityEngine.Rendering.CullMode)] _Cull ("Cull", Float) = 2
        _ZWrite ("ZWrite", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Transparent" "Queue" = "Transparent" "RenderPipeline" = "UniversalPipeline" "IgnoreProjector" = "True" }
        Pass
        {
            Blend [_SrcBlend] [_DstBlend]
            ZWrite [_ZWrite]
            Cull [_Cull]
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float4 _BaseColor;
                float _Shape;
            CBUFFER_END

            struct Attr { float4 positionOS : POSITION; float2 uv : TEXCOORD0; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct Vary { float4 positionCS : SV_POSITION; float2 uv : TEXCOORD0; };

            Vary vert(Attr v)
            {
                UNITY_SETUP_INSTANCE_ID(v);
                Vary o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                o.uv = v.uv;
                return o;
            }

            half4 frag(Vary i) : SV_Target
            {
                float4 c = _BaseColor;
                float d = distance(i.uv, float2(0.5, 0.5)) / 0.5;
                if (_Shape > 0.5 && _Shape < 1.5)
                {
                    float a = saturate(1.0 - smoothstep(0.35, 1.0, d));
                    c.a *= a * a;
                }
                else if (_Shape > 2.5)
                {
                    c.a *= saturate(1.0 - d);   // SOFT ROUND SHADOW: FULL IN THE CENTRE, NOTHING AT THE EDGE
                }
                else if (_Shape > 1.5)
                {
                    float a = 0.0;
                    if (d < 0.62) a = 0.0;
                    else if (d < 0.8) a = lerp(0.0, 0.9, (d - 0.62) / 0.18);
                    else if (d < 0.9) a = lerp(0.9, 0.25, (d - 0.8) / 0.1);
                    else if (d < 1.0) a = lerp(0.25, 0.0, (d - 0.9) / 0.1);
                    c.a *= a;
                }
                return c;
            }
            ENDHLSL
        }
    }
}
