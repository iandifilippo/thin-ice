using System;
using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace ThinIce
{
    /// <summary>
    /// Card (menu.gd _tenir): dark translucent background with a thin line of the mode's colour below. Hovered or
    /// focused the background lightens and the line thickens. Used for modes, packs, levels, shop items and tinted buttons.
    /// </summary>
    public class Card : Selectable, IPointerClickHandler, ISubmitHandler
    {
        public event Action Clicked, Lit;
        public RectTransform Content { get; private set; }
        public TextMeshProUGUI Label { get; private set; }
        Image back, line;
        Color tint = Color.white;

        public static Card Create(Transform parent, float w, float h, Color tint, Action click, string text = null, float size = 22)
        {
            var rt = Style.Node("Card", parent);
            rt.sizeDelta = new Vector2(w, h);
            var le = rt.gameObject.AddComponent<LayoutElement>();
            le.minWidth = le.preferredWidth = w;
            le.minHeight = le.preferredHeight = h;
            var c = rt.gameObject.AddComponent<Card>();
            c.back = rt.gameObject.AddComponent<Image>();
            c.back.sprite = Style.Rounded;
            c.back.type = Image.Type.Sliced;
            c.targetGraphic = c.back;
            c.transition = Transition.None;
            var l = Style.Node("Line", rt);
            l.anchorMin = new Vector2(0, 0); l.anchorMax = new Vector2(1, 0); l.pivot = new Vector2(0.5f, 0);
            l.offsetMin = new Vector2(2, 0); l.offsetMax = new Vector2(-2, 2);
            c.line = l.gameObject.AddComponent<Image>();
            c.line.raycastTarget = false;
            c.Content = Style.Full("Content", rt);
            if (text != null)
            {
                c.Label = Style.Text(c.Content, text, size, Style.Dim, Style.Strong, TextAlignmentOptions.Center);
                var lr = c.Label.rectTransform;
                lr.anchorMin = Vector2.zero; lr.anchorMax = Vector2.one; lr.offsetMin = lr.offsetMax = Vector2.zero;
            }
            c.Clicked += () => click?.Invoke();
            c.navigation = new Navigation { mode = Navigation.Mode.Automatic };
            c.Tint(tint);
            return c;
        }

        public void Tint(Color c)
        {
            tint = c;
            DoStateTransition(currentSelectionState, true);
        }

        public void SetText(string t) { if (Label) Label.text = t; }

        protected override void DoStateTransition(SelectionState state, bool instant)
        {
            if (back == null || line == null) return;   // targetGraphic CALLS THIS BEFORE CREATE ENDS
            bool lit = state is SelectionState.Highlighted or SelectionState.Selected or SelectionState.Pressed;
            back.color = lit ? Style.Shade(new Color(0.08f, 0.13f, 0.2f), 0.8f) : Style.Shade(new Color(0.02f, 0.05f, 0.1f), 0.62f);
            line.color = lit ? Color.Lerp(tint, Color.white, 0.3f) : tint.WithAlpha(0.7f);
            line.rectTransform.offsetMax = new Vector2(-2, lit ? 4 : 2);
            if (Label) Label.color = lit ? Style.White : Style.Dim;
        }

        public override void OnSelect(BaseEventData e) { base.OnSelect(e); Lit?.Invoke(); }

        public override void OnPointerEnter(PointerEventData e)
        {
            base.OnPointerEnter(e);
            if (IsInteractable()) Select();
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

    /// <summary>The little advance bar: how much of a mode is complete.</summary>
    public static class Bar
    {
        public static RectTransform Create(Transform parent, float part, Color color, float width = 200)
        {
            var holder = Style.Node("Bar", parent);
            var hle = holder.gameObject.AddComponent<LayoutElement>();
            hle.preferredHeight = hle.minHeight = 8;
            var rail = Style.At("Rail", holder, new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(width, 8));
            var ri = rail.gameObject.AddComponent<Image>();
            ri.sprite = Style.Rounded; ri.type = Image.Type.Sliced; ri.color = Style.Shade(Color.black, 0.35f); ri.raycastTarget = false;
            if (part > 0f)
            {
                var fill = Style.At("Fill", rail, new Vector2(0, 0.5f), Vector2.zero, new Vector2(width * Mathf.Clamp01(part), 8));
                var fi = fill.gameObject.AddComponent<Image>();
                fi.sprite = Style.Rounded; fi.type = Image.Type.Sliced; fi.color = color; fi.raycastTarget = false;
            }
            return holder;
        }
    }

    /// <summary>The tiny drawing of a level (menu.gd Miniatura): one square per tile, each type in its colour.</summary>
    public class MiniMap : MaskableGraphic
    {
        static readonly Dictionary<char, Color> Colors = new()
        {
            ['N'] = new(0.9f, 0.95f, 1f), ['I'] = new(0.45f, 0.95f, 0.6f), ['M'] = new(0.1f, 0.1f, 0.16f), ['H'] = new(0.4f, 0.7f, 1f),
            ['G'] = new(0.3f, 0.5f, 0.85f), ['P'] = new(0.5f, 0.55f, 0.65f), ['F'] = new(0.98f, 0.6f, 0.35f), ['B'] = new(0.35f, 0.42f, 0.6f),
            ['A'] = new(0.55f, 0.65f, 0.85f), ['O'] = new(0.3f, 0.6f, 1f), ['X'] = new(1f, 0.55f, 0.25f), ['T'] = new(0.65f, 0.5f, 0.95f),
            ['R'] = new(0.75f, 0.92f, 1f), ['W'] = new(0.6f, 0.35f, 1f), ['C'] = new(1f, 0.8f, 0.3f), ['K'] = new(0.9f, 0.4f, 0.5f),
            ['D'] = new(1f, 0.4f, 0.2f), ['E'] = new(0.5f, 0.8f, 1f), ['Y'] = new(1f, 0.5f, 0.8f),
        };

        Level level;
        Color tint = Color.white;

        public static MiniMap Create(Transform parent)
        {
            var rt = Style.Node("MiniMap", parent);
            var le = rt.gameObject.AddComponent<LayoutElement>();
            le.minWidth = le.preferredWidth = 120;
            le.minHeight = le.preferredHeight = 84;
            rt.gameObject.AddComponent<CanvasRenderer>();
            var m = rt.gameObject.AddComponent<MiniMap>();
            m.raycastTarget = false;
            return m;
        }

        public void Set(Level l, Color c)
        {
            level = l;
            tint = c;
            SetVerticesDirty();
        }

        protected override void OnPopulateMesh(VertexHelper vh)
        {
            vh.Clear();
            if (level == null) return;
            var r = rectTransform.rect;
            int w = level.Width, d = level.Depth;
            float side = Mathf.Min(r.width / w, r.height / d);
            var origin = new Vector2(r.xMin + (r.width - w * side) / 2f, r.yMax - (r.height - d * side) / 2f);
            for (int z = 0; z < d; z++)
                for (int x = 0; x < level.Rows[z].Length; x++)
                {
                    char ch = level.Rows[z][x];
                    if (ch == '.') continue;
                    var c = Colors.TryGetValue(ch, out var cc) ? cc : Color.white;
                    if (level.IsEdge) c = Color.Lerp(c, tint, 0.22f * level.HeightAt(x, z));   // HIGH TILES LOOK LIGHTER
                    Shapes.Quad(vh, new Rect(origin.x + x * side + 0.5f, origin.y - (z + 1) * side + 0.5f, side - 1f, side - 1f), c);
                }
        }
    }
}
