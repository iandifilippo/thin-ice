using System.Collections.Generic;
using System.Linq;
using Newtonsoft.Json.Linq;
using UnityEngine;

namespace ThinIce
{
    public enum SwitchAction { Toggle, Open, Close }

    /// <summary>One level, read from Resources/Levels/&lt;pack&gt;.json (converted from the Godot scripts).</summary>
    public class Level
    {
        public string Name;
        public int Par;
        public int Length = 2;
        public string[] Rows;
        public string[] Heights;           // null outside the EDGE-style packs
        public string Message;
        public bool NoFall;
        public bool MeltAll;
        public int GoalLength;             // 0 = any size fits the hole
        public float TimeLimit;            // 0 = no clock
        public int Waits;
        public readonly Dictionary<Vector2Int, List<(Vector2Int bridge, SwitchAction action)>> Switches = new();
        public readonly Dictionary<Vector2Int, Vector2Int[]> Split = new();
        public readonly Dictionary<Vector2Int, Vector2Int> Portals = new();
        public readonly Dictionary<Vector2Int, string> Colors = new();
        public readonly Dictionary<Vector2Int, Vector2Int> Pushers = new();
        /// <summary>Moving platforms: the water cells they go through (there and back) and their height.</summary>
        public readonly List<(List<Vector2Int> route, int height)> Movers = new();
        /// <summary>Dark cubes: the route each one rolls along, one cell per platform step.</summary>
        public readonly List<List<Vector2Int>> Darks = new();
        public JObject Raw;

        public int Width => Rows.Max(r => r.Length);
        public int Depth => Rows.Length;
        public bool IsEdge => Heights != null;

        public char At(int x, int z) => z >= 0 && z < Rows.Length && x >= 0 && x < Rows[z].Length ? Rows[z][x] : '.';

        public int HeightAt(int x, int z)
        {
            if (Heights == null || z >= Heights.Length || x >= Heights[z].Length) return 0;
            char c = Heights[z][x];
            return char.IsDigit(c) ? c - '0' : 0;
        }

        /// <summary>Mechanics that are not ported to Unity yet: the mini cube (V, Z) and its tunnels (L). No pack uses them.</summary>
        public bool NeedsUnportedMechanics()
        {
            foreach (var row in Rows)
                if (row.IndexOfAny(new[] { 'V', 'Z', 'L' }) >= 0) return true;
            return false;
        }

        static Vector2Int Cell(JToken t) => new((int)t[0], (int)t[1]);

        static Vector2Int Key(string k)
        {
            var p = k.Split(',');
            return new Vector2Int(int.Parse(p[0]), int.Parse(p[1]));
        }

        public static Level FromJson(JObject o)
        {
            var l = new Level
            {
                Raw = o,
                Name = (string)o["nombre"] ?? "",
                Par = (int?)o["par"] ?? 0,
                Length = (int?)o["largo"] ?? 2,
                Rows = o["filas"].Select(t => (string)t).ToArray(),
                Heights = o["alturas"]?.Select(t => (string)t).ToArray(),
                Message = (string)o["mensaje"],
                NoFall = (bool?)o["sin_caida"] ?? false,
                MeltAll = (bool?)o["derretir_todo"] ?? false,
                GoalLength = (int?)o["meta_largo"] ?? 0,
                TimeLimit = (float?)o["tiempo"] ?? 0f,
                Waits = (int?)o["esperas"] ?? 0,
            };
            if (o["interruptores"] is JObject sw)
            {
                foreach (var kv in sw)
                {
                    var list = new List<(Vector2Int, SwitchAction)>();
                    if (kv.Value is JArray arr)
                        foreach (var b in arr) list.Add((Cell(b), SwitchAction.Toggle));
                    else if (kv.Value is JObject modes)
                    {
                        foreach (var b in modes["abre"] ?? new JArray()) list.Add((Cell(b), SwitchAction.Open));
                        foreach (var b in modes["cierra"] ?? new JArray()) list.Add((Cell(b), SwitchAction.Close));
                        foreach (var b in modes["cambia"] ?? new JArray()) list.Add((Cell(b), SwitchAction.Toggle));
                    }
                    l.Switches[Key(kv.Key)] = list;
                }
            }
            if (o["partir"] is JObject split)
                foreach (var kv in split) l.Split[Key(kv.Key)] = kv.Value.Select(Cell).ToArray();
            if (o["portales"] is JArray portals)
                foreach (var pair in portals)
                {
                    var a = Cell(pair[0]); var b = Cell(pair[1]);
                    l.Portals[a] = b; l.Portals[b] = a;
                }
            if (o["colores"] is JObject colors)
                foreach (var kv in colors) l.Colors[Key(kv.Key)] = (string)kv.Value;
            if (o["empujes"] is JObject pushes)
                foreach (var kv in pushes) l.Pushers[Key(kv.Key)] = Cell(kv.Value);
            if (o["moviles"] is JArray movers)
                foreach (var m in movers) l.Movers.Add((m["ruta"].Select(Cell).ToList(), (int?)m["altura"] ?? 0));
            var darks = o["oscuros"] as JArray ?? (o["oscuro"] is JObject one ? new JArray(one) : null);
            if (darks != null)
                foreach (var d in darks) l.Darks.Add(d["ruta"].Select(Cell).ToList());
            return l;
        }
    }

    public class PackInfo
    {
        public string Id;
        public int Count;
        public bool Playable;   // false while it needs mechanics that are not ported yet
    }

    /// <summary>All packs, in menu order (same order as niveles.gd in Godot).</summary>
    public static class LevelDB
    {
        static List<PackInfo> packs;
        static readonly Dictionary<string, List<Level>> cache = new();

        public static List<PackInfo> Packs
        {
            get
            {
                if (packs != null) return packs;
                packs = new List<PackInfo>();
                var index = JObject.Parse(Resources.Load<TextAsset>("Levels/_index").text);
                foreach (var p in index["packs"])
                {
                    var id = (string)p["id"];
                    var levels = Load(id);
                    packs.Add(new PackInfo { Id = id, Count = levels.Count, Playable = levels.All(l => !l.NeedsUnportedMechanics()) });
                }
                return packs;
            }
        }

        public static List<Level> Load(string pack)
        {
            if (pack == "mios") return MyLevels.List();
            if (pack == "editor") return new List<Level> { MyLevels.Draft() };
            if (cache.TryGetValue(pack, out var list)) return list;
            var asset = Resources.Load<TextAsset>("Levels/" + pack);
            list = asset == null ? new List<Level>() : JArray.Parse(asset.text).Select(t => Level.FromJson((JObject)t)).ToList();
            cache[pack] = list;
            return list;
        }
    }
}
