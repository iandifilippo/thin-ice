using UnityEditor;

namespace ThinIce.EditorTools
{
    public static class ThinIceMenu
    {
        [MenuItem("ThinIce/Run all solutions")]
        static void RunAll() => Run("all");

        [MenuItem("ThinIce/Run solutions (classic packs)")]
        static void RunClassic() => Run("tutorial_bloque,facil,intermedio,dificil,puentes,troll,mania6,resbaloso,deshielo,pintura,portales,forja,prismas");

        /// <summary>Runs only the packs listed (comma separated) in Tools/run-packs.txt.</summary>
        [MenuItem("ThinIce/Run solutions (Tools/run-packs.txt)")]
        static void RunListed() => Run(System.IO.File.ReadAllText("Tools/run-packs.txt").Trim());

        static void Run(string packs)
        {
            EditorPrefs.SetString(Dev.SolutionRunner.PrefKey, packs);
            EditorApplication.isPlaying = true;
        }
    }
}
