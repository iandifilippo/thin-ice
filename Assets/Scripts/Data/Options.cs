using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering.Universal;

namespace ThinIce
{
    /// <summary>
    /// Options the player changes in Settings (ported 1:1 from opciones.gd), saved in PlayerPrefs.
    /// Yes/no: sacudida, camara_lenta, nieve. Quality has three values: auto, alta, baja.
    /// </summary>
    public static class Options
    {
        static readonly Dictionary<string, bool> Defaults = new() { { "sacudida", true }, { "camara_lenta", true }, { "nieve", true } };
        static readonly string[] Qualities = { "auto", "alta", "baja" };
        public static event System.Action Changed;

        public static bool On(string name)
        {
            bool def = !Defaults.TryGetValue(name, out var d) || d;
            return PlayerPrefs.GetInt("opciones." + name, def ? 1 : 0) == 1;
        }

        public static void Toggle(string name)
        {
            PlayerPrefs.SetInt("opciones." + name, On(name) ? 0 : 1);
            PlayerPrefs.Save();
            Changed?.Invoke();
        }

        public static string Quality()
        {
            var q = PlayerPrefs.GetString("opciones.calidad", "auto");
            return System.Array.IndexOf(Qualities, q) >= 0 ? q : "auto";
        }

        /// <summary>Every click goes to the next one: auto -> alta -> baja -> auto.</summary>
        public static void NextQuality()
        {
            var q = Qualities[(System.Array.IndexOf(Qualities, Quality()) + 1) % Qualities.Length];
            PlayerPrefs.SetString("opciones.calidad", q);
            PlayerPrefs.Save();
            Apply();
            Changed?.Invoke();
        }

        /// <summary>At what resolution the 3D is drawn. In «auto» never more than ~1920 wide (the UI is always full size).</summary>
        public static float Scale3D(float windowWidth) => Quality() switch
        {
            "alta" => 1f,
            "baja" => Mathf.Clamp(1280f / Mathf.Max(windowWidth, 1f), 0.4f, 1f),
            _ => Mathf.Clamp(1920f / Mathf.Max(windowWidth, 1f), 0.5f, 1f),
        };

        public static void Apply()
        {
            if (UnityEngine.Rendering.GraphicsSettings.currentRenderPipeline is UniversalRenderPipelineAsset urp)
                urp.renderScale = Scale3D(Screen.width);
        }

        /// <summary>In «baja» the shadows and the glow are off.</summary>
        public static bool Shadows() => Quality() != "baja";
    }
}
