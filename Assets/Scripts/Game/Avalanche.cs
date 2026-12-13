using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace ThinIce
{
    public enum AttackMode { Random, Attackers, KO, Badges }

    /// <summary>
    /// AVALANCHE (PRD §8.2), offline prototype: you against 15 bots ("echoes"). Pure rules, no Unity objects, driven by
    /// Update(dt) and a seed, so the same seed plays the same match (the base for the networked version).
    ///
    /// Every solved micro-level sends frost to a rival; incoming frost waits WarnTime seconds in a meter and then breaks
    /// that many layers of your ice floe, unless a level you solve first cancels it. A clean solve also mends one layer.
    /// A fall costs a layer. From TideStart every floe loses a layer every so often, so the match ends in about 5 minutes.
    /// Numbers tuned with a Python model of 300 matches per setting (median 5 min, first KO near 50 s).
    /// </summary>
    public class Avalanche
    {
        public const int Count = 16;
        public const int MaxLayers = 10;
        public const float WarnTime = 4f;
        public const float TideStart = 150f;
        const float TideFirst = 20f, TideMin = 8f;
        const float KoCredit = 10f;           // A KO GOES TO WHOEVER HIT LAST IN THE LAST 10 SECONDS

        public class Frost { public int Amount; public int From; public float At; }

        public class Player
        {
            public int Id;
            public string Name;
            public bool Bot;
            public float Skill;              // BOTS: 1 = AVERAGE, LOWER = FASTER
            public int Layers = MaxLayers;
            public int Badges, KOs, Solved, Combo, Sent;
            public bool Out;
            public int Place;                // 1 = WINNER (SET WHEN OUT, OR AT THE END)
            public float OutAt;
            public readonly List<Frost> Incoming = new();
            public int LastHitBy = -1;
            public float LastHitAt = -99f;
            public int Target = -1;          // WHO THEIR FROST GOES TO NOW
            public AttackMode Mode;
            // BOTS ONLY
            public int Par;
            public float Due;
            public int LastCancelled, LastTo = -1;   // WHAT THE LAST SOLVE DID (FOR THE "+3 ❄ TO X" MESSAGE)
            public int Pending => Incoming.Sum(f => f.Amount);
            public float Multiplier => 1f + 0.25f * Mathf.Min(Badges, 4);
        }

        /// <summary>Something worth showing: a KO, an attack, the tide.</summary>
        public struct Event { public string Kind; public int A, B, Amount; }

        public readonly Player[] Players = new Player[Count];
        public float Time { get; private set; }
        public int Alive { get; private set; } = Count;
        public bool Over { get; private set; }
        public Player You => Players[0];
        public readonly Queue<Event> Events = new();
        public float NextTide { get; private set; } = TideStart;

        readonly System.Random rng;
        readonly int seed;

        static readonly string[] BotNames =
        {
            "Nieve", "Pingu", "Glaciar", "Brisa", "Escarcha", "Iglú", "Témpano", "Aurora", "Polar", "Copito",
            "Ventisca", "Morsa", "Foca", "Cristal", "Granizo", "Yeti", "Norte", "Krill", "Orca", "Alud",
        };

        public Avalanche(int seed, string yourName)
        {
            this.seed = seed;
            rng = new System.Random(seed);
            var names = BotNames.OrderBy(_ => rng.Next()).ToList();
            for (int i = 0; i < Count; i++)
            {
                var p = new Player { Id = i, Bot = i > 0, Name = i == 0 ? yourName : names[i - 1] };
                if (p.Bot)
                {
                    // A SPREAD OF BOTS: A FEW QUICK ONES, MOST AVERAGE, SOME SLOW (THE FIRST KOs)
                    p.Skill = 0.8f + (float)rng.NextDouble() * 0.85f;
                    double m = rng.NextDouble();
                    p.Mode = m < 0.25 ? AttackMode.KO : m < 0.4 ? AttackMode.Attackers : m < 0.5 ? AttackMode.Badges : AttackMode.Random;
                    p.Par = ParAt(0f);
                    p.Due = SolveTime(p, p.Par);
                }
                Players[i] = p;
            }
            You.Mode = AttackMode.Random;
            foreach (var p in Players) p.Target = PickTarget(p);
        }

        // ---------- THE LEVELS GET LONGER WITH THE MINUTES (PRD: 0-2 PAR 5-8, 2-4 PAR 7-11, 4+ PAR 9-14) ----------

        public static (int lo, int hi) ParBand(float t) => t < 120f ? (4, 8) : t < 240f ? (6, 11) : (8, 14);

        int ParAt(float t) { var (lo, hi) = ParBand(t); return rng.Next(lo, hi + 1); }

        /// <summary>A target time for a level: under it, the solve is "fast" and sends one more.</summary>
        public static float TargetTime(int par) => 2f + par * 1.1f;

        float SolveTime(Player p, int par)
        {
            // LOG-NORMAL AROUND (THINKING + PAR MOVES), LIKE REAL SOLVE TIMES
            double g = Math.Sqrt(-2 * Math.Log(1 - rng.NextDouble())) * Math.Cos(2 * Math.PI * rng.NextDouble());
            return (3f + par * 1.3f) * p.Skill * (float)Math.Exp(0.35 * g);
        }

        // ---------- THE CLOCK ----------

        public void Update(float dt)
        {
            if (Over) return;
            Time += dt;
            if (Time >= NextTide)
            {
                Events.Enqueue(new Event { Kind = "tide" });
                foreach (var p in Players.Where(p => !p.Out).ToList()) Damage(p, 1, -1);
                int minutes = (int)((Time - TideStart) / 60f);
                NextTide = Time + Mathf.Max(TideMin, TideFirst - 2f * minutes);
            }
            foreach (var p in Players)
            {
                if (p.Out) continue;
                for (int i = p.Incoming.Count - 1; i >= 0; i--)
                {
                    var f = p.Incoming[i];
                    if (Time < f.At) continue;
                    p.Incoming.RemoveAt(i);
                    Damage(p, f.Amount, f.From);
                    if (p.Out) break;
                }
                if (p.Out || !p.Bot || Time < p.Due) continue;
                BotTurn(p);
            }
            // TARGETS FOLLOW THE MATCH (THE WEAKEST CHANGES, ATTACKERS COME AND GO)
            foreach (var p in Players)
                if (!p.Out && (p.Target < 0 || Players[p.Target].Out || p.Mode != AttackMode.Random)) p.Target = PickTarget(p);
            if (Alive <= 1) Finish();
        }

        void BotTurn(Player p)
        {
            int par = p.Par;
            if (rng.NextDouble() < 0.05 + 0.05 * p.Skill)
            {
                // FELL IN THE WATER: A LAYER, AND THE LEVEL AGAIN (FASTER, IT KNOWS IT NOW)
                p.Combo = 0;
                Damage(p, 1, -1);
                p.Due = Time + 1.2f + SolveTime(p, par) * 0.6f;
                return;
            }
            bool inPar = rng.NextDouble() < 0.75 / p.Skill;
            bool fast = rng.NextDouble() < 0.25 / p.Skill;
            Solve(p, inPar, fast, true);
            p.Par = ParAt(Time);
            p.Due = Time + SolveTime(p, p.Par);
        }

        // ---------- YOU ----------

        /// <summary>You solved a micro-level. Returns the frost it sent (after cancelling what was coming).</summary>
        public int YouSolved(int moves, int par, float seconds, bool clean)
        {
            if (You.Out || Over) return 0;
            if (!clean) You.Combo = 0;
            return Solve(You, moves <= par, seconds <= TargetTime(par), clean);
        }

        /// <summary>You fell into the water: one layer and the combo.</summary>
        public void YouFell()
        {
            if (You.Out || Over) return;
            You.Combo = 0;
            Damage(You, 1, -1);
        }

        /// <summary>Restart or undo: no layer, but the chain of clean solves is broken.</summary>
        public void YouBrokeCombo() => You.Combo = 0;

        public void CycleMode(int step)
        {
            int n = Enum.GetValues(typeof(AttackMode)).Length;
            You.Mode = (AttackMode)(((int)You.Mode + step + n) % n);
            You.Target = PickTarget(You);
        }

        // ---------- RULES ----------

        int Solve(Player p, bool inPar, bool fast, bool clean)
        {
            p.Solved++;
            p.Combo++;
            int send = (inPar ? 1 : 0) + (fast ? 1 : 0) + (p.Combo >= 4 ? 1 : 0);
            send = Mathf.FloorToInt(send * p.Multiplier);
            if (clean) p.Layers = Mathf.Min(MaxLayers, p.Layers + 1);
            // WHAT IS COMING IS CANCELLED FIRST (THE OLDEST FIRST)
            p.Incoming.Sort((a, b) => a.At.CompareTo(b.At));
            int cancelled = 0;
            while (send > 0 && p.Incoming.Count > 0)
            {
                var f = p.Incoming[0];
                int c = Mathf.Min(f.Amount, send);
                f.Amount -= c; send -= c; cancelled += c;
                if (f.Amount == 0) p.Incoming.RemoveAt(0);
            }
            p.LastCancelled = cancelled;
            p.LastTo = -1;
            if (cancelled > 0) Events.Enqueue(new Event { Kind = "cancel", A = p.Id, Amount = cancelled });
            if (send <= 0) return 0;
            if (p.Target < 0 || Players[p.Target].Out) p.Target = PickTarget(p);
            if (p.Target < 0) return 0;
            var target = Players[p.Target];
            target.Incoming.Add(new Frost { Amount = send, From = p.Id, At = Time + WarnTime });
            p.Sent += send;
            p.LastTo = target.Id;
            Events.Enqueue(new Event { Kind = "attack", A = p.Id, B = target.Id, Amount = send });
            return send;
        }

        void Damage(Player p, int amount, int from)
        {
            if (p.Out || amount <= 0) return;
            p.Layers -= amount;
            if (from >= 0) { p.LastHitBy = from; p.LastHitAt = Time; }
            if (p.Layers > 0) return;
            p.Layers = 0;
            p.Out = true;
            p.OutAt = Time;
            p.Place = Alive;
            p.Incoming.Clear();
            Alive--;
            int killer = p.LastHitBy >= 0 && Time - p.LastHitAt <= KoCredit && !Players[p.LastHitBy].Out ? p.LastHitBy : -1;
            if (killer >= 0)
            {
                var k = Players[killer];
                k.KOs++;
                // THE BADGES OF THE FALLEN GO TO WHOEVER SANK THEM (HALF, AT LEAST ONE)
                k.Badges += 1 + p.Badges / 2;
            }
            Events.Enqueue(new Event { Kind = "ko", A = p.Id, B = killer });
        }

        void Finish()
        {
            Over = true;
            foreach (var p in Players.Where(p => !p.Out)) p.Place = 1;
        }

        public int PickTarget(Player p)
        {
            var c = Players.Where(o => !o.Out && o.Id != p.Id).ToList();
            if (c.Count == 0) return -1;
            List<Player> best;
            switch (p.Mode)
            {
                case AttackMode.KO:
                    int low = c.Min(o => o.Layers - o.Pending);
                    best = c.Where(o => o.Layers - o.Pending == low).ToList();
                    break;
                case AttackMode.Badges:
                    int most = c.Max(o => o.Badges);
                    best = c.Where(o => o.Badges == most).ToList();
                    break;
                case AttackMode.Attackers:
                    best = c.Where(o => o.Target == p.Id).ToList();
                    if (best.Count == 0) best = c;
                    break;
                default:
                    // RANDOM KEEPS ITS TARGET UNTIL IT IS GONE (OTHERWISE IT WOULD JUMP EVERY FRAME)
                    if (p.Target >= 0 && !Players[p.Target].Out && p.Target != p.Id) return p.Target;
                    best = c;
                    break;
            }
            // KEEP THE CURRENT ONE IF IT IS STILL AMONG THE BEST (NO FLICKER); TIES ARE BROKEN AT RANDOM, NEVER BY ORDER
            if (best.Any(o => o.Id == p.Target)) return p.Target;
            return best[rng.Next(best.Count)].Id;
        }

        /// <summary>The micro-level sequence: everyone gets the same one (n = how many you have solved).</summary>
        public Level LevelFor(int n, float time) => MicroLevels.Pick(seed, n, ParBand(time));
    }

    /// <summary>
    /// The micro-levels: small classic levels with turn-based mechanics only (PRD §8.1.6), par 4-14, taken from the packs
    /// and kept in bands by par. Same seed and n = same level.
    /// </summary>
    public static class MicroLevels
    {
        static readonly string[] Packs = { "mania6", "mania7", "mania8", "facil", "resbaloso", "deshielo", "pintura", "portales", "forja", "prismas" };
        static List<Level> all;

        static List<Level> All
        {
            get
            {
                if (all != null) return all;
                all = new List<Level>();
                foreach (var p in Packs)
                    foreach (var l in LevelDB.Load(p))
                        if (!l.IsEdge && l.Message == null && l.TimeLimit <= 0 && !l.NoFall && l.Par >= 4 && l.Par <= 14
                            && !l.NeedsUnportedMechanics() && Fits(l))
                            all.Add(l);
                return all;
            }
        }

        public static int Total => All.Count;

        /// <summary>At most 10 x 8 tiles once the empty rows and columns are left out (PRD: 5x5 to 8x8 boards).</summary>
        static bool Fits(Level l)
        {
            var b = Bounds(l);
            return b.width <= 10 && b.height <= 8;
        }

        /// <summary>The rectangle the tiles really use (cells).</summary>
        public static RectInt Bounds(Level l)
        {
            int x0 = int.MaxValue, x1 = -1, z0 = int.MaxValue, z1 = -1;
            for (int z = 0; z < l.Rows.Length; z++)
                for (int x = 0; x < l.Rows[z].Length; x++)
                    if (l.Rows[z][x] != '.') { x0 = Mathf.Min(x0, x); x1 = Mathf.Max(x1, x); z0 = Mathf.Min(z0, z); z1 = Mathf.Max(z1, z); }
            return x1 < 0 ? new RectInt(0, 0, 0, 0) : new RectInt(x0, z0, x1 - x0 + 1, z1 - z0 + 1);
        }

        public static Level Pick(int seed, int n, (int lo, int hi) band)
        {
            var pool = All.Where(l => l.Par >= band.lo && l.Par <= band.hi).ToList();
            if (pool.Count == 0) pool = All;
            // A STABLE ORDER, THEN A SEEDED SHUFFLE: THE n-TH LEVEL OF A MATCH IS THE SAME FOR EVERYONE
            var r = new System.Random(seed * 7919 + n * 104729 + band.lo);
            return pool[r.Next(pool.Count)];
        }
    }
}
