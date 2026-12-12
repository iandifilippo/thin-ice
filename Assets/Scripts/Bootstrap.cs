using UnityEngine;

namespace ThinIce
{
    /// <summary>Starts the game in any scene: if there is no GameController, it creates one (so Play works with zero setup).</summary>
    public static class Bootstrap
    {
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        static void Start()
        {
            if (Object.FindAnyObjectByType<GameController>() != null) return;
            new GameObject("ThinIce").AddComponent<GameController>();
        }
    }
}
