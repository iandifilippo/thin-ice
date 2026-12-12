using System.Collections.Generic;
using UnityEngine;

namespace ThinIce
{
    /// <summary>Sound effects (Resources/Audio/Sfx) with pitch, and the looping music. Volumes are saved.</summary>
    public class Sfx : MonoBehaviour
    {
        static Sfx instance;
        readonly Dictionary<string, AudioClip> clips = new();
        readonly List<AudioSource> pool = new();
        AudioSource music;

        public static float SfxVolume
        {
            get => PlayerPrefs.GetFloat("sfxVolume", 0.8f);
            set { PlayerPrefs.SetFloat("sfxVolume", value); }
        }

        public static float MusicVolume
        {
            get => PlayerPrefs.GetFloat("musicVolume", 0.5f);
            set { PlayerPrefs.SetFloat("musicVolume", value); if (instance && instance.music) instance.music.volume = value * 0.6f; }
        }

        public static Sfx Instance
        {
            get
            {
                if (instance) return instance;
                var go = new GameObject("Sfx");
                DontDestroyOnLoad(go);
                instance = go.AddComponent<Sfx>();
                return instance;
            }
        }

        void Awake()
        {
            foreach (var c in Resources.LoadAll<AudioClip>("Audio/Sfx")) clips[c.name] = c;
            for (int i = 0; i < 12; i++) pool.Add(gameObject.AddComponent<AudioSource>());
            music = gameObject.AddComponent<AudioSource>();
            music.loop = true;
            music.clip = Resources.Load<AudioClip>("Audio/Music/calma");
            music.volume = MusicVolume * 0.6f;
            if (music.clip) music.Play();
        }

        /// <summary>Silences every effect (the undo replays the attempt in one frame).</summary>
        public static bool Mute;

        public static void Play(string name, float pitch = 1f, float volume = 1f)
        {
            if (Mute) return;
            var s = Instance;
            if (!s.clips.TryGetValue(name, out var clip)) return;
            foreach (var src in s.pool)
            {
                if (src.isPlaying) continue;
                src.pitch = pitch;
                src.PlayOneShot(clip, volume * SfxVolume);
                return;
            }
        }
    }
}
