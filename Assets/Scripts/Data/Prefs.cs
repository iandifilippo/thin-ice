using System.Collections.Generic;
using System.Globalization;
using System.IO;
using Newtonsoft.Json;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// Settings, shop and language, in one small JSON file next to progreso.json (persistentDataPath), so Steam Auto-Cloud
    /// can carry them: on Windows PlayerPrefs live in the registry, which the cloud does not sync. Same calls as
    /// PlayerPrefs. A key that is not in the file yet is read once from the old PlayerPrefs and moved here.
    /// Writes are batched: the file is written at most twice a second, and always on quit or when the app is paused.
    /// </summary>
    public static class Prefs
    {
        static Dictionary<string, string> data;
        static bool dirty;
        static float dirtySince;

        static string FilePath => Path.Combine(Application.persistentDataPath, "ajustes.json");

        static Dictionary<string, string> Data
        {
            get
            {
                if (data != null) return data;
                try
                {
                    data = File.Exists(FilePath)
                        ? JsonConvert.DeserializeObject<Dictionary<string, string>>(File.ReadAllText(FilePath))
                        : null;
                }
                catch (System.Exception e) { Debug.LogWarning("Prefs: unreadable settings file, starting clean. " + e.Message); }
                data ??= new Dictionary<string, string>();
                Flusher.Ensure();
                return data;
            }
        }

        // OLD SAVES: THE FIRST READ OF A KEY TAKES IT FROM PLAYERPREFS (THEIR TYPE IS UNKNOWN, SO EACH GETTER ASKS ITS OWN)
        static bool Find(string key, out string v)
        {
            if (Data.TryGetValue(key, out v)) return true;
            return false;
        }

        public static bool HasKey(string key) => Data.ContainsKey(key) || PlayerPrefs.HasKey(key);

        public static int GetInt(string key, int def = 0)
        {
            if (Find(key, out var v) && int.TryParse(v, NumberStyles.Integer, CultureInfo.InvariantCulture, out var i)) return i;
            if (PlayerPrefs.HasKey(key)) { i = PlayerPrefs.GetInt(key, def); SetInt(key, i); return i; }
            return def;
        }

        public static float GetFloat(string key, float def = 0f)
        {
            if (Find(key, out var v) && float.TryParse(v, NumberStyles.Float, CultureInfo.InvariantCulture, out var f)) return f;
            if (PlayerPrefs.HasKey(key)) { f = PlayerPrefs.GetFloat(key, def); SetFloat(key, f); return f; }
            return def;
        }

        public static string GetString(string key, string def = "")
        {
            if (Find(key, out var v)) return v;
            if (PlayerPrefs.HasKey(key)) { v = PlayerPrefs.GetString(key, def); SetString(key, v); return v; }
            return def;
        }

        public static void SetInt(string key, int v) => Set(key, v.ToString(CultureInfo.InvariantCulture));
        public static void SetFloat(string key, float v) => Set(key, v.ToString("R", CultureInfo.InvariantCulture));
        public static void SetString(string key, string v) => Set(key, v ?? "");

        public static void DeleteKey(string key)
        {
            if (Data.Remove(key)) MarkDirty();
            if (PlayerPrefs.HasKey(key)) PlayerPrefs.DeleteKey(key);   // OR THE MIGRATION WOULD BRING IT BACK
        }

        static void Set(string key, string v)
        {
            if (Data.TryGetValue(key, out var old) && old == v) return;
            data[key] = v;
            MarkDirty();
        }

        static void MarkDirty()
        {
            if (!dirty) dirtySince = Time.realtimeSinceStartup;
            dirty = true;
        }

        /// <summary>Writes the file now if anything changed (atomic: a temp file replaces the old one).</summary>
        public static void Save()
        {
            if (!dirty || data == null) return;
            dirty = false;
            try
            {
                var tmp = FilePath + ".tmp";
                File.WriteAllText(tmp, JsonConvert.SerializeObject(data, Formatting.Indented));
                if (File.Exists(FilePath)) File.Replace(tmp, FilePath, null);
                else File.Move(tmp, FilePath);
            }
            catch (System.Exception e) { dirty = true; Debug.LogWarning("Prefs: could not save settings. " + e.Message); }
        }

        /// <summary>Forgets what is in memory (the tests and "erase progress" read the file again).</summary>
        public static void Reload() { data = null; dirty = false; }

        class Flusher : MonoBehaviour
        {
            static Flusher instance;

            public static void Ensure()
            {
                if (instance || !Application.isPlaying) return;
                var go = new GameObject("Prefs") { hideFlags = HideFlags.HideAndDontSave };
                DontDestroyOnLoad(go);
                instance = go.AddComponent<Flusher>();
            }

            void Update()
            {
                if (dirty && Time.realtimeSinceStartup - dirtySince > 0.5f) Save();
            }

            void OnApplicationPause(bool paused) { if (paused) Save(); }
            void OnApplicationQuit() => Save();
            void OnDestroy() => Save();
        }
    }
}
