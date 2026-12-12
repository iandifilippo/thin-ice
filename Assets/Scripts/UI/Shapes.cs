using System;
using System.Collections;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace ThinIce
{
    /// <summary>A drawn star, not a glyph (estrella.gd): flat gold when owned, only the outline when not.</summary>
    public class StarShape : MaskableGraphic
    {
        bool full = true;
        public bool Full { get => full; set { full = value; SetVerticesDirty(); } }

        public static StarShape Create(Transform parent, float size)
        {
            var rt = Style.Node("Star", parent);
            rt.sizeDelta = new Vector2(size, size);
            var le = rt.gameObject.AddComponent<LayoutElement>();
            le.minWidth = le.preferredWidth = le.minHeight = le.preferredHeight = size;
            rt.gameObject.AddComponent<CanvasRenderer>();   // RequireComponent DOES NOT ADD IT FOR THESE CUSTOM GRAPHICS
            var s = rt.gameObject.AddComponent<StarShape>();
            s.raycastTarget = false;
            return s;
        }

        protected override void OnPopulateMesh(VertexHelper vh)
        {
            vh.Clear();
            var r = rectTransform.rect;
            var c = r.center;
            float rad = Mathf.Min(r.width, r.height) * 0.5f;
            var pts = new Vector2[10];
            for (int i = 0; i < 10; i++)
            {
                float a = Mathf.PI / 2f - i * Mathf.PI / 5f;   // UP, CLOCKWISE (UI Y GOES UP)
                pts[i] = c + new Vector2(Mathf.Cos(a), Mathf.Sin(a)) * (i % 2 == 0 ? rad : rad * 0.45f);
            }
            if (full)
            {
                var col = new Color(1f, 0.86f, 0.45f);
                vh.AddVert(c, col, Vector2.zero);
                for (int i = 0; i < 10; i++) vh.AddVert(pts[i], col, Vector2.zero);
                for (int i = 0; i < 10; i++) vh.AddTriangle(0, 1 + i, 1 + (i + 1) % 10);
            }
            else
                Shapes.Polyline(vh, pts, true, Mathf.Max(1.2f, rad * 0.09f), new Color(1, 1, 1, 0.35f));
        }
    }

    /// <summary>Round mouse icon of the HUD (hud.gd Icono): a thin ring with the drawing inside and the key below.</summary>
    public class RoundIcon : MaskableGraphic, IPointerEnterHandler, IPointerExitHandler, IPointerClickHandler
    {
        public bool Pause;
        public bool Undo;              // A HOOKED ARROW POINTING BACK
        public event Action Clicked;
        bool over;

        public static RoundIcon Create(Transform parent, bool pause, string key, Action click, bool undo = false)
        {
            var rt = Style.Node(undo ? "Undo" : pause ? "Pause" : "Restart", parent);
            var le = rt.gameObject.AddComponent<LayoutElement>();
            le.preferredWidth = 46; le.preferredHeight = 60;
            rt.gameObject.AddComponent<CanvasRenderer>();
            var ic = rt.gameObject.AddComponent<RoundIcon>();
            ic.Pause = pause;
            ic.Undo = undo;
            ic.Clicked += click;
            var t = Style.Text(rt, key, 11, Style.Dim.WithAlpha(0.6f), Style.Strong, TMPro.TextAlignmentOptions.Center);
            t.fontSharedMaterial = t.font.material;
            var tr = t.rectTransform;
            tr.anchorMin = new Vector2(0, 0); tr.anchorMax = new Vector2(1, 0); tr.pivot = new Vector2(0.5f, 0);
            tr.sizeDelta = new Vector2(0, 14); tr.anchoredPosition = new Vector2(0, 0);
            return ic;
        }

        public void OnPointerEnter(PointerEventData e) { over = true; SetVerticesDirty(); }
        public void OnPointerExit(PointerEventData e) { over = false; SetVerticesDirty(); }
        public void OnPointerClick(PointerEventData e) { if (e.button == PointerEventData.InputButton.Left) Clicked?.Invoke(); }

        protected override void OnPopulateMesh(VertexHelper vh)
        {
            vh.Clear();
            var r = rectTransform.rect;
            var c = new Vector2(r.center.x, r.yMax - 22);
            var col = Style.White.WithAlpha(over ? 0.95f : 0.6f);
            if (over) Shapes.Disc(vh, c, 21, new Color(1, 1, 1, 0.08f));
            Shapes.Arc(vh, c, 21, 0, 360, 48, 1.5f, col.WithAlpha(col.a * 0.6f));
            if (Undo)
            {
                // A HOOK: THE TOP OF A CIRCLE FROM THE RIGHT, ENDING IN AN ARROWHEAD THAT POINTS LEFT
                Shapes.Arc(vh, c + new Vector2(1, -2), 7, -70, 120, 24, 2.2f, col);
                Shapes.Quad(vh, new Rect(c.x - 6, c.y + 4, 8, 2.2f), col);
                int j = vh.currentVertCount;
                vh.AddVert(new Vector2(c.x - 10, c.y + 5.1f), col, Vector2.zero);
                vh.AddVert(new Vector2(c.x - 5, c.y + 10), col, Vector2.zero);
                vh.AddVert(new Vector2(c.x - 5, c.y + 0.2f), col, Vector2.zero);
                vh.AddTriangle(j, j + 1, j + 2);
            }
            else if (Pause)
            {
                Shapes.Quad(vh, new Rect(c.x - 6, c.y - 7, 4, 14), col);
                Shapes.Quad(vh, new Rect(c.x + 2, c.y - 7, 4, 14), col);
            }
            else
            {
                // GODOT DRAWS FROM -60 TO 230 DEGREES WITH Y DOWN: HERE Y GOES UP, SO THE ANGLES FLIP
                Shapes.Arc(vh, c, 8, -230, 60, 24, 2.2f, col);
                float a = 60f * Mathf.Deg2Rad;
                var tip = c + new Vector2(Mathf.Cos(a), Mathf.Sin(a)) * 8f;
                int i = vh.currentVertCount;
                vh.AddVert(tip + new Vector2(-1, 5), col, Vector2.zero);
                vh.AddVert(tip + new Vector2(5, -1), col, Vector2.zero);
                vh.AddVert(tip + new Vector2(-3, -3), col, Vector2.zero);
                vh.AddTriangle(i, i + 1, i + 2);
            }
        }
    }

    public static class Shapes
    {
        public static void Quad(VertexHelper vh, Rect r, Color col)
        {
            int i = vh.currentVertCount;
            vh.AddVert(new Vector2(r.xMin, r.yMin), col, Vector2.zero);
            vh.AddVert(new Vector2(r.xMin, r.yMax), col, Vector2.zero);
            vh.AddVert(new Vector2(r.xMax, r.yMax), col, Vector2.zero);
            vh.AddVert(new Vector2(r.xMax, r.yMin), col, Vector2.zero);
            vh.AddTriangle(i, i + 1, i + 2);
            vh.AddTriangle(i, i + 2, i + 3);
        }

        public static void Disc(VertexHelper vh, Vector2 c, float r, Color col, int seg = 48)
        {
            int i0 = vh.currentVertCount;
            vh.AddVert(c, col, Vector2.zero);
            for (int k = 0; k <= seg; k++)
            {
                float a = k * Mathf.PI * 2f / seg;
                vh.AddVert(c + new Vector2(Mathf.Cos(a), Mathf.Sin(a)) * r, col, Vector2.zero);
                if (k > 0) vh.AddTriangle(i0, i0 + k, i0 + k + 1);
            }
        }

        /// <summary>An arc as a band of the given width, from a0 to a1 degrees (counter-clockwise, Y up).</summary>
        public static void Arc(VertexHelper vh, Vector2 c, float r, float a0, float a1, int seg, float width, Color col)
        {
            int i0 = vh.currentVertCount;
            for (int k = 0; k <= seg; k++)
            {
                float a = Mathf.Lerp(a0, a1, k / (float)seg) * Mathf.Deg2Rad;
                var d = new Vector2(Mathf.Cos(a), Mathf.Sin(a));
                vh.AddVert(c + d * (r - width / 2f), col, Vector2.zero);
                vh.AddVert(c + d * (r + width / 2f), col, Vector2.zero);
                if (k > 0)
                {
                    int i = i0 + k * 2;
                    vh.AddTriangle(i - 2, i - 1, i + 1);
                    vh.AddTriangle(i - 2, i + 1, i);
                }
            }
        }

        public static void Polyline(VertexHelper vh, Vector2[] pts, bool closed, float width, Color col)
        {
            int n = closed ? pts.Length : pts.Length - 1;
            for (int k = 0; k < n; k++)
            {
                var a = pts[k];
                var b = pts[(k + 1) % pts.Length];
                var side = Vector2.Perpendicular((b - a).normalized) * width / 2f;
                // A LITTLE PAST EACH END SO THE CORNERS CLOSE
                var ext = (b - a).normalized * width / 2f;
                int i = vh.currentVertCount;
                vh.AddVert(a - ext - side, col, Vector2.zero);
                vh.AddVert(a - ext + side, col, Vector2.zero);
                vh.AddVert(b + ext + side, col, Vector2.zero);
                vh.AddVert(b + ext - side, col, Vector2.zero);
                vh.AddTriangle(i, i + 1, i + 2);
                vh.AddTriangle(i, i + 2, i + 3);
            }
        }
    }

    /// <summary>Godot-style tweens for the interface: they run on unscaled time so they work with the game paused.</summary>
    public static class Tw
    {
        public static Coroutine Run(MonoBehaviour owner, float duration, Action<float> step, Func<float, float> ease = null, float delay = 0f, Action done = null)
        {
            if (owner == null || !owner.isActiveAndEnabled) { step(1f); done?.Invoke(); return null; }
            return owner.StartCoroutine(Routine(duration, step, ease, delay, done));
        }

        static IEnumerator Routine(float duration, Action<float> step, Func<float, float> ease, float delay, Action done)
        {
            for (float t = 0; t < delay; t += Time.unscaledDeltaTime) yield return null;
            for (float t = 0; t < duration; t += Time.unscaledDeltaTime)
            {
                float k = t / duration;
                step(ease != null ? ease(k) : k);
                yield return null;
            }
            step(1f);
            done?.Invoke();
        }

        public static void Stop(MonoBehaviour owner, ref Coroutine c)
        {
            if (c != null && owner != null) owner.StopCoroutine(c);
            c = null;
        }

        public static float Sine(float t) => -(Mathf.Cos(Mathf.PI * t) - 1f) / 2f;
        public static float Quad(float t) => t < 0.5f ? 2f * t * t : 1f - Mathf.Pow(-2f * t + 2f, 2f) / 2f;
        public static float QuartOut(float t) => 1f - Mathf.Pow(1f - t, 4f);
        public static float BackOut(float t) { const float c1 = 1.70158f, c3 = c1 + 1f; return 1f + c3 * Mathf.Pow(t - 1f, 3f) + c1 * Mathf.Pow(t - 1f, 2f); }

        /// <summary>Alpha of a whole branch of the interface (Godot modulate.a).</summary>
        public static CanvasGroup Group(Component c) => c.TryGetComponent(out CanvasGroup g) ? g : c.gameObject.AddComponent<CanvasGroup>();
    }
}
