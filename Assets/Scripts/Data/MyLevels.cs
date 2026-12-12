using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using Newtonsoft.Json.Linq;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// The levels the player makes in creative mode (mis_niveles.gd), saved in mis_niveles.json. Also keeps the draft
    /// being edited so it is not lost when going to test it, and the share codes ("THINICE1:" + base64 JSON).
    /// </summary>
    public static class MyLevels
    {
        public const int Columns = 14, Rows = 9;
        const string Brand = "THINICE1:";
        static string FilePath => Path.Combine(Application.persistentDataPath, "mis_niveles.json");

        static List<JObject> raw;
        static List<Level> levels;

        // THE EDITOR'S DRAFT
        public static readonly Dictionary<Vector2Int, char> Cells = new();
        public static string Name = "";
        public static int GoalLength;     // 0 = THE HOLE TAKES ANY SIZE
        public static int Won;            // IN HOW MANY MOVES ITS AUTHOR WON IT (0 = NOT YET)

        public static List<Level> List()
        {
            Load();
            return levels;
        }

        public static void Add(JObject level)
        {
            Load();
            // TWO LEVELS CANNOT SHARE A NAME (PROGRESS IS SAVED BY NAME)
            string baseName = (string)level["nombre"];
            for (int n = 2; raw.Any(l => (string)l["nombre"] == (string)level["nombre"]); n++) level["nombre"] = $"{baseName} {n}";
            raw.Add(level);
            Save();
        }

        public static void Delete(int i)
        {
            Load();
            if (i < 0 || i >= raw.Count) return;
            raw.RemoveAt(i);
            Save();
        }

        /// <summary>The draft as a level the game can load (cropped to its tiles).</summary>
        public static JObject DraftJson()
        {
            int minX = Columns, minZ = Rows, maxX = -1, maxZ = -1;
            foreach (var c in Cells.Keys) { minX = Mathf.Min(minX, c.x); maxX = Mathf.Max(maxX, c.x); minZ = Mathf.Min(minZ, c.y); maxZ = Mathf.Max(maxZ, c.y); }
            var rows = new JArray();
            for (int z = minZ; z <= maxZ; z++)
            {
                var sb = new StringBuilder();
                for (int x = minX; x <= maxX; x++) sb.Append(Cells.TryGetValue(new Vector2Int(x, z), out var ch) ? ch : '.');
                rows.Add(sb.ToString());
            }
            var o = new JObject { ["nombre"] = Name != "" ? Name : "Sin nombre", ["par"] = Won > 0 ? Won : 99, ["filas"] = rows };
            if (GoalLength > 0) o["meta_largo"] = GoalLength;
            return o;
        }

        public static Level Draft() => Level.FromJson(DraftJson());

        public static int Count(char letter) => Cells.Values.Count(c => c == letter);

        public static void ClearDraft()
        {
            Cells.Clear();
            Name = "";
            GoalLength = 0;
            Won = 0;
        }

        /// <summary>A level read from a file or a code is checked before accepting it. Returns null if it is no good.</summary>
        public static JObject Check(JToken data)
        {
            if (data is not JObject d || d["nombre"]?.Type != JTokenType.String || d["filas"] is not JArray rows) return null;
            if (rows.Count == 0 || rows.Count > Rows) return null;
            int starts = 0, goals = 0, width = -1;
            var clean = new JArray();
            foreach (var r in rows)
            {
                if (r.Type != JTokenType.String) return null;
                var row = (string)r;
                if (width == -1) width = row.Length;
                if (row.Length != width || width == 0 || width > Columns) return null;
                if (row.Any(ch => ".NHGFPRDEIM".IndexOf(ch) < 0)) return null;
                starts += row.Count(ch => ch == 'I');
                goals += row.Count(ch => ch == 'M');
                clean.Add(row);
            }
            if (starts != 1 || goals != 1) return null;
            var name = (string)d["nombre"];
            var level = new JObject { ["nombre"] = name.Length > 24 ? name[..24] : name, ["par"] = Math.Max(1, (int?)d["par"] ?? 1), ["filas"] = clean };
            int asks = (int?)d["meta_largo"] ?? 0;
            if (asks >= 1 && asks <= 3) level["meta_largo"] = asks;
            return level;
        }

        // ---------- SHARE CODES ----------

        public static string Code(int i)
        {
            Load();
            return i < 0 || i >= raw.Count ? "" : Brand + Convert.ToBase64String(Encoding.UTF8.GetBytes(raw[i].ToString(Newtonsoft.Json.Formatting.None)));
        }

        public static bool Import(string text)
        {
            text = (text ?? "").Trim();
            if (!text.StartsWith(Brand)) return false;
            try
            {
                var level = Check(JToken.Parse(Encoding.UTF8.GetString(Convert.FromBase64String(text[Brand.Length..]))));   // WHAT COMES FROM OUTSIDE IS ALWAYS CHECKED
                if (level == null) return false;
                Add(level);
                return true;
            }
            catch (Exception) { return false; }
        }

        static void Load()
        {
            if (raw != null) return;
            raw = new List<JObject>();
            try
            {
                if (File.Exists(FilePath) && JToken.Parse(File.ReadAllText(FilePath)) is JArray arr)
                    foreach (var d in arr) { var l = Check(d); if (l != null) raw.Add(l); }
            }
            catch (Exception e) { Debug.LogWarning("mis_niveles.json: " + e.Message); }
            levels = raw.Select(Level.FromJson).ToList();
        }

        static void Save()
        {
            File.WriteAllText(FilePath, new JArray(raw).ToString());
            levels = raw.Select(Level.FromJson).ToList();
        }
    }
}
