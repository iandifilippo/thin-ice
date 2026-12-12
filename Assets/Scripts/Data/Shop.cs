using System.Collections.Generic;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// The shop (ported 1:1 from tienda.gd): bought with crystals (❄). Every star won and every prism (orb) picked up in a
    /// won level gives a crystal. Three kinds: block metals (Skins), trails it leaves when rolling and skies (aurora colour).
    /// "Unlock everything" is for demos and tests: opens every pack and gives everything for free while on.
    /// </summary>
    public static class Shop
    {
        public class Item { public string id; public int precio; public Color color; public Color a, b; public bool hasSky; }

        public static readonly Item[] Trails =
        {
            new() { id = "estela_nada", precio = 0 },
            new() { id = "estela_nieve", precio = 40, color = new Color(0.9f, 0.96f, 1f) },
            new() { id = "estela_chispas", precio = 90, color = new Color(1f, 0.75f, 0.35f) },
            new() { id = "estela_morada", precio = 140, color = new Color(0.75f, 0.5f, 1f) },
            new() { id = "estela_arcoiris", precio = 220, color = Color.white },
        };
        public static readonly Item[] Skies =
        {
            new() { id = "cielo_normal", precio = 0 },
            new() { id = "cielo_esmeralda", precio = 60, a = new Color(0.3f, 1f, 0.6f), b = new Color(0.1f, 0.5f, 0.9f), hasSky = true },
            new() { id = "cielo_atardecer", precio = 110, a = new Color(1f, 0.55f, 0.3f), b = new Color(0.85f, 0.2f, 0.55f), hasSky = true },
            new() { id = "cielo_medianoche", precio = 160, a = new Color(0.45f, 0.5f, 1f), b = new Color(0.2f, 0.1f, 0.5f), hasSky = true },
            new() { id = "cielo_rosado", precio = 200, a = new Color(1f, 0.5f, 0.85f), b = new Color(0.5f, 0.3f, 1f), hasSky = true },
        };
        static readonly int[] MetalPrice = { 0, 30, 80, 150, 260, 260 };

        public static Item[] List(string kind)
        {
            if (kind == "estela") return Trails;
            if (kind == "cielo") return Skies;
            var metals = new Item[Skins.List.Length];
            for (int i = 0; i < metals.Length; i++) metals[i] = new Item { id = Skins.List[i].id, precio = MetalPrice[i] };
            return metals;
        }

        static string K(string key) => "tienda." + key;

        // ---------- UNLOCK EVERYTHING (TESTS) ----------

        public static bool AllFree() => PlayerPrefs.GetInt(K("todo_libre"), 0) == 1;

        public static void ToggleAllFree()
        {
            PlayerPrefs.SetInt(K("todo_libre"), AllFree() ? 0 : 1);
            PlayerPrefs.Save();
        }

        // ---------- CRYSTALS ----------

        public static int Crystals() => Progress.TotalStars() + Progress.OrbsTotal() - PlayerPrefs.GetInt(K("gastados"), 0);

        public static bool Has(string kind, int i) => i == 0 || AllFree() || PlayerPrefs.GetInt(K($"{kind}_{i}"), 0) == 1;

        /// <summary>Returns true if it could be bought.</summary>
        public static bool Buy(string kind, int i)
        {
            if (Has(kind, i)) return true;
            int price = List(kind)[i].precio;
            if (Crystals() < price) return false;
            PlayerPrefs.SetInt(K($"{kind}_{i}"), 1);
            PlayerPrefs.SetInt(K("gastados"), PlayerPrefs.GetInt(K("gastados"), 0) + price);
            PlayerPrefs.Save();
            return true;
        }

        /// <summary>What is worn of each kind (the metal is kept by Skins).</summary>
        public static int Worn(string kind)
        {
            if (kind == "metal") return Skins.Chosen();
            int i = PlayerPrefs.GetInt(K(kind + "_puesta"), 0);
            return i < List(kind).Length && Has(kind, i) ? i : 0;
        }

        public static void Wear(string kind, int i)
        {
            if (!Has(kind, i)) return;
            if (kind == "metal") { Skins.Choose(i); return; }
            PlayerPrefs.SetInt(K(kind + "_puesta"), i);
            PlayerPrefs.Save();
        }

        /// <summary>The sky worn: [aurora colour, second colour] or null for the pack's own.</summary>
        public static Color[] SkyColors()
        {
            var c = Skies[Worn("cielo")];
            return c.hasSky ? new[] { c.a, c.b } : null;
        }

        /// <summary>Erasing the progress also resets the shop (except "unlock everything").</summary>
        public static void Clear()
        {
            bool free = AllFree();
            foreach (var kind in new[] { "estela", "cielo", "metal" })
            {
                for (int i = 0; i < List(kind).Length; i++) PlayerPrefs.DeleteKey(K($"{kind}_{i}"));
                PlayerPrefs.DeleteKey(K(kind + "_puesta"));
            }
            PlayerPrefs.DeleteKey(K("gastados"));
            PlayerPrefs.DeleteKey("opciones.piel");
            PlayerPrefs.SetInt(K("todo_libre"), free ? 1 : 0);
            PlayerPrefs.Save();
        }
    }

    /// <summary>The block's metals (ported 1:1 from pieles.gd). Bought in the shop; the chosen one is saved.</summary>
    public static class Skins
    {
        public struct Skin { public string id; public Color claro, oscuro; }

        public static readonly Skin[] List =
        {
            new() { id = "piel_acero", claro = new Color(0.85f, 0.87f, 0.9f), oscuro = new Color(0.5f, 0.52f, 0.56f) },
            new() { id = "piel_cobre", claro = new Color(1f, 0.72f, 0.52f), oscuro = new Color(0.55f, 0.26f, 0.15f) },
            new() { id = "piel_titanio", claro = new Color(0.72f, 0.78f, 1f), oscuro = new Color(0.2f, 0.22f, 0.42f) },
            new() { id = "piel_oro", claro = new Color(1f, 0.9f, 0.58f), oscuro = new Color(0.66f, 0.46f, 0.12f) },
            new() { id = "piel_cromo", claro = new Color(0.97f, 0.98f, 1f), oscuro = new Color(0.72f, 0.74f, 0.78f) },
            new() { id = "piel_hierro", claro = new Color(0.48f, 0.48f, 0.5f), oscuro = new Color(0.08f, 0.08f, 0.09f) },
        };

        public static int Chosen()
        {
            int i = Mathf.Clamp(PlayerPrefs.GetInt("opciones.piel", 0), 0, List.Length - 1);
            return Free(i) ? i : 0;   // IN CASE THE PROGRESS WAS ERASED
        }

        public static void Choose(int i)
        {
            if (!Free(i)) return;
            PlayerPrefs.SetInt("opciones.piel", i);
            PlayerPrefs.Save();
        }

        public static bool Free(int i) => Shop.Has("metal", i);

        /// <summary>Paints the block with the chosen metal.</summary>
        public static void Apply(Material m) => ApplyIndex(m, Chosen());

        /// <summary>Paints with any metal (to see it in Settings before owning it).</summary>
        public static void ApplyIndex(Material m, int i)
        {
            if (m == null) return;
            var s = List[Mathf.Clamp(i, 0, List.Length - 1)];
            m.SetColor("_ColorClaro", s.claro);
            m.SetColor("_ColorOscuro", s.oscuro);
        }
    }
}
