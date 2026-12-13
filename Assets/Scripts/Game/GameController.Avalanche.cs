using System.Collections;
using UnityEngine;
using UnityEngine.InputSystem;

namespace ThinIce
{
    /// <summary>
    /// The Avalanche mode inside the game (PRD §8.2): the normal board plays the micro-levels one after another with no
    /// fades; every solve sends frost through the match, every fall costs a layer, and when the last layer goes the
    /// whole floe breaks up and sinks with the block.
    /// </summary>
    public partial class GameController
    {
        Avalanche match;
        AvalancheHud ahud;
        Level microLevel;
        int microN;
        bool microClean = true;      // NO FALL, RESTART OR UNDO IN THIS LEVEL: IT MENDS A LAYER AND KEEPS THE CHAIN
        bool noFade;                 // THE NEXT LOAD GOES STRAIGHT ON, WITHOUT FADING TO BLACK
        bool matchLive;              // AFTER THE COUNTDOWN
        bool matchEnded;

        public bool InAvalanche => match != null;
        // FOR THE DEV AUTOPILOT
        public Level CurrentLevel => level;
        public bool ReadyForMoves => match != null && matchLive && !matchEnded && state == PlayState.Playing && !busy && !loading && !block.Appearing;
        public Avalanche Match => match;

        /// <summary>Starts a match against 15 echoes.</summary>
        public void StartAvalanche()
        {
            if (loading) return;
            StartCoroutine(StartAvalancheRoutine());
        }

        IEnumerator StartAvalancheRoutine()
        {
            yield return hud.FadeOut();
            if (match != null) EndAvalanche();
            menu.Close();
            if (ahud == null)
            {
                ahud = AvalancheHud.Create();
                ahud.Again += () => { if (matchEnded && !loading) StartAvalanche(); };
                ahud.Leave += () => { if (!loading) StartCoroutine(LeaveToMenu()); };
            }
            match = new Avalanche(System.Environment.TickCount & 0x7fffffff, Texts.T("tu"));
            microN = 0;
            microLevel = match.LevelFor(0, 0f);
            microClean = true;
            matchLive = matchEnded = false;
            pack = "avalancha";
            index = 0;
            ahud.Begin(match);
            yield return LoadLevel();
            ShowMicroTitle();
            yield return ahud.Countdown();
            matchLive = true;
        }

        /// <summary>
        /// The micro-level sits in the free space between your floe (left) and the rivals (right, about a fifth of the
        /// screen): the view is wider than the board and its centre moves right, so the board shows left of centre.
        /// </summary>
        void FocusMicro()
        {
            var b = MicroLevels.Bounds(level);
            float w = Mathf.Max(b.width, 6) / 0.66f;
            float d = Mathf.Max(b.height, 5) / 0.8f;
            var centre = new Vector3(b.x + b.width / 2f + w * 0.075f, 0f, -(b.y + b.height / 2f) - 0.3f);
            cam.Focus(centre, w, d);
        }

        void EndAvalanche()
        {
            match = null;
            matchLive = matchEnded = false;
            if (ahud != null) ahud.Hide();
        }

        void ShowMicroTitle() => hud.SetModeLine(Texts.T("avalancha"), Texts.Format("av_nivel", microN + 1));

        void AvalancheUpdate()
        {
            if (!matchLive || matchEnded) { ahud.Refresh(); return; }
            match.Update(Time.deltaTime);
            while (match.Events.Count > 0) ahud.Event(match.Events.Dequeue());
            ahud.Refresh();
            if (match.You.Out) { matchEnded = true; StartCoroutine(SinkFloe()); }
            else if (match.Over) { matchEnded = true; StartCoroutine(WinMatch()); }
        }

        /// <summary>Keys of the mode. True = the key was used here (the rest of the input is skipped).</summary>
        bool AvalancheKeys(Keyboard kb, Gamepad gp)
        {
            if (matchEnded)
            {
                if (Pressed(kb?.enterKey) || Pressed(kb?.spaceKey) || Pressed(gp?.buttonSouth)) ahud.PressAgain();
                return true;
            }
            if (!matchLive) return true;
            int step = (Pressed(kb?.eKey) || Pressed(gp?.rightTrigger) ? 1 : 0) - (Pressed(kb?.qKey) || Pressed(gp?.leftTrigger) ? 1 : 0);
            if (step != 0)
            {
                match.CycleMode(step);
                Sfx.Play("interruptor", 1.3f, 0.6f);
                ahud.Refresh();
                return true;
            }
            return false;
        }

        void AvalancheWin()
        {
            state = PlayState.Won;
            block.StartCoroutine(block.SinkIntoGoal());
            tiles[goal].Celebrate();
            Sfx.Play("estrella", 1.5f);
            int sent = match.YouSolved(moves, level.Par, clock, microClean);
            var you = match.You;
            ahud.Solved(sent, you.LastTo >= 0 ? match.Players[you.LastTo].Name : "", you.LastCancelled, you.Combo);
            if (sent > 0) cam.Shake(0.03f);
            StartCoroutine(NextMicro());
        }

        IEnumerator NextMicro()
        {
            yield return new WaitForSeconds(0.55f);
            if (match == null || matchEnded) yield break;
            microN++;
            microLevel = match.LevelFor(microN, match.Time);
            microClean = true;
            index = microN;
            noFade = true;
            yield return LoadLevel();
            ShowMicroTitle();
        }

        /// <summary>KO: the floe breaks from the block outwards and everything sinks; then the result.</summary>
        IEnumerator SinkFloe()
        {
            if (moveRoutine != null) { StopCoroutine(moveRoutine); moveRoutine = null; }
            state = PlayState.Leaving;
            busy = true;
            hud.Defeat("");
            Sfx.Play("rotura", 0.6f);
            cam.Shake(0.12f);
            var centre = new Vector2(block.X, block.Z);
            foreach (var kv in tiles)
            {
                float d = Vector2.Distance(kv.Key, centre);
                var t = kv.Value;
                StartCoroutine(Later(0.05f + d * 0.06f, () => { if (t) t.Collapse(); }));
            }
            if (block.gameObject.activeSelf)
                yield return block.Fall(null, Vector3.zero, WaterY, () =>
                {
                    var at = new Vector3(block.transform.position.x, WaterY + 0.05f, block.transform.position.z);
                    Effects.Splash(null, at);
                    Sfx.Play("salpicadura", 0.85f);
                });
            yield return new WaitForSeconds(0.9f);
            busy = false;
            ahud.ShowEnd(false);
        }

        IEnumerator WinMatch()
        {
            state = PlayState.Leaving;
            Sfx.Play("estrella", 1f);
            cam.LeanTo(block.transform.position, 0.3f);
            yield return new WaitForSeconds(0.8f);
            ahud.ShowEnd(true);
        }

        static IEnumerator Later(float delay, System.Action a)
        {
            yield return new WaitForSeconds(delay);
            a();
        }
    }
}
