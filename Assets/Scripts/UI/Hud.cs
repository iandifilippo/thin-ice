using System;
using System.Collections;
using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace ThinIce
{
    /// <summary>
    /// The in-game interface (hud.gd, victoria.gd, pausa.gd, fundido.gd). The game shows, not the HUD: no boxes, only
    /// text with a soft shadow. Top left which level it is; top right the moves (what matters), the stars and the time;
    /// at the bottom the level's notice; in the corner two icons for the mouse.
    /// </summary>
    public class Hud : MonoBehaviour
    {
        static readonly Vector2 Margin = new(34, 26);

        public event Action Retry, ToMenu, Next, Undo;

        TextMeshProUGUI mode, progress, title, count, par, clock, best, prismsLabel, message, help, big;
        readonly List<StarShape> stars = new();
        int starsShown = 3;
        RectTransform bottom;
        CanvasGroup fade;
        Coroutine messageTw, bigTw;

        CanvasGroup defeatLayer, defeatButtons;
        TextMeshProUGUI defeatTitle, defeatSub;
        TextButton defeatFirst;

        CanvasGroup winLayer, winButtons;
        RectTransform winBox;
        readonly List<StarShape> winStars = new();
        TextMeshProUGUI rank, rankLabel, winDetail, winMark;
        TextButton winNext;
        Coroutine winRoutine;

        CanvasGroup pauseLayer;
        TextButton pauseFirst;
        public bool Paused { get; private set; }
        public bool Defeated => defeatLayer.gameObject.activeSelf;

        Canvas canvas;

        public static Hud Create()
        {
            var canvas = Style.Canvas("HUD", 10);
            var hud = canvas.gameObject.AddComponent<Hud>();
            hud.canvas = canvas;
            hud.Build(canvas.transform);
            // THE FADE GOES ON ITS OWN CANVAS, ABOVE THE MENU TOO
            var fadeCanvas = Style.Canvas("Fade", 50);
            fadeCanvas.transform.SetParent(canvas.transform.parent, false);
            var f = Style.Full("Fade", fadeCanvas.transform);
            var img = f.gameObject.AddComponent<Image>();
            img.color = new Color(0.0f, 0.01f, 0.03f);
            img.raycastTarget = false;
            hud.fade = f.gameObject.AddComponent<CanvasGroup>();
            hud.fade.blocksRaycasts = false;
            hud.fade.alpha = 1f;
            return hud;
        }

        /// <summary>The menu covers the game: the HUD hides meanwhile.</summary>
        public bool Visible { set => canvas.enabled = value; }

        /// <summary>The language changed: every text is made again.</summary>
        public void Rebuild()
        {
            StopAllCoroutines();
            Paused = false;
            stars.Clear();
            winStars.Clear();
            big = null;
            messageTw = bigTw = winRoutine = null;
            foreach (Transform c in transform) Destroy(c.gameObject);
            Build(transform);
        }

        void Build(Transform root)
        {
            BuildLeft(root);
            BuildRight(root);
            BuildBottom(root);
            BuildIcons(root);
            BuildDefeat(root);
            BuildVictory(root);
            BuildPause(root);
        }

        // ---------- TOP LEFT: WHICH LEVEL ----------

        void BuildLeft(Transform root)
        {
            var v = Style.At("Left", root, new Vector2(0, 1), new Vector2(Margin.x, -Margin.y), new Vector2(460, 60));
            Style.Column(v, 0);
            var row = Style.Node("Row", v);
            Style.Row(row, 10);
            mode = Style.Caps(row, "", 13, Style.Accent);
            progress = Style.Caps(row, "", 13, Style.Dim.WithAlpha(0.8f));
            title = Style.Text(v, "", 26, Style.White);
            title.overflowMode = TextOverflowModes.Ellipsis;   // FIXED WIDTH: A LONG NAME ENDS IN "..."
            title.gameObject.AddComponent<LayoutElement>().preferredWidth = 460;
        }

        // ---------- TOP RIGHT: MOVES, STARS AND TIME ----------

        void BuildRight(Transform root)
        {
            var v = Style.At("Right", root, new Vector2(1, 1), new Vector2(-Margin.x, -(Margin.y - 6)), new Vector2(300, 200));
            Style.Column(v, 2, TextAnchor.UpperRight);
            var row = Style.Node("Count", v);
            Style.Row(row, 6, TextAnchor.LowerRight);
            count = Style.Text(row, "0", 44, Style.White, Style.Title);
            par = Style.Text(row, "", 18, Style.Dim);
            var astros = Style.Node("Stars", v);
            Style.Row(astros, 6, TextAnchor.MiddleRight);
            for (int i = 0; i < 3; i++) stars.Add(StarShape.Create(astros, 16));
            Style.Space(v, 0, 6);
            clock = Style.Text(v, "0:00", 16, Style.Dim, Style.Strong, TextAlignmentOptions.Right);
            best = Style.Text(v, "", 13, Style.Dim.WithAlpha(0.65f), null, TextAlignmentOptions.Right);
            prismsLabel = Style.Text(v, "", 18, new Color(1f, 0.6f, 0.85f), Style.Strong, TextAlignmentOptions.Right);
            prismsLabel.gameObject.SetActive(false);
        }

        // ---------- BOTTOM: THE LEVEL'S NOTICES ----------

        void BuildBottom(Transform root)
        {
            bottom = Style.At("Bottom", root, new Vector2(0.5f, 0), new Vector2(0, Margin.y + 6), new Vector2(860, 100));
            Style.Column(bottom, 6, TextAnchor.LowerCenter).childControlWidth = true;
            message = Style.Text(bottom, "", 20, Style.White, null, TextAlignmentOptions.Center);
            help = Style.Text(bottom, "", 16, Style.Accent, Style.Strong, TextAlignmentOptions.Center);
            foreach (var l in new[] { message, help }) l.textWrappingMode = TextWrappingModes.Normal;   // LONG NOTICES SPLIT IN TWO LINES
        }

        // ---------- BOTTOM RIGHT: RESTART AND PAUSE WITH THE MOUSE ----------

        void BuildIcons(Transform root)
        {
            var row = Style.At("Icons", root, new Vector2(1, 0), new Vector2(-Margin.x + 6, Margin.y - 8), new Vector2(102, 60));
            Style.Row(row, 10, TextAnchor.LowerRight);
            RoundIcon.Create(row, false, "Z", () => Undo?.Invoke(), true);
            RoundIcon.Create(row, false, "R", () => Retry?.Invoke());
            RoundIcon.Create(row, true, "Esc", OpenPause);
        }

        // ---------- DEFEAT: THE GAME DARKENS AND THE NOTICE SHOWS BIG, WITHOUT A BOX, WITH TWO BUTTONS ----------

        void BuildDefeat(Transform root)
        {
            var layer = Style.Full("Defeat", root);
            defeatLayer = Tw.Group(layer);
            Style.Veil(layer, 0.7f);
            var box = Style.At("Box", layer, new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(600, 200));
            Style.Column(box, 6, TextAnchor.MiddleCenter);
            Style.Fit(box);
            defeatTitle = Style.Text(box, "", 54, Style.White, Style.Title, TextAlignmentOptions.Center);
            defeatSub = Style.Text(box, "", 17, Style.Dim, null, TextAlignmentOptions.Center);
            Style.Space(box, 0, 18);
            var buttons = Style.Node("Buttons", box);
            Style.Row(buttons, 8, TextAnchor.MiddleCenter);
            defeatButtons = Tw.Group(buttons);
            defeatFirst = Style.Button(buttons, Texts.T("reintentar"), 20, () => Retry?.Invoke(), 170, 48, TextAlignmentOptions.Center);
            Style.Button(buttons, Texts.T("menu"), 20, () => ToMenu?.Invoke(), 170, 48, TextAlignmentOptions.Center);
            layer.gameObject.SetActive(false);
        }

        /// <summary>You fell, out of time: the first line big, the second small. "" hides it.</summary>
        public void Defeat(string text)
        {
            if (string.IsNullOrEmpty(text))
            {
                defeatLayer.gameObject.SetActive(false);
                bottom.gameObject.SetActive(true);
                return;
            }
            var parts = text.Split(new[] { '\n' }, 2);
            defeatTitle.text = parts[0].ToUpperInvariant();
            defeatSub.text = parts.Length > 1 ? parts[1] : "";
            defeatSub.gameObject.SetActive(defeatSub.text != "");
            defeatLayer.gameObject.SetActive(true);
            bottom.gameObject.SetActive(false);
            defeatLayer.alpha = 0f;
            var titleG = Tw.Group(defeatTitle);
            titleG.alpha = 0f;
            defeatButtons.alpha = 0f;
            Tw.Run(this, 0.3f, k => defeatLayer.alpha = k, Tw.Sine, 0f, () => Tw.Run(this, 0.25f, k => titleG.alpha = k));
            Tw.Run(this, 0.3f, k => defeatButtons.alpha = k, null, 0.35f);
            defeatFirst.Select();
        }

        // ---------- VICTORY: THE GAME DARKENS, THE TITLE SHOWS BIG AND THE STARS ONE BY ONE ----------

        static readonly Dictionary<string, Color> RankColor = new()
        {
            ["S+"] = new(1f, 0.85f, 0.3f), ["S"] = new(1f, 0.75f, 0.4f), ["A"] = new(0.55f, 0.95f, 0.85f), ["B"] = new(0.5f, 0.75f, 1f), ["C"] = new(0.7f, 0.75f, 0.85f),
        };

        void BuildVictory(Transform root)
        {
            var layer = Style.Full("Victory", root);
            winLayer = Tw.Group(layer);
            Style.Veil(layer, 0.78f);
            winBox = Style.At("Box", layer, new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(700, 340));
            Style.Column(winBox, 8, TextAnchor.MiddleCenter);
            Style.Fit(winBox);
            Style.Text(winBox, Texts.T("lo_lograste").ToUpperInvariant(), 50, Style.White, Style.Title, TextAlignmentOptions.Center);
            var row = Style.Node("Stars", winBox);
            Style.Row(row, 18, TextAnchor.MiddleCenter);
            for (int i = 0; i < 3; i++) winStars.Add(StarShape.Create(row, 54));
            Style.Space(row, 16, 0);
            var col = Style.Node("Rank", row);
            Style.Column(col, -8, TextAnchor.MiddleCenter);
            rank = Style.Text(col, "", 64, Style.White, Style.Title, TextAlignmentOptions.Center);
            rankLabel = Style.Text(col, "", 11, Style.Dim, Style.Strong, TextAlignmentOptions.Center);
            winDetail = Style.Text(winBox, "", 20, Style.White, null, TextAlignmentOptions.Center);
            winMark = Style.Text(winBox, "", 15, Style.Dim, null, TextAlignmentOptions.Center);
            Style.Space(winBox, 0, 16);
            var buttons = Style.Node("Buttons", winBox);
            Style.Row(buttons, 8, TextAnchor.MiddleCenter);
            winButtons = Tw.Group(buttons);
            winNext = Style.Button(buttons, Texts.T("siguiente"), 20, () => Next?.Invoke(), 210, 48, TextAlignmentOptions.Center);
            Style.Button(buttons, Texts.T("reintentar"), 20, () => Retry?.Invoke(), 150, 48, TextAlignmentOptions.Center);
            Style.Button(buttons, Texts.T("menu"), 20, () => ToMenu?.Invoke(), 120, 48, TextAlignmentOptions.Center);
            layer.gameObject.SetActive(false);
        }

        /// <summary>The rank, like EDGE: counts moves, time and falls. S+ is the exact par at full speed.</summary>
        public static string RankOf(int stars, int moves, int par, float time, int falls = 0, int waits = 0)
        {
            float goal = par * 0.45f + waits * 0.6f + 1f;
            if (stars >= 3 && falls == 0 && moves <= par && time <= goal) return "S+";
            if (stars >= 3 && falls == 0 && time <= goal * 2f + 1f) return "S";
            return stars >= 3 ? "A" : stars == 2 ? "B" : "C";
        }

        public void ShowWin(int starCount, int moveCount, int levelPar, float time, bool record, Progress.Mark mark = null, int falls = 0, int waits = 0)
        {
            Tw.Stop(this, ref winRoutine);
            winRoutine = StartCoroutine(WinRoutine(starCount, moveCount, levelPar, time, record, mark, falls, waits));
        }

        static string Sec(float t) => ((int)t % 60).ToString("00");

        IEnumerator WinRoutine(int n, int moves, int levelPar, float time, bool record, Progress.Mark mark, int falls, int waits)
        {
            winLayer.gameObject.SetActive(true);
            winButtons.alpha = 0f;
            rank.text = rankLabel.text = "";
            string letter = RankOf(n, moves, Mathf.Max(levelPar, 1), time, falls, waits);
            winDetail.text = Texts.Format("resumen", moves, (int)time / 60, Sec(time));
            winMark.text = "";
            if (record) { winMark.text = Texts.T("nuevo_record"); winMark.color = Style.Gold; }
            else if (mark != null) { winMark.text = Texts.Format("mejor", mark.volteos, (int)mark.tiempo / 60, Sec(mark.tiempo)); winMark.color = Style.Dim; }
            foreach (var e in winStars) { e.Full = false; e.rectTransform.localScale = Vector3.one; }
            // EVERYTHING FADES IN AND THE TITLE DROPS A LITTLE INTO PLACE
            winLayer.alpha = 0f;
            yield return null;
            var y = winBox.anchoredPosition.y;
            Tw.Run(this, 0.3f, k => winLayer.alpha = k);
            Tw.Run(this, 0.5f, k => winBox.anchoredPosition = new Vector2(0, Mathf.Lerp(y + 24f, y, k)), Tw.QuartOut);
            // EACH STAR WON JUMPS WITH A SMALL BOUNCE
            for (int i = 0; i < n; i++)
            {
                yield return new WaitForSecondsRealtime(0.35f);
                var e = winStars[i];
                e.Full = true;
                Tw.Run(this, 0.27f, k => e.rectTransform.localScale = Vector3.one * (k < 0.555f ? Mathf.Lerp(0.3f, 1.25f, k / 0.555f) : Mathf.Lerp(1.25f, 1f, (k - 0.555f) / 0.445f)));
                Sfx.Play("estrella", 1f + 0.12f * i);
            }
            // AFTER THE STARS THE RANK DROPS IN AND SETTLES
            yield return new WaitForSecondsRealtime(0.3f);
            rank.text = letter;
            rank.color = RankColor.TryGetValue(letter, out var rc) ? rc : Style.White;
            rankLabel.text = Texts.T("rango").ToUpperInvariant();
            var rg = Tw.Group(rank);
            Tw.Run(this, 0.3f, k => rank.rectTransform.localScale = Vector3.one * Mathf.LerpUnclamped(2.2f, 1f, k), Tw.BackOut);
            Tw.Run(this, 0.12f, k => rg.alpha = k);
            Sfx.Play("estrella", letter.StartsWith("S") ? 1.5f : 1.3f);
            yield return new WaitForSecondsRealtime(0.25f);
            Tw.Run(this, 0.25f, k => winButtons.alpha = k);
            winNext.Select();
            winRoutine = null;
        }

        // ---------- PAUSE: OPENS WITH ESC; WHILE OPEN THE GAME STANDS STILL ----------

        void BuildPause(Transform root)
        {
            var layer = Style.Full("Pause", root);
            pauseLayer = Tw.Group(layer);
            Style.Veil(layer, 0.88f);
            var box = Style.At("Box", layer, new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(400, 360));
            Style.Column(box, 6, TextAnchor.MiddleCenter);
            Style.Fit(box);
            Style.Text(box, Texts.T("pausa").ToUpperInvariant(), 48, Style.White, Style.Title, TextAlignmentOptions.Center);
            Style.Space(box, 0, 14);
            pauseFirst = Style.Button(box, Texts.T("continuar"), 22, ClosePause, 300, 52, TextAlignmentOptions.Center);
            Style.Button(box, Texts.T("reiniciar"), 22, () => { ClosePause(); Retry?.Invoke(); }, 300, 52, TextAlignmentOptions.Center);
            Style.Button(box, Texts.T("menu_principal"), 22, () => { ClosePause(); ToMenu?.Invoke(); }, 300, 52, TextAlignmentOptions.Center);
            Style.Space(box, 0, 12);
            Style.Text(box, Texts.T("esc_otra_vez"), 15, Style.Dim, null, TextAlignmentOptions.Center);
            Style.Text(box, Texts.T("controles"), 14, Style.Dim.WithAlpha(0.6f), null, TextAlignmentOptions.Center);
            layer.gameObject.SetActive(false);
        }

        public void OpenPause()
        {
            if (Paused) return;
            Paused = true;
            pauseLayer.gameObject.SetActive(true);
            pauseLayer.alpha = 0f;
            Tw.Run(this, 0.18f, k => pauseLayer.alpha = k, Tw.Sine);
            Time.timeScale = 0f;
            pauseFirst.Select();
        }

        public void ClosePause()
        {
            if (!Paused) return;
            Paused = false;
            pauseLayer.gameObject.SetActive(false);
            Time.timeScale = 1f;
        }

        // ---------- WHAT THE GAME CALLS ----------

        /// <summary>Top left: the mode (in its colour), the number and the level's name.</summary>
        public void SetLevel(string pack, int index, int total, Level level)
        {
            mode.text = Texts.T(pack).ToUpperInvariant();
            mode.color = Color.Lerp(Style.ModeColor(pack), Color.white, 0.2f);
            progress.text = $"{index + 1} / {total}";
            title.text = Texts.LevelName(level.Name);
            var g = Tw.Group(title);
            g.alpha = 0f;
            Tw.Run(this, 0.6f, k => g.alpha = k, Tw.Sine);
            Clear();
        }

        /// <summary>The line above the level name, for modes that are not a pack (Avalanche).</summary>
        public void SetModeLine(string modeText, string progressText)
        {
            mode.text = modeText.ToUpperInvariant();
            mode.color = new Color(1f, 0.72f, 0.5f);
            progress.text = progressText;
        }

        /// <summary>The big number is what it has; beside it the par. Over par the number turns amber.</summary>
        public void SetMoves(int moves, int levelPar)
        {
            count.text = moves.ToString();
            par.text = levelPar < 99 ? $"/ {levelPar}" : "";
            count.color = moves > levelPar ? new Color(1f, 0.72f, 0.4f) : Style.White;
            int won = moves <= levelPar ? 3 : moves <= levelPar * 1.5f ? 2 : 1;
            for (int i = 0; i < 3; i++)
            {
                stars[i].Full = i < won;
                if (i >= won && i < starsShown)
                {
                    // THIS STAR WAS JUST LOST: IT SWELLS AND COMES BACK EMPTY
                    var s = stars[i];
                    Tw.Run(this, 0.4f, k => s.rectTransform.localScale = Vector3.one * Mathf.LerpUnclamped(1.8f, 1f, k), Tw.BackOut);
                }
            }
            starsShown = won;
            // EACH MOVE THE NUMBER GIVES A LITTLE KNOCK, LIKE THE BLOCK LANDING
            if (moves > 0)
            {
                var rt = count.rectTransform;
                Tw.Run(this, 0.16f, k => rt.localScale = Vector3.one * Mathf.Lerp(1.06f, 1f, k), Tw.Quad);
            }
        }

        int lastSecond = -1;

        /// <summary>The clock; with a limit it counts down (challenge mode) and is red in the last 10 seconds.</summary>
        public void SetClock(float t, float limit)
        {
            int s = limit > 0 ? Mathf.CeilToInt(Mathf.Max(limit - t, 0f)) : (int)t;
            int key = s * 10000 + (int)limit;
            if (key == lastSecond) return;   // ONLY REWRITTEN WHEN THE SECOND CHANGES
            lastSecond = key;
            clock.text = $"{s / 60}:{s % 60:00}";
            clock.color = limit > 0 && limit - t <= 10f ? new Color(0.85f, 0.2f, 0.15f) : Style.Dim;
        }

        /// <summary>Below the clock: the level's best mark (hidden if never won).</summary>
        public void SetBest(int bestMoves, float bestTime)
        {
            best.gameObject.SetActive(bestMoves > 0);
            if (bestMoves > 0) best.text = Texts.Format("h_mejor", bestMoves, (int)bestTime / 60, Sec(bestTime));
        }

        /// <summary>Prisms: "◆ 2 / 5". With all of them it turns white and gives a knock.</summary>
        public void SetPrisms(int n, int total)
        {
            prismsLabel.gameObject.SetActive(total > 0);
            if (total == 0) return;
            prismsLabel.text = $"◆ {n} / {total}";
            prismsLabel.color = n == total ? Color.white : new Color(1f, 0.6f, 0.85f);
            if (n > 0)
            {
                var rt = prismsLabel.rectTransform;
                Tw.Run(this, 0.25f, k => rt.localScale = Vector3.one * Mathf.LerpUnclamped(1.25f, 1f, k), Tw.BackOut);
            }
        }

        /// <summary>The message at the bottom: fades in at the start and leaves alone after `duration` (0 = stays).</summary>
        public void Message(string text, float duration = 4.5f)
        {
            Tw.Stop(this, ref messageTw);
            message.text = text ?? "";
            message.gameObject.SetActive(!string.IsNullOrEmpty(text));
            if (string.IsNullOrEmpty(text)) return;
            var g = Tw.Group(message);
            g.alpha = 0f;
            messageTw = StartCoroutine(MessageRoutine(g, duration));
        }

        IEnumerator MessageRoutine(CanvasGroup g, float duration)
        {
            yield return new WaitForSeconds(0.6f);
            for (float t = 0; t < 0.6f; t += Time.deltaTime) { g.alpha = Tw.Sine(t / 0.6f); yield return null; }
            g.alpha = 1f;
            if (duration <= 0f) yield break;
            yield return new WaitForSeconds(duration);
            for (float t = 0; t < 0.8f; t += Time.deltaTime) { g.alpha = 1f - Tw.Sine(t / 0.8f); yield return null; }
            message.gameObject.SetActive(false);
            messageTw = null;
        }

        public void Help(string text)
        {
            help.text = text ?? "";
            help.gameObject.SetActive(!string.IsNullOrEmpty(text));
        }

        /// <summary>Top centre: "HOLD D!" when a corridor that must be run is coming (it does not cover the game).</summary>
        public void Big(string text)
        {
            if (big == null)
            {
                big = Style.Text(transform, "", 32, new Color(1f, 0.9f, 0.55f), Style.Strong, TextAlignmentOptions.Center);
                var rt = big.rectTransform;
                rt.anchorMin = new Vector2(0, 1); rt.anchorMax = new Vector2(1, 1); rt.pivot = new Vector2(0.5f, 1);
                rt.sizeDelta = new Vector2(0, 50); rt.anchoredPosition = new Vector2(0, -30);
                big.gameObject.SetActive(false);
            }
            text ??= "";
            if (big.text == text && (text == "" || big.gameObject.activeSelf)) return;
            big.text = text;
            Tw.Stop(this, ref bigTw);
            var g = Tw.Group(big);
            if (text == "")
            {
                float from = g.alpha;
                bigTw = Tw.Run(this, 0.2f, k => g.alpha = from * (1 - k), null, 0f, () => big.gameObject.SetActive(false));
                return;
            }
            big.gameObject.SetActive(true);
            bigTw = StartCoroutine(BigRoutine(g));
        }

        IEnumerator BigRoutine(CanvasGroup g)
        {
            var rt = big.rectTransform;
            for (float t = 0; t < 0.3f; t += Time.unscaledDeltaTime)
            {
                g.alpha = Mathf.Clamp01(t / 0.18f);
                rt.localScale = Vector3.one * Mathf.LerpUnclamped(0.85f, 1f, Tw.BackOut(t / 0.3f));
                yield return null;
            }
            rt.localScale = Vector3.one;
            for (float t = 0; ; t += Time.unscaledDeltaTime)   // IT PULSES SO IT IS NOTICED
            {
                g.alpha = 0.825f + 0.175f * Mathf.Cos(t / 0.9f * Mathf.PI * 2f);
                yield return null;
            }
        }

        /// <summary>Leaves the screen clean to start a level.</summary>
        public void Clear()
        {
            Big("");
            Message("");
            Help("");
            Defeat("");
            starsShown = 3;
            lastSecond = -1;
            Tw.Stop(this, ref winRoutine);
            winLayer.gameObject.SetActive(false);
        }

        // ---------- FADE (fundido.gd) ----------

        public IEnumerator FadeOut(float time = 0.25f)
        {
            fade.blocksRaycasts = true;
            for (float t = fade.alpha * time; t < time; t += Time.unscaledDeltaTime)
            {
                fade.alpha = t / time;
                yield return null;
            }
            fade.alpha = 1;
        }

        public IEnumerator FadeIn(float time = 0.35f)
        {
            for (float t = 0; t < time; t += Time.unscaledDeltaTime)
            {
                fade.alpha = 1 - t / time;
                yield return null;
            }
            fade.alpha = 0;
            fade.blocksRaycasts = false;
        }
    }
}
