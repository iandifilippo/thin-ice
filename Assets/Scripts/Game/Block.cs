using System;
using System.Collections;
using System.Collections.Generic;
using UnityEngine;

namespace ThinIce
{
    /// <summary>The steel block (ported from bloque.gd): its grid state and every animation it does.</summary>
    public class Block : MonoBehaviour
    {
        public int X, Z;
        public Orientation O = Orientation.S;
        public int Length = 2;
        public float Floor;              // height of the floor it rests on (EDGE packs)
        public string PaintName = "";
        public bool Moving;
        public bool Appearing;
        public float RollTime = 0.14f;

        Transform mesh;                  // GODOT'S Malla: A 1 x 2 x 1 BEVELLED STEEL PIECE, SCALED TO THE LENGTH
        Renderer meshRenderer;
        Material ownMat;
        Coroutine squash, flash, rainbow;
        Transform band;                  // THE PAINT STRIPE
        Material bandMat;
        Transform shadow;                // EDGE: A DARK SPOT ON THE COLUMN UNDER THE CUBE
        Material shadowMat;
        bool dark;
        Material darkMat;

        public const float BaseRollTime = 0.14f;
        /// <summary>The game tells which cells still stand and how high each one is (the EDGE shadow uses them).</summary>
        public Func<Vector2Int, bool> Solid;
        public Func<Vector2Int, float> TopOf;
        public bool EdgeMode;

        /// <summary>Automatic tests: every animation takes no time.</summary>
        static float D(float seconds) => GameController.FastMode ? 0f : seconds;

        public List<Vector2Int> Cells => BlockMath.Cells(X, Z, O, Length);

        public static Block Create(Transform parent)
        {
            var go = new GameObject("Block");
            go.transform.SetParent(parent, false);
            var b = go.AddComponent<Block>();
            // THE STEEL PIECE WITH BEVELLED EDGES (bisel.gd). THE MATERIAL IS bloque.tscn's, WITH THE CHOSEN METAL
            b.ownMat = Visuals.NewMetal(new Vector3(0.5f, 1f, 0.5f));
            Skins.Apply(b.ownMat);
            b.mesh = Visuals.Part(Bevel.Box(new Vector3(1, 2, 1), 0.075f, 4), go.transform, Vector3.zero, b.ownMat, "Malla").transform;
            b.meshRenderer = b.mesh.GetComponent<Renderer>();
            return b;
        }

        /// <summary>The dark cube (cubo_oscuro.gd): black glossy metal that breathes red, with glowing red edges.</summary>
        public void MakeDark()
        {
            dark = true;
            Length = 1;
            Destroy(mesh.gameObject);
            darkMat = Visuals.Std(null, new Color(0.09f, 0.05f, 0.08f), 0.25f, new Color(0.55f, 0.05f, 0.12f), 0.35f, 0.6f);
            mesh = Visuals.Part(Bevel.Box(Vector3.one * 0.96f, 0.08f, 4), transform, Vector3.zero, darkMat, "Malla").transform;
            meshRenderer = mesh.GetComponent<Renderer>();
            Tile.Edges(Vector3.one * 0.97f, DarkRed, 0.03f).SetParent(transform, false);
        }

        public static readonly Color DarkRed = new(1f, 0.18f, 0.3f);

        /// <summary>The metal chosen in Settings (shop skins).</summary>
        public void ApplySkin(int index = -1)
        {
            if (dark) return;
            if (index < 0) Skins.Apply(ownMat); else Skins.ApplyIndex(ownMat, index);
        }

        // alto = 1 IS THE NORMAL SHAPE. THE BASE STAYS ON THE FLOOR (GODOT _forma)
        void ApplyShape(float alto = 1f)
        {
            if (dark) { mesh.localScale = Vector3.one; mesh.localPosition = Vector3.zero; return; }
            float ancho = 1f / Mathf.Sqrt(alto);
            float medio = Length / 2f;
            mesh.localScale = new Vector3(ancho, alto * medio, ancho);
            mesh.localPosition = new Vector3(0, (alto - 1f) * medio, 0);
        }

        void Update()
        {
            if (dark)
            {
                // IT BREATHES SLOWLY: EMISSION 0.45 .. 1.1 EVERY 1.6 s
                float k = 0.5f - 0.5f * Mathf.Cos(Time.time * Mathf.PI / 0.8f);
                Visuals.SetEmission(darkMat, new Color(0.55f, 0.05f, 0.12f), Mathf.Lerp(0.45f, 1.1f, k));
            }
            MoveShadow();
        }

        public void Place(int x, int z, Orientation o)
        {
            StopAllCoroutines();
            squash = null;
            X = x; Z = z; O = Length == 1 ? Orientation.S : o;
            Moving = false;
            Appearing = false;
            ApplyShape();
            var (pos, rot) = BlockMath.Pose(X, Z, O, Length, Floor);
            transform.SetPositionAndRotation(pos, rot);
            gameObject.SetActive(true);
        }

        void SetPose(float floor)
        {
            var (pos, rot) = BlockMath.Pose(X, Z, O, Length, floor);
            transform.SetPositionAndRotation(pos, rot);
        }

        /// <summary>Rolls over the bottom edge towards dir. With newFloor higher it climbs while rolling; lower, it rolls and then drops.</summary>
        public IEnumerator Roll(Vector2Int dir, (int x, int z, Orientation o) next, float newFloor = float.NaN)
        {
            if (float.IsNaN(newFloor)) newFloor = Floor;
            Moving = true;
            Vector3 d = BlockMath.WorldDir(dir);
            Vector3 centre = Vector3.zero;
            var cells = Cells;
            foreach (var c in cells) centre += BlockMath.World(c, Floor);
            centre /= cells.Count;
            float half = 0.5f;
            if ((O == Orientation.X && dir.x != 0) || (O == Orientation.Z && dir.y != 0)) half = Length / 2f;
            Vector3 pivot = centre + d * half;
            Vector3 axis = Vector3.Cross(Vector3.up, d);
            Vector3 startPos = transform.position;
            Quaternion startRot = transform.rotation;
            float rise = Mathf.Max(newFloor - Floor, 0f);
            float drop = Floor - newFloor;
            float time = D(RollTime * (1f + rise * 0.35f));
            for (float t = 0; t < time; t += Time.deltaTime)
            {
                float k = drop > 0 ? Ease.InQuad(t / time) : Ease.InOutSine(t / time);
                float angle = 90f * k;
                var q = Quaternion.AngleAxis(angle, axis);
                transform.SetPositionAndRotation(pivot + q * (startPos - pivot) + Vector3.up * (rise * k), q * startRot);
                yield return null;
            }
            X = next.x; Z = next.z; O = Length == 1 ? Orientation.S : next.o;
            if (drop > 0)
            {
                SetPose(Floor);
                Floor = newFloor;
                yield return DropTo(BlockMath.Pose(X, Z, O, Length, Floor).pos.y);
            }
            Floor = newFloor;
            SetPose(Floor);
            Moving = false;
        }

        IEnumerator DropTo(float y)
        {
            if (GameController.FastMode) { var q = transform.position; transform.position = new Vector3(q.x, y, q.z); yield break; }
            float v = 2.2f;
            while (transform.position.y > y)
            {
                v += 25f * Time.deltaTime;
                transform.position += Vector3.down * (v * Time.deltaTime);
                yield return null;
            }
            var p = transform.position;
            transform.position = new Vector3(p.x, y, p.z);
        }

        /// <summary>Goes to a cell and height in a straight line (magnet walls, riding a platform).</summary>
        public IEnumerator MoveTo(Vector2Int cell, float floor, float time)
        {
            Moving = true;
            var (pos, rot) = BlockMath.Pose(cell.x, cell.y, Orientation.S, Length, floor);
            var startPos = transform.position;
            var startRot = transform.rotation;
            float dur = D(time);
            for (float t = 0; t < dur; t += Time.deltaTime)
            {
                float k = Ease.InOutSine(t / dur);
                transform.SetPositionAndRotation(Vector3.Lerp(startPos, pos, k), Quaternion.Slerp(startRot, rot, k));
                yield return null;
            }
            X = cell.x; Z = cell.y; O = Orientation.S; Floor = floor;
            SetPose(Floor);
            Moving = false;
        }

        /// <summary>A colour of its own (the dark cubes).</summary>
        public void Tint(Color c)
        {
            if (!dark) ownMat.SetColor("_ColorOscuro", c);
        }

        /// <summary>Against a wall: a short lean towards it and back.</summary>
        public IEnumerator Bump(Vector2Int dir)
        {
            Moving = true;
            var (pos, rot) = BlockMath.Pose(X, Z, O, Length, Floor);
            Vector3 d = BlockMath.WorldDir(dir);
            for (float t = 0; t < D(0.18f); t += Time.deltaTime)
            {
                float k = Mathf.Sin(t / 0.18f * Mathf.PI);
                transform.SetPositionAndRotation(pos + d * (0.08f * k), Quaternion.AngleAxis(6f * k, Vector3.Cross(Vector3.up, d)) * rot);
                yield return null;
            }
            transform.SetPositionAndRotation(pos, rot);
            Moving = false;
        }

        /// <summary>Slides n cells without rolling (slippery ice). onPass(i) runs as it enters each cell.</summary>
        public IEnumerator Slide(Vector2Int dir, int n, Action<int> onPass, bool brake)
        {
            Moving = true;
            var start = transform.position;
            Vector3 d = BlockMath.WorldDir(dir);
            float time = D(0.09f * n + (brake ? 0.12f : 0f));
            int passed = -1;
            for (float t = 0; t < time; t += Time.deltaTime)
            {
                float k = brake ? Ease.OutQuad(t / time) : t / time;
                float dist = k * n;
                transform.position = start + d * dist;
                while (passed + 1 < n && dist >= passed + 1.5f) { passed++; onPass?.Invoke(passed); }
                yield return null;
            }
            while (passed + 1 < n) { passed++; onPass?.Invoke(passed); }
            X += dir.x * n; Z += dir.y * n;
            SetPose(Floor);
            Moving = false;
        }

        /// <summary>Portal: sinks, then rises out of the paired portal.</summary>
        /// <summary>Portal: it sinks spinning into the ring, a spark flies to the other portal and it rises out of it, unwinding.</summary>
        public IEnumerator Teleport(int x, int z, float floor)
        {
            Moving = true;
            var startPos = transform.position;
            var startRot = transform.rotation;
            var entry = BlockMath.World(new Vector2Int(X, Z), Floor) + Vector3.up * 0.05f;
            Effects.PortalBurst(entry);
            float sink = Length * 0.75f;
            for (float t = 0; t < D(0.24f); t += Time.deltaTime)
            {
                float k = Ease.InQuad(t / 0.24f);
                transform.SetPositionAndRotation(startPos + Vector3.down * (sink * k), Quaternion.AngleAxis(540f * k, Vector3.up) * startRot);
                transform.localScale = new Vector3(1f - 0.85f * k, 1f + 0.15f * k, 1f - 0.85f * k);
                yield return null;
            }
            mesh.gameObject.SetActive(false);
            X = x; Z = z; Floor = floor;
            var exit = BlockMath.World(new Vector2Int(X, Z), Floor) + Vector3.up * 0.05f;
            if (!GameController.FastMode) yield return Effects.PortalArc(entry + Vector3.up * 0.3f, exit + Vector3.up * 0.3f, 0.26f);
            Effects.PortalBurst(exit);
            SetPose(Floor);
            mesh.gameObject.SetActive(true);
            var endPos = transform.position;
            var endRot = transform.rotation;
            for (float t = 0; t < D(0.3f); t += Time.deltaTime)
            {
                float k = t / 0.3f;
                float grow = Ease.OutBack(k);
                transform.SetPositionAndRotation(endPos + Vector3.down * (sink * (1f - Ease.OutCubic(k))),
                    Quaternion.AngleAxis(-540f * (1f - Ease.OutCubic(k)), Vector3.up) * endRot);
                transform.localScale = new Vector3(0.15f + 0.85f * grow, 1.15f - 0.15f * Ease.OutCubic(k), 0.15f + 0.85f * grow);
                yield return null;
            }
            transform.SetPositionAndRotation(endPos, endRot);
            transform.localScale = Vector3.one;
            Moving = false;
        }

        /// <summary>Ember / frost: the standing block shrinks or grows to a new length.</summary>
        public IEnumerator ChangeLength(int newLength)
        {
            Moving = true;
            int before = Length;
            Length = newLength;
            O = Orientation.S;
            SetPose(Floor);
            // GROWS OR SHRINKS EVENLY AND BRAKES SOFTLY AT THE END, WITHOUT OVERSHOOTING
            float from = before / (float)newLength;
            for (float t = 0; t < D(0.24f); t += Time.deltaTime)
            {
                ApplyShape(Mathf.Lerp(from, 1f, Ease.OutCubic(t / 0.24f)));
                yield return null;
            }
            ApplyShape();
            Moving = false;
        }

        /// <summary>
        /// Falls into the water (Godot caer_limpio): it tips over the edge, speeding up, and lets go carrying the same speed and
        /// spin, so the motion never jumps. While it falls it never goes through a tile: a corner that would enter one
        /// bounces it away. At the water it splashes (onWater), sinks quickly and hides.
        /// </summary>
        public IEnumerator Fall(Vector3? pivot, Vector3 axis, float waterY, Action onWater)
        {
            Moving = true;
            if (shadow) shadow.gameObject.SetActive(false);
            Vector3 vel;
            float spin;                                   // rad/s around axis
            const float letGo = 1.0f;                     // radians tipped over the edge before it lets go
            if (pivot.HasValue && axis != Vector3.zero)
            {
                axis.Normalize();
                Vector3 startPos = transform.position;
                Quaternion startRot = transform.rotation;
                float t = BaseRollTime * (1f + 0.35f * (Length - 1)) + 0.12f;
                if (GameController.FastMode) t = 0.0001f;
                for (float k = 0; k < t; k += Time.deltaTime)
                {
                    var q = Quaternion.AngleAxis(Mathf.Rad2Deg * letGo * Ease.InQuad(k / t), axis);
                    transform.SetPositionAndRotation(pivot.Value + q * (startPos - pivot.Value), q * startRot);
                    yield return null;
                }
                var qEnd = Quaternion.AngleAxis(Mathf.Rad2Deg * letGo, axis);
                transform.SetPositionAndRotation(pivot.Value + qEnd * (startPos - pivot.Value), qEnd * startRot);
                spin = 2f * letGo / t;
                // THE CENTRE LEAVES WITH THE SPEED IT HAD TURNING AROUND THE EDGE
                vel = Vector3.Cross(axis * spin, transform.position - pivot.Value);
            }
            else
            {
                vel = new Vector3(0f, -1.5f, 0f);
                spin = 0f;
                axis = Vector3.right;
            }

            const float gravity = 46f;
            bool bounced = false;
            var corners = new Vector3[8];
            float hx = 0.47f, hy = Length * 0.47f;
            for (float t = 0; t < 3f && transform.position.y > waterY; t += Time.deltaTime)
            {
                float dt = GameController.FastMode ? 0.05f : Time.deltaTime;
                vel.y -= gravity * dt;
                var rot = Quaternion.AngleAxis(Mathf.Rad2Deg * spin * dt, axis) * transform.rotation;
                var pos = transform.position + vel * dt;
                // A CORNER INSIDE A TILE: IT BOUNCES OFF ITS SIDE INSTEAD OF GOING THROUGH
                if (Solid != null && Hits(pos, rot, hx, hy, corners))
                {
                    if (!bounced) { vel.x *= -0.45f; vel.z *= -0.45f; bounced = true; }
                    else { vel.x = 0f; vel.z = 0f; }
                    spin *= 0.3f;
                    pos = transform.position + new Vector3(vel.x, Mathf.Min(vel.y, 0f), vel.z) * dt;
                    if (Hits(pos, transform.rotation, hx, hy, corners)) pos = new Vector3(transform.position.x, pos.y, transform.position.z);
                    rot = transform.rotation;
                }
                transform.SetPositionAndRotation(pos, rot);
                spin *= 1f - 0.8f * dt;
                if (!GameController.FastMode) yield return null;
            }
            // TOUCHED THE WATER: IT SPLASHES, SINKS FAST AND DISAPPEARS
            onWater?.Invoke();
            Vector3 from = transform.position;
            for (float t = 0; t < D(0.35f); t += Time.deltaTime)
            {
                transform.position = from + Vector3.down * (2.5f * Ease.OutQuad(t / 0.35f));
                transform.Rotate(axis, Mathf.Rad2Deg * spin * 0.3f * Time.deltaTime, Space.World);
                yield return null;
            }
            gameObject.SetActive(false);
            if (!GameController.FastMode) yield return new WaitForSeconds(0.15f);
        }

        /// <summary>
        /// Whether the block, at that pose, touches a tile that still stands. It checks a lattice of points over its whole
        /// surface (corners, edges and faces), so an edge cannot slip through the rim of a tile between two corners.
        /// </summary>
        bool Hits(Vector3 pos, Quaternion rot, float hx, float hy, Vector3[] unused)
        {
            int ny = Mathf.Max(2, Length * 2);
            for (int a = 0; a <= 2; a++)
                for (int b = 0; b <= ny; b++)
                    for (int c = 0; c <= 2; c++)
                    {
                        if (a == 1 && c == 1 && b > 0 && b < ny) continue;   // INSIDE POINTS: THE SURFACE IS ENOUGH
                        var local = new Vector3((a - 1) * hx, (b / (float)ny * 2f - 1f) * hy, (c - 1) * hx);
                        var p = pos + rot * local;
                        var cell = BlockMath.CellOf(p);
                        if (!Solid(cell)) continue;
                        float top = TopOf != null ? TopOf(cell) : 0f;
                        if (p.y < top - 0.06f && p.y > -0.32f) return true;
                    }
            return false;
        }

        /// <summary>Won: sinks into the hole.</summary>
        public IEnumerator SinkIntoGoal()
        {
            Moving = true;
            var start = transform.position;
            for (float t = 0; t < 0.6f; t += Time.deltaTime)
            {
                transform.position = start + Vector3.down * (Ease.InQuad(t / 0.6f) * (Length + 0.6f));
                yield return null;
            }
            gameObject.SetActive(false);
        }

        /// <summary>
        /// Level start: it falls from the sky, from very high up (out of the screen), already falling fast and
        /// accelerating; steel does not bounce: it lands, settles and can be moved at once.
        /// </summary>
        public IEnumerator Appear(float delay, float height)
        {
            Appearing = true;
            Moving = true;
            var (pos, rot) = BlockMath.Pose(X, Z, O, Length, Floor);
            transform.SetPositionAndRotation(pos + Vector3.up * height, rot);
            meshRenderer.enabled = false;
            if (band != null) band.gameObject.SetActive(false);
            float v0 = Mathf.Clamp(height * 0.7f, 2.5f, 7f);
            float g = 22f * 1.8f;
            float fall = (-v0 + Mathf.Sqrt(v0 * v0 + 2f * g * height)) / g;
            if (delay > 0f) yield return new WaitForSeconds(delay);
            meshRenderer.enabled = true;
            if (band != null) band.gameObject.SetActive(!string.IsNullOrEmpty(PaintName));
            for (float t = 0; t < fall; t += Time.deltaTime)
            {
                transform.position = pos + Vector3.up * (height - v0 * t - 0.5f * g * t * t);
                yield return null;
            }
            transform.position = pos;
            Appearing = false;
            Moving = false;
            ApplyShape();
            Squash();
        }

        /// <summary>A quick squash on landing.</summary>
        public void Squash()
        {
            if (!isActiveAndEnabled) return;
            if (squash != null) StopCoroutine(squash);
            squash = StartCoroutine(SquashRoutine());
        }

        // STEEL DOES NOT DEFORM: ON LANDING IT SETTLES (GOES DOWN A HAIR AND BACK), LIKE SOMETHING VERY HEAVY
        IEnumerator SquashRoutine()
        {
            ApplyShape();
            float y = mesh.localPosition.y;
            for (float t = 0; t < 0.05f; t += Time.deltaTime)
            {
                mesh.localPosition = new Vector3(0, y - 0.035f * Ease.OutQuad(t / 0.05f), 0);
                yield return null;
            }
            for (float t = 0; t < 0.16f; t += Time.deltaTime)
            {
                float k = t / 0.16f;
                mesh.localPosition = new Vector3(0, y - 0.035f * (1f - (k < 0.5f ? 2 * k * k : 1 - Mathf.Pow(-2 * k + 2, 2) / 2)), 0);
                yield return null;
            }
            mesh.localPosition = new Vector3(0, y, 0);
            squash = null;
        }

        /// <summary>A stripe of the colour around the block. "" takes it away (Godot pintar).</summary>
        public void Paint(string name)
        {
            PaintName = name ?? "";
            if (dark) return;
            if (band == null)
            {
                bandMat = Visuals.Std(null, Color.white, 1f, Color.white, 0.5f);
                band = Visuals.Part(MeshKit.Box(new Vector3(1.04f, 0.3f, 1.04f)), mesh, Vector3.zero, bandMat, "Franja").transform;
            }
            if (PaintName == "") { band.gameObject.SetActive(false); return; }
            var c = Visuals.PaintColor(PaintName);
            bandMat.SetColor("_BaseColor", c);
            Visuals.SetEmission(bandMat, c, 0.5f);
            band.gameObject.SetActive(true);
        }

        /// <summary>Picked up a prism: the steel engraving lights up for a moment (Godot destellar).</summary>
        public void Flash()
        {
            if (dark || !isActiveAndEnabled) return;
            if (flash != null) StopCoroutine(flash);
            flash = StartCoroutine(FlashRoutine());
        }

        IEnumerator FlashRoutine()
        {
            for (float t = 0; t < 0.5f; t += Time.deltaTime)
            {
                ownMat.SetFloat("_FuerzaGrabado", Mathf.Lerp(4f, 1.2f, Ease.OutQuad(t / 0.5f)));
                yield return null;
            }
            ownMat.SetFloat("_FuerzaGrabado", 1.2f);
            flash = null;
        }

        /// <summary>Cumbres: the engraving goes round the rainbow, like EDGE's cube.</summary>
        public void Rainbow(bool on)
        {
            if (dark) return;
            if (rainbow != null) { StopCoroutine(rainbow); rainbow = null; }
            if (!on) { ownMat.SetColor("_ColorGrabado", new Color(0.45f, 0.85f, 1f)); return; }
            if (isActiveAndEnabled) rainbow = StartCoroutine(RainbowRoutine());
        }

        float rainbowClock;
        IEnumerator RainbowRoutine()
        {
            while (true)
            {
                rainbowClock += Time.deltaTime;
                ownMat.SetColor("_ColorGrabado", Color.HSVToRGB(rainbowClock % 5f / 5f, 0.7f, 1f));
                yield return null;
            }
        }

        void OnEnable()
        {
            if (EdgeMode && !dark && ownMat != null && rainbow == null) rainbow = StartCoroutine(RainbowRoutine());
        }

        void OnDisable()
        {
            rainbow = null;
            if (shadow != null) shadow.gameObject.SetActive(false);
        }

        // ---------- SHADOW (CUMBRES AND MAGNETS) ----------
        // A DARK SPOT ON TOP OF THE COLUMN UNDER THE CUBE: YOU SEE WHERE IT WILL FALL AND HOW HIGH IT IS.
        // THE HIGHER THE CUBE GOES, THE BIGGER AND SOFTER

        void MoveShadow()
        {
            if (!EdgeMode || dark || Solid == null || TopOf == null || !meshRenderer.enabled)
            {
                if (shadow != null) shadow.gameObject.SetActive(false);
                return;
            }
            if (shadow == null)
            {
                shadowMat = Visuals.Unlit(new Color(0f, 0.02f, 0.08f, 0.8f), 3, false, true, true);
                var go = Visuals.Part(MeshKit.Plane(Vector2.one), null, Vector3.zero, shadowMat, "BlockShadow", false);
                shadow = go.transform;
            }
            // THE BLOCK'S BOX IN THE WORLD (STANDING, LYING, TURNING OR FALLING): ITS FOOTPRINT AND ITS LOWEST POINT
            var m = transform.localToWorldMatrix;
            var half = new Vector3(0.5f, Length / 2f, 0.5f);
            var ext = new Vector3(
                Mathf.Abs(m.m00) * half.x + Mathf.Abs(m.m01) * half.y + Mathf.Abs(m.m02) * half.z,
                Mathf.Abs(m.m10) * half.x + Mathf.Abs(m.m11) * half.y + Mathf.Abs(m.m12) * half.z,
                Mathf.Abs(m.m20) * half.x + Mathf.Abs(m.m21) * half.y + Mathf.Abs(m.m22) * half.z);
            var centre = transform.position;
            var cell = BlockMath.CellOf(centre);
            if (!Solid(cell)) { shadow.gameObject.SetActive(false); return; }
            float floor = TopOf(cell);
            float above = Mathf.Max(centre.y - ext.y - floor, 0f);
            shadow.gameObject.SetActive(above < 12f);
            float grow = above * 0.12f;
            shadow.SetPositionAndRotation(new Vector3(centre.x, floor + 0.012f, centre.z), Quaternion.identity);
            shadow.localScale = new Vector3(ext.x * 1.7f + grow, 1, ext.z * 1.7f + grow);
            shadowMat.SetColor("_BaseColor", new Color(0f, 0.02f, 0.08f, 0.8f * Mathf.Clamp(1f - above * 0.1f, 0.3f, 1f)));
        }

        void OnDestroy()
        {
            if (shadow != null) Destroy(shadow.gameObject);
        }
    }
}
