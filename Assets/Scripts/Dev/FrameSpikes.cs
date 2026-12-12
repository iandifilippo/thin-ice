using System.Collections.Generic;
using UnityEngine;

namespace ThinIce
{
    /// <summary>Dev only: remembers frames slower than 40 ms so a stutter can be traced.</summary>
    public class FrameSpikes : MonoBehaviour
    {
        public static readonly List<string> Log = new();
        public static string Tag = "";

        void Update()
        {
            float ms = Time.unscaledDeltaTime * 1000f;
            if (ms > 40f && Log.Count < 200) Log.Add($"{Time.frameCount} {ms:0}ms {Tag}");
        }
    }
}
