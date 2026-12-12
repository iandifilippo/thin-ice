using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// The packs grouped by mode (familias.gd): each mode has its normal pack and its manias. Normal packs are open;
    /// each mania opens when the pack it asks for is finished. "Unlock all" (Shop) opens everything.
    /// </summary>
    public static class Families
    {
        public class Family { public string id; public string[] packs; }

        static readonly Family[] All =
        {
            new() { id = "fam_clasico", packs = new[] { "facil", "intermedio", "dificil", "mania6", "mania7", "mania8", "mania9", "mania10", "mania12", "maestro" } },
            new() { id = "fam_aventura", packs = new[] { "despegue", "quiebre", "rebote", "sombra", "expedicion", "aventura", "volcan" } },
            new() { id = "fam_puentes", packs = new[] { "puentes", "puentes2", "troll" } },
            new() { id = "fam_resbaloso", packs = new[] { "resbaloso", "resbaloso2" } },
            new() { id = "fam_deshielo", packs = new[] { "deshielo", "deshielo2", "deshielo3" } },
            new() { id = "fam_pintura", packs = new[] { "pintura", "pintura2" } },
            new() { id = "fam_portales", packs = new[] { "portales", "portales2" } },
            new() { id = "fam_forja", packs = new[] { "forja", "forja2" } },
            new() { id = "fam_prismas", packs = new[] { "prismas", "prismas2" } },
            new() { id = "fam_cumbres", packs = new[] { "cumbres", "imanes", "cumbres2", "imanes2", "archipielago" } },
            new() { id = "fam_especial", packs = new[] { "relampago", "travesia", "mundial", "imposible" } },
        };

        public static readonly Family Tutorial = new() { id = "fam_tutorial", packs = new[] { "tutorial_bloque", "tutorial_cubo", "tutorial_pro" } };

        static readonly Dictionary<string, string> Requires = new()
        {
            ["puentes2"] = "puentes", ["troll"] = "puentes2", ["resbaloso2"] = "resbaloso", ["deshielo2"] = "deshielo", ["deshielo3"] = "deshielo2",
            ["pintura2"] = "pintura", ["portales2"] = "portales", ["forja2"] = "forja", ["prismas2"] = "prismas", ["cumbres2"] = "cumbres",
            ["imanes2"] = "imanes", ["archipielago"] = "imanes", ["travesia"] = "relampago", ["mundial"] = "dificil", ["imposible"] = "mundial",
        };

        static HashSet<string> existing;
        static bool Exists(string p) => (existing ??= new HashSet<string>(LevelDB.Packs.Where(x => x.Count > 0).Select(x => x.Id))).Contains(p);

        /// <summary>Every game pack (no tutorials, no "mios"): the ones whose stars count on the title screen.</summary>

        public static IEnumerable<Family> List() => All.Where(f => Packs(f).Any());
        public static string[] Packs(Family f) => f.packs.Where(Exists).ToArray();

        public static Family Of(string pack)
        {
            if (Tutorial.packs.Contains(pack)) return Tutorial;
            return All.FirstOrDefault(f => f.packs.Contains(pack));
        }

        /// <summary>The pack to finish before this one opens ("" = none).</summary>
        public static string Requirement(string pack) => Requires.TryGetValue(pack, out var p) && Exists(p) ? p : "";

        public static bool Open(string pack)
        {
            if (Shop.AllFree()) return true;
            var before = Requirement(pack);
            return before == "" || Complete(before);
        }

        /// <summary>Every level of the pack won (at least one star).</summary>
        public static bool Complete(string pack)
        {
            var list = LevelDB.Load(pack);
            return list.Count > 0 && list.All(l => Progress.Stars(pack, l) > 0);
        }
    }
}
