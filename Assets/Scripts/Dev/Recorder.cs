using System.Collections;
using System.IO;
using UnityEngine;

namespace ThinIce
{
    /// <summary>Dev only: saves a burst of game frames (Logs/rec/rec_000.png ...) to review an animation frame by frame.</summary>
    public class Recorder : MonoBehaviour
    {
        /// <summary>Loads a level, waits, starts a burst of frames and plays the moves: to watch falls, deaths, effects.</summary>
        public static void Watch(string pack, int index, string moves, float wait, int frames, float every)
        {
            var gc = GameController.Instance;
            gc.StartCoroutine(WatchRoutine(gc, pack, index, moves.Split(','), wait, frames, every));
        }

        static IEnumerator WatchRoutine(GameController gc, string pack, int index, string[] moves, float wait, int frames, float every)
        {
            yield return gc.PlaySolution(pack, index, new string[0], null);
            yield return new WaitForSeconds(wait);
            Burst(frames, every);
            yield return gc.PlayMoves(moves);
        }

        /// <summary>Loads level «index» of each pack, lets it settle and saves one frame per pack (Logs/rec/tour_pack.png).</summary>
        public static void Tour(string packs, int index, float wait)
        {
            var gc = GameController.Instance;
            gc.StartCoroutine(TourRoutine(gc, packs.Split(','), index, wait));
        }

        static IEnumerator TourRoutine(GameController gc, string[] packs, int index, float wait)
        {
            var dir = Path.Combine(Application.dataPath, "../Logs/rec");
            Directory.CreateDirectory(dir);
            foreach (var f in Directory.GetFiles(dir, "tour_*.png")) File.Delete(f);
            foreach (var p in packs)
            {
                int i = Mathf.Min(index, LevelDB.Load(p).Count - 1);
                yield return gc.PlaySolution(p, i, new string[0], null);
                yield return new WaitForSeconds(wait);
                yield return new WaitForEndOfFrame();
                var tex = ScreenCapture.CaptureScreenshotAsTexture();
                var small = Downscale(tex, 640);
                File.WriteAllBytes(Path.Combine(dir, $"tour_{p}.png"), small.EncodeToPNG());
                Destroy(tex);
                Destroy(small);
            }
            Debug.Log("TOUR DONE");
        }

        public static void Burst(int count, float every)
        {
            var go = new GameObject("Recorder");
            go.AddComponent<Recorder>().StartCoroutine(go.GetComponent<Recorder>().Run(count, every));
        }

        IEnumerator Run(int count, float every)
        {
            var dir = Path.Combine(Application.dataPath, "../Logs/rec");
            Directory.CreateDirectory(dir);
            foreach (var f in Directory.GetFiles(dir, "*.png")) File.Delete(f);
            for (int i = 0; i < count; i++)
            {
                yield return new WaitForEndOfFrame();
                var tex = ScreenCapture.CaptureScreenshotAsTexture();
                var small = Downscale(tex, 640);
                File.WriteAllBytes(Path.Combine(dir, $"rec_{i:000}.png"), small.EncodeToPNG());
                Destroy(tex);
                Destroy(small);
                yield return new WaitForSecondsRealtime(every);
            }
            Destroy(gameObject);
        }

        static Texture2D Downscale(Texture2D src, int width)
        {
            int h = Mathf.RoundToInt(src.height * (width / (float)src.width));
            var rt = RenderTexture.GetTemporary(width, h);
            Graphics.Blit(src, rt);
            var prev = RenderTexture.active;
            RenderTexture.active = rt;
            var dst = new Texture2D(width, h, TextureFormat.RGB24, false);
            dst.ReadPixels(new Rect(0, 0, width, h), 0, 0);
            dst.Apply();
            RenderTexture.active = prev;
            RenderTexture.ReleaseTemporary(rt);
            return dst;
        }
    }
}
