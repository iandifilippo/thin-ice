using System.Collections.Generic;
using Newtonsoft.Json.Linq;
using UnityEngine;

namespace ThinIce
{
    /// <summary>English / Spanish texts (Resources/Texts.json, converted from idioma.gd). The game starts in English.</summary>
    public static class Texts
    {
        static readonly string[] Languages = { "en", "es" };
        static Dictionary<string, string[]> texts;
        static Dictionary<string, string> levelNamesEn;

        public static string Language
        {
            get => PlayerPrefs.GetString("language", "en");
            set { PlayerPrefs.SetString("language", value); PlayerPrefs.Save(); }
        }

        static int LangIndex => System.Array.IndexOf(Languages, Language) is var i && i >= 0 ? i : 0;

        static void Load()
        {
            if (texts != null) return;
            texts = new Dictionary<string, string[]>();
            levelNamesEn = new Dictionary<string, string>();
            var asset = Resources.Load<TextAsset>("Texts");
            if (asset == null) return;
            var o = JObject.Parse(asset.text);
            foreach (var kv in (JObject)o["texts"])
                texts[kv.Key] = new[] { (string)kv.Value[0], (string)kv.Value[1] };
            foreach (var kv in (JObject)o["levelNamesEn"])
                levelNamesEn[kv.Key] = (string)kv.Value;
        }

        /// <summary>Text for a key, or the key itself when it does not exist.</summary>
        public static string T(string key)
        {
            Load();
            return texts.TryGetValue(key, out var pair) ? pair[LangIndex] : key;
        }

        /// <summary>Level names are written in Spanish in the data; in English they are translated.</summary>
        public static string LevelName(string name)
        {
            Load();
            return Language == "en" && levelNamesEn.TryGetValue(name, out var en) ? en : name;
        }

        /// <summary>Godot-style "%d" / "%s" formatting used by the original texts.</summary>
        public static string Format(string key, params object[] args)
        {
            var s = T(key);
            foreach (var a in args)
            {
                int i = s.IndexOf('%');
                while (i >= 0 && i + 1 < s.Length && s[i + 1] == '%') i = s.IndexOf('%', i + 2);
                if (i < 0 || i + 1 >= s.Length) break;
                int end = i + 1;
                while (end < s.Length && (char.IsDigit(s[end]) || s[end] == '.')) end++;
                if (end >= s.Length) break;
                s = s.Substring(0, i) + a + s.Substring(end + 1);
            }
            return s;
        }

        public static void Toggle() => Language = Language == "en" ? "es" : "en";
    }
}
