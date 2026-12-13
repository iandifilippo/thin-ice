using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace ThinIce
{
    /// <summary>
    /// The menu (menu.gd): title screen, modes (Families), their packs, level selection, shop and settings.
    /// The background is the game's night with the showcase island on the right; the main list goes on the left.
    /// </summary>
    public class Menu : MonoBehaviour
    {
        const float BottomBar = 44f;   // FREE STRIP BELOW: THE MUSIC VOLUME LIVES THERE
        const int PerPage = 30;

        public event Action<string, int> Play;
        public event Action Avalanche;
        public event Action Opened, Closing, LanguageChanged;
        public bool IsOpen => root.gameObject.activeSelf;
        public Showcase Showcase { get; private set; }

        RectTransform root, box;
        CanvasGroup leftShadeG, allShadeG;
        TextMeshProUGUI title;
        RectTransform motto;
        readonly Dictionary<string, RectTransform> screens = new();
        readonly Dictionary<string, Selectable> focus = new();
        string current = "", before = "";
        string levelsFrom = "packs";

        // PACKS
        TextMeshProUGUI packsTitle, packDesc, modeDesc;
        RectTransform packsGrid;
        Families.Family family;

        // LEVELS
        string pack = "facil";
        int page, chosen = -1;
        TextMeshProUGUI levelsTitle, levelName, pageText;
        RectTransform levelsGrid, pageRow, mineRow;
        MiniMap mini;

        // SETTINGS
        TextButton screenButton, qualityButton, unlockButton;
        readonly Dictionary<string, TextButton> optionButtons = new();
        TextMeshProUGUI musicValue, sfxValue;
        Card eraseButton;
        bool eraseArmed;

        ShopScreen shop;
        EditorScreen editor;

        public static Menu Create(Camera cam, Transform world)
        {
            var canvas = Style.Canvas("Menu", 20);
            var m = canvas.gameObject.AddComponent<Menu>();
            m.Showcase = Showcase.Create(world, cam);
            m.root = Style.Full("Root", canvas.transform);
            m.BuildBackground();
            m.root.gameObject.SetActive(false);   // Open() SHOWS IT AND TELLS THE GAME
            m.Showcase.gameObject.SetActive(false);
            return m;
        }

        // ---------- BACKGROUND: THE 3D SCENE PLUS TWO SHADES SO THE TEXT READS ----------

        void BuildBackground()
        {
            var tex = new Texture2D(256, 1, TextureFormat.RGBA32, false) { wrapMode = TextureWrapMode.Clamp };
            for (int x = 0; x < 256; x++) tex.SetPixel(x, 0, new Color(1, 1, 1, Style.OverDarkShade(Mathf.Lerp(0.82f, 0f, Mathf.Clamp01(x / 255f / 0.62f)))));
            tex.Apply();
            var leftShade = Style.Full("Left shade", root);
            var img = leftShade.gameObject.AddComponent<RawImage>();
            img.texture = tex;
            img.color = new Color(0f, 0.01f, 0.04f, 1f);
            img.raycastTarget = false;
            leftShadeG = Tw.Group(leftShade);
            allShadeG = Tw.Group(Style.Veil(root, 0.72f));
            allShadeG.alpha = 0f;
        }

        // ---------- BUILD (AGAIN WHEN THE LANGUAGE CHANGES OR THE PROGRESS IS ERASED) ----------

        void Build()
        {
            if (box) Destroy(box.gameObject);
            screens.Clear();
            focus.Clear();
            optionButtons.Clear();
            box = Style.Node("Box", root);
            Style.Column(box, 10, TextAnchor.MiddleCenter).childForceExpandWidth = true;
            Style.Fit(box);

            title = Style.Text(box, "THIN ICE", 92, Style.White, Style.Title, TextAlignmentOptions.Left);
            title.characterSpacing = 4f / 92f * 100f;
            motto = BuildMotto();

            screens["main"] = MainScreen();
            screens["modes"] = ModesScreen();
            screens["packs"] = PacksScreen();
            shop = new ShopScreen(this, Column(box, 14));
            screens["shop"] = shop.Root;
            focus["shop"] = shop.First;
            screens["levels"] = LevelsScreen();
            screens["settings"] = SettingsScreen();
            editor = new EditorScreen(Column(box, 12), () => Play?.Invoke("editor", 0), OpenMine, OpenMine);
            screens["editor"] = editor.Root;
            focus["editor"] = editor.First;
            foreach (var s in screens.Values) s.gameObject.SetActive(false);
        }

        RectTransform BuildMotto()
        {
            var v = Column(box, 2);
            Text(v, Texts.T("lema"), 19, Style.Dim);
            int won = 0, all = 0;
            foreach (var p in LevelDB.Packs)
            {
                won += Progress.Total(p.Id);
                all += p.Count * 3;
            }
            Text(v, $"★  {Num(won)} / {Num(all)}      ◆  {Num(Progress.OrbsTotal())}", 16, Style.Gold);
            return v;
        }

        // ---------- SCREENS ----------

        // THE MAIN SCREEN IS A TEXT LIST ON THE LEFT, UNDER THE TITLE. ON THE RIGHT THE ISLAND SHOWS
        RectTransform MainScreen()
        {
            var v = Column(box, 2);
            Style.Space(v, 0, 26);
            var play = Entry(v, Texts.T("jugar"), () => Show("modes"), 34);
            play.Label.font = Style.Title;
            play.Label.fontSharedMaterial = Style.ShadowMat(Style.Title);
            play.SetTextColor(Style.White);
            // THE BATTLE ROYALE AGAINST 15 ECHOES (PROTOTYPE OF THE MULTIPLAYER)
            var av = Entry(v, Texts.T("avalancha_menu"), () => Avalanche?.Invoke(), 24);
            av.SetTextColor(new Color(1f, 0.72f, 0.5f));
            Entry(v, Texts.T("tutorial"), () => ChooseFamily(Families.Tutorial), 24);
            Entry(v, Texts.T("tienda"), OpenShop, 24);
            Entry(v, Texts.T("creativo"), OpenMine, 24);
            Entry(v, Texts.T("ajustes"), () => Show("settings"), 24);
            // ONLY FOR TESTS AND DEMOS: OPENS EVERY PACK AND GIVES EVERYTHING IN THE SHOP (ANOTHER CLICK TAKES IT AWAY)
            // NOT IN RELEASE BUILDS (A PLAYER WOULD SKIP THE WHOLE GAME): ONLY IN THE EDITOR AND DEVELOPMENT BUILDS
            if (Debug.isDebugBuild)
            {
                unlockButton = Entry(v, "", ToggleUnlock, 20);
                PaintUnlock();
            }
            Entry(v, Texts.T("salir"), Quit, 24);
            focus["main"] = play;
            return v;
        }

        TextButton Entry(Transform parent, string t, Action a, float size) => Style.Button(parent, t, size, a, 380, size * 1.9f);

        // ONE CARD PER MODE: NAME, STARS OF ALL ITS PACKS AND BAR. INSIDE, ITS PACKS
        RectTransform ModesScreen()
        {
            var v = Column(box, 14);
            Text(v, Texts.T("elige_modo"), 30, Style.White);
            var grid = Grid(Center(v), 5, new Vector2(214, 112), 12);
            foreach (var f in Families.List())
            {
                var packs = Families.Packs(f);
                var color = Style.ModeColor(packs[0]);
                int won = 0, all = 0, levels = 0;
                foreach (var p in packs)
                {
                    int n = LevelDB.Load(p).Count;
                    won += Progress.Total(p);
                    all += n * 3;
                    levels += n;
                }
                var fam = f;
                var card = ModeCard(grid.transform, Texts.T(f.id), $"★ {Num(won)} / {Num(all)}", won / (float)Mathf.Max(all, 1), color, () => ChooseFamily(fam));
                var desc = $"{Texts.T("desc_" + f.id)}   ·   {packs.Length} {Texts.T("paquetes_palabra")}   ·   {Num(levels)} {Texts.T("niveles_palabra")}";
                card.Lit += () => modeDesc.text = desc;
                focus.TryAdd("modes", card);
            }
            modeDesc = Text(v, " ", 20, new Color(0.75f, 0.88f, 1f));
            Style.Button(Center(v), Texts.T("volver"), 26, () => Show("main"), 220, 52, TextAlignmentOptions.Center);
            return v;
        }

        Card ModeCard(Transform parent, string name, string line, float part, Color color, Action click, bool closed = false)
        {
            var card = Card.Create(parent, 214, 112, closed ? new Color(0.4f, 0.45f, 0.55f) : color, click);
            var inside = card.Content;
            Style.Column(inside, 3, TextAnchor.MiddleCenter).childForceExpandWidth = true;
            Text(inside, name, 21, closed ? new Color(0.55f, 0.6f, 0.7f) : Style.White, Style.Strong);
            Text(inside, line, 15, closed ? new Color(0.55f, 0.62f, 0.75f) : part < 1f ? new Color(1f, 0.85f, 0.3f) : new Color(0.6f, 1f, 0.8f));
            if (!closed) Bar.Create(inside, part, color, 160);
            return card;
        }

        // THE PACKS OF A MODE. THE CLOSED ONES SAY WHAT MUST BE FINISHED FIRST
        RectTransform PacksScreen()
        {
            var v = Column(box, 14);
            packsTitle = Text(v, "", 30, Style.White);
            packsGrid = (RectTransform)Grid(Center(v), 5, new Vector2(214, 112), 12).transform;
            packDesc = Text(v, " ", 20, new Color(0.75f, 0.88f, 1f));
            Style.Button(Center(v), Texts.T("volver"), 26, () => Show(family?.id == "fam_tutorial" ? "main" : "modes"), 220, 52, TextAlignmentOptions.Center);
            return v;
        }

        void FillPacks(Families.Family f)
        {
            family = f;
            Clear(packsGrid);
            packsTitle.text = Texts.T(f.id);
            packDesc.text = " ";
            focus.Remove("packs");
            var packs = Families.Packs(f);
            packsGrid.GetComponent<GridLayoutGroup>().constraintCount = Mathf.Max(1, Mathf.Min(packs.Length, 5));
            foreach (var p in packs)
            {
                var list = LevelDB.Load(p);
                bool open = Families.Open(p);
                int won = Progress.Total(p);
                var line = open ? $"★ {Num(won)} / {Num(list.Count * 3)}" : "🔒  " + Texts.T("cerrado");
                var id = p;
                var card = ModeCard(packsGrid, Texts.T(p), line, won / (float)Mathf.Max(list.Count * 3, 1), Style.ModeColor(p), () => ChoosePack(id), !open);
                var desc = open ? $"{Texts.T("desc_" + p)}   ·   {list.Count} {Texts.T("niveles_palabra")}" : Texts.Format("termina_antes", Texts.T(Families.Requirement(p)));
                card.Lit += () => packDesc.text = desc;
                focus.TryAdd("packs", card);
            }
        }

        void ChooseFamily(Families.Family f)
        {
            FillPacks(f);
            Show("packs");
        }

        void ChoosePack(string p)
        {
            if (!Families.Open(p))
            {
                packDesc.text = Texts.Format("termina_antes", Texts.T(Families.Requirement(p)));
                return;
            }
            levelsFrom = "packs";
            pack = p;
            FillLevels();
            Show("levels");
        }

        // 30 LEVELS PER PAGE (10 PER ROW, 3 ROWS). WITH MORE, ARROWS TO TURN THE PAGE: NO SCROLL
        RectTransform LevelsScreen()
        {
            var v = Column(box, 12);
            levelsTitle = Text(v, "", 34, Style.White);
            levelsGrid = (RectTransform)Grid(Center(v), 10, new Vector2(84, 84), 10).transform;
            pageRow = Center(v, 18);
            Style.Button(pageRow, "‹", 26, () => TurnPage(-1), 56, 44, TextAlignmentOptions.Center);
            pageText = Text(pageRow, "", 16, Style.Dim);
            Style.Button(pageRow, "›", 26, () => TurnPage(1), 56, 44, TextAlignmentOptions.Center);
            // BELOW: A TINY DRAWING OF THE POINTED LEVEL AND ITS NAME, PAR AND BEST MARK
            var row = Center(v, 18);
            mini = MiniMap.Create(row);
            levelName = Text(row, " ", 22, new Color(0.75f, 0.88f, 1f), null, TextAlignmentOptions.Left);
            levelName.gameObject.AddComponent<LayoutElement>().preferredWidth = 520;
            // ONLY IN "MY LEVELS": CREATE, DELETE, COPY AS CODE, IMPORT A CODE
            mineRow = Center(v, 12);
            Style.Button(mineRow, Texts.T("crear_nivel"), 22, OpenEditor, 220, 52, TextAlignmentOptions.Center);
            Style.Button(mineRow, Texts.T("borrar_nivel"), 22, DeleteChosen, 160, 52, TextAlignmentOptions.Center);
            Style.Button(mineRow, Texts.T("copiar_codigo"), 22, CopyCode, 200, 52, TextAlignmentOptions.Center);
            Style.Button(mineRow, Texts.T("importar_codigo"), 22, ImportCode, 220, 52, TextAlignmentOptions.Center);
            Style.Button(Center(v), Texts.T("volver"), 26, () => Show(levelsFrom), 220, 56, TextAlignmentOptions.Center);
            return v;
        }

        void TurnPage(int by)
        {
            int pages = Mathf.CeilToInt(LevelDB.Load(pack).Count / (float)PerPage);
            page = Mathf.Clamp(page + by, 0, Mathf.Max(pages - 1, 0));
            FillLevels(false);
            if (focus.TryGetValue("levels", out var f) && f) f.Select();
        }

        // ONE ICE BLOCK PER LEVEL, WITH ITS NUMBER AND STARS. POINTING AT IT SHOWS THE NAME AND THE DRAWING
        void FillLevels(bool fromStart = true)
        {
            if (fromStart) page = 0;
            Clear(levelsGrid);
            var color = Style.ModeColor(pack);
            levelsTitle.text = Texts.T(pack);
            levelsTitle.color = Color.Lerp(color, Color.white, 0.3f);
            levelName.text = " ";
            mini.Set(null, color);
            var list = LevelDB.Load(pack);
            chosen = -1;
            mineRow.gameObject.SetActive(pack == "mios");
            focus.Remove("levels");
            if (pack == "mios" && list.Count == 0)
            {
                levelName.text = Texts.T("sin_niveles");
                focus["levels"] = mineRow.GetComponentInChildren<Selectable>();
            }
            int pages = Mathf.Max(Mathf.CeilToInt(list.Count / (float)PerPage), 1);
            pageRow.gameObject.SetActive(pages > 1);
            pageText.text = $"{page + 1} / {pages}";
            levelsGrid.GetComponent<GridLayoutGroup>().constraintCount = list.Count > 18 ? 10 : 6;
            int from = page * PerPage;
            for (int i = from; i < Mathf.Min(from + PerPage, list.Count); i++)
            {
                int n = i;
                var level = list[i];
                var b = Card.Create(levelsGrid, 84, 84, color, () => Play?.Invoke(pack, n));
                var inside = b.Content;
                Style.Column(inside, 0, TextAnchor.MiddleCenter).childForceExpandWidth = true;
                Text(inside, (i + 1).ToString(), 30, Style.White);
                int won = Progress.Stars(pack, level);
                var stars = new System.Text.StringBuilder();
                for (int e = 0; e < 3; e++) stars.Append(e < won ? "<color=#FFD940>★</color>" : "<color=#4D6699>★</color>");
                Text(inside, stars.ToString(), 14, Color.white);
                var name = $"{Texts.LevelName(level.Name)}   ·   par {level.Par}";
                if (level.TimeLimit > 0) name += $"   ·   ◷ {(int)level.TimeLimit / 60}:{(int)level.TimeLimit % 60:00}";
                var mark = Progress.GetMark(pack, level);   // IF ALREADY WON, THE BEST MARK TOO
                if (mark != null) name += "\n" + Texts.Format("mejor", mark.volteos, (int)mark.tiempo / 60, ((int)mark.tiempo % 60).ToString("00"));
                b.Lit += () =>
                {
                    chosen = n;
                    levelName.text = name;
                    mini.Set(level, color);
                };
                if (i == from) focus["levels"] = b;
            }
        }

        void OpenMine()
        {
            levelsFrom = "main";
            pack = "mios";
            FillLevels();
            Show("levels");
        }

        void OpenEditor()
        {
            Show("editor");
            editor.Open();
        }

        void DeleteChosen()
        {
            if (pack != "mios" || chosen < 0) return;
            MyLevels.Delete(chosen);
            FillLevels();
        }

        void CopyCode()
        {
            if (pack != "mios" || chosen < 0) return;
            GUIUtility.systemCopyBuffer = MyLevels.Code(chosen);
            levelName.text = Texts.T("codigo_copiado");
        }

        void ImportCode()
        {
            if (!MyLevels.Import(GUIUtility.systemCopyBuffer))
            {
                levelName.text = Texts.T("codigo_malo");
                return;
            }
            FillLevels();
            levelName.text = Texts.T("codigo_listo");
        }

        // ---------- SETTINGS ----------

        RectTransform SettingsScreen()
        {
            var v = Column(box, 12);
            Text(v, Texts.T("ajustes"), 30, Style.White);
            var grid = Grid(Center(v), 2, new Vector2(330, 52), 10, 14).transform;
            var language = Style.Button(grid, $"{Texts.T("idioma")}:  {Texts.T("nombre_idioma")}", 22, ChangeLanguage, 330, 52, TextAlignmentOptions.Center);
            screenButton = Style.Button(grid, "", 22, () => { Screen.fullScreen = !Screen.fullScreen; Invoke(nameof(PaintScreen), 0.1f); }, 330, 52, TextAlignmentOptions.Center);
            PaintScreen();
            foreach (var name in new[] { "sacudida", "camara_lenta", "nieve" })
            {
                var n = name;
                optionButtons[n] = Style.Button(grid, "", 22, () => { Options.Toggle(n); PaintOptions(); }, 330, 52, TextAlignmentOptions.Center);
            }
            qualityButton = Style.Button(grid, "", 22, () => { Options.NextQuality(); PaintOptions(); }, 330, 52, TextAlignmentOptions.Center);
            PaintOptions();
            musicValue = VolumeRow(v, Texts.T("musica"), d => { Sfx.MusicVolume = Mathf.Clamp01(Mathf.Round((Sfx.MusicVolume + d) * 10f) / 10f); PaintVolume(); });
            sfxValue = VolumeRow(v, Texts.T("efectos"), d => { Sfx.SfxVolume = Mathf.Clamp01(Mathf.Round((Sfx.SfxVolume + d) * 10f) / 10f); PaintVolume(); });
            PaintVolume();
            Text(v, Texts.T("teclas_ayuda"), 15, Style.Dim);
            eraseButton = Card.Create(Center(v), 330, 46, new Color(1f, 0.45f, 0.4f), EraseProgress, Texts.T("borrar_progreso"), 20);
            Style.Button(Center(v), Texts.T("volver"), 26, () => Show("main"), 220, 52, TextAlignmentOptions.Center);
            focus["settings"] = language;
            return v;
        }

        TextMeshProUGUI VolumeRow(Transform parent, string name, Action<float> move)
        {
            var row = Center(parent, 14);
            var label = Text(row, name, 24, Style.White);
            label.gameObject.AddComponent<LayoutElement>().preferredWidth = 160;
            Style.Button(row, "-", 26, () => move(-0.1f), 60, 52, TextAlignmentOptions.Center);
            var value = Text(row, "", 24, Style.White);
            value.gameObject.AddComponent<LayoutElement>().preferredWidth = 90;
            Style.Button(row, "+", 26, () => move(0.1f), 60, 52, TextAlignmentOptions.Center);
            return value;
        }

        void PaintScreen() => screenButton.Label.text = $"{Texts.T("pantalla")}:  {Texts.T(Screen.fullScreen ? "si" : "no")}";

        void PaintOptions()
        {
            foreach (var kv in optionButtons) kv.Value.Label.text = $"{Texts.T("op_" + kv.Key)}:  {Texts.T(Options.On(kv.Key) ? "si" : "no")}";
            qualityButton.Label.text = $"{Texts.T("op_calidad")}:  {Texts.T("calidad_" + Options.Quality())}";
        }

        void PaintVolume()
        {
            musicValue.text = $"{Mathf.RoundToInt(Sfx.MusicVolume * 100)}%";
            sfxValue.text = $"{Mathf.RoundToInt(Sfx.SfxVolume * 100)}%";
            MusicBadge.RefreshText();
        }

        void ToggleUnlock()
        {
            Shop.ToggleAllFree();
            PaintUnlock();
        }

        void PaintUnlock()
        {
            if (unlockButton == null) return;
            unlockButton.Label.text = $"{Texts.T("desbloquear")}:  {(Shop.AllFree() ? "ON" : "OFF")}";
            unlockButton.SetTextColor(Shop.AllFree() ? new Color(0.6f, 1f, 0.75f) : Style.Dim);
        }

        // THE FIRST CLICK ASKS; THE SECOND ERASES STARS, MARKS AND THE SHOP
        void EraseProgress()
        {
            if (!eraseArmed)
            {
                eraseArmed = true;
                eraseButton.SetText(Texts.T("borrar_seguro"));
                return;
            }
            eraseArmed = false;
            Progress.ClearAll();
            Shop.Clear();
            Rebuild("settings");
        }

        void ChangeLanguage()
        {
            Texts.Toggle();
            MusicBadge.RefreshText();
            LanguageChanged?.Invoke();
            Rebuild("settings");
        }

        void Rebuild(string screen)
        {
            Build();
            Show(screen);
        }

        void OpenShop()
        {
            Show("shop");
            shop.Open();
        }

        static void Quit()
        {
#if UNITY_EDITOR
            UnityEditor.EditorApplication.isPlaying = false;
#else
            Application.Quit();
#endif
        }

        // ---------- NAVIGATION ----------

        /// <summary>The title screen, with the island and the menu's night.</summary>
        public void ShowMain()
        {
            Open();
            Show("main");
        }

        /// <summary>Leaving a level: back to its list (keeping where it was opened from).</summary>
        public void ShowLevelsOf(string p, int levelIndex)
        {
            Open();
            if (p == "editor") { OpenEditor(); return; }
            var f = Families.Of(p);
            if (f != null) { FillPacks(f); levelsFrom = "packs"; }
            else levelsFrom = "main";
            pack = p;
            page = levelIndex / PerPage;
            FillLevels(false);
            Show("levels");
        }

        void Open()
        {
            if (IsOpen) return;
            root.gameObject.SetActive(true);
            Showcase.gameObject.SetActive(true);
            Build();   // THE STARS AND MARKS MAY HAVE CHANGED
            Opened?.Invoke();
        }

        public void Close()
        {
            if (!IsOpen) return;
            if (current == "shop") shop.Close();
            Closing?.Invoke();
            root.gameObject.SetActive(false);
            Showcase.gameObject.SetActive(false);
            MusicBadge.Show(true);
            current = before = "";
        }

        /// <summary>Esc goes one screen back.</summary>
        public void Back()
        {
            switch (current)
            {
                case "levels": Show(levelsFrom); break;
                case "editor": OpenMine(); break;
                case "packs": Show(family?.id == "fam_tutorial" ? "main" : "modes"); break;
                case "modes": case "settings": case "shop": Show("main"); break;
            }
        }

        // CHANGES SCREEN WITH A SOFT FADE
        void Show(string name)
        {
            foreach (var kv in screens) kv.Value.gameObject.SetActive(kv.Key == name);
            current = name;
            MusicBadge.Show(name != "editor");   // THE EDITOR USES THE WHOLE SCREEN
            bool main = name == "main";
            bool left = main || name == "shop";
            if (name != "shop" && before == "shop") shop.Close();
            before = name;
            title.gameObject.SetActive(name != "editor");
            if (Showcase) Showcase.gameObject.SetActive(name != "editor");
            title.fontSize = main ? 92 : 34;
            title.alignment = left ? TextAlignmentOptions.Left : TextAlignmentOptions.Center;
            motto.gameObject.SetActive(main);
            foreach (var t in motto.GetComponentsInChildren<TextMeshProUGUI>()) t.alignment = left ? TextAlignmentOptions.Left : TextAlignmentOptions.Center;
            float l0 = leftShadeG.alpha, a0 = allShadeG.alpha;
            Tw.Run(this, 0.4f, k => { leftShadeG.alpha = Mathf.Lerp(l0, left ? 1 : 0, k); allShadeG.alpha = Mathf.Lerp(a0, left ? 0 : 1, k); });
            if (eraseArmed)
            {
                eraseArmed = false;
                eraseButton.SetText(Texts.T("borrar_progreso"));
            }
            var g = Tw.Group(screens[name]);
            g.alpha = 0f;
            Tw.Run(this, 0.25f, k => g.alpha = k);
            if (focus.TryGetValue(name, out var f) && f) f.Select();
            else UnityEngine.EventSystems.EventSystem.current?.SetSelectedGameObject(null);
        }

        // THE BOX CENTRES IN THE WINDOW. IF IT DOES NOT FIT, IT SHRINKS UNTIL IT DOES
        void LateUpdate()
        {
            if (!box) return;
            var size = new Vector2(LayoutUtility.GetPreferredWidth(box), LayoutUtility.GetPreferredHeight(box));
            var free = root.rect.size - new Vector2(0, BottomBar);
            float scale = Mathf.Min(1f, Mathf.Min(free.x * 0.96f / Mathf.Max(size.x, 1f), free.y * 0.97f / Mathf.Max(size.y, 1f)));
            bool left = current == "main" || current == "shop";
            box.anchorMin = box.anchorMax = new Vector2(left ? 0f : 0.5f, 0.5f);
            box.pivot = new Vector2(left ? 0f : 0.5f, 0.5f);
            box.localScale = Vector3.one * scale;
            box.anchoredPosition = new Vector2(left ? Mathf.Round(free.x * 0.05f) : 0f, BottomBar / 2f);
        }

        // ---------- PIECES ----------

        internal static TextMeshProUGUI Text(Transform parent, string t, float size, Color color, TMP_FontAsset font = null, TextAlignmentOptions align = TextAlignmentOptions.Center)
            => Style.Text(parent, t, size, color, font, align);

        internal static RectTransform Column(Transform parent, float spacing)
        {
            var v = Style.Node("Column", parent);
            Style.Column(v, spacing, TextAnchor.MiddleCenter).childForceExpandWidth = true;
            return v;
        }

        internal static RectTransform Center(Transform parent, float spacing = 0)
        {
            var r = Style.Node("Center", parent);
            Style.Row(r, spacing, TextAnchor.MiddleCenter);
            return r;
        }

        internal static GridLayoutGroup Grid(Transform parent, int columns, Vector2 cell, float gap, float hgap = -1)
        {
            var g = Style.Node("Grid", parent).gameObject.AddComponent<GridLayoutGroup>();
            g.constraint = GridLayoutGroup.Constraint.FixedColumnCount;
            g.constraintCount = columns;
            g.cellSize = cell;
            g.spacing = new Vector2(hgap < 0 ? gap : hgap, gap);
            g.childAlignment = TextAnchor.UpperLeft;
            return g;
        }

        internal static void Clear(Transform t)
        {
            foreach (Transform c in t.Cast<Transform>().ToList())
            {
                c.SetParent(null);
                Destroy(c.gameObject);
            }
        }

        static readonly CultureInfo Es = CultureInfo.GetCultureInfo("es-ES");
        internal static string Num(int n) => Texts.Language == "es" ? n.ToString("#,0", Es) : n.ToString("#,0", CultureInfo.InvariantCulture);
    }
}
