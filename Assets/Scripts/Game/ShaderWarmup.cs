using System.Collections;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// Compiles every shader the game uses once at start-up, out of sight: one tile of each type, the block, the cubes and
    /// every effect are drawn for two frames by a hidden camera into a tiny texture. Without this the first win, the first
    /// splash or the first new tile type stalls the game while the GPU builds its program (in the editor they even show up
    /// cyan for a moment).
    /// </summary>
    public static class ShaderWarmup
    {
        const string Types = "NHGFPRDEIMBAOXTQJUWY";

        public static IEnumerator Run(Transform world)
        {
#if UNITY_EDITOR
            bool async = UnityEditor.ShaderUtil.allowAsyncCompilation;
            UnityEditor.ShaderUtil.allowAsyncCompilation = false;   // COMPILE NOW, NOT WITH CYAN PLACEHOLDERS LATER
#endif
            var root = new GameObject("ShaderWarmup").transform;
            root.SetParent(world, false);
            root.position = new Vector3(0, -400, 0);
            for (int i = 0; i < Types.Length; i++)
            {
                try
                {
                    var t = new GameObject("W" + Types[i]).AddComponent<Tile>();
                    t.transform.SetParent(root, false);
                    t.Configure(Types[i], new Vector2Int(i % 5, i / 5), i % 3);
                    t.transform.localPosition = new Vector3(i % 5, 0, -(i / 5));
                    if (Types[i] == 'M') t.Celebrate();
                }
                catch (System.Exception e) { Debug.LogWarning($"Warmup tile {Types[i]}: {e.Message}"); }
            }
            var mid = root.position + new Vector3(2f, 0.5f, -1.5f);
            try
            {
                Effects.Splash(root, mid);
                Effects.Ring(root, mid);
                Effects.LavaJet(root, mid);
                Effects.LavaSplash(root, mid);
                Effects.Chunks(root, mid);
                Effects.Dust(root, mid);
                Effects.Trail(root, mid, Color.cyan, true);
            }
            catch (System.Exception e) { Debug.LogWarning($"Warmup effects: {e.Message}"); }

            var rt = new RenderTexture(64, 64, 24) { name = "WarmupRT" };
            var cam = new GameObject("WarmupCam").AddComponent<Camera>();
            cam.transform.SetParent(root, false);
            cam.transform.position = root.position + new Vector3(2f, 7f, 5f);
            cam.transform.LookAt(mid);
            cam.targetTexture = rt;
            cam.allowHDR = true;
            var main = Camera.main;
            if (main != null)
            {
                var src = UnityEngine.Rendering.Universal.CameraExtensions.GetUniversalAdditionalCameraData(main);
                var dst = UnityEngine.Rendering.Universal.CameraExtensions.GetUniversalAdditionalCameraData(cam);
                dst.renderPostProcessing = src.renderPostProcessing;
                dst.antialiasing = src.antialiasing;
            }
            for (int f = 0; f < 3; f++) yield return null;

            Object.Destroy(root.gameObject);
            rt.Release();
            Object.Destroy(rt);
#if UNITY_EDITOR
            UnityEditor.ShaderUtil.allowAsyncCompilation = async;
#endif
        }
    }
}
