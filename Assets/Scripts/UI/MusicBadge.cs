using TMPro;
using UnityEngine;
using UnityEngine.InputSystem;

namespace ThinIce
{
    /// <summary>
    /// Small music volume text at the bottom left (musica.gd): dim, it lights up for a moment when it changes.
    /// Anywhere in the game - and + change the music, M mutes it, F11 toggles full screen.
    /// </summary>
    public class MusicBadge : MonoBehaviour
    {
        TextMeshProUGUI label;
        CanvasGroup group;
        Coroutine flash;
        float beforeMute = 0.5f;
        static MusicBadge instance;

        public static void Ensure()
        {
            if (instance) return;
            var canvas = Style.Canvas("Music", 40);
            DontDestroyOnLoad(canvas.gameObject);
            instance = canvas.gameObject.AddComponent<MusicBadge>();
            var rt = Style.At("Badge", canvas.transform, Vector2.zero, new Vector2(34, 22), new Vector2(420, 20));
            instance.label = Style.Text(rt, "", 13, Style.Dim);
            var lr = instance.label.rectTransform;
            lr.anchorMin = Vector2.zero; lr.anchorMax = Vector2.one; lr.offsetMin = lr.offsetMax = Vector2.zero;
            instance.group = Tw.Group(rt);
            instance.group.alpha = 0.5f;
            instance.Refresh();
        }

        public static void Show(bool on) { if (instance) instance.gameObject.SetActive(on); }
        public static void RefreshText() { if (instance) instance.Refresh(); }

        void Refresh()
        {
            float v = Sfx.MusicVolume;
            label.text = Texts.Format("musica_vol", v <= 0.001f ? Texts.T("silenciada") : $"{Mathf.RoundToInt(v * 100)} %");
        }

        void Update()
        {
            var kb = Keyboard.current;
            if (kb == null) return;
            if (kb.f11Key.wasPressedThisFrame) Screen.fullScreen = !Screen.fullScreen;
            float v = Sfx.MusicVolume;
            if (kb.minusKey.wasPressedThisFrame || kb.numpadMinusKey.wasPressedThisFrame) Set(v - 0.1f);
            else if (kb.equalsKey.wasPressedThisFrame || kb.numpadPlusKey.wasPressedThisFrame) Set(v + 0.1f);
            else if (kb.mKey.wasPressedThisFrame)
            {
                if (v > 0.001f) { beforeMute = v; Set(0f); }
                else Set(beforeMute);
            }
        }

        void Set(float v)
        {
            Sfx.MusicVolume = Mathf.Clamp01(Mathf.Round(v * 10f) / 10f);
            Refresh();
            Tw.Stop(this, ref flash);
            group.alpha = 1f;
            flash = Tw.Run(this, 0.8f, k => group.alpha = Mathf.Lerp(1f, 0.5f, k), null, 1.5f);
        }
    }
}
