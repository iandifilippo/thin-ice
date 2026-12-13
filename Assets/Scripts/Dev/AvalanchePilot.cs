using System.Collections;
using System.Collections.Generic;
using System.IO;
using Newtonsoft.Json.Linq;
using UnityEngine;

namespace ThinIce
{
    /// <summary>Dev only: plays Avalanche by itself with the saved solutions, thinking a few seconds per level.</summary>
    public static class AvalanchePilot
    {
        static JObject sols;

        public static void Run(float think, float moveGap, int levels)
        {
            var gc = GameController.Instance;
            gc.StartCoroutine(Loop(gc, think, moveGap, levels));
        }

        static List<string> SolutionOf(Level l)
        {
            sols ??= JObject.Parse(File.ReadAllText(Path.Combine(Application.dataPath, "../Tools/solutions.json")));
            foreach (var kv in sols)
            {
                var list = LevelDB.Load(kv.Key);
                int i = list.IndexOf(l);
                if (i >= 0 && kv.Value is JArray arr && i < arr.Count) return arr[i].ToObject<List<string>>();
            }
            return null;
        }

        static IEnumerator Loop(GameController gc, float think, float gap, int levels)
        {
            gc.StartAvalanche();
            while (gc.Match == null) yield return null;   // THE MATCH IS MADE AFTER THE FADE
            for (int n = 0; n < levels; n++)
            {
                while (!gc.ReadyForMoves) { if (gc.Match == null || gc.Match.You.Out) yield break; yield return null; }
                var l = gc.CurrentLevel;
                var sol = SolutionOf(l);
                if (sol == null) { Debug.Log("PILOT no solution for " + l.Name); yield break; }
                yield return new WaitForSeconds(think);
                foreach (var m in sol)
                {
                    while (!gc.ReadyForMoves) { if (gc.CurrentLevel != l || gc.Match == null) break; yield return null; }
                    if (gc.CurrentLevel != l) break;
                    yield return gc.PlayMoves(new List<string> { m });
                    yield return new WaitForSeconds(gap);
                }
                Debug.Log($"PILOT solved {n + 1}: {l.Name} t={gc.Match?.Time:0}");
                while (gc.CurrentLevel == l && gc.Match != null && !gc.Match.You.Out) yield return null;
            }
        }
    }
}
