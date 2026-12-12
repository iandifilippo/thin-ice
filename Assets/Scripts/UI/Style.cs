using System;
using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.InputSystem.UI;
using UnityEngine.UI;

namespace ThinIce
{
    /// <summary>
    /// The interface style (estilo.gd): almost no boxes, white text over the game with a soft shadow, two typefaces
    /// (Unbounded for titles and numbers, Sora for the rest) and buttons that are just text until hovered.
    /// Every screen is laid out in Godot's 1152x648 units, so the sizes are the same numbers as in the original.
    /// </summary>
    public static class Style
    {
        public static readonly Color White = new(0.94f, 0.97f, 1f);
        public static readonly Color Dim = new(0.7f, 0.78f, 0.88f);
        public static readonly Color Accent = new(0.55f, 0.95f, 0.85f);
        public static readonly Color Gold = new(1f, 0.86f, 0.45f);
        public static readonly Color Shadow = new(0f, 0.02f, 0.06f, 0.55f);

        public static Color WithAlpha(this Color c, float a) => new(c.r, c.g, c.b, a);

        // GODOT BLENDS THE INTERFACE IN sRGB; UNITY (LINEAR) BLENDS IN LINEAR LIGHT, SO A SEE-THROUGH COLOUR LOOKS
        // LIGHTER OR WEAKER. THESE GIVE THE ALPHA THAT LOOKS THE SAME OVER THE DARK GAME
        static bool Linear => QualitySettings.activeColorSpace == ColorSpace.Linear;
        /// <summary>A dark veil of Godot alpha a.</summary>
        public static float OverDarkShade(float a) => Linear ? 1f - Mathf.Pow(1f - a, 2.2f) : a;
        /// <summary>A light wash of Godot alpha a.</summary>
        public static float OverDarkLight(float a) => Linear ? Mathf.Pow(a, 2.2f) : a;
        public static Color Shade(Color c, float a) => new(c.r, c.g, c.b, OverDarkShade(a));

        static readonly Dictionary<string, Color> modeColors = new()
        {
            ["facil"] = new(0.6f, 0.88f, 1f), ["intermedio"] = new(0.35f, 0.72f, 1f), ["dificil"] = new(0.5f, 0.55f, 1f),
            ["puentes"] = new(0.45f, 0.9f, 0.6f), ["troll"] = new(0.82f, 0.55f, 1f), ["portales"] = new(0.75f, 0.5f, 1f),
            ["pintura"] = new(1f, 0.7f, 0.35f), ["resbaloso"] = new(0.7f, 0.92f, 1f), ["resbaloso2"] = new(0.6f, 0.85f, 1f),
            ["deshielo"] = new(1f, 0.6f, 0.4f), ["deshielo2"] = new(1f, 0.5f, 0.35f), ["forja"] = new(1f, 0.55f, 0.3f),
            ["prismas"] = new(1f, 0.5f, 0.75f), ["cumbres"] = new(0.85f, 0.85f, 1f), ["imposible"] = new(1f, 0.4f, 0.4f),
            ["mundial"] = new(1f, 0.82f, 0.4f), ["despegue"] = new(0.45f, 0.95f, 1f), ["tutorial_bloque"] = new(0.55f, 0.85f, 1f),
            ["tutorial_cubo"] = new(0.6f, 1f, 0.8f), ["tutorial_pro"] = new(1f, 0.85f, 0.35f), ["quiebre"] = new(1f, 0.55f, 0.4f),
            ["rebote"] = new(1f, 0.82f, 0.3f), ["expedicion"] = new(0.5f, 1f, 0.7f), ["sombra"] = new(1f, 0.3f, 0.4f),
            ["aventura"] = new(0.75f, 0.55f, 1f), ["maestro"] = new(0.55f, 0.8f, 1f), ["relampago"] = new(1f, 0.9f, 0.35f),
            ["travesia"] = new(0.4f, 0.9f, 0.8f), ["cumbres2"] = new(0.85f, 0.85f, 1f), ["prismas2"] = new(1f, 0.5f, 0.75f),
            ["forja2"] = new(1f, 0.55f, 0.3f), ["portales2"] = new(0.75f, 0.5f, 1f), ["pintura2"] = new(1f, 0.7f, 0.35f),
            ["deshielo3"] = new(1f, 0.6f, 0.4f), ["puentes2"] = new(0.45f, 0.9f, 0.6f), ["imanes"] = new(0.78f, 0.6f, 1f),
            ["imanes2"] = new(0.78f, 0.6f, 1f), ["archipielago"] = new(0.7f, 0.6f, 1f), ["volcan"] = new(1f, 0.45f, 0.15f),
            ["mania6"] = new(0.4f, 0.9f, 0.8f), ["mania7"] = new(0.42f, 0.85f, 0.9f), ["mania8"] = new(0.45f, 0.8f, 1f),
            ["mania9"] = new(0.5f, 0.72f, 1f), ["mania10"] = new(0.55f, 0.65f, 1f), ["mania12"] = new(0.65f, 0.6f, 1f),
            ["mios"] = new(1f, 0.65f, 0.4f), ["editor"] = new(1f, 0.65f, 0.4f),
        };

        public static Color ModeColor(string pack) => modeColors.TryGetValue(pack, out var c) ? c : Accent;

        // ---------- TYPEFACES ----------

        static TMP_FontAsset regular, strong, title, symbols;
        static readonly Dictionary<TMP_FontAsset, Material> shadowed = new();

        static TMP_FontAsset Make(string file)
        {
            var f = TMP_FontAsset.CreateFontAsset(Resources.Load<Font>("Fonts/" + file), 90, 9, UnityEngine.TextCore.LowLevel.GlyphRenderMode.SDFAA, 1024, 1024);
            f.name = file;
            if (symbols == null) symbols = TMP_FontAsset.CreateFontAsset(Resources.Load<Font>("Fonts/simbolos"), 90, 9, UnityEngine.TextCore.LowLevel.GlyphRenderMode.SDFAA, 512, 512);
            f.fallbackFontAssetTable = new List<TMP_FontAsset> { symbols };
            if (SystemSymbols != null) f.fallbackFontAssetTable.Add(SystemSymbols);
            return f;
        }

        // LIKE GODOT, WHAT THE GAME'S FONTS LACK (◆ ❄ ✓ ⏱) COMES FROM A SYSTEM FONT
        static TMP_FontAsset system;
        static bool systemTried;
        static TMP_FontAsset SystemSymbols
        {
            get
            {
                if (system != null || (systemTried && ReferenceEquals(system, null))) return system;
                systemTried = true;
                foreach (var family in new[] { "Apple Symbols", "Segoe UI Symbol", "DejaVu Sans", "Noto Sans Symbols 2" })
                {
                    try { system = TMP_FontAsset.CreateFontAsset(family, "Regular", 90); }
                    catch (Exception) { system = null; }
                    if (system != null) { system.name = family; break; }
                }
                return system;
            }
        }

        // UNITY NULL CHECKS, NOT ??=: WITH "ENTER PLAY MODE" WITHOUT DOMAIN RELOAD THE OLD ASSETS ARE DESTROYED BUT NOT null
        public static TMP_FontAsset Regular => regular != null ? regular : regular = Make("sora-400");      // TEXT
        public static TMP_FontAsset Strong => strong != null ? strong : strong = Make("sora-600");          // BUTTONS AND LABELS
        public static TMP_FontAsset Title => title != null ? title : title = Make("unbounded-700");          // TITLES AND NUMBERS

        /// <summary>The font's material with the soft shadow every Godot label has (tema.tres).</summary>
        public static Material ShadowMat(TMP_FontAsset f)
        {
            if (shadowed.TryGetValue(f, out var m) && m != null) return m;
            m = new Material(f.material) { name = f.name + " shadow" };
            m.EnableKeyword(ShaderUtilities.Keyword_Underlay);
            m.SetColor(ShaderUtilities.ID_UnderlayColor, Shadow);
            m.SetFloat(ShaderUtilities.ID_UnderlayOffsetY, -0.45f);
            m.SetFloat(ShaderUtilities.ID_UnderlaySoftness, 0.55f);
            m.SetFloat(ShaderUtilities.ID_UnderlayDilate, 0.15f);
            shadowed[f] = m;
            return m;
        }

        // ---------- CANVAS ----------

        public static Canvas Canvas(string name, int order)
        {
            var go = new GameObject(name, typeof(Canvas), typeof(CanvasScaler), typeof(GraphicRaycaster));
            var canvas = go.GetComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = order;
            var scaler = go.GetComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            scaler.referenceResolution = new Vector2(1152, 648);   // GODOT'S BASE SIZE, STRETCH "EXPAND"
            scaler.screenMatchMode = CanvasScaler.ScreenMatchMode.Expand;
            if (UnityEngine.Object.FindAnyObjectByType<EventSystem>() == null)
            {
                var es = new GameObject("EventSystem", typeof(EventSystem), typeof(InputSystemUIInputModule));
                UnityEngine.Object.DontDestroyOnLoad(es);
            }
            return canvas;
        }

        // ---------- RECTS ----------

        public static RectTransform Node(string name, Transform parent)
        {
            var rt = new GameObject(name, typeof(RectTransform)).GetComponent<RectTransform>();
            rt.SetParent(parent, false);
            return rt;
        }

        public static RectTransform Full(string name, Transform parent)
        {
            var rt = Node(name, parent);
            rt.anchorMin = Vector2.zero; rt.anchorMax = Vector2.one;
            rt.offsetMin = rt.offsetMax = Vector2.zero;
            return rt;
        }

        /// <summary>A rect anchored at one point of the parent (0..1), with its pivot there, offset and size in Godot units.</summary>
        public static RectTransform At(string name, Transform parent, Vector2 anchor, Vector2 pos, Vector2 size)
        {
            var rt = Node(name, parent);
            rt.anchorMin = rt.anchorMax = rt.pivot = anchor;
            rt.anchoredPosition = pos;
            rt.sizeDelta = size;
            return rt;
        }

        public static VerticalLayoutGroup Column(RectTransform rt, float spacing, TextAnchor align = TextAnchor.UpperLeft)
        {
            var v = rt.gameObject.AddComponent<VerticalLayoutGroup>();
            v.spacing = spacing;
            v.childAlignment = align;
            v.childControlWidth = v.childControlHeight = true;
            v.childForceExpandWidth = v.childForceExpandHeight = false;
            return v;
        }

        public static HorizontalLayoutGroup Row(RectTransform rt, float spacing, TextAnchor align = TextAnchor.MiddleLeft)
        {
            var h = rt.gameObject.AddComponent<HorizontalLayoutGroup>();
            h.spacing = spacing;
            h.childAlignment = align;
            h.childControlWidth = h.childControlHeight = true;
            h.childForceExpandWidth = h.childForceExpandHeight = false;
            return h;
        }

        public static ContentSizeFitter Fit(RectTransform rt, bool width = true, bool height = true)
        {
            var f = rt.gameObject.AddComponent<ContentSizeFitter>();
            f.horizontalFit = width ? ContentSizeFitter.FitMode.PreferredSize : ContentSizeFitter.FitMode.Unconstrained;
            f.verticalFit = height ? ContentSizeFitter.FitMode.PreferredSize : ContentSizeFitter.FitMode.Unconstrained;
            return f;
        }

        public static LayoutElement Space(Transform parent, float w, float h)
        {
            var le = Node("Space", parent).gameObject.AddComponent<LayoutElement>();
            le.minWidth = le.preferredWidth = w;
            le.minHeight = le.preferredHeight = h;
            return le;
        }

        // ---------- TEXT ----------

        /// <summary>Loose text with the given size, colour and typeface (Estilo.texto). It has the soft shadow.</summary>
        public static TextMeshProUGUI Text(Transform parent, string text, float size, Color color, TMP_FontAsset font = null, TextAlignmentOptions align = TextAlignmentOptions.Left)
        {
            var t = Node("Text", parent).gameObject.AddComponent<TextMeshProUGUI>();
            t.font = font ?? Regular;
            t.fontSharedMaterial = ShadowMat(t.font);
            t.fontSize = size;
            t.color = color;
            t.text = text;
            t.alignment = align;
            t.raycastTarget = false;
            t.textWrappingMode = TextWrappingModes.NoWrap;
            t.extraPadding = true;
            return t;
        }

        /// <summary>Small capitals with the letters spread, for the labels (Godot spacing_glyph 3).</summary>
        public static TextMeshProUGUI Caps(Transform parent, string text, float size, Color color)
        {
            var t = Text(parent, text.ToUpperInvariant(), size, color, Strong);
            t.characterSpacing = 3f / size * 100f;
            return t;
        }

        // ---------- BUTTON ----------

        /// <summary>Text button: no background; hovered or focused the background lightens and an accent bar shows on the left.</summary>
        public static TextButton Button(Transform parent, string text, float size, Action onClick, float width = 0, float height = 0, TextAlignmentOptions align = TextAlignmentOptions.Left)
        {
            var rt = Node("Button " + text, parent);
            var le = rt.gameObject.AddComponent<LayoutElement>();
            if (width > 0) le.minWidth = le.preferredWidth = width;
            if (height > 0) le.minHeight = le.preferredHeight = height;
            var b = rt.gameObject.AddComponent<TextButton>();
            b.Build(text, size, align);
            b.Clicked += () => onClick?.Invoke();
            return b;
        }

        // ---------- VEIL ----------

        static readonly Dictionary<float, Texture2D> veilTex = new();

        /// <summary>Darkens the game more at the bottom than at the top (pause, defeat, victory).</summary>
        public static RawImage Veil(Transform parent, float strength)
        {
            if (!veilTex.TryGetValue(strength, out var tex) || tex == null)
            {
                tex = new Texture2D(1, 64, TextureFormat.RGBA32, false) { wrapMode = TextureWrapMode.Clamp, filterMode = FilterMode.Bilinear };
                for (int y = 0; y < 64; y++) tex.SetPixel(0, y, new Color(1, 1, 1, OverDarkShade(strength * Mathf.Lerp(1f, 0.55f, y / 63f))));
                tex.Apply();
                veilTex[strength] = tex;
            }
            var img = Full("Veil", parent).gameObject.AddComponent<RawImage>();
            img.texture = tex;
            img.color = new Color(0f, 0.01f, 0.04f, 1f);
            img.raycastTarget = false;
            return img;
        }

        /// <summary>Dark plate without a border for the little that needs a box (editor, bars).</summary>
        public static Image Plate(RectTransform rt)
        {
            var img = rt.gameObject.AddComponent<Image>();
            img.sprite = Rounded;
            img.type = Image.Type.Sliced;
            img.color = Shade(new Color(0.01f, 0.03f, 0.07f), 0.55f);
            return img;
        }

        // A WHITE 4 PX ROUNDED RECT FOR THE FEW BOXES (GODOT corner_radius 4)
        static Sprite rounded;
        public static Sprite Rounded
        {
            get
            {
                if (rounded != null) return rounded;
                const int n = 16, r = 4;
                var tex = new Texture2D(n, n, TextureFormat.RGBA32, false) { filterMode = FilterMode.Bilinear, wrapMode = TextureWrapMode.Clamp };
                for (int y = 0; y < n; y++)
                    for (int x = 0; x < n; x++)
                    {
                        float dx = Mathf.Max(0, Mathf.Max(r - x - 0.5f, x + 0.5f - (n - r))), dy = Mathf.Max(0, Mathf.Max(r - y - 0.5f, y + 0.5f - (n - r)));
                        tex.SetPixel(x, y, new Color(1, 1, 1, Mathf.Clamp01(r + 0.5f - Mathf.Sqrt(dx * dx + dy * dy))));
                    }
                tex.Apply();
                return rounded = Sprite.Create(tex, new Rect(0, 0, n, n), new Vector2(0.5f, 0.5f), 100, 0, SpriteMeshType.FullRect, new Vector4(r, r, r, r));
            }
        }

    }

    /// <summary>The Godot text button (Estilo.boton): dim text; hovered, focused or pressed it lights up with the accent bar.</summary>
    public class TextButton : Selectable, IPointerClickHandler, ISubmitHandler
    {
        public event Action Clicked;
        public TextMeshProUGUI Label { get; private set; }
        Image back, bar;
        Color normalText = Style.Dim;

        public void Build(string text, float size, TextAlignmentOptions align)
        {
            back = gameObject.AddComponent<Image>();
            back.sprite = Style.Rounded;
            back.type = Image.Type.Sliced;
            back.color = new Color(1, 1, 1, 0);
            targetGraphic = back;
            transition = Transition.None;
            var barRt = Style.Node("Bar", transform);
            barRt.anchorMin = new Vector2(0, 0); barRt.anchorMax = new Vector2(0, 1); barRt.pivot = new Vector2(0, 0.5f);
            barRt.sizeDelta = new Vector2(3, 0); barRt.anchoredPosition = Vector2.zero;
            bar = barRt.gameObject.AddComponent<Image>();
            bar.color = Style.Accent;
            bar.raycastTarget = false;
            bar.enabled = false;
            Label = Style.Text(transform, text, size, Style.Dim, Style.Strong, align);
            Label.verticalAlignment = VerticalAlignmentOptions.Middle;
            var lr = Label.rectTransform;
            lr.anchorMin = Vector2.zero; lr.anchorMax = Vector2.one;
            lr.offsetMin = new Vector2(18, 8); lr.offsetMax = new Vector2(-18, -6);   // GODOT content margins
            var le = GetComponent<LayoutElement>();
            if (le.preferredWidth <= 0) le.preferredWidth = Label.GetPreferredValues(text).x + 36;
            if (le.preferredHeight <= 0) le.preferredHeight = size * 1.3f + 14;
            navigation = new Navigation { mode = Navigation.Mode.Automatic };
        }

        /// <summary>Colour of the resting text (the "Unlock: ON" line is green in the menu).</summary>
        public void SetTextColor(Color c) { normalText = c; DoStateTransition(currentSelectionState, true); }

        protected override void DoStateTransition(SelectionState state, bool instant)
        {
            if (back == null || bar == null || Label == null) return;   // targetGraphic CALLS THIS BEFORE BUILD ENDS
            bool lit = state is SelectionState.Highlighted or SelectionState.Selected or SelectionState.Pressed;
            back.color = new Color(1, 1, 1, Style.OverDarkLight(state == SelectionState.Pressed ? 0.14f : lit ? 0.08f : 0f));
            bar.enabled = lit;
            Label.color = state == SelectionState.Disabled ? Style.Dim.WithAlpha(0.35f) : lit ? Style.White : normalText;
        }

        public override void OnPointerEnter(PointerEventData e)
        {
            base.OnPointerEnter(e);
            if (IsInteractable()) Select();   // GODOT: THE MOUSE MOVES THE FOCUS TOO
        }

        public void OnPointerClick(PointerEventData e)
        {
            if (e.button == PointerEventData.InputButton.Left && IsInteractable()) Press();
        }

        public void OnSubmit(BaseEventData e) { if (IsInteractable()) Press(); }

        void Press()
        {
            Sfx.Play("interruptor", 1.3f, 0.6f);
            Clicked?.Invoke();
        }
    }
}
