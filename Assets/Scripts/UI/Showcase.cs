using System.Collections;
using System.Collections.Generic;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// The menu's background (vitrina.gd): the game's night with a small ice island and the steel block standing on it.
    /// The camera circles it slowly; the island stays on the right of the screen, the menu goes on the left.
    /// The shop uses it to show live what is being looked at: the metal on the block, the trail with the block rolling.
    /// </summary>
    public class Showcase : MonoBehaviour
    {
        static readonly string[] Island = { ".NNH.", "NNHGN", "HNNNM", ".GHN." };
        const float Side = 3.6f;   // HOW FAR THE ISLAND SITS TO THE RIGHT (0 = CENTRED)

        Camera cam;
        Block block;
        float turn = 0.6f;
        readonly List<Tile> tiles = new();

        public static Showcase Create(Transform parent, Camera cam)
        {
            var s = new GameObject("Showcase").AddComponent<Showcase>();
            s.transform.SetParent(parent, false);
            s.cam = cam;
            return s;
        }

        Transform root;

        // EACH TIME THE MENU OPENS THE ISLAND RISES FROM THE WATER AGAIN (IN GODOT THE MENU SCENE LOADS AGAIN)
        void Build()
        {
            if (root) Destroy(root.gameObject);
            tiles.Clear();
            trailShown = -1;
            rolling = null;
            // GODOT CENTRES THE ISLAND ON ITS MIDDLE CELL AND PUTS THE TILE TOPS AT 0.15
            root = new GameObject("Island").transform;
            root.SetParent(transform, false);
            int rows = Island.Length, cols = Island[0].Length;
            root.localPosition = new Vector3(-((cols - 1) / 2f + 0.5f), 0.15f, (rows - 1) / 2f + 0.5f);
            int n = 0;
            for (int z = 0; z < rows; z++)
                for (int x = 0; x < cols; x++)
                {
                    char c = Island[z][x];
                    if (c == '.') continue;
                    var t = new GameObject($"Tile {x},{z}").AddComponent<Tile>();
                    t.transform.SetParent(root, false);
                    t.Configure(c, new Vector2Int(x, z), 0);
                    t.Enter(0.15f + n * 0.04f);   // THEY RISE FROM THE WATER ONE AFTER ANOTHER
                    tiles.Add(t);
                    n++;
                }
            block = Block.Create(root);
            block.name = "Showcase block";
            block.Floor = 0;
            block.Place(1, 1, Orientation.S);
            block.transform.localPosition = block.transform.position;   // Place WORKS IN WORLD UNITS; THE ISLAND IS SHIFTED
            StartCoroutine(Pop());
        }

        IEnumerator Pop()
        {
            var t = block.transform;
            t.localScale = Vector3.one * 0.05f;
            yield return new WaitForSeconds(1.1f);
            for (float k = 0; k < 0.35f; k += Time.deltaTime)
            {
                t.localScale = Vector3.one * Mathf.LerpUnclamped(0.05f, 1f, Tw.BackOut(k / 0.35f));
                yield return null;
            }
            t.localScale = Vector3.one;
        }

        void OnEnable()
        {
            Build();
            if (cam) Place(turn);
        }

        void LateUpdate()
        {
            turn += Time.deltaTime * 0.06f;
            Place(turn);
        }

        // THE CAMERA CIRCLES THE ISLAND LOW, ALMOST AT WATER LEVEL, AND LOOKS AT A POINT ON ITS LEFT
        void Place(float a)
        {
            if (cam == null) return;
            cam.orthographic = false;
            cam.fieldOfView = 50f;
            const float far = 8.5f;
            var pos = new Vector3(Mathf.Sin(a) * far, 2.6f, -Mathf.Cos(a) * far);
            var right = new Vector3(Mathf.Cos(a), 0, Mathf.Sin(a));
            cam.transform.position = transform.position + pos;
            cam.transform.LookAt(transform.position + new Vector3(0, 0.9f, 0) - right * Side, Vector3.up);
        }

        /// <summary>Settings and shop: the island's block wears the metal being looked at (even if locked).</summary>
        public void ShowMetal(int i) => block.ApplySkin(i);

        // ---------- SHOP: THE TRAIL IS SHOWN WITH THE BLOCK ROLLING ----------

        Coroutine rolling;
        int trailShown = -1;
        Vector3 basePos;
        Quaternion baseRot;

        /// <summary>i = the trail looked at (-1 = none: the block stands still). It lies down to one side and stands up again, leaving the trail.</summary>
        public void ShowTrail(int i)
        {
            if (block == null || i == trailShown) return;
            if (trailShown < 0) { basePos = block.transform.localPosition; baseRot = block.transform.localRotation; }
            trailShown = i;
            if (rolling != null) StopCoroutine(rolling);
            block.transform.localPosition = basePos;
            block.transform.localRotation = baseRot;
            if (i >= 0) rolling = StartCoroutine(Roll());
        }

        IEnumerator Roll()
        {
            var t = block.transform;
            var pivot = basePos + new Vector3(0.5f, -1f, 0f);   // THE BOTTOM EDGE ON THE ICE SIDE
            var axis = Vector3.Cross(Vector3.up, Vector3.right);
            while (true)
            {
                yield return new WaitForSeconds(0.5f);
                DropTrail();
                for (float k = 0; k < 0.32f; k += Time.deltaTime) { Tip(t, pivot, axis, Tw.Sine(k / 0.32f) * 90f); yield return null; }
                Tip(t, pivot, axis, 90f);
                yield return new WaitForSeconds(0.5f);
                DropTrail();
                for (float k = 0; k < 0.32f; k += Time.deltaTime) { Tip(t, pivot, axis, 90f - Tw.Sine(k / 0.32f) * 90f); yield return null; }
                Tip(t, pivot, axis, 0f);
            }
        }

        void Tip(Transform t, Vector3 pivot, Vector3 axis, float deg)
        {
            var q = Quaternion.AngleAxis(-deg, axis);   // GODOT ROTATES COUNTER-CLOCKWISE; Z IS MIRRORED HERE
            t.localRotation = q * baseRot;
            t.localPosition = pivot + q * (basePos - pivot);
        }

        void DropTrail()
        {
            if (trailShown <= 0) return;
            var item = Shop.Trails[trailShown];
            Effects.Trail(transform, transform.InverseTransformPoint(block.transform.position), item.color, item.id == "estela_arcoiris");
        }
    }
}
