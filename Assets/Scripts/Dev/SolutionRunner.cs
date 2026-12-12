#if UNITY_EDITOR
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Text;
using Newtonsoft.Json.Linq;
using UnityEngine;

namespace ThinIce.Dev
{
    /// <summary>
    /// Editor-only check: plays the saved solutions of the Godot version (Tools/solutions.json) on every playable pack
    /// and writes the result to Logs/solutions-report.txt. Started from the menu ThinIce/Run all solutions.
    /// </summary>
    public class SolutionRunner : MonoBehaviour
    {
        public const string PrefKey = "ThinIce.RunSolutions";

        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        static void Init()
        {
            var packs = UnityEditor.EditorPrefs.GetString(PrefKey, "");
            if (string.IsNullOrEmpty(packs)) return;
            UnityEditor.EditorPrefs.DeleteKey(PrefKey);
            var go = new GameObject("SolutionRunner");
            go.AddComponent<SolutionRunner>().StartCoroutine(go.GetComponent<SolutionRunner>().Run(packs));
        }

        /// <summary>Runs a coroutine (and the ones it yields) to the end right now, without waiting for frames.</summary>
        static void Drive(IEnumerator root)
        {
            var stack = new Stack<IEnumerator>();
            stack.Push(root);
            int guard = 0;
            while (stack.Count > 0)
            {
                if (++guard > 2_000_000) throw new System.Exception("Drive: a coroutine never ends");
                var top = stack.Peek();
                if (!top.MoveNext()) { stack.Pop(); continue; }
                if (top.Current is IEnumerator inner) stack.Push(inner);
            }
        }

        IEnumerator Run(string packList)
        {
            while (GameController.Instance == null) yield return null;
            yield return null;
            GameController.FastMode = true;
            QualitySettings.vSyncCount = 0;
            Application.runInBackground = true;   // KEEPS GOING WITH UNITY IN THE BACKGROUND
            Application.targetFrameRate = -1;
            var sols = JObject.Parse(File.ReadAllText(Path.Combine(Application.dataPath, "../Tools/solutions.json")));
            var report = new StringBuilder();
            var path = Path.Combine(Application.dataPath, "../Logs/solutions-report.txt");
            File.WriteAllText(path, "RUNNING...\n");
            int ok = 0, total = 0;
            foreach (var p in LevelDB.Packs)
            {
                if (packList != "all" && !packList.Split(',').Contains(p.Id)) continue;
                if (!p.Playable || sols[p.Id] is not JArray list) { report.AppendLine($"{p.Id}: skipped"); continue; }
                int pOk = 0, pTotal = 0;
                var fails = new List<string>();
                for (int i = 0; i < Mathf.Min(list.Count, p.Count); i++)
                {
                    if (list[i] is not JArray sol || sol.Count == 0) continue;
                    var moves = new List<string>();
                    foreach (var m in sol) moves.Add((string)m);
                    bool won = false; string info = "";
                    Drive(GameController.Instance.PlaySolution(p.Id, i, moves, (w, s) => { won = w; info = s; }));
                    pTotal++;
                    if (won) pOk++; else fails.Add($"  #{i + 1} {LevelDB.Load(p.Id)[i].Name}: {info}");
                    // PARTIAL RESULTS ARE KEPT EVEN IF PLAY MODE IS STOPPED
                    File.AppendAllText(path, $"{p.Id} #{i + 1}: {(won ? "ok" : "FAIL " + info)}\n");
                    // EVERY FEW LEVELS UNITY GETS A FRAME, SO THE WINDOW DOES NOT LOOK FROZEN
                    if (pTotal % 10 == 0) yield return null;
                }
                ok += pOk; total += pTotal;
                report.AppendLine($"{p.Id}: {pOk}/{pTotal}");
                yield return null;
                foreach (var f in fails) report.AppendLine(f);
            }
            report.Insert(0, $"SOLUTIONS {ok}/{total}\n");
            File.WriteAllText(path, report.ToString());
            Debug.Log(report.ToString());
            GameController.FastMode = false;
            UnityEditor.EditorApplication.isPlaying = false;
        }
    }

    static class Extensions
    {
        public static bool Contains(this string[] a, string s) => System.Array.IndexOf(a, s) >= 0;
    }
}
#endif
