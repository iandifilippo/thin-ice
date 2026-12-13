using System.Collections;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;
using UnityEngine.InputSystem;

namespace ThinIce
{
    public enum PlayState { Menu, Playing, Fallen, Won, TimeUp, Leaving }

    /// <summary>
    /// The level being played (ported from juego.gd + scripts/juego/*.gd): builds the board, reads the keys, applies the rules
    /// of every tile and decides falls and wins. Includes the EDGE packs: heights, moving platforms, dark cubes, magnets,
    /// pushers and brittle tiles (only the unused mini cube and its tunnels are left out).
    /// </summary>
    public partial class GameController : MonoBehaviour
    {
        public const float WaterY = -5f;            // THE BOARD FLOATS HIGH OVER THE WATER: THE FALL LOOKS LONG (Godot Caida.AGUA)
        bool quickLoad;                    // RETRYING THE SAME LEVEL: NO FADE, NO WAVE
        // UNDO: EVERY STEP OF THIS ATTEMPT ("D", "0A" = CUBE 0 LEFT, "." = A PLATFORM TICK). rescue IS THE ATTEMPT
        // THAT ENDED IN A FALL OR A RESTART, WITHOUT ITS LAST MOVE: UNDO BRINGS IT BACK
        readonly List<string> history = new();
        List<string> rescue = new();
        bool replaying;
        const float Wave = 0.02f;          // ENTRY DELAY PER TILE (THE BOARD RISES IN A WAVE)
        const float RepeatDelay = 0.28f;   // HOLDING AN ARROW THIS LONG KEEPS THE BLOCK ROLLING
        const float BufferWindow = 0.15f;  // AN ARROW PRESSED WHILE ROLLING IS KEPT THIS LONG

        // ---- level ----
        string pack;
        int index;
        Level level;
        readonly Dictionary<Vector2Int, Tile> tiles = new();
        Vector2Int goal;
        Transform board;

        // ---- actors ----
        Block block;
        readonly Block[] cubes = new Block[2];
        bool split;
        int active;
        GameCamera cam;
        Hud hud;
        Menu menu;

        // ---- state ----
        PlayState state = PlayState.Menu;
        bool busy;
        bool loading;
        int moves;
        float clock;
        int prisms, prismsTotal;
        string seenLevel = "";
        int attemptsHere, fallsHere;
        static readonly HashSet<string> prismsExplained = new();

        // ---- input ----
        Vector2Int pending;
        float pendingUntil;
        Vector2Int heldDir;
        float heldSince;
        bool holdUntilRelease;

        // ---- EDGE: moving platforms, dark cubes, magnets ----
        class Mover { public List<Vector2Int> Route; public Tile Tile; }
        class Dark { public List<Vector2Int> Route; public int Steps; public Vector2Int Cell; public Block Body; public Transform Arrow; }
        readonly List<Mover> movers = new();
        readonly List<Dark> darks = new();
        int tick;                    // HOW MANY STEPS THE PLATFORMS HAVE TAKEN
        float tickClock;
        Coroutine tickRoutine;
        bool hasMagnets;
        Vector2Int wall;             // MAGNETS: TOWARDS THE WALL THE CUBE IS STUCK TO (ZERO = NOT STUCK)
        Vector2Int heading;          // MAGNETS: WHERE IT WAS GOING ALONG THE WALL; Vertical IF CLIMBING OR GOING DOWN
        int attempt;                 // EVERY RESTART CHANGES IT (OLD TIMERS SEE IT AND STOP)
        static readonly Vector2Int Vertical = new(9, 9);
        const float PlatformPeriod = 0.6f;   // SECONDS BETWEEN TWO PLATFORM STEPS
        const float PlatformTravel = 0.5f;

        bool HasTicks => movers.Count > 0 || darks.Count > 0;
        bool DarkAt(Vector2Int c) => darks.Any(d => d.Cell == c);

        bool IsSolid(Vector2Int c) => tiles.TryGetValue(c, out var t) && t.Supports;
        Tile TileAt(Vector2Int c) => tiles.TryGetValue(c, out var t) ? t : null;

        public static GameController Instance { get; private set; }
        /// <summary>Automatic tests: no fades and no entry animations.</summary>
        public static bool FastMode;

        void Awake() => Instance = this;

        void Start()
        {
            SetupScene();
            board = new GameObject("Board").transform;
            block = Block.Create(transform);
            block.gameObject.SetActive(false);
            for (int i = 0; i < 2; i++)
            {
                cubes[i] = Block.Create(transform);
                cubes[i].name = "Cube" + i;
                cubes[i].Length = 1;
                cubes[i].gameObject.SetActive(false);
            }
            _ = Sfx.Instance;
            MusicBadge.Ensure();
            hud = Hud.Create();
            hud.Retry += () => { if (!loading && state != PlayState.Menu) { if (state == PlayState.Won) StartCoroutine(LoadLevel()); else Restart(); } };
            hud.Undo += UndoMove;
            hud.ToMenu += () => { if (!loading) StartCoroutine(LeaveToMenu()); };
            hud.Next += () => { if (state == PlayState.Won && !loading) NextLevel(); };
            menu = Menu.Create(cam.GetComponent<Camera>(), transform);
            menu.Play += (p, i) => { if (!loading) StartCoroutine(Play(p, i)); };
            menu.Avalanche += StartAvalanche;
            menu.Opened += EnterMenu;
            menu.Closing += () => { board.gameObject.SetActive(true); cam.enabled = true; hud.Visible = true; };
            menu.LanguageChanged += hud.Rebuild;
            menu.ShowMain();
            StartCoroutine(Boot());
        }

        // THE SHADERS COMPILE WHILE THE SCREEN IS STILL BLACK, SO NO LATER MOMENT STUTTERS
        // OPTIONS AND SHOP PURCHASES ARE WRITTEN TO DISK WHEN THE GAME GOES TO THE BACKGROUND (UNITY ALSO DOES IT ON QUIT)
        void OnApplicationPause(bool paused) { if (paused) Prefs.Save(); }

        IEnumerator Boot()
        {
            yield return ShaderWarmup.Run(transform);
            yield return hud.FadeIn();
        }

        void SetupScene()
        {
            var camera = Camera.main;
            if (camera == null)
            {
                camera = new GameObject("Main Camera", typeof(Camera), typeof(AudioListener)).GetComponent<Camera>();
                camera.tag = "MainCamera";
            }
            if (!camera.TryGetComponent(out cam)) cam = camera.gameObject.AddComponent<GameCamera>();
            Options.Apply();
            SetAmbience("");
        }

        Ambience ambience;
        string ambiencePack;

        /// <summary>The sky, water, lights and snow of a pack ("" = the menu's). Made again only when the pack changes.</summary>
        void SetAmbience(string p)
        {
            Ambience.BoughtSky = Shop.SkyColors;
            if (ambience != null && ambiencePack == p) return;
            if (ambience != null) Destroy(ambience.gameObject);
            ambiencePack = p;
            ambience = Ambience.Create(transform, p == "" ? null : cam, p, c => tiles.ContainsKey(c));
        }

        // =====================================================================================
        // LOADING
        // =====================================================================================

        // THE MENU COVERS THE GAME: EVERYTHING OF THE LEVEL STOPS AND HIDES; THE SHOWCASE TAKES THE CAMERA
        void EnterMenu()
        {
            if (match != null) EndAvalanche();
            if (moveRoutine != null) { StopCoroutine(moveRoutine); moveRoutine = null; }
            if (tickRoutine != null) { StopCoroutine(tickRoutine); tickRoutine = null; }
            StopAllCoroutinesExceptLoad();
            state = PlayState.Menu;
            hud.ClosePause();
            hud.Clear();
            hud.Visible = false;
            board.gameObject.SetActive(false);
            block.gameObject.SetActive(false);
            foreach (var c in cubes) c.gameObject.SetActive(false);
            cam.enabled = false;
            SetAmbience("");
        }

        IEnumerator LeaveToMenu()
        {
            loading = true;
            yield return hud.FadeOut();
            if (match != null) { EndAvalanche(); menu.ShowMain(); }
            else menu.ShowLevelsOf(pack, index);
            loading = false;
            yield return hud.FadeIn();
        }

        IEnumerator Play(string p, int i)
        {
            yield return hud.FadeOut();
            menu.Close();
            pack = p;
            index = i;
            yield return LoadLevel();
        }

        /// <param name="quick">Trying the same level again (a fall, R): no fade to black and no rising wave; the block
        /// drops straight back in, so play resumes in about half a second.</param>
        IEnumerator LoadLevel(bool quick = false)
        {
            if (loading) yield break;
            loading = true;
            quickLoad = quick;
            if (moveRoutine != null) { StopCoroutine(moveRoutine); moveRoutine = null; }
            if (tickRoutine != null) { StopCoroutine(tickRoutine); tickRoutine = null; }
            if (state == PlayState.Playing || state == PlayState.Won) state = PlayState.Leaving;
            if (!FastMode && !quick && !noFade) yield return hud.FadeOut();
            StopAllCoroutinesExceptLoad();
            level = match != null ? microLevel : LevelDB.Load(pack)[index];
            SetAmbience(pack);
            BuildBoard();
            loading = false;
            if (quick) { hud.Defeat(""); quickLoad = false; }
            else if (noFade) { noFade = false; hud.Defeat(""); }
            else if (!FastMode) yield return hud.FadeIn();
            else hud.StartCoroutine(hud.FadeIn(0.01f));
        }

        // EVERY ANIMATION OF THE PREVIOUS ATTEMPT IS CUT, SO NOTHING OLD FINISHES ON THE NEW BOARD
        void StopAllCoroutinesExceptLoad()
        {
            block.StopAllCoroutines();
            foreach (var c in cubes) c.StopAllCoroutines();
            busy = false;
        }

        void BuildBoard()
        {
            foreach (Transform c in board.Cast<Transform>().ToList())
                if (FastMode) DestroyImmediate(c.gameObject); else Destroy(c.gameObject);
            tiles.Clear();
            var start = Vector2Int.zero;
            for (int z = 0; z < level.Rows.Length; z++)
            {
                var row = level.Rows[z];
                for (int x = 0; x < row.Length; x++)
                {
                    char ch = row[x];
                    if (ch == '.') continue;
                    var cell = new Vector2Int(x, z);
                    var t = new GameObject($"Tile {x},{z} {ch}").AddComponent<Tile>();
                    t.transform.SetParent(board, false);
                    t.Configure(ch, cell, level.HeightAt(x, z));
                    if (!FastMode && !quickLoad) t.Enter((x + z) * Wave);
                    tiles[cell] = t;
                    if (ch == 'I') start = cell;
                    else if (ch == 'M') goal = cell;
                }
            }
            foreach (var kv in level.Colors)
                if (tiles.TryGetValue(kv.Key, out var t)) t.SetColor(kv.Value);
            foreach (var kv in level.Pushers)
                if (tiles.TryGetValue(kv.Key, out var t) && t.Type == 'J') t.SetPushArrow(kv.Value);
            BuildEdgeActors();

            split = false;
            foreach (var c in cubes) c.gameObject.SetActive(false);
            block.Length = level.Length;
            block.Floor = tiles[start].Height;
            block.RollTime = level.IsEdge ? 0.115f : 0.14f;   // ROLLS FAST, LIKE EDGE (Godot duracion_base)
            block.EdgeMode = level.IsEdge;
            block.Solid = IsSolid;
            block.TopOf = c => TileAt(c)?.Height ?? 0f;
            foreach (var c in cubes) { c.Solid = IsSolid; c.TopOf = block.TopOf; }
            block.transform.localScale = Vector3.one;
            block.Paint("");
            block.Place(start.x, start.y, Orientation.S);
            float wave = (level.Width + level.Depth) * Wave;

            // FIXED CAMERA LOOKING AT THE BOARD CENTRE; IN CUMBRES IT GOES SIDEWAYS, FRAMES THE LEVEL AND FOLLOWS THE CUBE
            int maxH = tiles.Values.Select(t => t.Height).DefaultIfEmpty(0).Max();
            cam.Follow(null, null);   // DROPS THE PREVIOUS LEVEL'S TARGET FIRST, SO FOCUS PLACES THE FIXED CAMERA
            cam.Focus(new Vector3(level.Width / 2f, maxH * 0.35f, -level.Depth / 2f), level.Width, level.Depth + maxH * 0.9f);
            if (level.IsEdge) cam.Follow(block, CameraPoints());
            if (match != null) FocusMicro();
            // THE CAMERA IS SET: THE BLOCK FALLS FROM JUST ABOVE THE EDGE OF THE SCREEN
            if (!FastMode) block.StartCoroutine(quickLoad ? block.Appear(0.02f, 3f) : block.Appear(wave * 0.6f + 0.1f, SpawnHeight()));
            block.Rainbow(level.IsEdge);

            moves = 0;
            clock = 0f;
            attempt++;
            history.Clear();
            state = PlayState.Playing;
            pending = Vector2Int.zero;
            holdUntilRelease = HeldDirection() != Vector2Int.zero;
            UpdateDoors();
            SetupHud();
        }

        /// <summary>Moving platforms (they live in the tiles map, on the cell they are on), dark cubes and their routes.</summary>
        void BuildEdgeActors()
        {
            movers.Clear();
            darks.Clear();
            tick = 0;
            tickClock = 0f;
            wall = heading = Vector2Int.zero;
            foreach (var (route, height) in level.Movers)
            {
                var c0 = route[0];
                var t = new GameObject($"Platform {c0.x},{c0.y}").AddComponent<Tile>();
                t.transform.SetParent(board, false);
                t.Configure('N', c0, height);
                t.MakeMover();
                if (!FastMode) t.Enter((c0.x + c0.y) * Wave);
                tiles[c0] = t;
                movers.Add(new Mover { Route = route, Tile = t });
            }
            hasMagnets = tiles.Values.Any(t => t.Type == 'U');
            foreach (var route in level.Darks)
            {
                var c0 = route[0];
                var body = Block.Create(board);
                body.name = "Dark cube";
                body.MakeDark();
                body.Floor = TileAt(c0)?.Height ?? 0;
                body.RollTime = 0.42f;
                body.Place(c0.x, c0.y, Orientation.S);
                var d = new Dark { Route = route, Cell = c0, Body = body };
                darks.Add(d);
                DarkPath(route);
            }
            AimDarks();
        }

        float FloorAt(Vector2Int c) => TileAt(c)?.Height ?? 0f;

        static Material darkPathMat, darkArrowMat;

        /// <summary>A faint line that joins the cells of a dark cube's route, on the floor (cubo_oscuro.gd camino).</summary>
        void DarkPath(List<Vector2Int> route)
        {
            if (darkPathMat == null) darkPathMat = Visuals.Unlit(new Color(Block.DarkRed.r, Block.DarkRed.g, Block.DarkRed.b, 0.5f) * new Color(1.6f, 1.6f, 1.6f, 1f), 0, false, true, true, "dark_path");
            var n = new GameObject("Dark path").transform;
            n.SetParent(board, false);
            for (int i = 0; i < route.Count; i++)
            {
                var a = route[i];
                float ya = FloorAt(a) + 0.02f;
                Visuals.Part(MeshKit.Cylinder(0.1f, 0.1f, 0.01f, 12), n, BlockMath.World(a, ya), darkPathMat, "Dot", false);
                if (i + 1 < route.Count)
                {
                    var b = route[i + 1];
                    var mid = (BlockMath.World(a, ya) + BlockMath.World(b, FloorAt(b) + 0.02f)) / 2f;
                    var line = Visuals.Part(MeshKit.Box(new Vector3(0.62f, 0.008f, 0.07f)), n, mid, darkPathMat, "Line", false);
                    line.transform.localRotation = Quaternion.Euler(0, Mathf.Atan2(b.y - a.y, b.x - a.x) * Mathf.Rad2Deg, 0);
                }
            }
        }

        /// <summary>A small red arrow on the floor, at the edge of the cell, pointing where each dark cube goes next.</summary>
        void AimDarks()
        {
            foreach (var d in darks)
            {
                if (d.Arrow == null)
                {
                    if (darkArrowMat == null) darkArrowMat = Visuals.Unlit(new Color(Block.DarkRed.r * 1.6f, Block.DarkRed.g * 1.6f, Block.DarkRed.b * 1.6f, 0.85f), 0, false, true, true, "dark_arrow");
                    var mesh = new Mesh { vertices = new[] { new Vector3(0.24f, 0, 0), new Vector3(-0.12f, 0, 0.2f), new Vector3(-0.12f, 0, -0.2f) }, triangles = new[] { 0, 2, 1 } };
                    d.Arrow = Visuals.Part(mesh, board, Vector3.zero, darkArrowMat, "Dark arrow", false).transform;
                }
                var next = d.Route[RouteIndex(d.Route.Count, d.Steps + 1)];
                var dir = next - d.Cell;
                d.Arrow.gameObject.SetActive(dir != Vector2Int.zero);
                if (dir == Vector2Int.zero) continue;
                d.Arrow.localPosition = BlockMath.World(d.Cell, FloorAt(d.Cell) + 0.03f) + BlockMath.WorldDir(dir) * 0.68f;
                d.Arrow.localRotation = Quaternion.Euler(0, Mathf.Atan2(dir.y, dir.x) * Mathf.Rad2Deg, 0);
            }
        }

        /// <summary>The top and bottom corners of every tile and the platform routes: what the camera has to show.</summary>
        List<Vector3> CameraPoints()
        {
            var pts = new List<Vector3>();
            foreach (var kv in tiles)
            {
                var c = kv.Key;
                float top = kv.Value.Height + 1f;
                foreach (var e in new[] { new Vector2(0, 0), new Vector2(1, 0), new Vector2(0, 1), new Vector2(1, 1) })
                {
                    pts.Add(new Vector3(c.x + e.x, top, -(c.y + e.y)));
                    pts.Add(new Vector3(c.x + e.x, -0.3f, -(c.y + e.y)));
                }
            }
            foreach (var m in movers)
                foreach (var r in m.Route) pts.Add(BlockMath.World(r, m.Tile.Height + 1f));
            return pts;
        }

        /// <summary>
        /// From how high the block falls at the start: the lowest from which it is still not seen (it leaves through the
        /// top of the screen). Too high and in perspective it would sit beside the camera and be seen coming from below.
        /// </summary>
        float SpawnHeight()
        {
            var c = cam.Cam;
            cam.transform.position = cam.transform.position;   // THE CAMERA WAS JUST PLACED
            var basePos = block.transform.position;
            float h = 2f;
            while (h < 12f)
            {
                var tip = basePos + new Vector3(0, h + block.Length * 0.5f + 0.3f, 0);
                var sp = c.WorldToScreenPoint(tip);
                if (sp.z < 0f) return Mathf.Max(h - 1f, 2f);
                if (sp.y > c.pixelHeight + 30f) return h + 0.8f;
                h += 0.25f;
            }
            return h;
        }

        static int RouteIndex(int n, int t)
        {
            if (n <= 1) return 0;
            int k = t % (2 * (n - 1));
            return k < n ? k : 2 * (n - 1) - k;
        }

        void SetupHud()
        {
            string id = pack + ":" + index;
            if (id != seenLevel) { seenLevel = id; attemptsHere = 0; fallsHere = 0; }
            attemptsHere++;
            bool first = attemptsHere == 1;
            bool tutorial = pack.StartsWith("tutorial");
            float stay = tutorial ? 0f : 4.5f;

            hud.SetLevel(pack, index, match != null ? 0 : LevelDB.Load(pack).Count, level);
            hud.SetMoves(0, level.Par);
            if (match == null) hud.SetBest(Progress.BestMoves(pack, level), Progress.BestTime(pack, level));
            else { hud.SetBest(0, 0f); ShowMicroTitle(); }
            prisms = 0;
            prismsTotal = tiles.Values.Count(t => t.HasPrism);
            hud.SetPrisms(0, prismsTotal);

            if (first && level.NoFall) hud.Message(Texts.T("llevar_parado"), stay);
            if (level.Message != null && (first || tutorial)) hud.Message(Texts.T(level.Message), stay);
            if (prismsTotal > 0 && level.Message == null && first && prismsExplained.Add(pack))
                hud.Message(Texts.T(level.IsEdge ? "msg_prismas_edge" : "msg_prismas"), stay);
            if (level.TimeLimit > 0 && first)
                hud.Message(Texts.Format("contra_reloj", (int)level.TimeLimit / 60, (int)level.TimeLimit % 60));
            CountIce();
            ShowSize();
        }

        // =====================================================================================
        // FRAME AND INPUT
        // =====================================================================================

        void Update()
        {
            if (match != null) AvalancheUpdate();
            var kb = Keyboard.current;
            var gp = Gamepad.current;
            if (kb == null && gp == null) return;
            // A CONTROLLER WORKS EVERYWHERE THE KEYBOARD DOES: START = ESC, B = BACK, Y = RESTART, X / LB = UNDO,
            // A / RB = OTHER CUBE; THE MENUS MOVE WITH THE D-PAD OR STICK THROUGH THE UI MODULE
            bool esc = Pressed(kb?.escapeKey) || Pressed(gp?.startButton);
            bool back = Pressed(gp?.buttonEast);

            if (menu.IsOpen)
            {
                if (esc || back) menu.Back();
                return;
            }
            if (loading) return;
            if (back && hud.Paused) { hud.ClosePause(); return; }

            // ESC OPENS THE PAUSE; ESC AGAIN LEAVES TO THE MENU (AFTER WINNING OR LOSING IT LEAVES AT ONCE)
            if (esc)
            {
                if (hud.Paused || state == PlayState.Won || hud.Defeated || matchEnded) { hud.ClosePause(); StartCoroutine(LeaveToMenu()); }
                else hud.OpenPause();
                return;
            }
            if (hud.Paused) return;
            if (match != null && AvalancheKeys(kb, gp)) return;
            if (Pressed(kb?.rKey) || Pressed(gp?.buttonNorth)) { Restart(); return; }
            if (Pressed(kb?.zKey) || Pressed(kb?.backspaceKey) || Pressed(gp?.buttonWest) || Pressed(gp?.leftShoulder)) { UndoMove(); return; }
            if (state == PlayState.Won && kb != null && (kb.enterKey.wasPressedThisFrame || kb.numpadEnterKey.wasPressedThisFrame || kb.spaceKey.wasPressedThisFrame))
            {
                NextLevel();
                return;
            }
            if (state == PlayState.Playing && split && (Pressed(kb?.spaceKey) || Pressed(gp?.buttonSouth) || Pressed(gp?.rightShoulder)))
            {
                active = 1 - active;
                MarkActiveCube();
                Sfx.Play("interruptor", 1.4f);
            }

            if (state == PlayState.Playing && !(block.Appearing && !split))
            {
                clock += Time.deltaTime;
                if (level.TimeLimit > 0 && clock >= level.TimeLimit)
                {
                    state = PlayState.TimeUp;
                    hud.Defeat(Texts.T("sin_tiempo"));
                }
            }
            hud.SetClock(clock, level.TimeLimit);
            // PLATFORMS AND DARK CUBES TAKE ONE STEP EVERY PlatformPeriod (THE TESTS STEP THEM BY HAND)
            if (!FastMode && HasTicks && state == PlayState.Playing && tickRoutine == null && !block.Appearing)
            {
                tickClock += Time.deltaTime;
                if (tickClock >= PlatformPeriod && !busy)
                {
                    tickClock %= PlatformPeriod;
                    tickRoutine = StartCoroutine(TickRoutine());
                }
            }
            HandleArrows(kb, gp);
        }

        static bool Pressed(UnityEngine.InputSystem.Controls.ButtonControl b) => b != null && b.wasPressedThisFrame;

        /// <summary>The direction the controller points: d-pad first, then the left stick past half way (its main axis).</summary>
        static Vector2Int PadDirection(Gamepad gp)
        {
            if (gp == null) return Vector2Int.zero;
            if (gp.dpad.right.isPressed) return new Vector2Int(1, 0);
            if (gp.dpad.left.isPressed) return new Vector2Int(-1, 0);
            if (gp.dpad.up.isPressed) return new Vector2Int(0, -1);
            if (gp.dpad.down.isPressed) return new Vector2Int(0, 1);
            var v = gp.leftStick.ReadValue();
            if (v.magnitude < 0.55f) return Vector2Int.zero;
            return Mathf.Abs(v.x) > Mathf.Abs(v.y) ? new Vector2Int(v.x > 0 ? 1 : -1, 0) : new Vector2Int(0, v.y > 0 ? -1 : 1);
        }

        Vector2Int lastPad;

        static readonly (Key key, Vector2Int dir)[] ArrowKeys =
        {
            (Key.D, new Vector2Int(1, 0)), (Key.RightArrow, new Vector2Int(1, 0)),
            (Key.A, new Vector2Int(-1, 0)), (Key.LeftArrow, new Vector2Int(-1, 0)),
            (Key.W, new Vector2Int(0, -1)), (Key.UpArrow, new Vector2Int(0, -1)),
            (Key.S, new Vector2Int(0, 1)), (Key.DownArrow, new Vector2Int(0, 1)),
        };

        static Vector2Int HeldDirection()
        {
            var kb = Keyboard.current;
            if (kb != null)
                foreach (var (key, dir) in ArrowKeys)
                    if (kb[key].isPressed) return dir;
            return PadDirection(Gamepad.current);
        }

        // FLUID MOVEMENT (AS IN EDGE): AN ARROW PRESSED WHILE ROLLING COMES OUT AS SOON AS IT ENDS; HOLDING IT KEEPS ROLLING
        void HandleArrows(Keyboard kb, Gamepad gp)
        {
            var pad = PadDirection(gp);
            bool padNew = pad != Vector2Int.zero && pad != lastPad;
            lastPad = pad;
            foreach (var (key, dir) in ArrowKeys)
            {
                if (kb == null || !kb[key].wasPressedThisFrame) continue;
                Press(dir);
                return;
            }
            if (padNew) { Press(pad); return; }
            var held = HeldDirection();
            if (held == Vector2Int.zero) { holdUntilRelease = false; heldDir = Vector2Int.zero; }
            if (busy || block.Appearing || state != PlayState.Playing) return;
            if (pending != Vector2Int.zero)
            {
                var d = pending;
                pending = Vector2Int.zero;
                if (Time.time <= pendingUntil) { TryMove(d); return; }
            }
            if (held != Vector2Int.zero && held == heldDir && !holdUntilRelease && Time.time - heldSince >= RepeatDelay)
                TryMove(held);
        }

        /// <summary>A direction just pressed: it moves now, or right after the roll in progress (buffered).</summary>
        void Press(Vector2Int dir)
        {
            heldDir = dir;
            heldSince = Time.time;
            holdUntilRelease = false;
            if (busy || block.Appearing) { pending = dir; pendingUntil = Time.time + (block.Appearing ? 1.5f : BufferWindow + block.RollTime); }
            else TryMove(dir);
        }

        void TryMove(Vector2Int dir)
        {
            if (state != PlayState.Playing || busy) return;
            moveRoutine = StartCoroutine(MoveRoutine(dir));
        }

        Coroutine moveRoutine;

        IEnumerator MoveRoutine(Vector2Int dir)
        {
            busy = true;
            if (!replaying)
            {
                char k = dir.x > 0 ? 'D' : dir.x < 0 ? 'A' : dir.y < 0 ? 'W' : 'S';
                history.Add(split ? $"{active}{k}" : k.ToString());
                rescue.Clear();
            }
            if (split) yield return MoveCube(dir);
            else yield return MoveBlock(dir);
            busy = false;
            moveRoutine = null;
        }

        void Count()
        {
            moves++;
            hud.SetMoves(moves, level.Par);
        }

        // =====================================================================================
        // ONE MOVE OF THE BLOCK (movimiento.gd)
        // =====================================================================================

        /// <param name="auto">A pusher moves it: it does not count as a move of the player.</param>
        IEnumerator MoveBlock(Vector2Int dir, bool auto = false)
        {
            var b = block;
            if (state != PlayState.Playing) yield break;
            if (hasMagnets && b.Length == 1)
            {
                yield return MagnetMove(dir);
                if (state == PlayState.Playing && wall == Vector2Int.zero) yield return SettleRoutine(new Vector2Int(b.X, b.Z));
                yield break;
            }
            var next = BlockMath.Next(b.X, b.Z, b.O, dir, b.Length);
            var cells = BlockMath.Cells(next.x, next.z, next.o, b.Length);
            // DARK CUBES, WALLS AND DOORS OF ANOTHER COLOUR DO NOT LET IT THROUGH: ONLY A BUMP
            if (cells.Any(DarkAt) || cells.Any(Blocks)) { yield return Bump(dir); yield break; }
            bool falls = !cells.All(IsSolid);
            if (falls && level.NoFall) yield break;   // THE TUTORIAL DOES NOT LET YOU FALL

            // EDGE: ONLY ONE STEP UP, AND IT CANNOT LIE ACROSS TWO HEIGHTS
            int newFloor = -1;
            foreach (var c in cells)
            {
                if (!IsSolid(c)) continue;
                int h = tiles[c].Height;
                newFloor = newFloor >= 0 && h != newFloor ? 99 : Mathf.Max(newFloor, h);
            }
            if (newFloor > (int)b.Floor + 1) { yield return Bump(dir); yield break; }

            var old = b.Cells;
            if (!auto) Count();
            hud.Help("");
            Sfx.Play("volteo", Random.Range(0.9f, 1.15f));

            // THE CUBE TOWARDS THE VOID DOES NOT ROLL ONTO THE AIR: IT TIPS OVER THE EDGE AND FALLS
            if (falls && b.Length == 1)
            {
                state = PlayState.Fallen;
                Release(old);
                Vector3 d = BlockMath.WorldDir(dir);
                var pivot = BlockMath.World(old[0], b.Floor) + d * 0.5f;
                yield return FallAndRestart(b, pivot, Vector3.Cross(Vector3.up, d));
                yield break;
            }

            yield return b.Roll(dir, next, newFloor >= 0 ? newFloor : b.Floor);
            Release(old);

            if (falls) { state = PlayState.Fallen; yield return FallFrom(cells); yield break; }

            // STANDING ON THE FRAGILE TILE: IT COLLAPSES AND THE BLOCK GOES WITH IT
            if (b.O == Orientation.S && tiles[cells[0]].Type == 'F')
            {
                state = PlayState.Fallen;
                tiles[cells[0]].Collapse();
                Sfx.Play("rotura", 0.8f);
                cam.Shake(0.07f);
                yield return FallAndRestart(b, null, Vector3.zero);
                yield break;
            }

            Press(cells, b.O == Orientation.S);
            // A SWITCH MAY HAVE CLOSED THE BRIDGE UNDER IT
            if (!cells.All(IsSolid))
            {
                state = PlayState.Fallen;
                yield return FallAndRestart(b, null, Vector3.zero);
                yield break;
            }

            yield return Slide(dir);
            if (state != PlayState.Playing) yield break;
            yield return ChangeSize();
            var where = new Vector2Int(b.X, b.Z);
            yield return Portal(r => where = r);
            CollectPrisms(b.Cells);
            UpdateDoors();
            CountIce();
            ShowSize();
            yield return SettleRoutine(where);
        }

        bool Blocks(Vector2Int c)
        {
            var t = TileAt(c);
            if (t == null || t.Broken) return false;
            if (t.Type == 'P') return true;
            return t.Type == 'K' && t.PaintName != block.PaintName;
        }

        IEnumerator Bump(Vector2Int dir)
        {
            cam.Shake(0.02f);
            Sfx.Play("golpe", 0.6f);
            yield return block.Bump(dir);
        }

        /// <summary>The tiles the block leaves break if they cannot take any more.</summary>
        void Release(List<Vector2Int> cells)
        {
            bool broke = false;
            foreach (var c in cells)
            {
                var t = TileAt(c);
                if (t != null && t.Leave()) broke = true;
            }
            if (broke)
            {
                Sfx.Play("rotura", Random.Range(0.9f, 1.05f));
                cam.Shake(0.07f);
            }
        }

        /// <summary>The landing: ice wears down, paint, prisms and switches.</summary>
        void Press(List<Vector2Int> cells, bool standing)
        {
            var b = block;
            bool cracked = false;
            foreach (var c in cells)
            {
                var t = tiles[c];
                if (b.Length == 1 && t.IsIce) { t.Give(); continue; }   // THE CUBE IS LIGHT: IT DOES NOT WEAR THE ICE
                t.Land();
                if (t.IsIce && t.Remaining <= 1) cracked = true;
            }
            Paint(cells);
            CollectPrisms(cells);
            b.Squash();
            cam.Shake(0.03f);
            Sfx.Play(cracked ? "grieta" : "golpe", Random.Range(0.92f, 1.08f));
            PressSwitches(cells, standing && b.Length >= 2);
            if (!(standing && b.Length >= 2) && cells.Any(c => tiles[c].Type == 'X'))
                hud.Help(Texts.T("x_parado"));
        }

        // =====================================================================================
        // TILE MECHANICS (mecanicas.gd)
        // =====================================================================================

        /// <summary>O works with any part of the block; X only with the block standing on it.</summary>
        void PressSwitches(List<Vector2Int> cells, bool heavy)
        {
            foreach (var c in cells)
            {
                var t = tiles[c];
                if (t.Type != 'O' && !(t.Type == 'X' && heavy)) continue;
                t.PressSwitch();
                Sfx.Play("interruptor");
                if (!level.Switches.TryGetValue(c, out var actions)) continue;
                bool moved = false;
                Effects.Ring(null, BlockMath.World(c, t.Height) + Vector3.up * 0.2f, 0f, 1.8f, 0.45f, new Color(0.45f, 0.9f, 1f, 0.9f), true);
                // THE PLANKS ARRIVE ONE AFTER ANOTHER, THE NEAREST TO THE SWITCH FIRST
                var ordered = actions.OrderBy(a => (a.Item1 - c).sqrMagnitude).ToList();
                int n = 0;
                foreach (var (cell, action) in ordered)
                {
                    var bridge = TileAt(cell);
                    if (bridge == null) continue;
                    bool before = bridge.Open;
                    var away = BlockMath.World(cell) - BlockMath.World(c);
                    away.y = 0f;
                    var hinge = Mathf.Abs(away.x) >= Mathf.Abs(away.z) ? new Vector3(Mathf.Sign(away.x), 0, 0) : new Vector3(0, 0, Mathf.Sign(away.z));
                    bridge.SetOpen(action switch { SwitchAction.Open => true, SwitchAction.Close => false, _ => !bridge.Open }, 0.07f * n, hinge);
                    if (bridge.Open != before) { moved = true; n++; }
                }
                if (moved) Sfx.Play("puente", Random.Range(0.9f, 1.1f));
            }
        }

        void Paint(List<Vector2Int> cells)
        {
            foreach (var c in cells)
            {
                var t = TileAt(c);
                if (t != null && t.Type == 'C' && t.PaintName != block.PaintName)
                {
                    block.Paint(t.PaintName);
                    Sfx.Play("interruptor", 1.2f);
                }
            }
        }

        /// <summary>Doors of the block's colour sink; a door with the block on it stays open.</summary>
        void UpdateDoors()
        {
            var on = block.Cells;
            foreach (var t in tiles.Values)
                if (t.Type == 'K') t.SetDoorOpen(t.PaintName == block.PaintName || on.Contains(t.Cell));
        }

        bool AllSlippery(List<Vector2Int> cells) => cells.All(c => TileAt(c) is { Type: 'R' });

        /// <summary>While everything under it is slippery it slides (without rolling) until it hits something or leaves the ice.</summary>
        IEnumerator Slide(Vector2Int dir)
        {
            var b = block;
            var path = new List<List<Vector2Int>>();
            int x = b.X, z = b.Z;
            bool hits = false, falls = false;
            while (AllSlippery(BlockMath.Cells(x, z, b.O, b.Length)))
            {
                var cells = BlockMath.Cells(x + dir.x, z + dir.y, b.O, b.Length);
                if (cells.Any(Blocks)) { hits = true; break; }
                x += dir.x; z += dir.y;
                path.Add(cells);
                if (!cells.All(IsSolid)) { falls = true; break; }
            }
            if (path.Count == 0)
            {
                if (hits) { cam.Shake(0.02f); Sfx.Play("golpe", 0.6f); }
                yield break;
            }
            holdUntilRelease = true;
            Sfx.Play("volteo", Random.Range(1.6f, 1.8f));
            var old = b.Cells;
            yield return b.Slide(dir, path.Count, i =>
            {
                Release(i == 0 ? old : path[i - 1]);
                var stepped = path[i];
                if (!stepped.All(IsSolid)) return;
                foreach (var c in stepped) tiles[c].Land();
                Paint(stepped);
                CollectPrisms(stepped);
            }, !(hits || falls));
            if (falls)
            {
                state = PlayState.Fallen;
                yield return FallFrom(path[path.Count - 1]);
                yield break;
            }
            if (hits) { cam.Shake(0.02f); Sfx.Play("golpe", 0.6f); }
        }

        /// <summary>Standing on ember it loses one cell of length (down to 1); on frost it gains one (up to 3).</summary>
        IEnumerator ChangeSize()
        {
            var b = block;
            if (b.O != Orientation.S) yield break;
            var t = TileAt(new Vector2Int(b.X, b.Z));
            int size = b.Length;
            if (t.Type == 'D') size = Mathf.Max(1, b.Length - 1);
            else if (t.Type == 'E') size = Mathf.Min(3, b.Length + 1);
            if (size == b.Length) yield break;
            holdUntilRelease = true;
            Sfx.Play("interruptor", size < b.Length ? 0.6f : 1.5f);
            cam.Shake(0.03f);
            yield return b.ChangeLength(size);
        }

        bool FitsGoal() => level.GoalLength == 0 || block.Length == level.GoalLength;

        void ShowSize()
        {
            if (level.GoalLength > 0) hud.Help(Texts.Format("tamano", block.Length, level.GoalLength));
        }

        /// <summary>Standing on a portal it comes out standing on its pair.</summary>
        IEnumerator Portal(System.Action<Vector2Int> result)
        {
            var b = block;
            var where = new Vector2Int(b.X, b.Z);
            if (b.O == Orientation.S && level.Portals.TryGetValue(where, out var to))
            {
                holdUntilRelease = true;
                Sfx.Play("interruptor", 0.7f);
                yield return b.Teleport(to.x, to.y, tiles[to].Height);
                tiles[to].Land();
                b.Squash();
                where = to;
            }
            result(where);
        }

        bool MeltedAll() => !level.MeltAll || IceLeft() == 0;

        int IceLeft() => tiles.Values.Count(t => t.IsIce && !t.Broken);

        void CountIce()
        {
            if (level.MeltAll) hud.Help(Texts.Format("faltan", IceLeft()));
        }

        /// <summary>Any part of the block passing over a prism picks it up. Each one sounds higher and makes the block a bit faster.</summary>
        void CollectPrisms(List<Vector2Int> cells)
        {
            foreach (var c in cells)
            {
                var t = TileAt(c);
                if (t == null || !t.CollectPrism()) continue;
                prisms++;
                Sfx.Play("prisma", 1f + 0.12f * prisms);
                hud.SetPrisms(prisms, prismsTotal);
                block.Flash();
                block.RollTime = Block.BaseRollTime * (1f - 0.07f * Mathf.Min(prisms, 4));
                if (prisms == prismsTotal) hud.Help(Texts.T("prismas_listos"));
            }
        }

        /// <summary>Cracked tiles one roll away shake as a warning.</summary>
        void WarnCracks()
        {
            var b = block;
            var warned = new HashSet<Vector2Int>();
            foreach (var d in BlockMath.Dirs)
            {
                var s = BlockMath.Next(b.X, b.Z, b.O, d, b.Length);
                foreach (var c in BlockMath.Cells(s.x, s.z, s.o, b.Length))
                {
                    var t = TileAt(c);
                    if (t == null || !warned.Add(c)) continue;
                    if (!t.Broken && t.IsIce && t.Remaining == 1) t.Tremble();
                }
            }
        }

        /// <summary>EDGE first: a brittle tile starts to give way and a pusher sends the cube on. Then the usual checks.</summary>
        IEnumerator SettleRoutine(Vector2Int where)
        {
            if (level.IsEdge && TileAt(where) is Tile t)
            {
                if (t.Type == 'Q' && !FastMode) StartCoroutine(BrittleTimer(where, attempt));
                if (t.Type == 'J' && level.Pushers.TryGetValue(where, out var push))
                {
                    t.PressSwitch();
                    Sfx.Play("golpe", 1.4f);
                    cam.Shake(0.02f);
                    yield return MoveBlock(push, true);
                    yield break;
                }
            }
            Settle(where);
        }

        const float BrittleTime = 0.55f;

        /// <summary>Standing still on a brittle tile: it gives way after a moment (the tests have no hurry).</summary>
        IEnumerator BrittleTimer(Vector2Int c, int att)
        {
            var t = tiles[c];
            t.Tremble();
            yield return new WaitForSeconds(BrittleTime);
            if (attempt != att || state != PlayState.Playing || t.Broken) yield break;
            if (new Vector2Int(block.X, block.Z) != c || block.Moving || busy) yield break;
            t.Hits = t.Capacity;
            t.Leave();
            Sfx.Play("rotura", 1f);
            state = PlayState.Fallen;
            busy = true;
            yield return FallAndRestart(block, null, Vector3.zero);
        }

        /// <summary>At rest: did it win, is it missing prisms, wrong size, or does it split?</summary>
        void Settle(Vector2Int where)
        {
            var b = block;
            if (b.O == Orientation.S && where == goal && MeltedAll())
            {
                if (prisms < prismsTotal && !level.IsEdge)
                {
                    hud.Help(Texts.Format("faltan_prismas", prismsTotal - prisms));
                    NoEntry();
                }
                else if (FitsGoal()) Win();
                else
                {
                    hud.Help(Texts.T("no_cabe"));
                    NoEntry();
                }
            }
            else if (b.O == Orientation.S && b.Length == 2 && level.Split.ContainsKey(where)) SplitBlock(where);
            else if (!level.MeltAll) WarnCracks();
        }

        void NoEntry()
        {
            Sfx.Play("golpe", 0.5f);
            cam.Shake(0.03f);
        }

        // =====================================================================================
        // SPLIT BLOCK (partido.gd)
        // =====================================================================================

        void SplitBlock(Vector2Int t)
        {
            split = true;
            block.gameObject.SetActive(false);
            var to = level.Split[t];
            for (int i = 0; i < 2; i++)
            {
                cubes[i].Floor = TileAt(to[i])?.Height ?? 0;
                cubes[i].Paint("");
                cubes[i].Place(to[i].x, to[i].y, Orientation.S);
                if (!FastMode) cubes[i].StartCoroutine(cubes[i].Appear(0.05f, 2f));
            }
            active = 0;
            MarkActiveCube();
            Sfx.Play("volteo", 1.6f);
            hud.Help(Texts.T("espacio_cubo"));
        }

        void MarkActiveCube()
        {
            for (int i = 0; i < 2; i++) cubes[i].Paint(i == active ? "amarillo" : "");
        }

        IEnumerator MoveCube(Vector2Int dir)
        {
            var cube = cubes[active];
            var other = cubes[1 - active];
            var from = new Vector2Int(cube.X, cube.Z);
            var to = from + dir;
            if (to == new Vector2Int(other.X, other.Z)) yield break;
            if (TileAt(to) is { Type: 'P' }) { cam.Shake(0.02f); Sfx.Play("golpe", 0.6f); yield return cube.Bump(dir); yield break; }
            bool falls = !IsSolid(to);
            Count();
            Sfx.Play("volteo", Random.Range(1.2f, 1.4f));
            if (falls)
            {
                state = PlayState.Fallen;
                Release(new List<Vector2Int> { from });
                Vector3 d = BlockMath.WorldDir(dir);
                yield return FallAndRestart(cube, BlockMath.World(from, cube.Floor) + d * 0.5f, Vector3.Cross(Vector3.up, d));
                yield break;
            }
            yield return cube.Roll(dir, (to.x, to.y, Orientation.S), tiles[to].Height);
            Release(new List<Vector2Int> { from });
            var t = tiles[to];
            t.Land();
            cam.Shake(0.015f);
            Sfx.Play(t.IsIce && t.Remaining <= 1 ? "grieta" : "golpe", Random.Range(1.2f, 1.35f));
            var stepped = new List<Vector2Int> { to };
            CollectPrisms(stepped);
            PressSwitches(stepped, false);
            // A BRIDGE MAY HAVE CLOSED UNDER EITHER CUBE
            foreach (var c in cubes)
            {
                if (IsSolid(new Vector2Int(c.X, c.Z))) continue;
                state = PlayState.Fallen;
                yield return FallAndRestart(c, null, Vector3.zero);
                yield break;
            }
            var gap = to - new Vector2Int(other.X, other.Z);
            if (Mathf.Abs(gap.x) + Mathf.Abs(gap.y) == 1) Join();
        }

        /// <summary>Side by side again: they become one lying block.</summary>
        void Join()
        {
            var a = new Vector2Int(cubes[0].X, cubes[0].Z);
            var c = new Vector2Int(cubes[1].X, cubes[1].Z);
            foreach (var cube in cubes) cube.gameObject.SetActive(false);
            split = false;
            hud.Help("");
            block.Length = 2;
            block.Paint("");
            block.Floor = cubes[0].Floor;
            block.Place(Mathf.Min(a.x, c.x), Mathf.Min(a.y, c.y), a.y == c.y ? Orientation.X : Orientation.Z);
            block.Squash();
            Sfx.Play("golpe", 0.8f);
            Sfx.Play("interruptor", 0.8f);
            cam.Shake(0.04f);
            WarnCracks();
        }

        // =====================================================================================
        // MOVING PLATFORMS AND DARK CUBES (plataformas.gd, destrezas.gd)
        // =====================================================================================

        IEnumerator TickRoutine()
        {
            yield return Tick();
            tickRoutine = null;
        }

        /// <summary>
        /// One step: every platform moves one cell along its route (there and back) and carries the cube if it is on it;
        /// every dark cube rolls on if its next cell is free and firm. Same rules (and order) as the Godot game and its solver.
        /// </summary>
        public IEnumerator Tick()
        {
            if (state != PlayState.Playing || !HasTicks) yield break;
            if (!replaying) history.Add(".");
            tick++;
            var b = block;
            var on = new Vector2Int(b.X, b.Z);
            Mover carry = null;
            var carryTo = on;
            var arrive = new HashSet<Vector2Int>();
            var leave = new HashSet<Vector2Int>();
            var travels = new List<(Mover m, Vector2Int from, Vector2Int to)>();
            foreach (var m in movers)
            {
                int n = m.Route.Count;
                var from = m.Route[RouteIndex(n, tick - 1)];
                var to = m.Route[RouteIndex(n, tick)];
                if (from == to) continue;
                travels.Add((m, from, to));
                arrive.Add(to);
                leave.Add(from);
                if (!split && b.Length == 1 && from == on && !b.Moving) { carry = m; carryTo = to; }
            }

            // THE DARK CUBES DECIDE WITH THE PLATFORMS ALREADY IN THEIR NEW CELLS AND THE CUBE WHERE IT IS TAKEN
            var me = carry != null ? carryTo : on;
            var taken = darks.Select(d => d.Cell).ToList();
            var rolled = new List<(Dark d, Vector2Int from)>();
            for (int i = 0; i < darks.Count; i++)
            {
                var d = darks[i];
                if (d.Route.Count < 2) continue;
                var nx = d.Route[RouteIndex(d.Route.Count, d.Steps + 1)];
                bool firm = arrive.Contains(nx) || (IsSolid(nx) && !leave.Contains(nx));
                if (nx == me || taken.Contains(nx) || !firm) continue;
                d.Steps++;
                taken[i] = nx;
                rolled.Add((d, d.Cell));
                d.Cell = nx;
            }

            // THE PLATFORMS TAKE THEIR NEW CELLS
            foreach (var (m, from, to) in travels)
            {
                if (tiles.TryGetValue(from, out var here) && here == m.Tile) tiles.Remove(from);
                m.Tile.Cell = to;
                tiles[to] = m.Tile;
            }

            if (carry != null) busy = true;
            if (!FastMode)
            {
                foreach (var (m, _, to) in travels) m.Tile.StartCoroutine(m.Tile.Travel(to, PlatformTravel));
                foreach (var (d, from) in rolled)
                    Effects.Trail(board, d.Body.transform.localPosition, Block.DarkRed);
                foreach (var (d, from) in rolled)
                    d.Body.StartCoroutine(d.Body.Roll(d.Cell - from, (d.Cell.x, d.Cell.y, Orientation.S), TileAt(d.Cell)?.Height ?? d.Body.Floor));
                if (carry != null) b.StartCoroutine(b.MoveTo(carryTo, b.Floor, PlatformTravel));
                if (travels.Count > 0 || rolled.Count > 0) yield return new WaitForSeconds(PlatformTravel);
            }
            if (state != PlayState.Playing) yield break;
            foreach (var (m, _, to) in travels)
            {
                var p = m.Tile.transform.localPosition;
                var w = BlockMath.World(to);
                m.Tile.transform.localPosition = new Vector3(w.x, p.y, w.z);
            }
            foreach (var (d, _) in rolled)
            {
                d.Body.StopAllCoroutines();
                d.Body.Floor = TileAt(d.Cell)?.Height ?? d.Body.Floor;
                d.Body.Place(d.Cell.x, d.Cell.y, Orientation.S);
            }
            if (carry != null)
            {
                b.Place(carryTo.x, carryTo.y, Orientation.S);
                busy = false;
            }
            if (rolled.Count > 0) Sfx.Play("golpe", 0.5f);
            AimDarks();
            // THE SWITCHES THEY ROLL ONTO WORK (WITHOUT WEIGHT: NOT THE CROSS ONES)
            foreach (var (d, _) in rolled)
                if (TileAt(d.Cell) is { Type: 'O' }) PressSwitches(new List<Vector2Int> { d.Cell }, false);

            // A BRIDGE MAY HAVE CLOSED UNDER THE CUBE
            var at = new Vector2Int(b.X, b.Z);
            if (!split && state == PlayState.Playing && !b.Moving && !IsSolid(at))
            {
                state = PlayState.Fallen;
                busy = true;
                yield return FallAndRestart(b, null, Vector3.zero);
            }
        }

        // =====================================================================================
        // MAGNETS (imanes.gd): THE CUBE STICKS TO ANY SIDE OF A MAGNET BLOCK INSTEAD OF FALLING
        // =====================================================================================

        struct Step
        {
            public string Kind;      // rueda, baja, sube, trepa, desciende, repta, esquina, topa, cae
            public Vector2Int Cell;
            public int H;
            public Vector2Int Wall;
            public Vector2Int Heading;
        }

        static Step S(string kind, Vector2Int cell, int h, Vector2Int wall, Vector2Int heading) =>
            new() { Kind = kind, Cell = cell, H = h, Wall = wall, Heading = heading };

        int HeightOf(Vector2Int c) => tiles[c].Height;

        /// <summary>The height of the magnet at c, or -1 if there is no magnet there.</summary>
        int MagnetAt(Vector2Int c) => tiles.TryGetValue(c, out var t) && t.Type == 'U' ? t.Height : -1;

        /// <summary>The highest magnet face it can stick to at v without going up: (height, towards the wall), or null.</summary>
        (int h, Vector2Int e)? Hook(Vector2Int v, int h, Vector2Int preferred)
        {
            (int h, Vector2Int e)? best = null;
            foreach (var e in BlockMath.Dirs)
            {
                int a = MagnetAt(v + e);
                if (a < 0) continue;
                int stays = Mathf.Min(h, a - 1);
                if (stays < 0) continue;
                if (best == null || stays > best.Value.h || (stays == best.Value.h && e == preferred)) best = (stays, e);
            }
            return best;
        }

        /// <summary>What happens if the cube at c (height h, stuck to the current wall, coming along ru) goes towards d.</summary>
        Step MagnetStep(Vector2Int c, int h, Vector2Int d, Vector2Int ru)
        {
            var z = Vector2Int.zero;
            var v = c + d;
            if (wall == z)
            {
                if (IsSolid(v))
                {
                    if (tiles[v].Type == 'P') return S("topa", c, h, z, z);
                    if (HeightOf(v) > h + 1) return MagnetAt(v) >= 0 ? S("trepa", c, h + 1, d, Vertical) : S("topa", c, h, z, z);
                    return S("rueda", v, HeightOf(v), z, z);
                }
                var at = Hook(v, h, -d);
                if (at != null && at.Value.h == h) return S("rueda", v, h, at.Value.e, d != at.Value.e ? d : z);
                if (MagnetAt(c) >= 0 && h >= 1) return S("baja", v, h - 1, -d, Vertical);
                if (at != null) return S("rueda", v, at.Value.h, at.Value.e, Vertical);
                return S("cae", v, h, z, z);
            }
            // STUCK TO THE WALL
            if (d == wall)
            {
                int a = HeightOf(c + wall);
                return a == h + 1 ? S("sube", c + wall, a, z, z) : S("trepa", c, h + 1, wall, Vertical);
            }
            if (d == -wall)
            {
                // OUTWARDS THE MAGNET DOES NOT LET GO. WITH FLOOR NEXT TO IT AT ITS HEIGHT IT ROLLS OFF ONTO IT; IF IT WAS
                // CLIMBING OR GOING DOWN IT GOES ONE STEP DOWN; OTHERWISE IT STAYS
                if (IsSolid(v) && tiles[v].Type != 'P' && HeightOf(v) == h) return S("rueda", v, h, z, z);
                if (ru == Vertical)
                {
                    if (IsSolid(c) && HeightOf(c) == h - 1) return S("desciende", c, h - 1, z, z);
                    if (h - 1 < 0 || (IsSolid(c) && HeightOf(c) > h - 1)) return S("topa", c, h, wall, ru);
                    return S("desciende", c, h - 1, wall, Vertical);
                }
                return S("topa", c, h, wall, ru);
            }
            if (IsSolid(v))
            {
                if (tiles[v].Type == 'P') return S("topa", c, h, wall, ru);
                if (HeightOf(v) > h + 1) return MagnetAt(v) >= 0 ? S("trepa", c, h + 1, d, Vertical) : S("topa", c, h, wall, ru);
                return S("rueda", v, HeightOf(v), z, z);
            }
            if (MagnetAt(v + wall) >= h + 1) return S("repta", v, h, wall, d);
            var at2 = Hook(v, h, wall);
            if (at2 != null && at2.Value.h == h) return S("repta", v, h, at2.Value.e, d);
            var corner = c + wall + d;
            if (!IsSolid(v + wall) && !IsSolid(corner) && MagnetAt(c + wall) >= 0) return S("esquina", corner, h, -d, wall);
            if (at2 != null) return S("rueda", v, at2.Value.h, at2.Value.e, Vertical);
            // SIDEWAYS WITH NO WALL OR CORNER TO GO TO: THE MAGNET KEEPS IT
            return S("topa", c, h, wall, ru);
        }

        IEnumerator MagnetMove(Vector2Int d)
        {
            var b = block;
            var c = new Vector2Int(b.X, b.Z);
            int h = Mathf.RoundToInt(b.Floor);
            var r = MagnetStep(c, h, d, heading);
            if (r.Kind == "topa") { yield return Bump(d); yield break; }
            Count();
            var was = wall;
            heading = r.Heading;
            if (r.Kind == "cae")
            {
                wall = Vector2Int.zero;
                state = PlayState.Fallen;
                Release(b.Cells);
                Sfx.Play("volteo", Random.Range(0.9f, 1.1f));
                Vector3 dd = BlockMath.WorldDir(r.Cell - c);
                Vector3? pivot = was == Vector2Int.zero ? BlockMath.World(c, b.Floor) + dd * 0.5f : null;
                yield return FallAndRestart(b, pivot, Vector3.Cross(Vector3.up, dd));
                yield break;
            }
            Sfx.Play("volteo", Random.Range(0.95f, 1.1f));
            var old = b.Cells;
            if (r.Kind == "rueda") yield return b.Roll(r.Cell - c, (r.Cell.x, r.Cell.y, Orientation.S), r.H);
            else yield return b.MoveTo(r.Cell, r.H, b.RollTime * (r.Kind == "esquina" || r.Kind == "baja" || r.Kind == "sube" ? 1.7f : 1.2f));
            Release(old);
            wall = r.Wall;
            if (wall != Vector2Int.zero)
            {
                Sfx.Play("interruptor", Random.Range(1.3f, 1.45f));
                cam.Shake(0.012f);
                yield break;
            }
            // STANDING ON A FLOOR AGAIN: THE USUAL LANDING
            tiles[r.Cell].Land();
            b.Squash();
            cam.Shake(0.02f);
            Sfx.Play("golpe", Random.Range(0.95f, 1.1f));
            CollectPrisms(new List<Vector2Int> { r.Cell });
            CountIce();
        }

        // =====================================================================================
        // FALLS (caidas.gd)
        // =====================================================================================

        /// <summary>The block landed with some cells over water: it tips over the edge of the part still on the ice, or drops straight.</summary>
        IEnumerator FallFrom(List<Vector2Int> cells)
        {
            var b = block;
            var held = cells.Select(IsSolid).ToList();
            Vector3? pivot = null;
            Vector3 axis = Vector3.zero;
            if (cells.Count > 1 && held.Any(h => h))
            {
                // THE UNSUPPORTED END PULLS IT DOWN: IT TURNS OVER THE LAST SUPPORTED EDGE
                bool lastOut = !held[held.Count - 1];
                int edge = lastOut ? held.LastIndexOf(true) : held.IndexOf(true);
                var along = cells[1] - cells[0];
                var towards = lastOut ? along : -along;
                Vector3 d = BlockMath.WorldDir(towards);
                pivot = BlockMath.World(cells[edge], b.Floor) + d * 0.5f;
                axis = Vector3.Cross(Vector3.up, d);
            }
            yield return FallAndRestart(b, pivot, axis);
        }

        IEnumerator FallAndRestart(Block who, Vector3? pivot, Vector3 axis)
        {
            yield return who.Fall(pivot, axis, WaterY, () =>
            {
                var at = new Vector3(who.transform.position.x, WaterY + 0.05f, who.transform.position.z);
                if (Ambience.IsLava(pack)) Effects.LavaSplash(null, at); else Effects.Splash(null, at);
                Sfx.Play("salpicadura", Random.Range(0.9f, 1.1f));
                cam.Shake(0.05f);
            });
            fallsHere++;
            if (match != null) { match.YouFell(); microClean = false; }
            if (!level.IsEdge) hud.Defeat(Texts.T("te_caiste"));   // IN THE EDGE PACKS IT JUST STARTS AGAIN
            // THE BANNER IS READ AND PLAY COMES BACK AT ONCE: NO FADE TO BLACK BETWEEN ATTEMPTS
            // FROM THE FALL TO PLAYING AGAIN IN ABOUT A SECOND: THE SPLASH SAYS WHAT HAPPENED, THE BANNER IS A GLANCE
            if (!FastMode) yield return new WaitForSeconds(level.IsEdge ? 0.05f : 0.3f);
            busy = false;
            if (match != null && match.You.Out) yield break;   // AVALANCHE: THE LAST LAYER WENT WITH IT, THE MATCH IS OVER
            if (state == PlayState.Fallen && !FastMode) { rescue = WithoutLastMove(history); StartCoroutine(LoadLevel(true)); }
        }

        // =====================================================================================
        // END
        // =====================================================================================

        void Win()
        {
            if (match != null) { AvalancheWin(); return; }
            state = PlayState.Won;
            block.StartCoroutine(block.SinkIntoGoal());
            tiles[goal].Celebrate();
            cam.LeanTo(BlockMath.World(goal), 0.45f);
            Sfx.Play("estrella", 1.5f);
            int stars = moves <= level.Par ? 3 : moves <= level.Par * 1.5f ? 2 : 1;
            if (level.IsEdge && prisms < prismsTotal) stars = Mathf.Min(stars, prisms * 2 >= prismsTotal ? 2 : 1);
            Progress.Mark before = null;
            bool record = false;
            if (pack == "editor")
            {
                // TESTING ONE'S OWN LEVEL: IT IS NOTED THAT ITS AUTHOR BEAT IT AND IN HOW MANY MOVES
                if (MyLevels.Won == 0 || moves < MyLevels.Won) MyLevels.Won = moves;
                stars = 3;
            }
            else
            {
                before = Progress.GetMark(pack, level);
                Progress.SaveStars(pack, level, stars);
                Progress.SaveOrbs(pack, level, prisms);
                record = Progress.SaveMark(pack, level, moves, clock);
            }
            hud.ShowWin(stars, moves, level.Par, clock, record, before, fallsHere, level.Waits);
        }

        // =====================================================================================
        // AUTOMATIC TEST: PLAYS A SAVED SOLUTION ("D", "A", "W", "S"; "1D" MOVES CUBE 1; "." WAITS) AND SAYS IF IT WON
        // =====================================================================================

        public IEnumerator PlaySolution(string p, int i, IList<string> solution, System.Action<bool, string> done)
        {
            menu.Close();
            pack = p;
            index = i;
            yield return LoadLevel();
            while (loading || block.Appearing) yield return null;
            yield return PlayMoves(solution, done);
        }

        /// <summary>Plays moves on the level as it is now ("D", "A", "W", "S"; "1D" moves cube 1; "." waits).</summary>
        public IEnumerator PlayMoves(IList<string> solution, System.Action<bool, string> done = null)
        {
            int step = 0;
            int startAttempt = attempt;
            foreach (var m in solution)
            {
                step++;
                while (busy) yield return null;
                // A FALL RESTARTS THE LEVEL: THE REST OF THE MOVES BELONG TO THE ATTEMPT THAT ENDED
                if (state != PlayState.Playing || attempt != startAttempt) break;
                if (m == ".") { yield return Tick(); continue; }
                var key = m.Length == 2 ? m[1] : m[0];
                if (m.Length == 2 && split)
                {
                    // THE SOLVER NUMBERS THE CUBES FROM LEFT TO RIGHT (THEN TOP TO BOTTOM)
                    bool firstIsLeft = cubes[0].X < cubes[1].X || (cubes[0].X == cubes[1].X && cubes[0].Z <= cubes[1].Z);
                    int n = m[0] - '1';
                    active = firstIsLeft ? n : 1 - n;
                }
                var dir = key switch { 'D' => new Vector2Int(1, 0), 'A' => new Vector2Int(-1, 0), 'W' => new Vector2Int(0, -1), _ => new Vector2Int(0, 1) };
                // RUNS THE MOVE RIGHT HERE (THE TEST DRIVES THESE COROUTINES WITHOUT WAITING FOR FRAMES)
                yield return MoveRoutine(dir);
            }
            while (busy) yield return null;
            done?.Invoke(state == PlayState.Won, $"state={state} step={step}/{solution.Count} moves={moves} block=({block.X},{block.Z},{block.O},len {block.Length})");
        }

        // =====================================================================================
        // UNDO AND RESTART
        // =====================================================================================

        /// <summary>Starts the level again at once. What was played is kept, so an undo right after brings it back.</summary>
        void Restart()
        {
            if (loading || state == PlayState.Menu) return;
            if (match != null) { if (match.You.Out || state == PlayState.Won) return; match.YouBrokeCombo(); microClean = false; }
            if (history.Count > 0) { rescue = new List<string>(history); rescue.Add("#"); }
            StartCoroutine(LoadLevel(true));
        }

        static List<string> WithoutLastMove(List<string> steps)
        {
            var h = new List<string>(steps);
            while (h.Count > 0 && h[^1] == ".") h.RemoveAt(h.Count - 1);
            if (h.Count > 0) h.RemoveAt(h.Count - 1);
            return h;
        }

        /// <summary>
        /// Takes back the last move: the board is rebuilt in the same frame and every earlier step is replayed with no
        /// animation or sound, so every tile, switch, platform and cube is exactly as it was. After a fall or a restart it
        /// brings back the attempt as it was just before.
        /// </summary>
        void UndoMove()
        {
            if (loading || hud.Paused || state == PlayState.Menu || state == PlayState.Won || busy) return;
            if (match != null) { if (match.You.Out) return; match.YouBrokeCombo(); microClean = false; }
            List<string> target;
            if (history.Count > 0 && state == PlayState.Playing) target = WithoutLastMove(history);
            else if (rescue.Count > 0)
            {
                target = new List<string>(rescue);
                if (target.Count > 0 && target[^1] == "#") target.RemoveAt(target.Count - 1);   // A RESTART: ALL OF IT BACK
            }
            else return;
            rescue.Clear();
            float keepClock = clock;
            if (moveRoutine != null) { StopCoroutine(moveRoutine); moveRoutine = null; }
            if (tickRoutine != null) { StopCoroutine(tickRoutine); tickRoutine = null; }
            bool wasFast = FastMode;
            FastMode = true;
            Sfx.Mute = true;
            replaying = true;
            try
            {
                state = PlayState.Leaving;
                Drive(LoadLevel(true));
                foreach (var m in target)
                {
                    if (state != PlayState.Playing) { Debug.Log($"UNDO stopped at {history.Count}/{target.Count}: {state} busy={busy}"); break; }
                    history.Add(m);
                    if (m == ".") { Drive(Tick()); continue; }
                    if (m.Length == 2 && split) active = m[0] - '0';
                    char k = m[^1];
                    var dir = k switch { 'D' => new Vector2Int(1, 0), 'A' => new Vector2Int(-1, 0), 'W' => new Vector2Int(0, -1), _ => new Vector2Int(0, 1) };
                    Drive(MoveRoutine(dir));
                }
            }
            finally
            {
                replaying = false;
                Sfx.Mute = false;
                FastMode = wasFast;
            }
            clock = keepClock;
            tickClock = 0f;
            hud.Defeat("");
            hud.StartCoroutine(hud.FadeIn(0.01f));
            if (split) MarkActiveCube();
            block.Flash();
            Sfx.Play("volteo", 0.7f, 0.6f);
        }

        /// <summary>Runs a coroutine (and the ones it yields) to the end right now, without waiting for frames.</summary>
        static void Drive(IEnumerator root)
        {
            var stack = new Stack<IEnumerator>();
            stack.Push(root);
            int guard = 0;
            while (stack.Count > 0)
            {
                if (++guard > 2_000_000) throw new System.Exception("Drive: a coroutine never ends");
                var top = stack.Peek();
                if (!top.MoveNext()) { stack.Pop(); continue; }
                if (top.Current is IEnumerator inner) stack.Push(inner);
            }
        }

        void NextLevel()
        {
            index++;
            if (index >= LevelDB.Load(pack).Count)
            {
                index = 0;
                StartCoroutine(LeaveToMenu());
                return;
            }
            StartCoroutine(LoadLevel());
        }
    }
}
