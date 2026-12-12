using System;
using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace ThinIce
{
    /// <summary>
    /// Creative mode editor: a 14 x 9 grid painted with the mouse (left paints, right erases), a palette, the level's
    /// name and the hole size. Test plays the draft; once beaten it can be saved to My levels.
    /// </summary>
    public class EditorScreen
    {
        public static readonly (char letter, string key, Color color)[] Palette =
        {
            ('N', "ed_nieve", new Color(0.93f, 0.96f, 1f)),
            ('H', "ed_hielo", new Color(0.55f, 0.85f, 1f)),
            ('G', "ed_grieta", new Color(0.35f, 0.65f, 0.95f)),
            ('F', "ed_fragil", new Color(1f, 0.6f, 0.25f)),
            ('P', "ed_pared", new Color(0.45f, 0.5f, 0.65f)),
            ('R', "ed_resbaloso", new Color(0.8f, 0.97f, 1f)),
            ('D', "ed_brasa", new Color(1f, 0.4f, 0.3f)),
            ('E', "ed_escarcha", new Color(0.5f, 0.7f, 1f)),
            ('I', "ed_inicio", new Color(0.3f, 0.55f, 1f)),
            ('M', "ed_meta", new Color(1f, 0.87f, 0.3f)),
            ('.', "ed_borrar", new Color(0.15f, 0.2f, 0.35f)),
        };
        public static readonly Dictionary<char, string> Marks = new()
        {
            ['G'] = "×", ['F'] = "!", ['P'] = "■", ['R'] = "≈", ['D'] = "▼", ['E'] = "▲", ['I'] = "●", ['M'] = "○",
        };

        public RectTransform Root { get; }
        public Selectable First { get; }
        readonly Action test, saved, back;
        readonly Dictionary<char, TextButton> paletteButtons = new();
        readonly EditorGrid grid;
        readonly TextMeshProUGUI state;
        readonly TextButton save, hole;
        readonly TMP_InputField nameField;
        char chosen = 'N';

        public EditorScreen(RectTransform root, Action test, Action saved, Action back)
        {
            Root = root;
            this.test = test;
            this.saved = saved;
            this.back = back;
            var top = Menu.Center(root, 16);
            Menu.Text(top, Texts.T("creativo"), 30, Style.White);
            nameField = NameField(top);

            var middle = Menu.Center(root, 16);
            var palette = Style.Node("Palette", middle);
            Style.Column(palette, 2).childForceExpandWidth = true;
            foreach (var (letter, key, color) in Palette)
            {
                var l = letter;
                var b = Style.Button(palette, $"<color=#{ColorUtility.ToHtmlStringRGB(color)}>■</color>  {Texts.T(key)}", 17, () => Choose(l), 190, 36);
                paletteButtons[l] = b;
                First ??= b;
            }
            grid = EditorGrid.Create(middle, this);

            state = Menu.Text(root, "", 18, new Color(0.75f, 0.88f, 1f));
            var bottom = Menu.Center(root, 10);
            Style.Button(bottom, Texts.T("ed_probar"), 22, Test, 150, 50, TextAlignmentOptions.Center);
            save = Style.Button(bottom, Texts.T("ed_guardar"), 22, Save, 150, 50, TextAlignmentOptions.Center);
            hole = Style.Button(bottom, "", 22, ChangeHole, 280, 50, TextAlignmentOptions.Center);
            Style.Button(bottom, Texts.T("ed_limpiar"), 22, Clear, 150, 50, TextAlignmentOptions.Center);
            Style.Button(bottom, Texts.T("volver"), 22, () => back(), 150, 50, TextAlignmentOptions.Center);
            Choose('N');
        }

        TMP_InputField NameField(Transform parent)
        {
            var rt = Style.Node("Name", parent);
            var le = rt.gameObject.AddComponent<LayoutElement>();
            le.preferredWidth = 340; le.preferredHeight = 44;
            Style.Plate(rt);
            var area = Style.Full("Text Area", rt);
            area.offsetMin = new Vector2(14, 4); area.offsetMax = new Vector2(-14, -4);
            area.gameObject.AddComponent<RectMask2D>();
            TextMeshProUGUI Make(string n, Color c)
            {
                var t = Style.Text(area, "", 20, c);
                t.name = n;
                var r = t.rectTransform;
                r.anchorMin = Vector2.zero; r.anchorMax = Vector2.one; r.offsetMin = r.offsetMax = Vector2.zero;
                t.verticalAlignment = VerticalAlignmentOptions.Middle;
                return t;
            }
            var placeholder = Make("Placeholder", Style.Dim.WithAlpha(0.5f));
            placeholder.text = Texts.T("ed_nombre");
            var text = Make("Text", Style.White);
            var f = rt.gameObject.AddComponent<TMP_InputField>();
            f.textViewport = area;
            f.textComponent = text;
            f.placeholder = placeholder;
            f.characterLimit = 24;
            f.fontAsset = Style.Regular;
            f.pointSize = 20;
            f.text = MyLevels.Name;
            f.onValueChanged.AddListener(t => MyLevels.Name = t.Trim());
            return f;
        }

        public void Open()
        {
            nameField.text = MyLevels.Name;
            Refresh();
        }

        void Choose(char letter)
        {
            chosen = letter;
            foreach (var kv in paletteButtons) kv.Value.SetTextColor(kv.Key == letter ? Style.White : Style.Dim.WithAlpha(0.7f));
        }

        public void Paint(Vector2Int c, bool erase)
        {
            char letter = erase ? '.' : chosen;
            char now = MyLevels.Cells.TryGetValue(c, out var x) ? x : '.';
            if (now == letter) return;
            // ONLY ONE START AND ONE HOLE: THE PREVIOUS ONE TURNS INTO SNOW
            if (letter is 'I' or 'M')
                foreach (var other in new List<Vector2Int>(MyLevels.Cells.Keys))
                    if (MyLevels.Cells[other] == letter) MyLevels.Cells[other] = 'N';
            if (letter == '.') MyLevels.Cells.Remove(c);
            else MyLevels.Cells[c] = letter;
            MyLevels.Won = 0;   // ANY CHANGE MEANS BEATING IT AGAIN
            Refresh();
        }

        void Refresh()
        {
            grid.Redraw();
            save.interactable = MyLevels.Won > 0;
            hole.Label.text = Texts.Format("ed_hoyo", MyLevels.GoalLength == 0 ? Texts.T("ed_cualquiera") : MyLevels.GoalLength.ToString());
            state.text = MyLevels.Won > 0 ? Texts.Format("ed_ganado", MyLevels.Won) : Texts.T("ed_ayuda");
        }

        void ChangeHole()
        {
            MyLevels.GoalLength = (MyLevels.GoalLength + 1) % 4;
            MyLevels.Won = 0;
            Refresh();
        }

        void Clear()
        {
            MyLevels.ClearDraft();
            nameField.text = "";
            Refresh();
        }

        void Test()
        {
            if (MyLevels.Count('I') != 1 || MyLevels.Count('M') != 1)
            {
                state.text = Texts.T("ed_falta");
                return;
            }
            test();
        }

        void Save()
        {
            if (MyLevels.Won == 0) return;
            MyLevels.Add(MyLevels.DraftJson());
            MyLevels.ClearDraft();
            saved();
        }
    }

    /// <summary>The editor's canvas: one coloured square per cell with its mark, painted by clicking or dragging.</summary>
    public class EditorGrid : MaskableGraphic, IPointerDownHandler, IDragHandler
    {
        const float Side = 52f;
        EditorScreen owner;
        readonly TextMeshProUGUI[] marks = new TextMeshProUGUI[MyLevels.Columns * MyLevels.Rows];

        public static EditorGrid Create(Transform parent, EditorScreen owner)
        {
            var rt = Style.Node("Grid", parent);
            var le = rt.gameObject.AddComponent<LayoutElement>();
            le.preferredWidth = le.minWidth = MyLevels.Columns * Side;
            le.preferredHeight = le.minHeight = MyLevels.Rows * Side;
            rt.gameObject.AddComponent<CanvasRenderer>();
            var g = rt.gameObject.AddComponent<EditorGrid>();
            g.owner = owner;
            for (int z = 0; z < MyLevels.Rows; z++)
                for (int x = 0; x < MyLevels.Columns; x++)
                {
                    var t = Style.Text(rt, "", 24, new Color(0.05f, 0.08f, 0.2f), null, TextAlignmentOptions.Center);
                    t.fontSharedMaterial = t.font.material;   // NO SHADOW ON THE MARKS
                    var r = t.rectTransform;
                    r.anchorMin = r.anchorMax = new Vector2(0, 1);
                    r.pivot = new Vector2(0.5f, 0.5f);
                    r.sizeDelta = new Vector2(Side, Side);
                    r.anchoredPosition = new Vector2((x + 0.5f) * Side, -(z + 0.5f) * Side);
                    g.marks[z * MyLevels.Columns + x] = t;
                }
            return g;
        }

        public void Redraw()
        {
            SetVerticesDirty();
            for (int z = 0; z < MyLevels.Rows; z++)
                for (int x = 0; x < MyLevels.Columns; x++)
                    marks[z * MyLevels.Columns + x].text = MyLevels.Cells.TryGetValue(new Vector2Int(x, z), out var c) && EditorScreen.Marks.TryGetValue(c, out var m) ? m : "";
        }

        protected override void OnPopulateMesh(VertexHelper vh)
        {
            vh.Clear();
            var r = rectTransform.rect;
            for (int z = 0; z < MyLevels.Rows; z++)
                for (int x = 0; x < MyLevels.Columns; x++)
                {
                    var col = new Color(0.13f, 0.17f, 0.32f);
                    if (MyLevels.Cells.TryGetValue(new Vector2Int(x, z), out var c))
                        foreach (var p in EditorScreen.Palette) if (p.letter == c) col = p.color;
                    Shapes.Quad(vh, new Rect(r.xMin + x * Side + 1, r.yMax - (z + 1) * Side + 1, Side - 2, Side - 2), col);
                }
        }

        public void OnPointerDown(PointerEventData e) => Hit(e);
        public void OnDrag(PointerEventData e) => Hit(e);

        void Hit(PointerEventData e)
        {
            if (!RectTransformUtility.ScreenPointToLocalPointInRectangle(rectTransform, e.position, e.pressEventCamera, out var p)) return;
            var r = rectTransform.rect;
            var cell = new Vector2Int(Mathf.FloorToInt((p.x - r.xMin) / Side), Mathf.FloorToInt((r.yMax - p.y) / Side));
            if (cell.x < 0 || cell.y < 0 || cell.x >= MyLevels.Columns || cell.y >= MyLevels.Rows) return;
            owner.Paint(cell, e.button == PointerEventData.InputButton.Right);
        }
    }
}
