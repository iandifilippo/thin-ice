using System.Collections;
using System.Collections.Generic;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// The camera (ported 1:1 from camara.gd). Classic packs: fixed perspective camera, every level framed as if it were
    /// at least 13 x 8 tiles. EDGE packs: isometric (orthographic) view from the side; small levels stay still and whole,
    /// big ones follow the cube. Shakes on hits and leans towards a point (a fall, the goal).
    /// </summary>
    [RequireComponent(typeof(Camera))]
    public class GameCamera : MonoBehaviour
    {
        const float RefWidth = 13f;
        const float RefDepth = 8f;
        const float Margin = 0.5f;
        // GODOT DIRECCION (0, 0.7, 0.6) AND DIRECCION_EDGE (0.38, 1.05, 0.95), WITH Z FLIPPED FOR UNITY
        static readonly Vector3 Dir = new(0f, 0.7f, -0.6f);
        static readonly Vector3 DirEdge = new(0.38f, 1.05f, -0.95f);

        public Vector3 Centre;
        Camera cam;
        float fixedDistance = 10f;
        float width = RefWidth, depth = RefDepth;
        float shake;
        Vector3 basePos;
        Vector3 look, lookSet;
        float near, nearSet;
        Coroutine lean;
        Block target;
        bool still;
        List<Vector3> points = new();
        Vector3 restPos;
        int lastW, lastH;
        // THE LEVEL'S EXTENT ON THE SCREEN PLANE (bx, by): THE FOLLOWING CAMERA NEVER SHOWS MORE VOID THAN IT MUST
        Vector3 bx, by;
        float x0, x1, y0, y1;
        bool bounded;

        public Camera Cam => cam;

        void Awake()
        {
            cam = GetComponent<Camera>();
            cam.fieldOfView = 50f;   // NARROWER THAN GODOT'S 75: THE BOARD EDGES DO NOT STRETCH, IT READS AS A DIORAMA
            cam.nearClipPlane = 0.05f;
            cam.farClipPlane = 400f;
        }

        /// <summary>Points the camera at the board centre (Godot enfocar).</summary>
        public void Focus(Vector3 centre, float w, float d)
        {
            Centre = centre;
            width = Mathf.Max(w, RefWidth);
            depth = Mathf.Max(d, RefDepth);
            Place();
        }

        /// <summary>EDGE packs: isometric view that frames the level (points) or follows the cube. null = fixed camera again.</summary>
        public void Follow(Block block, List<Vector3> framePoints)
        {
            target = block;
            cam.orthographic = block != null;
            // BACK TO THE FIXED CAMERA: PLACE IT AGAIN, OR IT KEEPS THE FAR ISOMETRIC DISTANCE OF THE LAST EDGE LEVEL
            if (block == null) { Place(); return; }
            points = framePoints ?? new List<Vector3>();
            Frame();
        }

        Vector3 PointOf(Block b) => new(b.transform.position.x, b.Floor * 0.6f, b.transform.position.z);

        /// <summary>The followed point, moved so the view stays over the level (if the level is wider than the view).</summary>
        Vector3 Bound(Vector3 p)
        {
            if (!bounded) return p;
            float hh = cam.orthographicSize, hw = hh * cam.aspect;
            float px = Vector3.Dot(p, bx), py = Vector3.Dot(p, by);
            // A LITTLE ROOM AT THE TOP FOR THE NAME AND COUNTERS, AT THE BOTTOM FOR THE MESSAGES
            float lx = x0 - 0.6f + hw, rx = x1 + 0.6f - hw;
            float ly = y0 - 1.2f + hh, ry = y1 + 1.6f - hh;
            px = lx > rx ? (x0 + x1) / 2f : Mathf.Clamp(px, lx, rx);
            py = ly > ry ? (y0 + y1) / 2f : Mathf.Clamp(py, ly, ry);
            return bx * px + by * py;
        }

        void Frame()
        {
            still = false;
            bounded = false;
            cam.orthographicSize = 12f / 2f;   // GODOT size IS THE WHOLE HEIGHT
            Centre = PointOf(target);
            if (points.Count > 0)
            {
                var rot = Quaternion.LookRotation(-DirEdge.normalized, Vector3.up);
                bx = rot * Vector3.right; by = rot * Vector3.up;
                float aspect = cam.aspect;
                x0 = float.MaxValue; x1 = float.MinValue; y0 = float.MaxValue; y1 = float.MinValue;
                foreach (var p in points)
                {
                    x0 = Mathf.Min(x0, Vector3.Dot(p, bx)); x1 = Mathf.Max(x1, Vector3.Dot(p, bx));
                    y0 = Mathf.Min(y0, Vector3.Dot(p, by)); y1 = Mathf.Max(y1, Vector3.Dot(p, by));
                }
                // MARGIN: THE NAME AND MOVES GO ABOVE, THE MESSAGES BELOW
                float need = Mathf.Max((y1 - y0) * 1.32f, (x1 - x0) * 1.12f / aspect);
                if (need <= 19f)
                {
                    still = true;
                    cam.orthographicSize = Mathf.Max(need * 1.08f, 9.5f) / 2f;
                    Centre = bx * ((x0 + x1) / 2f) + by * ((y0 + y1) / 2f - (y1 - y0) * 0.02f);
                }
                else
                {
                    // TOO BIG TO SHOW WHOLE: A WIDER VIEW THAN GODOT'S (MORE OF THE ROUTE AHEAD) THAT FOLLOWS THE CUBE
                    // AND STAYS INSIDE THE LEVEL, SO THE FIRST FRAME ALREADY SHOWS AS MUCH BOARD AS FITS
                    cam.orthographicSize = Mathf.Clamp(need * 0.5f, 13f, 16f) / 2f;
                    bounded = true;
                    Centre = Bound(PointOf(target));
                }
            }
            Place();
        }

        void Place()
        {
            var back = (target != null ? DirEdge : Dir).normalized;
            transform.position = Centre + back;
            transform.LookAt(Centre);
            fixedDistance = target != null ? 60f : Distance();
            transform.position = Centre + back * fixedDistance;
            basePos = transform.position;
            restPos = basePos;
            if (lean != null) { StopCoroutine(lean); lean = null; }
            look = lookSet = Vector3.zero;
            near = nearSet = 0f;
            lastW = Screen.width; lastH = Screen.height;
        }

        /// <summary>The shortest distance at which the four corners (and the standing block) fit.</summary>
        float Distance()
        {
            float ty = Mathf.Tan(cam.fieldOfView * Mathf.Deg2Rad / 2f);
            float tx = ty * cam.aspect;
            Vector3 bx = transform.right, by = transform.up, bz = -transform.forward;
            float d = 0f;
            foreach (float sx in new[] { -1f, 1f })
            foreach (float sz in new[] { -1f, 1f })
            foreach (float h in new[] { 0f, 2f })
            {
                var p = new Vector3(sx * (width / 2f + Margin), h, sz * (depth / 2f + Margin));
                float qx = Vector3.Dot(p, bx), qy = Vector3.Dot(p, by), qz = Vector3.Dot(p, bz);
                d = Mathf.Max(d, Mathf.Max(Mathf.Abs(qx) / tx, Mathf.Abs(qy) / ty) + qz);
            }
            return d;
        }

        /// <summary>Soft zoom towards a point (where the block fell, the goal when winning). strength 1 = the death zoom.</summary>
        public void LeanTo(Vector3 point, float strength = 1f)
        {
            if (lean != null) StopCoroutine(lean);
            lean = StartCoroutine(LeanRoutine((point - Centre) * 0.6f * strength, 0.42f * strength));
        }

        IEnumerator LeanRoutine(Vector3 toLook, float toNear)
        {
            Vector3 fromLook = look;
            float fromNear = near;
            for (float t = 0; t < 1.4f; t += Time.deltaTime)
            {
                float k = Ease.InOutSine(t / 1.4f);
                look = Vector3.Lerp(fromLook, toLook, k);
                near = Mathf.Lerp(fromNear, toNear, k);
                yield return null;
            }
            look = toLook;
            near = toNear;
            lean = null;
        }

        public void Shake(float strength)
        {
            if (!Options.On("sacudida") || GameController.FastMode) return;
            shake = Mathf.Max(shake, strength);
        }

        void LateUpdate()
        {
            if (Screen.width != lastW || Screen.height != lastH)
            {
                if (target != null) Frame(); else Place();
            }
            if (target != null && target.gameObject.activeInHierarchy)
            {
                // GLIDES TOWARDS THE CUBE (IF IT FALLS INTO THE WATER IT KEEPS LOOKING WHERE IT WAS)
                var to = Bound(PointOf(target));
                if (!still && target.transform.position.y > GameController.WaterY + 1f)
                    Centre = Vector3.Lerp(Centre, to, 1f - Mathf.Exp(-4f * Time.deltaTime));
                basePos = Centre + DirEdge.normalized * fixedDistance;
                var obj = Centre + look;
                restPos = Vector3.Lerp(basePos, obj, near);
                transform.position = restPos;
                transform.LookAt(obj);
            }
            else if (look != lookSet || near != nearSet)
            {
                lookSet = look;
                nearSet = near;
                var obj = Centre + look;
                restPos = Vector3.Lerp(basePos, obj, near);
                transform.position = restPos;
                transform.LookAt(obj);
            }
            if (shake <= 0.001f)
            {
                transform.position = restPos;
                return;
            }
            transform.position = restPos + transform.right * Random.Range(-shake, shake) + transform.up * Random.Range(-shake, shake);
            shake = Mathf.MoveTowards(shake, 0f, Time.deltaTime * 0.4f);
        }
    }
}
