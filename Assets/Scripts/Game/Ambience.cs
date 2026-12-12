using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace ThinIce
{
    /// <summary>
    /// The game's mood (ported 1:1 from ambiente.gd): polar night with an aurora, soft snow, dark water and the board
    /// lights. Every pack has its own aurora. The lava packs (volcan) turn the water into lava, the sky burns and embers rise.
    /// </summary>
    public static class GodotLook
    {
        public static float Gain = 2f;
        public static float GammaW = 1f / 2.2f - 1f;
        public static float Light = 1.5f;
    }

    public class Ambience : MonoBehaviour
    {
        public struct AuroraColors { public Color low, high; public float strength; public AuroraColors(Color l, Color h, float s) { low = l; high = h; strength = s; } }

        static AuroraColors A(float r1, float g1, float b1, float r2, float g2, float b2, float s) => new(new Color(r1, g1, b1), new Color(r2, g2, b2), s);

        // AURORA COLOURS PER PACK: [LOW, HIGH, STRENGTH]
        static readonly Dictionary<string, AuroraColors> Auroras = new()
        {
            { "facil", A(0.2f, 1f, 0.55f, 0.2f, 0.75f, 1f, 1f) },
            { "intermedio", A(0.15f, 0.9f, 1f, 0.25f, 0.35f, 1f, 1f) },
            { "dificil", A(0.25f, 1f, 0.5f, 0.6f, 0.25f, 1f, 1.1f) },
            { "puentes", A(0.1f, 1f, 0.75f, 0.15f, 0.85f, 0.35f, 1f) },
            { "troll", A(1f, 0.25f, 0.75f, 0.5f, 0.2f, 1f, 1.1f) },
            { "portales", A(0.7f, 0.3f, 1f, 0.2f, 0.6f, 1f, 1f) },
            { "pintura", A(1f, 0.55f, 0.2f, 0.3f, 0.9f, 0.5f, 1.1f) },
            { "resbaloso", A(0.5f, 0.9f, 1f, 0.8f, 0.9f, 1f, 1f) },
            { "resbaloso2", A(0.6f, 0.95f, 1f, 0.4f, 0.6f, 1f, 1.1f) },
            { "deshielo", A(1f, 0.65f, 0.2f, 1f, 0.2f, 0.45f, 1f) },
            { "deshielo2", A(1f, 0.45f, 0.2f, 0.9f, 0.15f, 0.5f, 1.1f) },
            { "forja", A(1f, 0.45f, 0.15f, 1f, 0.85f, 0.3f, 1f) },
            { "cumbres", A(0.9f, 0.9f, 1f, 0.4f, 0.5f, 1f, 1.1f) },
            { "imposible", A(1f, 0.3f, 0.3f, 0.6f, 0.1f, 0.6f, 1.3f) },
            { "despegue", A(0.4f, 0.9f, 1f, 0.9f, 0.3f, 0.8f, 1.15f) },
            { "quiebre", A(1f, 0.5f, 0.3f, 0.8f, 0.2f, 0.4f, 1.1f) },
            { "rebote", A(1f, 0.85f, 0.3f, 1f, 0.45f, 0.2f, 1.1f) },
            { "expedicion", A(0.4f, 1f, 0.7f, 0.3f, 0.6f, 1f, 1.15f) },
            { "sombra", A(1f, 0.25f, 0.35f, 0.4f, 0.1f, 0.5f, 1.2f) },
            { "aventura", A(0.75f, 0.5f, 1f, 1f, 0.4f, 0.6f, 1.2f) },
            { "mundial", A(1f, 0.85f, 0.4f, 1f, 0.4f, 0.6f, 1.2f) },
            { "maestro", A(0.5f, 0.75f, 1f, 0.3f, 0.4f, 1f, 1.1f) },
            { "relampago", A(1f, 0.9f, 0.3f, 0.4f, 0.7f, 1f, 1.1f) },
            { "travesia", A(0.3f, 0.9f, 0.8f, 0.5f, 0.4f, 1f, 1.1f) },
            { "cumbres2", A(0.9f, 0.9f, 1f, 0.4f, 0.5f, 1f, 1.1f) },
            { "prismas2", A(1f, 0.3f, 0.6f, 0.3f, 0.6f, 1f, 1.2f) },
            { "forja2", A(1f, 0.45f, 0.15f, 1f, 0.85f, 0.3f, 1f) },
            { "portales2", A(0.7f, 0.3f, 1f, 0.2f, 0.6f, 1f, 1f) },
            { "pintura2", A(1f, 0.55f, 0.2f, 0.3f, 0.9f, 0.5f, 1.1f) },
            { "deshielo3", A(1f, 0.65f, 0.2f, 1f, 0.2f, 0.45f, 1f) },
            { "puentes2", A(0.1f, 1f, 0.75f, 0.15f, 0.85f, 0.35f, 1f) },
            { "imanes", A(0.8f, 0.5f, 1f, 0.35f, 0.3f, 1f, 1.1f) },
            { "imanes2", A(0.8f, 0.5f, 1f, 0.35f, 0.3f, 1f, 1.1f) },
            { "archipielago", A(0.7f, 0.55f, 1f, 0.3f, 0.8f, 0.9f, 1.15f) },
            { "prismas", A(1f, 0.3f, 0.6f, 0.3f, 0.6f, 1f, 1.2f) },
            { "mania6", A(0.2f, 0.9f, 0.8f, 0.2f, 0.5f, 1f, 0.9f) },
            { "mania7", A(0.25f, 0.85f, 0.9f, 0.25f, 0.45f, 1f, 0.9f) },
            { "mania8", A(0.3f, 0.8f, 1f, 0.5f, 0.3f, 1f, 0.9f) },
            { "mania9", A(0.35f, 0.7f, 1f, 0.6f, 0.3f, 1f, 0.9f) },
            { "mania10", A(0.4f, 0.6f, 1f, 0.8f, 0.3f, 1f, 0.9f) },
            { "mania12", A(0.5f, 0.5f, 1f, 0.9f, 0.3f, 0.9f, 0.9f) },
            { "mios", A(1f, 0.55f, 0.25f, 1f, 0.25f, 0.6f, 1f) },
        };
        public static readonly AuroraColors AuroraMenu = A(0.2f, 1f, 0.6f, 0.55f, 0.3f, 1f, 1.9f);
        static readonly HashSet<string> LavaPacks = new() { "volcan" };
        public static readonly AuroraColors AuroraLava = A(1f, 0.35f, 0.05f, 0.85f, 0.1f, 0.15f, 0.9f);

        /// <summary>The pack being played ("" = the menu).</summary>
        public static string Pack = "";
        /// <summary>Colours of a sky bought in the shop (null = the pack's own).</summary>
        public static System.Func<Color[]> BoughtSky;

        public static bool IsLava(string pack = null) => LavaPacks.Contains(pack ?? Pack);

        /// <summary>The aurora of a pack ("" = the menu's). A sky bought and set in the shop wins.</summary>
        public static AuroraColors Aurora(string pack)
        {
            if (pack == "editor") pack = "mios";
            var a = pack != null && Auroras.TryGetValue(pack, out var x) ? x : AuroraMenu;
            if (IsLava(pack)) return AuroraLava;
            var bought = BoughtSky?.Invoke();
            if (bought != null && bought.Length >= 2) return new AuroraColors(bought[0], bought[1], a.strength);
            return a;
        }

        public const int SnowAmount = 90;
        public const float SnowHeight = 7f;
        public const float SnowRadius = 14f;

        public static Ambience Current { get; private set; }

        Material sky, water;
        Transform waterT;
        Light main, fill, rim, under;
        Particles snow;
        Volume volume;
        Bloom bloom;
        Tonemapping tone;
        ColorAdjustments adj;
        LiftGammaGain lgg;

        /// <summary>Dev: tries a look live (tonemapper, exposure in stops, the Godot gamma trick on/off, light multiplier).</summary>
        public void TryLook(int mode, float exposure, bool godotGamma, float lights, float contrast, float saturation)
        {
            tone.mode.Override((TonemappingMode)mode);
            adj.postExposure.Override(exposure);
            lgg.active = godotGamma;
            adj.contrast.Override(contrast);
            adj.saturation.Override(saturation);
            GodotLook.Light = lights;
            foreach (var l in new[] { main, fill, rim, under })
                if (l) l.intensity = l.intensity / lastLights * lights;
            lastLights = lights;
        }
        float lastLights = GodotLook.Light;
        GameCamera cam;
        bool lava;
        float nextJet = 0.6f;
        System.Func<Vector2Int, bool> hasTile;

        public Material Sky => sky;
        public Transform Water => waterT;

        /// <summary>Builds the whole mood. cam null = the menu (no game camera: the island is in the centre).</summary>
        public static Ambience Create(Transform parent, GameCamera cam, string pack, System.Func<Vector2Int, bool> hasTile = null)
        {
            var go = new GameObject("Ambience");
            go.transform.SetParent(parent, false);
            var a = go.AddComponent<Ambience>();
            a.cam = cam;
            a.hasTile = hasTile;
            a.Build(pack);
            return a;
        }

        void Build(string pack)
        {
            Current = this;
            Pack = cam != null ? pack : "";
            lava = cam != null && IsLava(pack);
            var a = Aurora(Pack);

            // SKY
            sky = new Material(Shader.Find("ThinIce/Cielo")) { name = "Cielo" };
            sky.SetFloat("_BrilloEstrellas", 0.7f);
            RenderSettings.skybox = sky;

            // WATER: A 240 x 240 PLANE 5 BELOW THE BOARD
            water = new Material(Shader.Find("ThinIce/Agua")) { name = "Agua" };
            var w = Visuals.Part(MeshKit.Plane(new Vector2(240, 240), 120), transform, new Vector3(0, GameController.WaterY, 0), water, "Water", false);
            w.GetComponent<MeshRenderer>().receiveShadows = false;
            waterT = w.transform;

            PrepareEnvironment(a);
            if (lava) PrepareEnvironmentLava();
            PrepareWater(a);
            if (lava) PrepareLava();
            CreateBoardLights(a);
            CreateSnow();
            CreatePost();
            Follow();
            RefreshOptions();
        }

        void OnDestroy()
        {
            if (Current == this) Current = null;
        }

        // ---------- ENVIRONMENT ----------

        void PrepareEnvironment(AuroraColors a)
        {
            sky.SetColor("_ColorAurora", a.low);
            sky.SetColor("_ColorAuroraAlto", a.high);
            sky.SetFloat("_FuerzaAurora", a.strength);
            sky.SetColor("_ColorArriba", new Color(0.008f, 0.016f, 0.04f));
            var horizon = Color.Lerp(new Color(0.02f, 0.07f, 0.11f), a.low, 0.06f);
            sky.SetColor("_ColorHorizonte", horizon);
            sky.SetFloat("_CantidadEstrellas", 0.9975f);
            SetAmbient(new Color(0.32f, 0.42f, 0.6f), 0.55f);
            SetFog(horizon, 0.012f);
        }

        void PrepareEnvironmentLava()
        {
            sky.SetColor("_ColorArriba", new Color(0.035f, 0.006f, 0.004f));
            sky.SetColor("_ColorHorizonte", new Color(0.32f, 0.06f, 0.02f));
            sky.SetFloat("_CantidadEstrellas", 0.9993f);
            SetAmbient(new Color(0.75f, 0.45f, 0.38f), 0.6f);
            SetFog(new Color(0.14f, 0.025f, 0.012f), 0.004f);
        }

        // GODOT: AMBIENT_SOURCE_COLOR * ENERGY. THE BOARD'S PLAIN MATERIALS HAVE disable_ambient_light: UNITY'S OWN
        // AMBIENT IS BLACK AND ONLY THE THIN ICE SHADERS READ THIS COLOUR
        static void SetAmbient(Color c, float energy)
        {
            Shader.SetGlobalVector("_TI_Ambient", (Vector4)(c.linear * energy));
            RenderSettings.ambientMode = AmbientMode.Flat;
            RenderSettings.ambientLight = Color.black;
        }

        static void SetFog(Color c, float density)
        {
            Shader.SetGlobalVector("_TI_FogColor", (Vector4)c.linear);
            Shader.SetGlobalFloat("_TI_FogDensity", density);
            RenderSettings.fog = false;   // THE BOARD HAS fog_disabled; THE WATER DOES ITS OWN FOG
        }

        void PrepareWater(AuroraColors a)
        {
            water.SetColor("_ColorProfundo", new Color(0.005f, 0.02f, 0.04f));
            water.SetColor("_ColorClaro", new Color(0.02f, 0.08f, 0.12f));
            water.SetColor("_ColorCielo", Color.Lerp(a.low, new Color(0.03f, 0.08f, 0.14f), 0.75f));
            water.SetColor("_ColorLuz", Color.Lerp(a.low, new Color(0.6f, 0.8f, 1f), 0.5f));
            water.SetFloat("_FuerzaEntramado", 0.05f);
            water.SetFloat("_FuerzaDestellos", 0.35f);
            water.SetFloat("_MezclaCielo", 0.9f);
            water.SetColor("_ColorAurora", a.low);
            water.SetColor("_ColorAuroraAlto", a.high);
            water.SetFloat("_FuerzaAurora", 0.22f * a.strength);
            water.SetFloat("_Velocidad", 0.3f);
            water.SetFloat("_AlturaOla", 0.03f);
            water.SetFloat("_TamanoOla", 0.8f);
            water.SetFloat("_DistanciaDetalle", 30f);
            water.SetFloat("_BrilloPropio", 0f);
            // THE SCENE LIGHT ONLY LIGHTS THE WATER: A COLD MOON REFLECTION, NO SPECULAR
            water.SetVector("_LuzDir", new Vector4(0.4f, 0.35f, 0.85f, 0).normalized);
            water.SetColor("_LuzColor", new Color(0.7f, 0.82f, 1f));
            water.SetFloat("_LuzFuerza", 0.35f);
        }

        void PrepareLava()
        {
            water.SetColor("_ColorProfundo", new Color(0.16f, 0.012f, 0f));
            water.SetColor("_ColorClaro", new Color(0.95f, 0.24f, 0.02f));
            water.SetColor("_ColorLuz", new Color(1f, 0.62f, 0.15f));
            water.SetColor("_ColorCielo", new Color(0.35f, 0.05f, 0f));
            water.SetFloat("_MezclaCielo", 0.25f);
            water.SetFloat("_FuerzaEntramado", 1.5f);
            water.SetFloat("_FuerzaDestellos", 1.1f);
            water.SetFloat("_Velocidad", 0.14f);
            water.SetFloat("_AlturaOla", 0.07f);
            water.SetFloat("_FuerzaAurora", 0f);
            water.SetFloat("_BrilloPropio", 0.26f);
            // THE ISOMETRIC CAMERA IS 60 AWAY: WITH THE WATER'S 30 THE CRACKS NEVER SHOWED AND THE LAVA WAS A FLAT ORANGE
            water.SetFloat("_DistanciaDetalle", 160f);
        }

        /// <summary>The sky changed in the shop: paints it again with these two colours (null = the pack's).</summary>
        public void ShowSky(Color[] colors)
        {
            if (lava) return;   // IN THE LAVA THE SKY ALWAYS BURNS
            var b = cam != null && Auroras.TryGetValue(Pack, out var x) ? x : AuroraMenu;
            var a = colors == null || colors.Length < 2 ? b : new AuroraColors(colors[0], colors[1], b.strength);
            PrepareEnvironment(a);
            PrepareWater(a);
        }

        // ---------- BOARD LIGHTS ----------

        // GODOT basis LOOKING AT -v: THE LIGHT COMES FROM v (Z MIRRORED FOR UNITY)
        static Quaternion From(float x, float y, float z) => Quaternion.LookRotation(-new Vector3(x, y, -z).normalized, Vector3.up);

        Light NewLight(string name, Color c, float energy, Quaternion rot)
        {
            var l = new GameObject(name).AddComponent<Light>();
            l.transform.SetParent(transform, false);
            l.type = LightType.Directional;
            l.color = c;
            l.intensity = energy * GodotLook.Light;   // MEASURED AGAINST A GODOT CAPTURE OF THE SAME LEVEL
            l.transform.rotation = rot;
            l.shadows = LightShadows.None;
            return l;
        }

        void CreateBoardLights(AuroraColors a)
        {
            foreach (var old in FindObjectsByType<Light>(FindObjectsInactive.Exclude))
                if (old.transform.parent != transform && old.type == LightType.Directional) old.gameObject.SetActive(false);
            // A COLD MOON ALMOST FROM ABOVE WITH A SOFT SHADOW (FROM THE TOP RIGHT: THE SHADOW FALLS LEFT, WHERE IT IS SEEN)
            main = NewLight("Main", new Color(0.92f, 0.96f, 1f), 1.05f, From(-0.55f, 1f, 0.3f));
            main.shadows = LightShadows.Soft;
            main.shadowStrength = 0.88f;
            RenderSettings.sun = main;
            // A BLUE FILL SO THE SIDES ARE NOT BLACK
            fill = NewLight("Fill", new Color(0.45f, 0.6f, 0.95f), 0.35f, From(0.6f, 0.4f, 0.7f));
            // A RIM LIGHT FROM BEHIND IN THE AURORA COLOUR: IT DRAWS THE OUTLINE OF THE BLOCK AND THE PLATES
            rim = NewLight("Rim", lava ? new Color(1f, 0.45f, 0.15f) : Color.Lerp(a.low, Color.white, 0.35f), 0.55f, From(0.1f, 0.35f, -1f));
            if (lava) under = NewLight("LavaUnder", new Color(1f, 0.42f, 0.12f), 0.9f, From(0.25f, -1f, 0.35f));
        }

        // ---------- POST PROCESSING (GODOT Environment) ----------

        void CreatePost()
        {
            var profile = ScriptableObject.CreateInstance<VolumeProfile>();
            tone = profile.Add<Tonemapping>(true);
            // OUR OWN LOOK (NO LONGER THE GODOT COPY): A NEUTRAL TONEMAPPER ROLLS THE WHITES OFF SO THE ICE KEEPS ITS SHADES
            tone.mode.Override(TonemappingMode.Neutral);
            adj = profile.Add<ColorAdjustments>(true);
            // GODOT'S COMPATIBILITY RENDERER SHOWS ITS LINEAR LIGHT WITHOUT THE sRGB CURVE (MEASURED: ITS PIXELS ~ 2x UNITY'S
            // LINEAR VALUES). DOUBLE THE EXPOSURE AND UNDO THE CURVE WITH A 2.2 GAMMA SO THE IMAGE MATCHES IT
            adj.postExposure.Override(0.35f);
            lgg = profile.Add<LiftGammaGain>(true);
            lgg.gamma.Override(new Vector4(1f, 1f, 1f, GodotLook.GammaW));
            lgg.active = false;
            adj.contrast.Override(16f);
            adj.saturation.Override(22f);
            bloom = profile.Add<Bloom>(true);
            bloom.intensity.Override(lava ? 0.75f : 0.55f);
            bloom.threshold.Override(lava ? 0.9f : 1.15f);
            bloom.scatter.Override(0.7f);
            volume = gameObject.AddComponent<Volume>();
            volume.isGlobal = true;
            volume.priority = 10;
            volume.sharedProfile = profile;
            var c = cam != null ? cam.Cam : Camera.main;
            if (c != null)
            {
                c.clearFlags = CameraClearFlags.Skybox;
                c.allowHDR = true;
                var data = c.GetUniversalAdditionalCameraData();
                data.renderPostProcessing = true;
                data.antialiasing = AntialiasingMode.FastApproximateAntialiasing;
            }
        }

        // ---------- SNOW ----------

        void CreateSnow()
        {
            snow = Particles.Create(transform, Vector3.zero, "Snow");
            snow.Amount = SnowAmount;
            snow.Lifetime = 10f;
            snow.Preprocess = 10f;
            snow.LocalCoords = false;
            snow.EmissionShape = Particles.Shape.Box;
            snow.BoxExtents = new Vector3(SnowRadius, 0.2f, SnowRadius);
            snow.Direction = new Vector3(0.1f, -1f, -0.05f);
            snow.Spread = 8f;
            snow.VelocityMin = 0.5f; snow.VelocityMax = 0.9f;
            snow.Gravity = new Vector3(0.12f, -0.05f, -0.05f);   // A SOFT BREEZE
            snow.ScaleMin = 0.5f; snow.ScaleMax = 1.3f;
            if (lava)
            {
                // EMBERS: THEY LEAVE THE LAVA AND RISE SLOWLY, SWAYING
                snow.Direction = new Vector3(0.05f, 1f, 0f);
                snow.VelocityMin = 0.4f; snow.VelocityMax = 1.1f;
                snow.Gravity = new Vector3(0.15f, 0.12f, -0.05f);
                snow.Lifetime = 9f; snow.Preprocess = 9f;
            }
            snow.Mesh = MeshKit.Quad(new Vector2(0.09f, 0.09f));
            snow.Material = Visuals.Mote(Color.white, false, "snow_mote");
            snow.Billboard = true;
            snow.Color = lava ? new Color(1f, 0.55f, 0.18f, 0.9f) : new Color(0.85f, 0.92f, 1f, 0.55f);
            snow.DestroyWhenDone = false;
        }

        /// <summary>Snow and shadows can change from the options without leaving the menu.</summary>
        public void RefreshOptions()
        {
            if (snow != null) { snow.Emitting = Options.On("nieve"); snow.gameObject.SetActive(snow.Emitting); }
            if (main != null) main.shadows = Options.Shadows() ? LightShadows.Soft : LightShadows.None;
            if (bloom != null) bloom.active = Options.Shadows();
        }

        void Follow()
        {
            if (snow == null) return;
            if (cam == null) { snow.transform.position = new Vector3(0, SnowHeight, 0); return; }
            snow.transform.position = cam.Centre + new Vector3(0, lava ? GameController.WaterY + 0.3f : SnowHeight, 0);
            // THE WATER FOLLOWS THE CAMERA TOO: IT NEVER ENDS
            waterT.position = new Vector3(Mathf.Round(cam.Centre.x), GameController.WaterY, Mathf.Round(cam.Centre.z));
        }

        void Update()
        {
            Follow();
            if (lava) JumpLava(Time.deltaTime);
        }

        // EVERY NOW AND THEN THE LAVA JUMPS SOMEWHERE NEAR THE CAMERA (NEVER UNDER A TILE)
        void JumpLava(float dt)
        {
            nextJet -= dt;
            if (nextJet > 0f || cam == null) return;
            nextJet = Random.Range(0.35f, 0.9f);
            for (int i = 0; i < 6; i++)
            {
                var p = cam.Centre + new Vector3(Random.Range(-10f, 10f), 0, Random.Range(-7f, 7f));
                var c = BlockMath.CellOf(p);
                if (hasTile != null && (hasTile(c) || hasTile(c + Vector2Int.right) || hasTile(c + Vector2Int.up))) continue;
                Effects.LavaJet(transform, new Vector3(p.x, GameController.WaterY + 0.05f, p.z), Random.Range(0.7f, 1.25f));
                return;
            }
        }
    }
}
