using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

namespace ThinIce
{
    /// <summary>
    /// One board tile (ported 1:1 from casilla.gd, rules and looks). Letters:
    /// N snow, I start, M goal hole, H ice (2 landings), G cracked ice (1), P wall, O soft switch, X heavy switch,
    /// B bridge (starts closed), A bridge (starts open), F fragile, T splitter, R slippery, W portal, C paint, K colour door,
    /// D ember (shrinks), E frost (grows), Y prism, U magnet, Q brittle, J pusher.
    /// The visual part lives under G, a node placed like Godot's Casilla (plate centre 0.15 below the top), so every
    /// position from casilla.gd is used as it is (only Z is mirrored: Unity rows go to -Z).
    /// </summary>
    public class Tile : MonoBehaviour
    {
        public char Type = 'N';
        public Vector2Int Cell;
        public int Height;
        public int Hits;
        public bool Broken;
        public bool Open = true;          // bridges only
        public string PaintName;          // paint (C) and door (K)
        public bool DoorOpen;
        public bool HasPrism;
        public bool IsMover;

        public const float Thickness = 0.3f;
        static readonly Vector3 TAM = new(0.96f, 0.3f, 0.96f);

        Transform g;                      // GODOT'S CASILLA NODE
        Transform malla;                  // GODOT'S Malla
        MeshRenderer mallaR;
        Transform adorno;                 // THE DRAWING ON TOP (SWITCH, SPLITTER, PUSHER...)
        Material adornoMat;
        Transform ghost;                  // CLOSED BRIDGE: THE GLASS BLOCK WITH LIGHT EDGES
        Transform door;
        Transform prism;
        Material prismMat, haloMat;
        Material filo;                    // THE GOAL RIM
        float y0;                         // GODOT _y: THE NORMAL HEIGHT OF THE TILE
        System.Func<float, Material> matFor;   // THE PLATE MATERIAL FOR A GIVEN HEIGHT (GODOT DUPLICATES WITH alto)
        Coroutine dip, press, doorMove, openAnim;
        readonly List<(Material m, Color c, float lo, float hi, float half)> pulses = new();
        float prismClock;
        bool prismFloating;
        bool won;

        public int Capacity => Type switch { 'H' => 2, 'G' or 'Q' => 1, _ => 999 };
        public int Remaining => Capacity - Hits;
        public bool IsIce => Type == 'H' || Type == 'G';
        /// <summary>The block can rest here: not broken and, if it is a bridge, open.</summary>
        public bool Supports => !Broken && Open;
        public float Top => Height;

        static bool Fast => GameController.FastMode;

        // GODOT LOCAL POSITION -> UNITY LOCAL POSITION (MIRRORED Z)
        static Vector3 V(float x, float y, float z) => new(x, y, -z);
        static Quaternion Yaw(float godotRadians) => Quaternion.Euler(0, -godotRadians * Mathf.Rad2Deg, 0);

        public void Configure(char type, Vector2Int cell, int height)
        {
            Type = type;
            Cell = cell;
            transform.localPosition = BlockMath.World(cell);
            g = new GameObject("G").transform;
            g.SetParent(transform, false);
            g.localPosition = new Vector3(0, -0.15f, 0);
            y0 = 0f;
            malla = Visuals.Part(Bevel.Box(TAM, 0.045f), g, Vector3.zero, Visuals.Nieve(), "Malla").transform;
            mallaR = malla.GetComponent<MeshRenderer>();
            matFor = a => Visuals.Nieve(a);

            if (type == 'B' || type == 'A') { MakeBridge(); Open = type == 'A'; }
            else if (type == 'O' || type == 'X' || type == 'T') MakeAdorno();

            switch (type)
            {
                case 'F':
                    SetPlate(_ => Visuals.Std("fragil", new Color(0.98f, 0.58f, 0.32f), 0.7f, new Color(1f, 0.5f, 0.2f), 0.25f));
                    break;
                case 'M': MakeGoal(); break;
                case 'H': case 'G': SetPlate(a => Visuals.Hielo(a, false)); break;
                case 'B': case 'A': case 'O': case 'X': case 'T': break;
                case 'D': case 'E': MakeEmberOrFrost(); break;
                case 'R': MakeSlippery(); break;
                case 'W': MakePortal(); break;
                case 'Y': MakePrism(); break;
                case 'U': SetPlate(a => Visuals.Iman(a)); break;
                case 'Q': SetPlate(a => Visuals.Tinte("Q", new Color(1f, 0.62f, 0.45f), new Color(0.95f, 0.45f, 0.32f), new Color(0.6f, 0.2f, 0.18f), a)); break;
                case 'J': MakePusher(); break;
                case 'P':
                    malla.GetComponent<MeshFilter>().sharedMesh = Bevel.Box(new Vector3(0.96f, 1.6f, 0.96f), 0.06f);
                    malla.localPosition = new Vector3(0, 0.65f, 0);
                    SetPlate(_ => Visuals.Pared());
                    break;
            }
            Elevate(height);
            Refresh();
        }

        void SetPlate(System.Func<float, Material> f)
        {
            matFor = f;
            mallaR.sharedMaterial = f(TAM.y);
        }

        Transform Piece(Mesh mesh, Material mat, Vector3 godotPos, float godotYaw, Transform parent = null)
        {
            var t = Visuals.Part(mesh, parent ?? adorno, V(godotPos.x, godotPos.y, godotPos.z), mat, "Piece").transform;
            t.localRotation = Yaw(godotYaw);
            return t;
        }

        Transform NewAdorno(float y)
        {
            adorno = new GameObject("Adorno").transform;
            adorno.SetParent(g, false);
            adorno.localPosition = new Vector3(0, y, 0);
            return adorno;
        }

        /// <summary>A material of its own that pulses its emission between lo and hi (Godot looped sine tweens).</summary>
        Material Pulsing(Color albedo, Color emission, float start, float hi, float lo, float half, float roughness = 1f, float metallic = 0f)
        {
            var m = Visuals.Std(null, albedo, roughness, emission, start, metallic);
            pulses.Add((m, emission, lo, hi, half));
            return m;
        }

        // ---------- HEIGHTS (CUMBRES) ----------

        /// <summary>The plate becomes a column «h» taller and everything on top rises with it (Godot elevar).</summary>
        void Elevate(int h)
        {
            Height = h;
            if (h <= 0) return;
            float alto = TAM.y + h;
            Transform baseCol = null;
            if (Type == 'P')
            {
                malla.GetComponent<MeshFilter>().sharedMesh = Bevel.Box(new Vector3(0.96f, 1.6f + h, 0.96f), 0.06f);
                malla.localPosition = new Vector3(0, 0.65f + h / 2f, 0);
            }
            else if (Type != 'M')
            {
                malla.GetComponent<MeshFilter>().sharedMesh = Bevel.Box(new Vector3(TAM.x, alto, TAM.z), 0.045f);
                malla.localPosition = new Vector3(0, alto / 2f - TAM.y / 2f, 0);
                mallaR.sharedMaterial = matFor(alto);
            }
            else
            {
                // THE HIGH GOAL: A SNOW COLUMN UNDER THE FRAME
                baseCol = Visuals.Part(Bevel.Box(new Vector3(TAM.x, h, TAM.z), 0.045f), g, new Vector3(0, h / 2f - TAM.y / 2f, 0), Visuals.Nieve(h), "Base").transform;
            }
            foreach (Transform child in g)
                if (child != malla && child != prism && child != baseCol) child.localPosition += Vector3.up * h;
            foreach (Transform child in malla) child.localPosition += Vector3.up * (h / 2f);
        }

        // ---------- GOAL ----------

        /// <summary>The goal is a hole in the ice: a snow frame, black water inside, a rim of light in the aurora colour that pulses and motes that rise.</summary>
        void MakeGoal()
        {
            mallaR.enabled = false;
            const float hueco = 0.62f;
            float lado = (TAM.x - hueco) / 2f;
            for (int i = 0; i < 4; i++)
            {
                bool horizontal = i < 2;
                float largo = horizontal ? TAM.x : hueco;
                var size = horizontal ? new Vector3(largo, TAM.y, lado) : new Vector3(lado, TAM.y, largo);
                float corrido = (hueco + lado) / 2f * (i % 2 == 0 ? 1f : -1f);
                Visuals.Part(Bevel.Box(size, 0.03f), g, horizontal ? V(0, 0, corrido) : V(corrido, 0, 0), Visuals.Nieve(), "Bar");
            }
            var fondo = Visuals.Part(MeshKit.Plane(new Vector2(hueco, hueco)), g, new Vector3(0, 0.05f, 0), Visuals.Std("meta_negro", new Color(0f, 0.02f, 0.04f), 0.05f, null, 1f, 0f), "Water");
            fondo.GetComponent<MeshRenderer>().shadowCastingMode = ShadowCastingMode.Off;
            var a = Ambience.Aurora(Ambience.Pack);
            var rim = Color.Lerp(a.low, Color.white, 0.25f);
            filo = Pulsing(Color.black, rim, 2.6f, 3.2f, 1.4f, 0.8f);
            for (int i = 0; i < 4; i++)
            {
                var size = i < 2 ? new Vector3(hueco + 0.04f, 0.03f, 0.04f) : new Vector3(0.04f, 0.03f, hueco + 0.04f);
                float orilla = hueco / 2f * (i % 2 == 0 ? 1f : -1f);
                var p = i < 2 ? V(0, TAM.y / 2f - 0.01f, orilla) : V(orilla, TAM.y / 2f - 0.01f, 0);
                Visuals.Part(MeshKit.Box(size), g, p, filo, "Rim").GetComponent<MeshRenderer>().shadowCastingMode = ShadowCastingMode.Off;
            }
            // MOTES THAT RISE FROM THE WATER
            var motas = Particles.Create(g, new Vector3(0, 0.1f, 0), "Motes");
            motas.Amount = 14; motas.Lifetime = 1.8f;
            motas.EmissionShape = Particles.Shape.Box; motas.BoxExtents = new Vector3(hueco / 2f, 0.01f, hueco / 2f);
            motas.Direction = Vector3.up; motas.Spread = 6f; motas.Gravity = Vector3.zero;
            motas.VelocityMin = 0.25f; motas.VelocityMax = 0.5f; motas.ScaleMin = 0.5f; motas.ScaleMax = 1f;
            motas.Mesh = MeshKit.Sphere(0.012f, 0.024f, 6, 3);
            motas.Material = filo;
        }

        public void Celebrate()
        {
            won = true;
            if (filo != null) Visuals.SetEmission(filo, new Color(0.85f, 1f, 0.95f), 5f);
        }

        // ---------- SWITCHES, SPLITTER ----------

        void MakeAdorno()
        {
            mallaR.sharedMaterial = Visuals.Nieve();
            NewAdorno(0.17f);
            if (Type == 'O')
            {
                adornoEmission = new Color(0.25f, 0.6f, 1f);
                adornoMat = Visuals.Std(null, new Color(0.3f, 0.62f, 1f), 1f, adornoEmission, 0.55f);
                Piece(MeshKit.Cylinder(0.28f, 0.31f, 0.05f), adornoMat, Vector3.zero, 0f);
                var borde = Visuals.Std("aro_boton", new Color(0.9f, 0.96f, 1f), 1f, new Color(0.7f, 0.85f, 1f), 0.3f);
                Piece(MeshKit.Torus(0.29f, 0.34f), borde, new Vector3(0, 0.01f, 0), 0f);
            }
            else if (Type == 'X')
            {
                adornoEmission = new Color(1f, 0.45f, 0.15f);
                adornoMat = Visuals.Std(null, new Color(1f, 0.55f, 0.25f), 1f, adornoEmission, 0.55f);
                var barra = MeshKit.Box(new Vector3(0.66f, 0.05f, 0.16f));
                Piece(barra, adornoMat, Vector3.zero, Mathf.PI / 4);
                Piece(barra, adornoMat, Vector3.zero, -Mathf.PI / 4);
            }
            else
            {
                adornoEmission = new Color(0.55f, 0.35f, 0.95f);
                adornoMat = Visuals.Std(null, new Color(0.62f, 0.48f, 0.9f), 1f, adornoEmission, 0.55f);
                var cuadro = MeshKit.Box(new Vector3(0.26f, 0.05f, 0.26f));
                Piece(cuadro, adornoMat, new Vector3(-0.17f, 0, 0), 0f);
                Piece(cuadro, adornoMat, new Vector3(0.17f, 0, 0), 0f);
            }
        }

        /// <summary>The switch sinks a little and glows when pressed.</summary>
        public void PressSwitch()
        {
            if (adorno == null || adornoMat == null || Fast) return;
            if (press != null) StopCoroutine(press);
            press = StartCoroutine(PressRoutine());
        }

        IEnumerator PressRoutine()
        {
            float baseY = 0.17f + Height;
            for (float t = 0; t < 0.06f; t += Time.deltaTime)
            {
                SetAdornoY(Mathf.Lerp(baseY, baseY - 0.04f, t / 0.06f));
                SetEnergy(Mathf.Lerp(0.55f, 2f, t / 0.06f));
                yield return null;
            }
            for (float t = 0; t < 0.5f; t += Time.deltaTime)
            {
                if (t < 0.25f) SetAdornoY(Mathf.LerpUnclamped(baseY - 0.04f, baseY, Ease.OutBack(t / 0.25f)));
                else SetAdornoY(baseY);
                SetEnergy(Mathf.Lerp(2f, 0.55f, t / 0.5f));
                yield return null;
            }
            SetAdornoY(baseY);
            SetEnergy(0.55f);
            press = null;
        }

        Color adornoEmission;
        void SetEnergy(float energy) => Visuals.SetEmission(adornoMat, adornoEmission, energy);

        void SetAdornoY(float y)
        {
            var p = adorno.localPosition;
            adorno.localPosition = new Vector3(p.x, y, p.z);
        }

        // ---------- EDGE: PUSHER ----------

        void MakePusher()
        {
            SetPlate(a => Visuals.Tinte("J", new Color(1f, 0.92f, 0.6f), new Color(0.95f, 0.75f, 0.35f), new Color(0.6f, 0.4f, 0.15f), a));
            NewAdorno(0.17f);
            adornoEmission = new Color(1f, 0.65f, 0.1f);
            adornoMat = Visuals.Std(null, new Color(1f, 0.78f, 0.2f), 1f, adornoEmission, 0.55f);
            var barra = MeshKit.Box(new Vector3(0.34f, 0.05f, 0.09f));
            foreach (float dx in new[] { -0.12f, 0.12f })
            {
                Piece(barra, adornoMat, new Vector3(dx - 0.05f, 0, -0.1f), -Mathf.PI / 4);
                Piece(barra, adornoMat, new Vector3(dx - 0.05f, 0, 0.1f), Mathf.PI / 4);
            }
        }

        /// <summary>Pusher (J): the double arrow points where it sends the cube (Godot poner_empuje).</summary>
        public void SetPushArrow(Vector2Int dir)
        {
            if (adorno != null) adorno.localRotation = Yaw(-Mathf.Atan2(dir.y, dir.x));
        }

        // ---------- MOVING PLATFORMS ----------

        /// <summary>A plate with light edges: it is seen from afar that it is different.</summary>
        public void MakeMover()
        {
            IsMover = true;
            float alto = TAM.y + Height;
            var marco = Edges(new Vector3(TAM.x, alto, TAM.z) * 1.01f, new Color(0.45f, 0.95f, 1f), 0.024f);
            marco.SetParent(g, false);
            marco.localPosition = new Vector3(0, alto / 2f - TAM.y / 2f, 0);
        }

        /// <summary>Moving platform: slides to another cell (the controller already changed its logical cell).</summary>
        public IEnumerator Travel(Vector2Int to, float time)
        {
            var from = transform.localPosition;
            var target = BlockMath.World(to);
            for (float t = 0; t < time; t += Time.deltaTime)
            {
                var p = Vector3.Lerp(from, target, Ease.InOutSine(t / time));
                transform.localPosition = new Vector3(p.x, transform.localPosition.y, p.z);
                yield return null;
            }
            transform.localPosition = new Vector3(target.x, transform.localPosition.y, target.z);
        }

        /// <summary>Twelve strips of light on the edges of a box (ghost blocks and moving platforms).</summary>
        public static Transform Edges(Vector3 size, Color color, float thick = 0.025f)
        {
            var n = new GameObject("Edges").transform;
            var mat = Visuals.Unlit(color, 0, false, false, false, "edge_" + ColorUtility.ToHtmlStringRGB(color));
            var h = size / 2f;
            for (int axis = 0; axis < 3; axis++)
            foreach (float a in new[] { -1f, 1f })
            foreach (float b in new[] { -1f, 1f })
            {
                Vector3 s, p;
                if (axis == 0) { s = new Vector3(size.x, thick, thick); p = new Vector3(0, a * h.y, b * h.z); }
                else if (axis == 1) { s = new Vector3(thick, size.y, thick); p = new Vector3(a * h.x, 0, b * h.z); }
                else { s = new Vector3(thick, thick, size.z); p = new Vector3(a * h.x, b * h.y, 0); }
                Visuals.Part(MeshKit.Box(s), n, p, mat, "Edge", false);
            }
            return n;
        }

        // ---------- BRIDGE ----------

        void MakeBridge()
        {
            SetPlate(_ => Visuals.Std("puente", new Color(0.58f, 0.68f, 0.86f), 0.8f, new Color(0.58f, 0.68f, 0.86f), 0.2f));
            var oscuro = Visuals.Std("ranura", new Color(0.3f, 0.36f, 0.48f));
            foreach (float x in new[] { -0.16f, 0.16f })
                Visuals.Part(MeshKit.Box(new Vector3(0.03f, 0.02f, 0.9f)), malla, new Vector3(x, 0.16f, 0), oscuro, "Groove");
            ghost = new GameObject("Ghost").transform;
            ghost.SetParent(g, false);
            Visuals.Part(MeshKit.Box(TAM * 0.98f), ghost, Vector3.zero, Visuals.Unlit(new Color(0.55f, 0.8f, 1f, 0.1f), 0, false, true, true, "ghost_glass"), "Glass", false);
            Edges(TAM * 0.98f, new Color(1f, 0.85f, 0.35f), 0.022f).SetParent(ghost, false);
        }

        /// <summary>
        /// Opens or closes the bridge. Opening, the plank swings up from under the board like a drawbridge and lands with a
        /// puff; closing, it tips and drops away. delay staggers a row of planks so they arrive one after another.
        /// </summary>
        public void SetOpen(bool open, float delay = 0f, Vector3 hinge = default)
        {
            if (Open == open) return;
            Open = open;
            if (ghost == null || Fast) { Refresh(); return; }
            if (openAnim != null) StopCoroutine(openAnim);
            openAnim = StartCoroutine(OpenRoutine(open, delay, hinge));
        }

        IEnumerator OpenRoutine(bool open, float delay, Vector3 hinge)
        {
            // THE PLANK TURNS ON THE EDGE THAT FACES THE SWITCH SIDE
            Vector3 side = hinge == Vector3.zero ? Vector3.right : hinge.normalized;
            Vector3 axis = Vector3.Cross(Vector3.up, side);
            if (open)
            {
                ghost.gameObject.SetActive(true);
                malla.gameObject.SetActive(false);
                if (delay > 0f) yield return new WaitForSeconds(delay);
                ghost.gameObject.SetActive(false);
                malla.gameObject.SetActive(true);
                const float time = 0.32f;
                for (float t = 0; t < time; t += Time.deltaTime)
                {
                    float k = Ease.OutBack(t / time);
                    malla.localRotation = Quaternion.AngleAxis(-100f * (1f - k), axis);
                    malla.localPosition = new Vector3(0, -0.9f * (1f - Ease.OutCubic(t / time)), 0);
                    malla.localScale = Vector3.one;
                    yield return null;
                }
                malla.localRotation = Quaternion.identity;
                malla.localPosition = Vector3.zero;
                Effects.Dust(transform, new Vector3(0, 0.15f, 0));
            }
            else
            {
                if (delay > 0f) yield return new WaitForSeconds(delay);
                ghost.gameObject.SetActive(true);
                const float time = 0.35f;
                for (float t = 0; t < time; t += Time.deltaTime)
                {
                    float k = Ease.InQuad(t / time);
                    malla.localRotation = Quaternion.AngleAxis(110f * k, axis);
                    malla.localPosition = new Vector3(0, -1.6f * k, 0);
                    malla.localScale = Vector3.one * (1f - 0.4f * k);
                    yield return null;
                }
                malla.gameObject.SetActive(false);
                malla.localRotation = Quaternion.identity;
                malla.localPosition = Vector3.zero;
                malla.localScale = Vector3.one;
            }
            openAnim = null;
        }

        // ---------- IAN'S TESTS: EMBER, FROST, SLIPPERY, PORTAL, PAINT, DOOR ----------

        void MakeEmberOrFrost()
        {
            mallaR.sharedMaterial = Visuals.Nieve();
            NewAdorno(0.17f);
            var placa = MeshKit.Cylinder(0.36f, 0.4f, 0.04f);
            if (Type == 'D')
            {
                Piece(placa, Pulsing(new Color(1f, 0.42f, 0.2f), new Color(1f, 0.35f, 0.1f), 0.5f, 1.1f, 0.4f, 0.7f), Vector3.zero, 0f);
                var amarillo = Visuals.Std("llama", new Color(1f, 0.8f, 0.25f), 1f, new Color(1f, 0.7f, 0.2f), 0.9f);
                Piece(MeshKit.Cylinder(0f, 0.16f, 0.34f), amarillo, new Vector3(0, 0.18f, 0), 0f);
            }
            else
            {
                Piece(placa, Pulsing(new Color(0.45f, 0.75f, 1f), new Color(0.4f, 0.7f, 1f), 0.5f, 1.1f, 0.4f, 0.7f), Vector3.zero, 0f);
                var blanco = Visuals.Std("copo", Color.white, 1f, new Color(0.85f, 0.95f, 1f), 0.6f);
                var barra = MeshKit.Box(new Vector3(0.56f, 0.04f, 0.07f));
                foreach (float giro in new[] { 0f, Mathf.PI / 3f, -Mathf.PI / 3f })
                    Piece(barra, blanco, new Vector3(0, 0.03f, 0), giro);
            }
        }

        void MakeSlippery()
        {
            SetPlate(_ => Visuals.Std("resbaloso", new Color(0.82f, 0.95f, 1f), 0.05f, new Color(0.6f, 0.85f, 1f), 0.35f, 0.4f));
            NewAdorno(0.16f);
            var raya = Visuals.Std("raya", Color.white, 1f, Color.white, 0.3f);
            var barra = MeshKit.Box(new Vector3(0.5f, 0.02f, 0.05f));
            Piece(barra, raya, new Vector3(-0.1f, 0, -0.1f), Mathf.PI / 4);
            Piece(barra, raya, new Vector3(0.12f, 0, 0.12f), Mathf.PI / 4);
        }

        void MakePortal()
        {
            mallaR.sharedMaterial = Visuals.Nieve();
            NewAdorno(0.17f);
            Piece(MeshKit.Torus(0.24f, 0.36f), Pulsing(new Color(0.55f, 0.3f, 0.95f), new Color(0.6f, 0.35f, 1f), 0.8f, 1.4f, 0.5f, 0.8f), Vector3.zero, 0f);
            Piece(MeshKit.Cylinder(0.24f, 0.24f, 0.02f), Visuals.Std("portal_oscuro", new Color(0.15f, 0.08f, 0.3f)), Vector3.zero, 0f);
        }

        /// <summary>Paint (C): a puddle and three drops of the colour. Door (K): a wall of the colour.</summary>
        public void SetColor(string name)
        {
            PaintName = name;
            var c = Visuals.PaintColor(name);
            if (Type == 'C')
            {
                var mat = Visuals.Std("pintura_" + name, c, 1f, c, 0.35f);
                NewAdorno(0.16f);
                Piece(MeshKit.Cylinder(0.26f, 0.28f, 0.03f), mat, Vector3.zero, 0f);
                var gota = MeshKit.Cylinder(0.07f, 0.08f, 0.03f);
                foreach (var d in new[] { new Vector3(0.33f, 0, 0.1f), new Vector3(-0.2f, 0, 0.3f), new Vector3(-0.28f, 0, -0.25f) })
                    Piece(gota, mat, d, 0f);
            }
            else if (Type == 'K')
            {
                var mat = Visuals.Std("puerta_" + name, c, 1f, c, 0.4f);
                door = Visuals.Part(MeshKit.Box(new Vector3(0.92f, 1f, 0.92f)), g, new Vector3(0, 0.65f, 0), mat, "Door").transform;
                DoorOpen = false;
            }
        }

        /// <summary>The door sinks into the floor when it opens and rises when it closes.</summary>
        public void SetDoorOpen(bool open)
        {
            if (door == null || DoorOpen == open) return;
            DoorOpen = open;
            float to = open ? -0.45f : 0.65f;
            if (Fast) { door.localPosition = new Vector3(0, to, 0); return; }
            if (doorMove != null) StopCoroutine(doorMove);
            doorMove = StartCoroutine(DoorRoutine(to));
        }

        IEnumerator DoorRoutine(float to)
        {
            float from = door.localPosition.y;
            for (float t = 0; t < 0.25f; t += Time.deltaTime)
            {
                float k = t / 0.25f;
                door.localPosition = new Vector3(0, Mathf.Lerp(from, to, k < 0.5f ? 2 * k * k : 1 - Mathf.Pow(-2 * k + 2, 2) / 2), 0);
                yield return null;
            }
            door.localPosition = new Vector3(0, to, 0);
            doorMove = null;
        }

        // ---------- PRISMS (EDGE) ----------

        /// <summary>A small bevelled cube that floats, spins and slowly goes round the rainbow.</summary>
        void MakePrism()
        {
            mallaR.sharedMaterial = Visuals.Nieve();
            HasPrism = true;
            prismMat = Visuals.Std(null, new Color(0.1f, 0.1f, 0.12f), 0.3f, new Color(1f, 0.4f, 0.7f), 0.7f, 0.3f);
            prism = Visuals.Part(Bevel.Box(Vector3.one * 0.34f, 0.05f, 2), g, new Vector3(0, 0.62f, 0), prismMat, "Prism").transform;
            haloMat = Visuals.Unlit(new Color(1f, 0.6f, 0.85f, 0.1f), 1, true, true, true);
            var halo = Visuals.Part(MeshKit.Quad(new Vector2(0.75f, 0.75f)), prism, Vector3.zero, haloMat, "Halo", false);
            halo.AddComponent<FaceCamera>();
            prismFloating = true;
        }

        public bool CollectPrism()
        {
            if (!HasPrism) return false;
            HasPrism = false;
            prismFloating = false;
            if (prism != null)
            {
                if (Fast) prism.gameObject.SetActive(false);
                else StartCoroutine(PrismPop());
            }
            return true;
        }

        // IT LEAVES AT ONCE ABOVE THE BLOCK (NEVER SEEN GOING THROUGH IT), SHRINKS SPINNING AND GOES OUT
        IEnumerator PrismPop()
        {
            prism.localPosition = new Vector3(0, Height + 1.35f, 0);
            Visuals.SetEmission(prismMat, Color.white, 1.4f);
            var rot = prism.localRotation;
            for (float t = 0; t < 0.22f; t += Time.deltaTime)
            {
                float k = t / 0.22f;
                prism.localPosition = new Vector3(0, Mathf.Lerp(Height + 1.35f, Height + 1.9f, Ease.OutQuad(k)), 0);
                prism.localRotation = rot * Quaternion.Euler(0, -180f * k, 0);
                prism.localScale = Vector3.one * Mathf.Lerp(1f, 0.05f, Ease.InQuad(k));
                yield return null;
            }
            prism.gameObject.SetActive(false);
        }

        // ---------- STATE ----------

        /// <summary>Updates what is visible: bridge plate or ghost, cracked ice.</summary>
        public void Refresh()
        {
            if (ghost != null)
            {
                gameObject.SetActive(!Broken);
                malla.gameObject.SetActive(Open);
                ghost.gameObject.SetActive(!Open);
            }
            if (IsIce)
            {
                bool cracked = Remaining == 1;
                var want = Visuals.Hielo(TAM.y + Height, cracked);
                if (cracked && mallaR.sharedMaterial != want && Hits > 0)
                {
                    // IT JUST CRACKED: ICE DUST JUMPS AND THE PLATE SINKS A HAIR (IT STAYS LOWER THAN THE HEALTHY ONES)
                    Effects.Dust(g, new Vector3(0, TAM.y / 2f + Height, 0));
                    y0 -= 0.03f;
                    SetY(y0);
                }
                mallaR.sharedMaterial = want;
            }
        }

        /// <summary>The block lands here: one more hit (ice wears down) and a small dip.</summary>
        public void Land()
        {
            Hits++;
            Refresh();
            Give();
        }

        /// <summary>The tile gives a little under the weight and comes back up (bridges and walls do not).</summary>
        public void Give()
        {
            if (Type == 'B' || Type == 'A' || Type == 'P' || Broken || Fast) return;
            if (dip != null) StopCoroutine(dip);
            dip = StartCoroutine(DipRoutine());
        }

        IEnumerator DipRoutine()
        {
            float from = transform.localPosition.y;
            for (float t = 0; t < 0.05f; t += Time.deltaTime)
            {
                SetY(Mathf.Lerp(from, y0 - 0.06f, t / 0.05f));
                yield return null;
            }
            for (float t = 0; t < 0.22f; t += Time.deltaTime)
            {
                SetY(Mathf.LerpUnclamped(y0 - 0.06f, y0, Ease.OutBack(t / 0.22f)));
                yield return null;
            }
            SetY(y0);
            dip = null;
        }

        void SetY(float y)
        {
            var p = transform.localPosition;
            transform.localPosition = new Vector3(p.x, y, p.z);
        }

        /// <summary>The block left this tile. Returns true if it broke now (it then sinks).</summary>
        public bool Leave()
        {
            if (Hits >= Capacity && !Broken)
            {
                Broken = true;
                if (dip != null) StopCoroutine(dip);
                if (Fast) gameObject.SetActive(false);
                else StartCoroutine(SinkBroken());
                return true;
            }
            return false;
        }

        // BROKEN ICE DOES NOT VANISH AT ONCE: IT TILTS AND GOES INTO THE WATER
        IEnumerator SinkBroken()
        {
            float from = transform.localPosition.y;
            var spin = new Vector3(Random.Range(-0.5f, 0.5f), 0, Random.Range(-0.5f, 0.5f)) * Mathf.Rad2Deg;
            for (float t = 0; t < 0.6f; t += Time.deltaTime)
            {
                float k = t / 0.6f;
                SetY(Mathf.Lerp(from, GameController.WaterY - 0.6f + 0.15f, Ease.InQuad(k)));
                transform.localRotation = Quaternion.Euler(spin * k);
                yield return null;
            }
            gameObject.SetActive(false);
        }

        /// <summary>Fragile tile with the block standing on it: drops into the water with everything.</summary>
        public void Collapse()
        {
            Broken = true;
            if (Fast) { gameObject.SetActive(false); return; }
            StartCoroutine(CollapseRoutine());
        }

        IEnumerator CollapseRoutine()
        {
            float from = transform.localPosition.y;
            for (float t = 0; t < 0.9f; t += Time.deltaTime)
            {
                SetY(Mathf.Lerp(from, GameController.WaterY - 2f + 0.15f, Ease.InQuad(t / 0.9f)));
                yield return null;
            }
            gameObject.SetActive(false);
        }

        /// <summary>Shakes half a second to warn that it will break.</summary>
        public void Tremble()
        {
            if (!Fast) StartCoroutine(TrembleRoutine());
        }

        IEnumerator TrembleRoutine()
        {
            var basePos = malla.localPosition;
            for (int i = 0; i < 10; i++)
            {
                float from = malla.localPosition.x, to = Random.Range(-0.04f, 0.04f);
                for (float t = 0; t < 0.045f; t += Time.deltaTime)
                {
                    malla.localPosition = new Vector3(Mathf.Lerp(from, to, t / 0.045f), basePos.y, basePos.z);
                    yield return null;
                }
            }
            malla.localPosition = basePos;
        }

        /// <summary>Level entry: rises from below and brakes softly into place, without overshooting.</summary>
        public void Enter(float delay) => StartCoroutine(EnterRoutine(delay));

        IEnumerator EnterRoutine(float delay)
        {
            SetY(y0 - 3.5f);
            if (delay > 0f) yield return new WaitForSeconds(delay);
            for (float t = 0; t < 0.42f; t += Time.deltaTime)
            {
                SetY(Mathf.Lerp(y0 - 3.5f, y0, 1f - Mathf.Pow(1f - t / 0.42f, 3f)));
                yield return null;
            }
            SetY(y0);
        }

        void Update()
        {
            float now = Time.time;
            foreach (var (m, c, lo, hi, half) in pulses)
            {
                if (m == filo && won) continue;
                // GODOT: TWEEN UP TO hi IN half SECONDS, THEN DOWN TO lo, FOREVER (SINE)
                float k = 0.5f - 0.5f * Mathf.Cos(now * Mathf.PI / half);
                m.SetVector("_EmissionColor", (Vector4)(c.linear * Mathf.Lerp(lo, hi, k)));
            }
            if (prismFloating && prism != null)
            {
                // A 4 s LOOP: A FULL TURN; UP 0.1 IN 1.3 s, DOWN IN 1.3 s, THEN STILL
                prismClock += Time.deltaTime;
                float t = prismClock % 4f;
                float baseY = 0.62f + Height;
                float up = t < 1.3f ? Ease.InOutSine(t / 1.3f) : t < 2.6f ? 1f - Ease.InOutSine((t - 1.3f) / 1.3f) : 0f;
                prism.localPosition = new Vector3(0, baseY + 0.1f * up, 0);
                prism.localRotation = Quaternion.Euler(0, -360f * t / 4f, 0) * Quaternion.Euler(-0.6f * Mathf.Rad2Deg, 0, 0.5f * Mathf.Rad2Deg);
                // THE COLOUR GOES ROUND THE RAINBOW IN 6 s
                float h = prismClock % 6f / 6f;
                Visuals.SetEmission(prismMat, Color.HSVToRGB(h, 0.55f, 1f), 0.7f);
                var hc = Color.HSVToRGB(h, 0.45f, 1f);
                haloMat.SetColor("_BaseColor", new Color(hc.r, hc.g, hc.b, 0.1f));
            }
        }
    }

    /// <summary>Godot BILLBOARD_ENABLED: the quad always faces the camera.</summary>
    public class FaceCamera : MonoBehaviour
    {
        void LateUpdate()
        {
            var cam = Camera.main;
            if (cam != null) transform.rotation = cam.transform.rotation;
        }
    }

    public static class Ease
    {
        public static float InQuad(float t) => Mathf.Clamp01(t) * Mathf.Clamp01(t);
        public static float OutQuad(float t) { t = Mathf.Clamp01(t); return 1 - (1 - t) * (1 - t); }
        public static float InOutQuad(float t) { t = Mathf.Clamp01(t); return t < 0.5f ? 2 * t * t : 1 - Mathf.Pow(-2 * t + 2, 2) / 2; }
        public static float InOutSine(float t) => -(Mathf.Cos(Mathf.PI * Mathf.Clamp01(t)) - 1) / 2;
        public static float OutCubic(float t) { t = Mathf.Clamp01(t); return 1 - Mathf.Pow(1 - t, 3); }
        public static float OutBack(float t)
        {
            t = Mathf.Clamp01(t);
            const float c1 = 1.70158f, c3 = c1 + 1;
            return 1 + c3 * Mathf.Pow(t - 1, 3) + c1 * Mathf.Pow(t - 1, 2);
        }
    }
}
