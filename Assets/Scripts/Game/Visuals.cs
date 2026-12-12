using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

namespace ThinIce
{
    /// <summary>Palette and URP materials, made once and shared (first version: plain colours; art comes later).</summary>
    public static class Visuals
    {
        public static readonly Color Snow = new(0.9f, 0.94f, 1f);
        public static readonly Color Ice = new(0.55f, 0.8f, 1f);

        public static readonly Dictionary<string, Color> PaintColors = new()
        {
            { "rojo", new Color(0.95f, 0.3f, 0.3f) },
            { "amarillo", new Color(1f, 0.82f, 0.25f) },
            { "verde", new Color(0.35f, 0.85f, 0.4f) },
            { "morado", new Color(0.7f, 0.45f, 0.95f) },
        };

        static readonly Dictionary<string, Material> cache = new();
        static Shader lit;

        static Shader Lit => lit ??= Shader.Find("Universal Render Pipeline/Lit") ?? Shader.Find("Standard");

        public static void MakeTransparent(Material m)
        {
            m.SetFloat("_Surface", 1f);
            m.SetFloat("_Blend", 0f);
            m.SetOverrideTag("RenderType", "Transparent");
            m.SetInt("_SrcBlend", (int)BlendMode.SrcAlpha);
            m.SetInt("_DstBlend", (int)BlendMode.OneMinusSrcAlpha);
            m.SetInt("_ZWrite", 0);
            m.EnableKeyword("_SURFACE_TYPE_TRANSPARENT");
            m.renderQueue = (int)RenderQueue.Transparent;
        }

        // ---------- THE GODOT SHADERS (Resources/Shaders) ----------

        static Shader losa, metal;
        public static Shader LosaShader => losa ??= Shader.Find("ThinIce/Losa");
        public static Shader MetalShader => metal ??= Shader.Find("ThinIce/Metal");

        /// <summary>
        /// A tile material (losa.gdshader). Defaults = Godot's mat_nieve. The key keeps one material per look.
        /// </summary>
        public static Material Losa(string key, Color? cara = null, Color? lado = null, Color? fondo = null, float cristal = 0f,
            float escarcha = 1f, float luzPropia = 0.03f, float alto = 0.3f, float grieta = 0f)
        {
            key = $"losa:{key}:{alto:F2}:{grieta:F0}";
            if (cache.TryGetValue(key, out var m) && m != null) return m;
            m = new Material(LosaShader) { name = key };
            m.SetColor("_ColorCara", cara ?? new Color(0.74f, 0.8f, 0.88f));
            m.SetColor("_ColorLado", lado ?? new Color(0.62f, 0.84f, 0.97f));
            m.SetColor("_ColorFondo", fondo ?? new Color(0.07f, 0.24f, 0.42f));
            m.SetFloat("_Cristal", cristal);
            m.SetFloat("_Escarcha", escarcha);
            m.SetFloat("_LuzPropia", luzPropia);
            m.SetFloat("_Alto", alto);
            m.SetFloat("_Grieta", grieta);
            m.enableInstancing = false;
            cache[key] = m;
            return m;
        }

        /// <summary>Godot casilla.tscn mat_nieve.</summary>
        public static Material Nieve(float alto = 0.3f) => Losa("nieve", alto: alto);

        /// <summary>Godot casilla.tscn mat_hielo (clear ice); cracked = the same with grieta = 1.</summary>
        public static Material Hielo(float alto = 0.3f, bool cracked = false) => Losa("hielo", new Color(0.56f, 0.8f, 0.94f), new Color(0.4f, 0.72f, 0.92f),
            new Color(0.02f, 0.14f, 0.34f), 1f, 0.6f, 0.06f, alto, cracked ? 1f : 0f);

        /// <summary>Godot casilla.tscn mat_pared.</summary>
        public static Material Pared(float alto = 1.6f) => Losa("pared", new Color(0.5f, 0.56f, 0.66f), new Color(0.36f, 0.42f, 0.54f),
            new Color(0.06f, 0.08f, 0.14f), 0f, 0.3f, 0.03f, alto);

        /// <summary>Godot _mat_tinte: the snow shader with other colours and a bit of self light.</summary>
        public static Material Tinte(string key, Color cara, Color lado, Color fondo, float alto = 0.3f) =>
            Losa("tinte_" + key, cara, lado, fondo, 0f, 0f, 0.1f, alto);

        /// <summary>Godot _mat_iman: purple all over.</summary>
        public static Material Iman(float alto = 0.3f) => Losa("iman", new Color(0.68f, 0.5f, 1f), new Color(0.6f, 0.4f, 1f), new Color(0.36f, 0.18f, 0.78f), 0f, 0f, 0.12f, alto);

        /// <summary>The block steel (bloque.tscn): one material per block, its half size tells where the edges are.</summary>
        public static Material NewMetal(Vector3 half)
        {
            var m = new Material(MetalShader) { name = "metal" };
            m.SetColor("_ColorClaro", new Color(0.85f, 0.87f, 0.9f));
            m.SetColor("_ColorOscuro", new Color(0.5f, 0.52f, 0.56f));
            m.SetVector("_Medio", half);
            return m;
        }

        /// <summary>
        /// A plain material like Godot's StandardMaterial3D (albedo, roughness, metallic, emission * energy). With a key it is
        /// shared; without one every call makes a new material (for the ones that pulse on their own).
        /// </summary>
        public static Material Std(string key, Color albedo, float roughness = 1f, Color? emission = null, float energy = 1f, float metallic = 0f, bool transparent = false)
        {
            if (key != null && cache.TryGetValue("std:" + key, out var m) && m != null) return m;
            m = new Material(Lit) { name = key ?? "std", enableInstancing = true };
            m.SetColor("_BaseColor", albedo);
            m.SetFloat("_Smoothness", 1f - roughness);
            m.SetFloat("_Metallic", metallic);
            m.SetFloat("_SpecularHighlights", 1f);
            if (emission.HasValue) SetEmission(m, emission.Value, energy);
            if (transparent) MakeTransparent(m);
            if (key != null) cache["std:" + key] = m;
            return m;
        }

        static Shader unlit;
        public static Shader UnlitShader => unlit ??= Shader.Find("ThinIce/Unlit");

        /// <summary>
        /// Godot SHADING_MODE_UNSHADED: shape 0 solid, 1 round soft mote, 2 water ring. New material every call
        /// unless a key is given (effects fade their own copy).
        /// </summary>
        public static Material Unlit(Color color, int shape = 0, bool additive = false, bool transparent = true, bool doubleSided = false, string key = null)
        {
            if (key != null && cache.TryGetValue("unlit:" + key, out var cached) && cached != null) return cached;
            var m = new Material(UnlitShader) { name = key ?? "unlit", enableInstancing = true };
            m.SetColor("_BaseColor", color);
            m.SetFloat("_Shape", shape);
            m.SetFloat("_SrcBlend", (float)(transparent || additive ? BlendMode.SrcAlpha : BlendMode.One));
            m.SetFloat("_DstBlend", (float)(additive ? BlendMode.One : transparent ? BlendMode.OneMinusSrcAlpha : BlendMode.Zero));
            m.SetFloat("_ZWrite", transparent || additive ? 0f : 1f);
            m.SetFloat("_Cull", doubleSided ? 0f : 2f);
            m.renderQueue = transparent || additive ? (int)RenderQueue.Transparent : (int)RenderQueue.Geometry;
            if (key != null) cache["unlit:" + key] = m;
            return m;
        }

        /// <summary>Godot Efectos.material_mota: a round soft dot that faces the camera.</summary>
        public static Material Mote(Color color, bool additive = false, string key = null) => Unlit(color, 1, additive, true, true, key);

        /// <summary>Sets a URP Lit emission like Godot (colour in sRGB times energy).</summary>
        public static void SetEmission(Material m, Color c, float energy)
        {
            m.EnableKeyword("_EMISSION");
            m.SetVector("_EmissionColor", (Vector4)(c.linear * energy));
        }

        /// <summary>A mesh object (no collider) with a material.</summary>
        public static GameObject Part(Mesh mesh, Transform parent, Vector3 localPos, Material mat, string name = "Part", bool shadows = true)
        {
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            go.transform.localPosition = localPos;
            go.AddComponent<MeshFilter>().sharedMesh = mesh;
            var r = go.AddComponent<MeshRenderer>();
            r.sharedMaterial = mat;
            r.shadowCastingMode = shadows ? ShadowCastingMode.On : ShadowCastingMode.Off;
            return go;
        }

        public static Color PaintColor(string name) => name != null && PaintColors.TryGetValue(name, out var c) ? c : Color.white;
    }
}
