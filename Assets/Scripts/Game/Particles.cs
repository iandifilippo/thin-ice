using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

namespace ThinIce
{
    /// <summary>
    /// A copy of Godot's CPUParticles3D with the parameters Thin Ice uses: amount, lifetime, one shot, explosiveness,
    /// preprocess, sphere/box emission, direction + spread, velocity range, gravity, damping, scale range and scale curve,
    /// one colour, a mesh and a material. Billboard meshes always face the camera. Vectors are already in Unity space.
    /// </summary>
    public class Particles : MonoBehaviour
    {
        public int Amount = 8;
        public float Lifetime = 1f;
        public bool OneShot;
        public float Explosiveness;
        public float Preprocess;
        public bool LocalCoords = true;
        public enum Shape { Point, Sphere, Box }
        public Shape EmissionShape;
        public float SphereRadius = 1f;
        public Vector3 BoxExtents = Vector3.one;
        public Vector3 Direction = Vector3.right;
        public float Spread = 45f;
        public float VelocityMin, VelocityMax;
        public Vector3 Gravity = new(0, -9.8f, 0);
        public float DampingMin, DampingMax;
        public float ScaleMin = 1f, ScaleMax = 1f;
        public Func<float, float> ScaleCurve;
        public Color Color = Color.white;
        public Mesh Mesh;
        public Material Material;
        public bool Billboard;
        public bool Emitting = true;
        public bool DestroyWhenDone = true;

        struct P { public Vector3 pos, vel; public float age, life, scale, damp; public bool alive; public int cycle; }
        P[] ps;
        float time;
        bool started;
        Matrix4x4[] matrices;
        MaterialPropertyBlock block;

        void Start() => Init();

        void Init()
        {
            if (started && ps != null) return;
            started = true;
            Amount = Mathf.Max(Amount, 1);
            ps = new P[Amount];
            matrices = new Matrix4x4[Amount];
            block = new MaterialPropertyBlock();
            block.SetColor("_BaseColor", Color);
            for (int i = 0; i < Amount; i++) ps[i].cycle = -1;
            if (Preprocess > 0f)
            {
                const float step = 1f / 30f;
                for (float t = 0; t < Preprocess; t += step) Simulate(step);
            }
        }

        public void SetColor(Color c)
        {
            Color = c;
            block?.SetColor("_BaseColor", c);
        }

        // WHEN EVERY PARTICLE IS BORN INSIDE ONE CYCLE (GODOT: lifetime * (1 - explosiveness) SPREAD)
        float SpawnTime(int i) => i / (float)Amount * Lifetime * (1f - Explosiveness);

        void Spawn(ref P p)
        {
            Vector3 local = EmissionShape switch
            {
                Shape.Sphere => UnityEngine.Random.insideUnitSphere * SphereRadius,
                Shape.Box => new Vector3(UnityEngine.Random.Range(-1f, 1f) * BoxExtents.x, UnityEngine.Random.Range(-1f, 1f) * BoxExtents.y, UnityEngine.Random.Range(-1f, 1f) * BoxExtents.z),
                _ => Vector3.zero,
            };
            // A RANDOM DIRECTION INSIDE THE CONE OF HALF ANGLE spread AROUND direction
            var dir = Direction.sqrMagnitude > 0 ? Direction.normalized : Vector3.right;
            float ang = UnityEngine.Random.Range(0f, Spread) * Mathf.Deg2Rad;
            var axis = Vector3.Cross(dir, Mathf.Abs(dir.y) < 0.99f ? Vector3.up : Vector3.right).normalized;
            axis = Quaternion.AngleAxis(UnityEngine.Random.Range(0f, 360f), dir) * axis;
            var v = Quaternion.AngleAxis(ang * Mathf.Rad2Deg, axis) * dir;
            float speed = UnityEngine.Random.Range(VelocityMin, VelocityMax);
            if (LocalCoords) { p.pos = local; p.vel = v * speed; }
            else { p.pos = transform.TransformPoint(local); p.vel = transform.TransformDirection(v) * speed; }
            p.age = 0f;
            p.life = Lifetime;
            p.scale = UnityEngine.Random.Range(ScaleMin, ScaleMax);
            p.damp = UnityEngine.Random.Range(DampingMin, DampingMax);
            p.alive = true;
        }

        void Simulate(float dt)
        {
            time += dt;
            bool anyAlive = false;
            for (int i = 0; i < Amount; i++)
            {
                ref var p = ref ps[i];
                // A PARTICLE IS BORN ONCE PER CYCLE (ONE SHOT: ONLY IN THE FIRST ONE)
                int cycle = Mathf.FloorToInt((time - SpawnTime(i)) / Lifetime);
                if (cycle > p.cycle && time >= SpawnTime(i) && Emitting && (!OneShot || cycle == 0))
                {
                    p.cycle = cycle;
                    Spawn(ref p);
                    p.age = time - SpawnTime(i) - cycle * Lifetime;
                }
                if (!p.alive) continue;
                p.age += dt;
                if (p.age >= p.life) { p.alive = false; continue; }
                p.vel += Gravity * dt;
                if (p.damp > 0f)
                {
                    float s = p.vel.magnitude;
                    p.vel = s > 0f ? p.vel / s * Mathf.Max(0f, s - p.damp * dt) : p.vel;
                }
                p.pos += p.vel * dt;
                anyAlive = true;
            }
            if (OneShot && !anyAlive && time > Lifetime * (1f - Explosiveness) + 0.05f && DestroyWhenDone) Destroy(gameObject);
        }

        void LateUpdate()
        {
            Init();
            Simulate(Time.deltaTime);
            if (Mesh == null || Material == null) return;
            var cam = Camera.main;
            Quaternion face = cam != null ? cam.transform.rotation : Quaternion.identity;
            int n = 0;
            for (int i = 0; i < Amount; i++)
            {
                var p = ps[i];
                if (!p.alive) continue;
                float k = ScaleCurve != null ? ScaleCurve(p.age / p.life) : 1f;
                var world = LocalCoords ? transform.TransformPoint(p.pos) : p.pos;
                var rot = Billboard ? face : (LocalCoords ? transform.rotation : Quaternion.identity);
                matrices[n++] = Matrix4x4.TRS(world, rot, Vector3.one * (p.scale * k) * (LocalCoords ? transform.lossyScale.x : 1f));
            }
            if (n == 0) return;
            var rp = new RenderParams(Material) { matProps = block, shadowCastingMode = ShadowCastingMode.Off, receiveShadows = false, layer = gameObject.layer };
            Graphics.RenderMeshInstanced(rp, Mesh, 0, matrices, n);
        }

        // ---------- GODOT CURVES (efectos.gd) ----------

        /// <summary>From full size to nothing along the particle's life.</summary>
        public static float Shrink(float t) => 1f - t;

        /// <summary>Grows fast and fades slowly (spray and dust): 0.3 at 0, 1 at 0.3, 0 at 1.</summary>
        public static float GrowAndFade(float t) => t < 0.3f ? Mathf.Lerp(0.3f, 1f, t / 0.3f) : Mathf.Lerp(1f, 0f, (t - 0.3f) / 0.7f);

        public static Particles Create(Transform parent, Vector3 position, string name = "Particles")
        {
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            go.transform.localPosition = position;
            return go.AddComponent<Particles>();
        }
    }
}
