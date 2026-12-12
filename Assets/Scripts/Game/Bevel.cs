using System.Collections.Generic;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// Boxes with rounded edges (ported 1:1 from bisel.gd). A plain box has sharp edges and catches no light; with the
    /// bevel every edge has its highlight, so the tiles and the block look like real objects. Meshes are cached by size.
    /// </summary>
    public static class Bevel
    {
        static readonly Dictionary<string, Mesh> made = new();

        public static Mesh Box(Vector3 size, float radius, int steps = 3)
        {
            string key = $"{size.x:F3}|{size.y:F3}|{size.z:F3}|{radius:F3}|{steps}";
            if (made.TryGetValue(key, out var m) && m != null) return m;
            float r = Mathf.Min(radius, Mathf.Min(size.x, Mathf.Min(size.y, size.z)) * 0.5f - 0.001f);
            m = Build(size * 0.5f, r, steps);
            m.name = "Bevel " + key;
            made[key] = m;
            return m;
        }

        // GRID POSITIONS ALONG AN AXIS OF HALF LENGTH h: THE TWO BEVELS AND NOTHING IN THE MIDDLE (IT IS FLAT)
        static List<float> Cuts(float h, float r, int steps)
        {
            var list = new List<float>();
            for (int i = steps; i >= 0; i--) list.Add(-(h - r) - r * Mathf.Tan(Mathf.Deg2Rad * 45f * i / steps));
            for (int i = 0; i <= steps; i++) list.Add((h - r) + r * Mathf.Tan(Mathf.Deg2Rad * 45f * i / steps));
            return list;
        }

        static Vector3 Grid(int axis, float sign, int u, int v, float a, float b, Vector3 h)
        {
            var p = Vector3.zero;
            p[axis] = h[axis] * sign;
            p[u] = a;
            p[v] = b;
            return p;
        }

        static Mesh Build(Vector3 h, float r, int steps)
        {
            var verts = new List<Vector3>();
            var normals = new List<Vector3>();
            var tris = new List<int>();
            var inner = h - Vector3.one * r;
            for (int axis = 0; axis < 3; axis++)
            {
                foreach (float sign in new[] { -1f, 1f })
                {
                    int u = (axis + 1) % 3, v = (axis + 2) % 3;
                    var cu = Cuts(h[u], r, steps);
                    var cv = Cuts(h[v], r, steps);
                    int start = verts.Count;
                    for (int a = 0; a < cu.Count; a++)
                    {
                        for (int b = 0; b < cv.Count; b++)
                        {
                            var p = Vector3.zero;
                            p[axis] = h[axis] * sign;
                            p[u] = cu[a];
                            p[v] = cv[b];
                            var centre = new Vector3(Mathf.Clamp(p.x, -inner.x, inner.x), Mathf.Clamp(p.y, -inner.y, inner.y), Mathf.Clamp(p.z, -inner.z, inner.z));
                            var n = (p - centre).normalized;
                            if (n == Vector3.zero) { n = Vector3.zero; n[axis] = sign; }
                            verts.Add(centre + n * r);
                            normals.Add(n);
                        }
                    }
                    var outward = Vector3.zero;
                    outward[axis] = sign;
                    int w = cv.Count;
                    for (int a = 0; a < cu.Count - 1; a++)
                    {
                        for (int b = 0; b < cv.Count - 1; b++)
                        {
                            int i0 = start + a * w + b, i1 = start + (a + 1) * w + b, i2 = start + (a + 1) * w + b + 1, i3 = start + a * w + b + 1;
                            // UNITY FRONT FACE: Cross(b - a, c - a) POINTS OUTWARDS. THE GRID IS FLAT, SO ONE TEST PER FACE IS ENOUGH
                            var cross = Vector3.Cross(Grid(axis, sign, u, v, cu[1], cv[0], h) - Grid(axis, sign, u, v, cu[0], cv[0], h),
                                                      Grid(axis, sign, u, v, cu[1], cv[1], h) - Grid(axis, sign, u, v, cu[0], cv[0], h));
                            if (Vector3.Dot(cross, outward) > 0f) tris.AddRange(new[] { i0, i1, i2, i0, i2, i3 });
                            else tris.AddRange(new[] { i0, i2, i1, i0, i3, i2 });
                        }
                    }
                }
            }
            var mesh = new Mesh();
            mesh.SetVertices(verts);
            mesh.SetNormals(normals);
            mesh.SetTriangles(tris, 0);
            mesh.RecalculateBounds();
            return mesh;
        }
    }
}
