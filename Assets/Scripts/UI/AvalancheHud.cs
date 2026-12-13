using System;
using System.Collections;
using System.Collections.Generic;
using System.Linq;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace ThinIce
{
    /// <summary>
    /// The Avalanche interface (PRD §8.2), on top of the normal HUD: your ice floe on the left (10 layers, the frost
    /// coming marked on the top ones with its countdown), the 15 rivals on the right as icons (never mini boards),
    /// "N left" at the top, a feed of KOs, what each solve sent, the countdown and the end screen.
    /// </summary>
    public class AvalancheHud : MonoBehaviour
    {
        static readonly Color Ice = new(0.62f, 0.9f, 1f);
        static readonly Color Lost = new(0.08f, 0.13f, 0.2f, 0.7f);
        static readonly Color Danger = new(1f, 0.32f, 0.28f);
        static readonly Color Frost = new(1f, 0.55f, 0.35f);

        public event Action Again, Leave;

        Canvas canvas;
        Avalanche match;
        readonly List<Image> layers = new();
        TextMeshProUGUI incoming, modeLabel, left, tide, center, sub;
        RectTransform feed;
        Image dangerEdge;
        RectTransform floeRect, rootRect;
        readonly List<Rival> rivals = new();
        CanvasGroup endLayer;
        TextMeshProUGUI endPlace, endTitle, endStats;
        TextButton endFirst;
        Coroutine centerTw;
        int shownAlive = -1;

        class Rival
        {
            public RectTransform Root;
            public Image Plate, Outline, AttackDot;
            public TextMeshProUGUI Name, Badges, Place;
            public readonly List<Image> Layers = new();
            public CanvasGroup Group;
        }

        public static AvalancheHud Create()
        {
            var c = Style.Canvas("Avalanche HUD", 11);
            var h = c.gameObject.AddComponent<AvalancheHud>();
            h.canvas = c;
            h.Build(c.transform);
            c.enabled = false;
            return h;
        }

        public bool Visible { set => canvas.enabled = value; }

        public void PressAgain() => Again?.Invoke();

        static Image Box(Transform parent, string name, Color color, Vector2 anchor, Vector2 pos, Vector2 size)
        {
            var rt = Style.At(name, parent, anchor, pos, size);
            var img = rt.gameObject.AddComponent<Image>();
            img.sprite = Style.Rounded;
            img.type = Image.Type.Sliced;
            img.color = color;
            img.raycastTarget = false;
            return img;
        }

        void Build(Transform root)
        {
            // RED GLOW AT THE EDGES WHEN IN DANGER (3 LAYERS OR LESS, OR FROST ABOUT TO LAND)
            dangerEdge = Style.Full("Danger", root).gameObject.AddComponent<Image>();
            dangerEdge.sprite = EdgeSprite();
            dangerEdge.type = Image.Type.Sliced;
            dangerEdge.color = Danger.WithAlpha(0f);
            dangerEdge.raycastTarget = false;

            // ---- YOUR FLOE: LEFT, MIDDLE ----
            rootRect = (RectTransform)root;
            var floe = Style.At("Floe", root, new Vector2(0, 0.5f), new Vector2(40, -10), new Vector2(34, 300));
            floeRect = floe;
            Box(floe, "Back", Style.Shade(new Color(0.01f, 0.03f, 0.07f), 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(42, 312));
            for (int i = 0; i < Avalanche.MaxLayers; i++)
                layers.Add(Box(floe, "Layer" + i, Ice, new Vector2(0.5f, 0), new Vector2(0, 2 + i * 29.6f), new Vector2(30, 25)));
            incoming = Style.Text(floe, "", 15, Frost, Style.Strong, TextAlignmentOptions.Center);
            Place(incoming.rectTransform, new Vector2(0.5f, 1), new Vector2(0, 30), new Vector2(160, 24));
            var floeLabel = Style.Caps(floe, Texts.T("av_banquisa"), 10, Style.Dim.WithAlpha(0.8f));
            floeLabel.alignment = TextAlignmentOptions.Center;
            Place(floeLabel.rectTransform, new Vector2(0.5f, 0), new Vector2(0, -26), new Vector2(160, 16));
            modeLabel = Style.Text(root, "", 13, Style.Dim, Style.Strong);
            Place(modeLabel.rectTransform, new Vector2(0, 0), new Vector2(26, 64), new Vector2(260, 40));
            modeLabel.textWrappingMode = TextWrappingModes.Normal;

            // ---- TOP CENTRE: HOW MANY ARE LEFT, THE TIDE ----
            left = Style.Text(root, "", 30, Style.White, Style.Title, TextAlignmentOptions.Center);
            Place(left.rectTransform, new Vector2(0.5f, 1), new Vector2(0, -16), new Vector2(400, 40));
            tide = Style.Text(root, "", 13, Style.Dim, Style.Strong, TextAlignmentOptions.Center);
            Place(tide.rectTransform, new Vector2(0.5f, 1), new Vector2(0, -56), new Vector2(400, 20));

            // ---- CENTRE: COUNTDOWN, WHAT A SOLVE SENT ----
            center = Style.Text(root, "", 46, Style.White, Style.Title, TextAlignmentOptions.Center);
            Place(center.rectTransform, new Vector2(0.5f, 1), new Vector2(0, -84), new Vector2(900, 60));
            sub = Style.Text(root, "", 17, Style.Accent, Style.Strong, TextAlignmentOptions.Center);
            Place(sub.rectTransform, new Vector2(0.5f, 1), new Vector2(0, -142), new Vector2(900, 26));

            // ---- RIGHT: 15 RIVALS IN TWO COLUMNS ----
            var grid = Style.At("Rivals", root, new Vector2(1, 0.5f), new Vector2(-22, -40), new Vector2(236, 8 * 38));
            for (int i = 1; i < Avalanche.Count; i++)
            {
                int col = (i - 1) % 2, row = (i - 1) / 2;
                rivals.Add(MakeRival(grid, new Vector2(col * 120, -row * 38)));
            }

            // ---- FEED: UNDER THE RIVALS ----
            feed = Style.At("Feed", root, new Vector2(1, 0), new Vector2(-22, 86), new Vector2(300, 80));
            var fv = Style.Column(feed, 2, TextAnchor.LowerRight);
            fv.childControlWidth = true;

            BuildEnd(root);
        }

        static void Place(RectTransform rt, Vector2 anchor, Vector2 pos, Vector2 size)
        {
            rt.anchorMin = rt.anchorMax = rt.pivot = anchor;
            rt.anchoredPosition = pos;
            rt.sizeDelta = size;
        }

        Rival MakeRival(RectTransform grid, Vector2 pos)
        {
            var r = new Rival();
            r.Root = Style.At("Rival", grid, new Vector2(0, 1), pos, new Vector2(114, 34));
            r.Group = r.Root.gameObject.AddComponent<CanvasGroup>();
            r.Outline = Box(r.Root, "Outline", Style.Accent.WithAlpha(0f), new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(118, 38));
            r.Plate = Box(r.Root, "Plate", Style.Shade(new Color(0.02f, 0.05f, 0.1f), 0.72f), new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(114, 34));
            r.Name = Style.Text(r.Root, "", 12, Style.White, Style.Strong);
            Place(r.Name.rectTransform, new Vector2(0, 1), new Vector2(7, -2), new Vector2(80, 18));
            r.Name.overflowMode = TextOverflowModes.Ellipsis;
            r.Badges = Style.Text(r.Root, "", 11, Style.Gold, Style.Strong, TextAlignmentOptions.Right);
            Place(r.Badges.rectTransform, new Vector2(1, 1), new Vector2(-6, -2), new Vector2(40, 18));
            for (int i = 0; i < Avalanche.MaxLayers; i++)
                r.Layers.Add(Box(r.Root, "L" + i, Ice, new Vector2(0, 0), new Vector2(7 + i * 10, 6), new Vector2(8, 6)));
            r.Place = Style.Text(r.Root, "", 14, Style.Dim, Style.Title, TextAlignmentOptions.Right);
            Place(r.Place.rectTransform, new Vector2(1, 0), new Vector2(-6, 2), new Vector2(50, 20));
            r.AttackDot = Box(r.Root, "Attacking you", Danger, new Vector2(0, 0.5f), new Vector2(-8, 0), new Vector2(6, 6));
            return r;
        }

        void BuildEnd(Transform root)
        {
            var rt = Style.Full("End", root);
            endLayer = rt.gameObject.AddComponent<CanvasGroup>();
            Style.Veil(rt, 0.8f);
            var v = Style.At("Box", rt, new Vector2(0.5f, 0.5f), new Vector2(0, 10), new Vector2(560, 400));
            Style.Column(v, 4, TextAnchor.MiddleCenter).childControlWidth = true;
            endTitle = Style.Caps(v, "", 16, Style.Accent);
            endTitle.alignment = TextAlignmentOptions.Center;
            endPlace = Style.Text(v, "", 110, Style.White, Style.Title, TextAlignmentOptions.Center);
            endStats = Style.Text(v, "", 17, Style.Dim, null, TextAlignmentOptions.Center);
            endStats.textWrappingMode = TextWrappingModes.Normal;
            Style.Space(v, 0, 16);
            var row = Style.Node("Buttons", v);
            Style.Row(row, 18, TextAnchor.MiddleCenter);
            endFirst = Style.Button(row, Texts.T("av_otra"), 22, () => Again?.Invoke(), 200, 50, TextAlignmentOptions.Center);
            Style.Button(row, Texts.T("menu"), 22, () => Leave?.Invoke(), 160, 50, TextAlignmentOptions.Center);
            endLayer.gameObject.SetActive(false);
        }

        // ---------- MATCH ----------

        public void Begin(Avalanche m)
        {
            match = m;
            shownAlive = -1;
            for (int i = 0; i < rivals.Count; i++) rivals[i].Name.text = m.Players[i + 1].Name;
            foreach (Transform c in feed) Destroy(c.gameObject);
            endLayer.gameObject.SetActive(false);
            center.text = sub.text = "";
            Visible = true;
            Refresh();
        }

        public IEnumerator Countdown()
        {
            foreach (var s in new[] { "3", "2", "1" })
            {
                Show(s, Texts.T("av_preparate"), 0.9f, Style.White);
                Sfx.Play("volteo", 0.8f);
                yield return new WaitForSeconds(0.9f);
            }
            Show(Texts.T("av_ya"), "", 0.8f, Style.Accent);
            Sfx.Play("estrella", 1.2f);
        }

        void Show(string big, string small, float time, Color color)
        {
            Tw.Stop(this, ref centerTw);
            center.text = big;
            center.color = color;
            sub.text = small;
            var g = Tw.Group(center);
            var gs = Tw.Group(sub);
            center.rectTransform.localScale = Vector3.one * 1.25f;
            centerTw = Tw.Run(this, time, k =>
            {
                center.rectTransform.localScale = Vector3.one * Mathf.Lerp(1.25f, 1f, Tw.QuartOut(Mathf.Min(1f, k * 3f)));
                float a = k < 0.7f ? 1f : 1f - (k - 0.7f) / 0.3f;
                g.alpha = gs.alpha = a;
            });
        }

        /// <summary>A solve: how much frost went to whom (or how much was cancelled).</summary>
        public void Solved(int sent, string to, int cancelled, int combo)
        {
            string big = sent > 0 ? $"+{sent} ◆" : cancelled > 0 ? $"−{cancelled} ◆" : "✓";
            string small = sent > 0 ? Texts.Format("av_enviada", to) : cancelled > 0 ? Texts.T("av_cancelada") : Texts.T("av_reparada");
            if (combo >= 3) small += "   ·   " + Texts.Format("av_combo", combo);
            Show(big, small, 1.1f, sent > 0 ? Frost : Style.Accent);
        }

        public void Event(Avalanche.Event e)
        {
            string line = null;
            switch (e.Kind)
            {
                case "ko":
                    var who = match.Players[e.A];
                    line = e.B == 0 ? Texts.Format("av_tu_ko", who.Name) : e.B > 0 ? Texts.Format("av_ko_por", match.Players[e.B].Name, who.Name) : Texts.Format("av_ko", who.Name);
                    if (line.Length > 0) line = char.ToUpper(line[0]) + line.Substring(1);
                    if (e.B == 0) { Show("KO", Texts.Format("av_tu_ko", who.Name), 1.3f, Style.Gold); Sfx.Play("estrella", 0.8f); }
                    break;
                case "attack":
                    if (e.B == 0)
                    {
                        line = Texts.Format("av_te_ataca", match.Players[e.A].Name, e.Amount);
                        Sfx.Play("rotura", 1.6f, 0.4f);
                        StartCoroutine(Fly(rivals[e.A - 1].Root.position, floeRect.TransformPoint(new Vector3(0, floeRect.rect.yMax - 10, 0)), Frost, e.Amount, false));
                    }
                    else if (e.A == 0)
                        StartCoroutine(Fly(rootRect.TransformPoint(new Vector3(0, rootRect.rect.height * 0.12f, 0)), rivals[e.B - 1].Root.position, Style.Accent, e.Amount, true));
                    break;
                case "tide":
                    line = Texts.T("av_marea_sube");
                    Sfx.Play("salpicadura", 0.7f, 0.5f);
                    break;
            }
            if (line == null) return;
            var t = Style.Text(feed, line, 13, e.Kind == "ko" ? Style.White : Style.Dim, Style.Strong, TextAlignmentOptions.Right);
            if (e.Kind == "attack") t.color = Frost;
            while (feed.childCount > 4) DestroyImmediate(feed.GetChild(0).gameObject);
            var g = Tw.Group(t);
            Tw.Run(this, 5f, k => { if (g) g.alpha = k < 0.8f ? 1f : 1f - (k - 0.8f) / 0.2f; }, null, 0f, () => { if (t) Destroy(t.gameObject); });
        }

        public void Refresh()
        {
            if (match == null) return;
            var you = match.You;
            float now = match.Time;
            int pending = you.Pending;
            float soonest = you.Incoming.Count > 0 ? you.Incoming.Min(f => f.At) - now : 0f;
            float blink = 0.55f + 0.45f * Mathf.Sin(Time.unscaledTime * 12f);
            bool danger = you.Layers <= 3 && !you.Out;
            for (int i = 0; i < layers.Count; i++)
            {
                bool has = i < you.Layers;
                bool doomed = has && i >= you.Layers - pending;   // THE TOP ONES THE FROST COMING WILL BREAK
                layers[i].color = !has ? Lost : doomed ? Color.Lerp(Ice, Frost, blink) : danger ? Color.Lerp(Ice, Danger, 0.55f) : Ice;
            }
            incoming.text = pending > 0 ? $"◆ {pending}  ·  {Mathf.Max(0f, soonest):0.0}s" : "";
            float edge = (danger ? 0.35f + 0.15f * Mathf.Sin(Time.unscaledTime * 4f) : 0f) + (pending > 0 && soonest < 1.5f ? 0.3f * blink : 0f);
            dangerEdge.color = Danger.WithAlpha(Mathf.Clamp01(edge));

            string target = you.Target >= 0 ? match.Players[you.Target].Name : "—";
            modeLabel.text = $"{Texts.T("av_objetivo")}: <color=#FFFFFF>{Texts.T("av_modo_" + you.Mode.ToString().ToLowerInvariant())}</color>  →  {target}\n<size=11><alpha=#99>Q / E</size>";

            if (match.Alive != shownAlive)
            {
                shownAlive = match.Alive;
                left.text = Texts.Format("av_quedan", match.Alive);
                left.rectTransform.localScale = Vector3.one * 1.3f;
                Tw.Run(this, 0.4f, k => left.rectTransform.localScale = Vector3.one * Mathf.Lerp(1.3f, 1f, Tw.QuartOut(k)));
            }
            float toTide = match.NextTide - now;
            tide.text = now < Avalanche.TideStart - 20f
                ? $"{(int)now / 60}:{(int)now % 60:00}"
                : Texts.Format("av_marea", Mathf.CeilToInt(Mathf.Max(0f, toTide)));
            tide.color = toTide < 4f ? Danger : Style.Dim;

            for (int i = 0; i < rivals.Count; i++)
            {
                var p = match.Players[i + 1];
                var r = rivals[i];
                r.Group.alpha = p.Out ? 0.38f : 1f;
                r.Place.text = p.Out ? "#" + p.Place : "";
                r.Badges.text = p.Badges > 0 ? "★" + p.Badges : "";
                bool low = p.Layers <= 3;
                for (int k = 0; k < r.Layers.Count; k++)
                {
                    r.Layers[k].gameObject.SetActive(!p.Out);
                    r.Layers[k].color = k < p.Layers ? (low ? Danger : Ice) : Lost;
                }
                bool aimed = you.Target == p.Id && !p.Out;
                r.Outline.color = Style.Accent.WithAlpha(aimed ? 0.9f : 0f);
                r.AttackDot.gameObject.SetActive(!p.Out && p.Target == 0);
                r.AttackDot.color = Danger.WithAlpha(blink);
                r.Plate.color = low && !p.Out ? Style.Shade(new Color(0.25f, 0.03f, 0.03f), 0.7f) : Style.Shade(new Color(0.02f, 0.05f, 0.1f), 0.72f);
            }
        }

        /// <summary>Frost flying between two points of the screen: a bright shard on an arc with a short trail.</summary>
        IEnumerator Fly(Vector3 from, Vector3 to, Color color, int amount, bool outgoing)
        {
            int n = Mathf.Clamp(amount, 1, 5);
            var shards = new List<Image>();
            for (int i = 0; i < n * 3; i++)
            {
                var img = Box(rootRect, "Shard", color, new Vector2(0.5f, 0.5f), Vector2.zero, Vector2.one * (i % 3 == 0 ? 11f : 6f - i % 3));
                img.transform.rotation = Quaternion.Euler(0, 0, 45);
                shards.Add(img);
            }
            float scale = rootRect.lossyScale.x;
            var bend = Vector3.up * (outgoing ? 120f : -60f) * scale + Vector3.left * 40f * scale;
            const float time = 0.55f;
            for (float t = 0; t < time + 0.3f; t += Time.deltaTime)
            {
                for (int i = 0; i < shards.Count; i++)
                {
                    int lead = i / 3, tail = i % 3;
                    float k = Mathf.Clamp01((t - lead * 0.06f - tail * 0.035f) / time);
                    float e = k * k * (3f - 2f * k);
                    var p = Vector3.Lerp(Vector3.Lerp(from, from + bend, e), Vector3.Lerp(from + bend, to, e), e);
                    shards[i].transform.position = p;
                    shards[i].color = color.WithAlpha(k <= 0f || k >= 1f ? 0f : 1f - tail * 0.3f);
                }
                yield return null;
            }
            foreach (var i in shards) Destroy(i.gameObject);
            if (!outgoing) Sfx.Play("rotura", 1.2f, 0.3f);
        }

        public void ShowEnd(bool won)
        {
            var you = match.You;
            endTitle.text = (won ? Texts.T("av_ganaste") : Texts.T("av_hundido")).ToUpperInvariant();
            endTitle.color = won ? Style.Gold : Style.Accent;
            endPlace.text = "#" + you.Place;
            endPlace.color = won ? Style.Gold : Style.White;
            float t = won ? match.Time : you.OutAt;
            endStats.text = Texts.Format("av_resumen", you.Solved, you.KOs, you.Sent, $"{(int)t / 60}:{(int)t % 60:00}");
            endLayer.gameObject.SetActive(true);
            endLayer.alpha = 0f;
            Tw.Run(this, 0.5f, k => endLayer.alpha = k, Tw.Sine);
            endFirst.Select();
            center.text = sub.text = "";
        }

        public void Hide()
        {
            match = null;
            Visible = false;
            endLayer.gameObject.SetActive(false);
        }

        // A SOFT RED BORDER (SLICED): TRANSPARENT IN THE MIDDLE
        static Sprite edgeSprite;
        static Sprite EdgeSprite()
        {
            if (edgeSprite != null) return edgeSprite;
            const int n = 64, b = 30;
            var tex = new Texture2D(n, n, TextureFormat.RGBA32, false) { wrapMode = TextureWrapMode.Clamp };
            for (int y = 0; y < n; y++)
                for (int x = 0; x < n; x++)
                {
                    int d = Mathf.Min(Mathf.Min(x, n - 1 - x), Mathf.Min(y, n - 1 - y));
                    float a = d >= b ? 0f : Mathf.Pow(1f - d / (float)b, 2f);
                    tex.SetPixel(x, y, new Color(1, 1, 1, a));
                }
            tex.Apply();
            edgeSprite = Sprite.Create(tex, new Rect(0, 0, n, n), new Vector2(0.5f, 0.5f), 100, 0, SpriteMeshType.FullRect, new Vector4(b, b, b, b));
            return edgeSprite;
        }
    }
}
