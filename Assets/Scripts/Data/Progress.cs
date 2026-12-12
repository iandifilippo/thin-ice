using System.Collections.Generic;
using System.IO;
using Newtonsoft.Json;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// Stars, best marks and orbs won in every level (ported 1:1 from progreso.gd). Saved by the level's name, not its
    /// number, so nothing is lost or crossed when levels are added or reordered. Kept like Godot's ConfigFile: sections
    /// (pack, pack_marcas, pack_orbes) with keys, all in one small JSON file. PlayerPrefs.Save took about a third of a
    /// second on macOS and a win saved up to three times, so the win screen froze for a second.
    /// </summary>
    public static class Progress
    {
        const string PrefsKey = "progreso";
        const int Reset = 1;   // RAISING THIS ERASES THE SAVED PROGRESS ONCE (GODOT REINICIO)

        public class Mark { public int volteos; public float tiempo; }

        static Dictionary<string, Dictionary<string, object>> cfg;

        static Dictionary<string, Dictionary<string, object>> Cfg
        {
            get
            {
                if (cfg != null) return cfg;
                // THE FILE; THE FIRST TIME, WHAT THE OLDER VERSION LEFT IN PLAYERPREFS
                string json = File.Exists(FilePath) ? File.ReadAllText(FilePath) : PlayerPrefs.GetString(PrefsKey, "");
                try { cfg = string.IsNullOrEmpty(json) ? null : JsonConvert.DeserializeObject<Dictionary<string, Dictionary<string, object>>>(json); }
                catch { cfg = null; }
                cfg ??= new();
                if (System.Convert.ToInt32(Get("general", "reinicio", 0L)) < Reset)
                {
                    cfg = new();
                    Set("general", "reinicio", Reset);
                    Write();
                }
                return cfg;
            }
        }

        static object Get(string section, string key, object def) =>
            cfg != null && cfg.TryGetValue(section, out var s) && s.TryGetValue(key, out var v) ? v : def;

        static void Set(string section, string key, object value)
        {
            if (!Cfg.TryGetValue(section, out var s)) Cfg[section] = s = new();
            s[key] = value;
        }

        static string FilePath => Path.Combine(Application.persistentDataPath, "progreso.json");

        // WRITTEN TO A TEMPORARY FILE AND SWAPPED IN, SO A CRASH MID-WRITE NEVER LEAVES A BROKEN SAVE
        static void Write()
        {
            var tmp = FilePath + ".tmp";
            File.WriteAllText(tmp, JsonConvert.SerializeObject(cfg));
            if (File.Exists(FilePath)) File.Replace(tmp, FilePath, null);
            else File.Move(tmp, FilePath);
        }

        static int GetInt(string section, string key) { _ = Cfg; return System.Convert.ToInt32(Get(section, key, 0L)); }

        public static int Stars(string pack, Level level) => GetInt(pack, level.Name);

        /// <summary>Only saved if it is better than what it had.</summary>
        public static void SaveStars(string pack, Level level, int stars)
        {
            if (stars <= Stars(pack, level)) return;
            Set(pack, level.Name, stars);
            Write();
        }

        /// <summary>The level's best mark: fewest moves and least time (each on its own). null if never won.</summary>
        public static Mark GetMark(string pack, Level level)
        {
            _ = Cfg;
            var v = Get(pack + "_marcas", level.Name, null);
            if (v == null) return null;
            if (v is Mark m) return m;
            return JsonConvert.DeserializeObject<Mark>(JsonConvert.SerializeObject(v));
        }

        /// <summary>Saves the mark if either number improves. True if it was a record (and not the first time).</summary>
        public static bool SaveMark(string pack, Level level, int moves, float time)
        {
            var old = GetMark(pack, level);
            var mark = new Mark { volteos = old == null ? moves : Mathf.Min(moves, old.volteos), tiempo = old == null ? time : Mathf.Min(time, old.tiempo) };
            bool better = old == null || mark.volteos < old.volteos || mark.tiempo < old.tiempo;
            if (better) { Set(pack + "_marcas", level.Name, mark); Write(); }
            return better && old != null;
        }

        /// <summary>Orbs (prisms) picked up in a won level: the best is kept. They add to the shop crystals like stars.</summary>
        public static int Orbs(string pack, Level level) => GetInt(pack + "_orbes", level.Name);

        public static void SaveOrbs(string pack, Level level, int n)
        {
            if (n <= Orbs(pack, level)) return;
            Set(pack + "_orbes", level.Name, n);
            Write();
        }

        public static int OrbsTotal()
        {
            int sum = 0;
            foreach (var kv in Cfg)
                if (kv.Key.EndsWith("_orbes"))
                    foreach (var v in kv.Value.Values) sum += System.Convert.ToInt32(v);
            return sum;
        }

        /// <summary>Erases all the progress (stars, marks, orbs).</summary>
        public static void ClearAll()
        {
            cfg = new();
            Set("general", "reinicio", Reset);
            Write();
        }

        public static int Total(string pack)
        {
            int n = 0;
            foreach (var l in LevelDB.Load(pack)) n += Stars(pack, l);
            return n;
        }

        /// <summary>Every star won in the game's packs.</summary>
        public static int TotalStars()
        {
            int n = 0;
            foreach (var p in LevelDB.Packs) n += Total(p.Id);
            return n;
        }

        public static int BestMoves(string pack, Level level) => GetMark(pack, level)?.volteos ?? 0;
        public static float BestTime(string pack, Level level) => GetMark(pack, level)?.tiempo ?? 0f;
    }
}
