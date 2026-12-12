using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace ThinIce
{
    /// <summary>
    /// The shop screen (menu_tienda.gd). It goes on the left: on the right the island shows live what is looked at
    /// (the metal on the block, the trail with the block rolling, the sky in the aurora). Crystals on top; three tabs
    /// (block, trail, sky); a grid of cards with a colour swatch, name and price or state; below the chosen one's detail.
    /// </summary>
    public class ShopScreen
    {
        static readonly string[] Kinds = { "metal", "estela", "cielo" };

        readonly Menu menu;
        public RectTransform Root { get; }
        public Selectable First { get; }
        readonly TextMeshProUGUI crystals, nameLabel, desc, missing;
        readonly Dictionary<string, Card> tabs = new();
        readonly RectTransform grid;
        readonly Card action;
        readonly List<(Card card, TextMeshProUGUI state)> cards = new();
        string kind = "metal";
        int view;

        public ShopScreen(Menu menu, RectTransform root)
        {
            this.menu = menu;
            Root = root;
            crystals = Menu.Text(root, "", 26, new Color(0.72f, 0.92f, 1f));
            Menu.Text(root, Texts.T("tienda_ayuda"), 15, Style.Dim);
            var row = Menu.Center(root, 8);
            foreach (var k in Kinds)
            {
                var kk = k;
                var b = Card.Create(row, 150, 48, Color.white, () => ChooseKind(kk), Texts.T("clase_" + k), 20);
                tabs[k] = b;
                First ??= b;
            }
            grid = (RectTransform)Menu.Grid(Menu.Center(root), 3, new Vector2(176, 118), 10).transform;
            nameLabel = Menu.Text(root, "", 26, Style.White, Style.Strong);
            desc = Menu.Text(root, "", 17, new Color(0.78f, 0.86f, 0.96f));
            desc.textWrappingMode = TextWrappingModes.Normal;
            var le = desc.gameObject.AddComponent<LayoutElement>();
            le.preferredWidth = 520; le.minHeight = 48;
            action = Card.Create(Menu.Center(root), 280, 56, Color.white, OnAction, "", 22);
            missing = Menu.Text(root, "", 15, new Color(1f, 0.7f, 0.55f));
            Style.Button(Menu.Center(root), Texts.T("volver"), 26, () => { Close(); menu.Back(); }, 220, 52, TextAlignmentOptions.Center);
        }

        /// <summary>On entering: the block tab with the metal already worn.</summary>
        public void Open() => ChooseKind("metal");

        void ChooseKind(string k)
        {
            kind = k;
            view = Shop.Worn(k);
            foreach (var kv in tabs) kv.Value.Tint(kv.Key == k ? new Color(0.6f, 0.9f, 1f) : new Color(0.35f, 0.42f, 0.55f));
            Fill();
            ShowView();
        }

        void Fill()
        {
            Menu.Clear(grid);
            cards.Clear();
            var list = Shop.List(kind);
            for (int i = 0; i < list.Length; i++)
            {
                int n = i;
                var card = Card.Create(grid, 176, 118, Color.white, () => Choose(n));
                var inside = card.Content;
                Style.Column(inside, 4, TextAnchor.MiddleCenter).childForceExpandWidth = false;
                Swatch(inside, i);
                Menu.Text(inside, Texts.T(list[i].id), 17, Style.White);
                var state = Menu.Text(inside, "", 14, Style.Dim);
                cards.Add((card, state));
            }
            Paint();
        }

        // THE SWATCH: METAL = ITS TWO TONES; TRAIL = ITS COLOUR FADING IN; SKY = THE GRADIENT OF ITS AURORA
        void Swatch(Transform parent, int i)
        {
            var tex = new Texture2D(96, 1, TextureFormat.RGBA32, false) { wrapMode = TextureWrapMode.Clamp };
            for (int x = 0; x < 96; x++)
            {
                float t = x / 95f;
                Color c;
                switch (kind)
                {
                    case "metal":
                        c = Color.Lerp(Skins.List[i].claro, Skins.List[i].oscuro, t);
                        break;
                    case "estela":
                        var e = Shop.Trails[i];
                        if (i == 0) c = new Color(0.15f, 0.18f, 0.25f);
                        else if (e.id == "estela_arcoiris") c = Color.HSVToRGB(t * 0.8f, 0.7f, 1f);
                        else c = Color.Lerp(e.color.WithAlpha(0.2f), e.color, t);
                        break;
                    default:
                        var s = Shop.Skies[i];
                        var a = s.hasSky ? new[] { s.a, s.b } : new[] { Ambience.AuroraMenu.low, Ambience.AuroraMenu.high };
                        c = t < 0.5f ? Color.Lerp(new Color(0.02f, 0.04f, 0.1f), a[0], t * 2f) : Color.Lerp(a[0], a[1], t * 2f - 1f);
                        break;
                }
                tex.SetPixel(x, 0, c);
            }
            tex.Apply();
            var img = Style.Node("Swatch", parent).gameObject.AddComponent<RawImage>();
            img.texture = tex;
            img.raycastTarget = false;
            var le = img.gameObject.AddComponent<LayoutElement>();
            le.preferredWidth = le.minWidth = 96;
            le.preferredHeight = le.minHeight = 40;
        }

        void Choose(int i)
        {
            view = i;
            Paint();
            ShowView();
        }

        // HOW EACH CARD LOOKS AND THE CHOSEN ONE'S DETAIL
        void Paint()
        {
            int have = Shop.Crystals();
            crystals.text = $"◈  {Menu.Num(have)}   (★ + ◆)" + (Shop.AllFree() ? "   ·   " + Texts.T("todo_libre_si") : "");
            var list = Shop.List(kind);
            int worn = Shop.Worn(kind);
            for (int i = 0; i < cards.Count; i++)
            {
                var (card, state) = cards[i];
                int price = list[i].precio;
                if (worn == i) { state.text = "√ " + Texts.T("puesto"); state.color = new Color(0.55f, 1f, 0.75f); }
                else if (Shop.Has(kind, i)) { state.text = Texts.T("tuyo"); state.color = new Color(0.65f, 0.85f, 1f); }
                else { state.text = $"◈ {price}"; state.color = have >= price ? new Color(1f, 0.85f, 0.4f) : new Color(0.6f, 0.62f, 0.7f); }
                card.Tint(i == view ? Color.white : new Color(0.3f, 0.36f, 0.48f));
            }
            var item = list[view];
            nameLabel.text = Texts.T(item.id);
            desc.text = Texts.T("desc_" + item.id);
            missing.text = "";
            if (worn == view)
            {
                action.SetText("√ " + Texts.T("puesto"));
                action.Tint(new Color(0.5f, 1f, 0.75f));
            }
            else if (Shop.Has(kind, view))
            {
                action.SetText(Texts.T("poner"));
                action.Tint(new Color(0.6f, 0.85f, 1f));
            }
            else
            {
                action.SetText($"{Texts.T("comprar")}   ◈ {item.precio}");
                bool enough = have >= item.precio;
                action.Tint(enough ? new Color(1f, 0.85f, 0.35f) : new Color(0.45f, 0.5f, 0.6f));
                if (!enough) missing.text = Texts.Format("te_faltan", item.precio - have);
            }
        }

        void OnAction()
        {
            if (!Shop.Has(kind, view) && !Shop.Buy(kind, view)) return;
            Shop.Wear(kind, view);
            Paint();
            ShowView();
        }

        // THE ISLAND SHOWS WHAT IS LOOKED AT (EVEN IF IT IS NOT YOURS)
        void ShowView()
        {
            var s = menu.Showcase;
            s.ShowMetal(kind == "metal" ? view : Skins.Chosen());
            s.ShowTrail(kind == "estela" ? view : -1);
            Color[] sky = null;
            if (kind == "cielo") { var c = Shop.Skies[view]; if (c.hasSky) sky = new[] { c.a, c.b }; }
            Ambience.Current?.ShowSky(kind == "cielo" ? sky : Shop.SkyColors());
        }

        /// <summary>On leaving everything goes back to what is really worn.</summary>
        public void Close()
        {
            menu.Showcase.ShowMetal(Skins.Chosen());
            menu.Showcase.ShowTrail(-1);
            Ambience.Current?.ShowSky(Shop.SkyColors());
        }
    }
}
