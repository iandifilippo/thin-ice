using System.Collections;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// Visual effects that make themselves and go away (ported 1:1 from efectos.gd). Every particle is round (drops,
    /// flakes, dust). pos is local to parent (parent null = world).
    /// </summary>
    public static class Effects
    {
        static Material drop, chunk, lavaDrop;
        static Material Drop => drop != null ? drop : drop = Visuals.Unlit(new Color(0.8f, 0.93f, 1f), 0, false, false, false, "fx_drop");
        static Material Chunk => chunk != null ? chunk : chunk = Visuals.Std("fx_chunk", new Color(0.7f, 0.88f, 1f), 0.1f, null, 1f, 0.2f);
        static Material LavaDrop => lavaDrop != null ? lavaDrop : lavaDrop = Visuals.Unlit(new Color(1f, 0.45f, 0.08f) * 2.4f, 0, false, false, false, "fx_lava");
        static Mesh DropMesh => MeshKit.Sphere(0.07f, 0.14f, 8, 4);
        static Mesh ChunkMesh => MeshKit.Sphere(0.075f, 0.08f, 7, 3);
        static Mesh LavaMesh => MeshKit.Sphere(0.09f, 0.18f, 8, 4);
        public static Mesh MoteMesh => MeshKit.Quad(new Vector2(0.1f, 0.1f));

        static bool Off => GameController.FastMode;

        // ---------- SPLASH ----------

        /// <summary>Something fell into the water: a column of drops, side droplets, a spray cloud and two rings.</summary>
        public static void Splash(Transform parent, Vector3 pos)
        {
            if (Off) return;
            // A TALL CROWN, A SKIRT OF DROPS, A MIST AND RIPPLES THAT KEEP SPREADING AFTER IT SINKS
            Drops(parent, pos, 70, 5.5f, 8.5f, 12f, 1.35f);
            Drops(parent, pos, 50, 2.2f, 4.2f, 60f, 0.95f);
            Drops(parent, pos, 30, 1.2f, 2.2f, 85f, 0.6f);
            Spray(parent, pos);
            Spray(parent, pos);
            // THE RIPPLES FADE OUT BEFORE THE LEVEL COMES BACK (THE RETRY IS ABOUT A SECOND LATER)
            Ring(parent, pos, 0f, 3.2f, 0.8f);
            Ring(parent, pos, 0.12f, 4.2f, 0.9f, new Color(0.9f, 0.97f, 1f, 0.45f));
            Ring(parent, pos, 0.28f, 5.2f, 0.9f, new Color(0.9f, 0.97f, 1f, 0.25f));
        }

        static void Drops(Transform parent, Vector3 pos, int amount, float vmin, float vmax, float spread, float size)
        {
            var p = Particles.Create(parent, pos, "Drops");
            p.OneShot = true; p.Amount = amount; p.Lifetime = 1.1f; p.Explosiveness = 0.95f;
            p.EmissionShape = Particles.Shape.Sphere; p.SphereRadius = 0.25f;
            p.Direction = Vector3.up; p.Spread = spread; p.VelocityMin = vmin; p.VelocityMax = vmax;
            p.Gravity = new Vector3(0, -14f, 0);
            p.ScaleMin = 0.7f * size; p.ScaleMax = 1.3f * size; p.ScaleCurve = Particles.Shrink;
            p.Mesh = DropMesh; p.Material = Drop;
        }

        static void Spray(Transform parent, Vector3 pos)
        {
            var p = Particles.Create(parent, pos, "Spray");
            p.OneShot = true; p.Amount = 18; p.Lifetime = 1.1f; p.Explosiveness = 1f;
            p.EmissionShape = Particles.Shape.Sphere; p.SphereRadius = 0.3f;
            p.Direction = Vector3.up; p.Spread = 80f; p.VelocityMin = 0.6f; p.VelocityMax = 1.6f;
            p.Gravity = new Vector3(0, -0.6f, 0); p.DampingMin = 1.5f; p.DampingMax = 2.5f;
            p.ScaleMin = 2.5f; p.ScaleMax = 5f; p.ScaleCurve = Particles.GrowAndFade;
            p.Mesh = MoteMesh; p.Material = Visuals.Mote(Color.white, false, "fx_mote"); p.Billboard = true;
            p.Color = new Color(0.85f, 0.95f, 1f, 0.35f);
        }

        /// <summary>A flat white ring on the water that opens and fades.</summary>
        public static void Ring(Transform parent, Vector3 pos, float delay = 0f, float to = 3f, float life = 0.8f, Color? tint = null, bool glow = false)
        {
            if (Off) return;
            var go = new GameObject("Ring");
            go.transform.SetParent(parent, false);
            go.transform.localPosition = pos + new Vector3(0, 0.03f, 0);
            go.transform.localScale = new Vector3(0.4f, 1, 0.4f);
            var col = tint ?? new Color(0.9f, 0.97f, 1f, 0.8f);
            var mat = Visuals.Unlit(col, 2, glow, true, true);
            go.AddComponent<MeshFilter>().sharedMesh = MeshKit.Plane(Vector2.one);
            var r = go.AddComponent<MeshRenderer>();
            r.sharedMaterial = mat;
            r.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            r.enabled = delay <= 0f;
            go.AddComponent<Runner>().StartCoroutine(RingRoutine(go, r, mat, delay, to, life, col));
        }

        static IEnumerator RingRoutine(GameObject go, MeshRenderer r, Material mat, float delay, float to, float life, Color col)
        {
            if (delay > 0f) yield return new WaitForSeconds(delay);
            r.enabled = true;
            for (float t = 0; t < life; t += Time.deltaTime)
            {
                float k = t / life;
                float s = Mathf.Lerp(0.4f, to, 1f - Mathf.Pow(1f - k, 3f));
                go.transform.localScale = new Vector3(s, 1, s);
                mat.SetColor("_BaseColor", new Color(col.r, col.g, col.b, Mathf.Lerp(col.a, 0f, k * k)));
                yield return null;
            }
            Object.Destroy(mat);
            Object.Destroy(go);
        }

        // ---------- LAVA ----------

        /// <summary>Lava that jumps: a small spurt of glowing drops that rises and falls back.</summary>
        public static void LavaJet(Transform parent, Vector3 pos, float strength = 1f)
        {
            if (Off) return;
            var p = Particles.Create(parent, pos, "LavaJet");
            p.OneShot = true; p.Amount = (int)(10 * strength) + 4; p.Lifetime = 1.3f; p.Explosiveness = 0.9f;
            p.EmissionShape = Particles.Shape.Sphere; p.SphereRadius = 0.18f;
            p.Direction = Vector3.up; p.Spread = 16f; p.VelocityMin = 3f * strength; p.VelocityMax = 5.2f * strength;
            p.Gravity = new Vector3(0, -9f, 0);
            p.ScaleMin = 0.6f; p.ScaleMax = 1.5f; p.ScaleCurve = Particles.Shrink;
            p.Mesh = LavaMesh; p.Material = LavaDrop;
        }

        public static void LavaSplash(Transform parent, Vector3 pos)
        {
            LavaJet(parent, pos, 1.4f);
            LavaJet(parent, pos + new Vector3(0.2f, 0, 0.1f), 0.8f);
        }

        // ---------- ICE THAT BREAKS ----------

        /// <summary>Ice chunks that jump and sink, with dust.</summary>
        public static void Chunks(Transform parent, Vector3 pos)
        {
            if (Off) return;
            var p = Particles.Create(parent, pos, "Chunks");
            p.OneShot = true; p.Amount = 18; p.Lifetime = 1.3f; p.Explosiveness = 1f;
            p.Direction = Vector3.up; p.Spread = 60f; p.VelocityMin = 1.5f; p.VelocityMax = 3f;
            p.Gravity = new Vector3(0, -9.8f, 0);
            p.ScaleMin = 0.5f; p.ScaleMax = 1.2f;
            p.Mesh = ChunkMesh; p.Material = Chunk;
            DustAt(parent, pos, 14, 0.7f);
        }

        /// <summary>Ice dust: a little white cloud when a plate cracks.</summary>
        public static void Dust(Transform parent, Vector3 pos)
        {
            if (Off) return;
            DustAt(parent, pos, 10, 0.45f);
        }

        static void DustAt(Transform parent, Vector3 pos, int amount, float strength)
        {
            var p = Particles.Create(parent, pos, "Dust");
            p.OneShot = true; p.Amount = amount; p.Lifetime = 0.7f; p.Explosiveness = 1f;
            p.EmissionShape = Particles.Shape.Box; p.BoxExtents = new Vector3(0.35f, 0.02f, 0.35f);
            p.Direction = Vector3.up; p.Spread = 70f; p.VelocityMin = 0.4f * strength; p.VelocityMax = 1.4f * strength;
            p.Gravity = new Vector3(0, -1.2f, 0); p.DampingMin = 1f; p.DampingMax = 2f;
            p.ScaleMin = 1.2f; p.ScaleMax = 2.6f; p.ScaleCurve = Particles.GrowAndFade;
            p.Mesh = MoteMesh; p.Material = Visuals.Mote(Color.white, false, "fx_mote"); p.Billboard = true;
            p.Color = new Color(0.9f, 0.97f, 1f, 0.5f);
        }

        /// <summary>Shop trail: little motes left where the block started rolling. rainbow = every mote a colour.</summary>
        public static void Trail(Transform parent, Vector3 pos, Color color, bool rainbow = false)
        {
            if (Off) return;
            var p = Particles.Create(parent, pos, "Trail");
            p.OneShot = true; p.Amount = 12; p.Lifetime = 0.8f; p.Explosiveness = 0.85f;
            p.EmissionShape = Particles.Shape.Box; p.BoxExtents = new Vector3(0.4f, 0.3f, 0.4f);
            p.Direction = Vector3.up; p.Spread = 180f; p.VelocityMin = 0.1f; p.VelocityMax = 0.5f;
            p.Gravity = new Vector3(0, 0.3f, 0);
            p.ScaleMin = 0.8f; p.ScaleMax = 1.6f; p.ScaleCurve = Particles.Shrink;
            p.Mesh = MoteMesh; p.Material = Visuals.Mote(Color.white, false, "fx_mote"); p.Billboard = true;
            p.Color = rainbow ? Color.HSVToRGB(Random.value * 0.85f, 0.6f, 1f) * new Color(1, 1, 1, 0.8f) : new Color(color.r, color.g, color.b, 0.75f);
        }

        /// <summary>A tiny MonoBehaviour that runs the effect coroutines on the effect itself.</summary>
        // ---------- PORTALS ----------

        public static readonly Color PortalColor = new(0.72f, 0.45f, 1f, 0.9f);

        /// <summary>The block goes in or comes out of a portal: violet rings and a swirl of sparks rising.</summary>
        public static void PortalBurst(Vector3 pos)
        {
            if (Off) return;
            Ring(null, pos, 0f, 2.2f, 0.5f, PortalColor, true);
            Ring(null, pos, 0.1f, 3.2f, 0.7f, new Color(0.9f, 0.75f, 1f, 0.6f), true);
            var p = Particles.Create(null, pos, "PortalSparks");
            p.OneShot = true; p.Amount = 40; p.Lifetime = 0.7f; p.Explosiveness = 0.9f;
            p.EmissionShape = Particles.Shape.Sphere; p.SphereRadius = 0.35f;
            p.Direction = Vector3.up; p.Spread = 35f; p.VelocityMin = 1.5f; p.VelocityMax = 4f;
            p.Gravity = new Vector3(0, -2f, 0); p.DampingMin = 1f; p.DampingMax = 2f;
            p.ScaleMin = 0.6f; p.ScaleMax = 1.4f; p.ScaleCurve = Particles.Shrink;
            p.Mesh = MoteMesh; p.Material = Visuals.Mote(new Color(0.85f, 0.6f, 1f), true, "fx_portal"); p.Billboard = true;
        }

        /// <summary>A bright spark that flies in an arc from one portal to the other, leaving a violet streak.</summary>
        public static IEnumerator PortalArc(Vector3 from, Vector3 to, float time)
        {
            if (Off) yield break;
            var go = new GameObject("PortalArc");
            go.transform.position = from;
            var mf = go.AddComponent<MeshFilter>(); mf.sharedMesh = MeshKit.Sphere(0.16f, 0.32f, 10, 6);
            var mr = go.AddComponent<MeshRenderer>();
            mr.sharedMaterial = Visuals.Unlit(new Color(1f, 0.85f, 1f) * 3f, 0, false, false, false, "fx_portal_core");
            mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            var tr = go.AddComponent<TrailRenderer>();
            tr.time = 0.35f; tr.startWidth = 0.28f; tr.endWidth = 0f;
            tr.sharedMaterial = Visuals.Unlit(Color.white, 0, true, true, true, "fx_portal_trail");
            tr.colorGradient = new Gradient
            {
                colorKeys = new[] { new GradientColorKey(new Color(1f, 0.8f, 1f), 0f), new GradientColorKey(new Color(0.55f, 0.3f, 1f), 1f) },
                alphaKeys = new[] { new GradientAlphaKey(1f, 0f), new GradientAlphaKey(0f, 1f) },
            };
            tr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            float lift = 1.2f + 0.25f * Vector3.Distance(from, to);
            for (float t = 0; t < time; t += Time.deltaTime)
            {
                float k = Ease.InOutQuad(t / time);
                go.transform.position = Vector3.Lerp(from, to, k) + Vector3.up * (4f * lift * k * (1f - k));
                yield return null;
            }
            go.transform.position = to;
            mr.enabled = false;
            Object.Destroy(go, tr.time + 0.05f);
        }

        class Runner : MonoBehaviour { }
    }
}
