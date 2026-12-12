using System.Collections.Generic;
using UnityEngine;

namespace ThinIce
{
    /// <summary>
    /// The Godot primitive meshes (BoxMesh, CylinderMesh, TorusMesh, PlaneMesh, SphereMesh, QuadMesh) with the same sizes
    /// and parameters, made once and shared.
    /// </summary>
    public static class MeshKit
    {
        static readonly Dictionary<string, Mesh> made = new();

        static Mesh Cached(string key, System.Func<Mesh> build)
        {
            if (made.TryGetValue(key, out var m) && m != null) return m;
            m = build();
            m.name = key;
            made[key] = m;
            return m;
        }

        public static Mesh Box(Vector3 size) => Cached($"box{size}", () =>
        {
            var h = size * 0.5f;
            var verts = new List<Vector3>();
            var normals = new List<Vector3>();
            var uvs = new List<Vector2>();
            var tris = new List<int>();
            void Face(Vector3 n, Vector3 u, Vector3 v)
            {
                int s = verts.Count;
                var c = Vector3.Scale(n, h);
                var hu = Vector3.Scale(u, h);
                var hv = Vector3.Scale(v, h);
                verts.Add(c - hu - hv); verts.Add(c + hu - hv); verts.Add(c + hu + hv); verts.Add(c - hu + hv);
                for (int i = 0; i < 4; i++) normals.Add(n);
                uvs.Add(new Vector2(0, 0)); uvs.Add(new Vector2(1, 0)); uvs.Add(new Vector2(1, 1)); uvs.Add(new Vector2(0, 1));
                // UNITY FRONT FACE: Cross(b - a, c - a) POINTS ALONG THE OUTWARD NORMAL
                if (Vector3.Dot(Vector3.Cross(u, v), n) > 0) tris.AddRange(new[] { s, s + 1, s + 2, s, s + 2, s + 3 });
                else tris.AddRange(new[] { s, s + 2, s + 1, s, s + 3, s + 2 });
            }
            Face(Vector3.right, Vector3.forward, Vector3.up);
            Face(Vector3.left, Vector3.forward, Vector3.up);
            Face(Vector3.up, Vector3.right, Vector3.forward);
            Face(Vector3.down, Vector3.right, Vector3.forward);
            Face(Vector3.forward, Vector3.right, Vector3.up);
            Face(Vector3.back, Vector3.right, Vector3.up);
            var m = new Mesh();
            m.SetVertices(verts); m.SetNormals(normals); m.SetUVs(0, uvs); m.SetTriangles(tris, 0);
            m.RecalculateBounds();
            return m;
        });

        /// <summary>Godot CylinderMesh (also cones with top = 0): along Y, centred.</summary>
        public static Mesh Cylinder(float top, float bottom, float height, int segments = 32) => Cached($"cyl{top}/{bottom}/{height}/{segments}", () =>
        {
            var verts = new List<Vector3>();
            var normals = new List<Vector3>();
            var tris = new List<int>();
            float hy = height / 2f;
            float slope = (bottom - top) / Mathf.Max(height, 0.0001f);
            for (int i = 0; i <= segments; i++)
            {
                float a = i * Mathf.PI * 2f / segments;
                var d = new Vector3(Mathf.Cos(a), 0, Mathf.Sin(a));
                var n = new Vector3(d.x, slope, d.z).normalized;
                verts.Add(d * bottom + Vector3.down * hy); normals.Add(n);
                verts.Add(d * top + Vector3.up * hy); normals.Add(n);
            }
            for (int i = 0; i < segments; i++)
            {
                int b0 = i * 2, t0 = i * 2 + 1, b1 = i * 2 + 2, t1 = i * 2 + 3;
                tris.AddRange(new[] { b0, t0, t1, b0, t1, b1 });
            }
            void Cap(float y, float r, bool up)
            {
                if (r <= 0f) return;
                int c = verts.Count;
                verts.Add(new Vector3(0, y, 0)); normals.Add(up ? Vector3.up : Vector3.down);
                for (int i = 0; i <= segments; i++)
                {
                    float a = i * Mathf.PI * 2f / segments;
                    verts.Add(new Vector3(Mathf.Cos(a) * r, y, Mathf.Sin(a) * r)); normals.Add(up ? Vector3.up : Vector3.down);
                }
                for (int i = 0; i < segments; i++)
                {
                    if (up) tris.AddRange(new[] { c, c + i + 2, c + i + 1 });
                    else tris.AddRange(new[] { c, c + i + 1, c + i + 2 });
                }
            }
            Cap(hy, top, true);
            Cap(-hy, bottom, false);
            var m = new Mesh();
            m.SetVertices(verts); m.SetNormals(normals); m.SetTriangles(tris, 0);
            m.RecalculateBounds();
            FixWinding(m);
            return m;
        });

        /// <summary>Godot TorusMesh: lying flat in XZ, from inner to outer radius.</summary>
        public static Mesh Torus(float inner, float outer, int rings = 48, int sides = 16) => Cached($"torus{inner}/{outer}", () =>
        {
            float R = (inner + outer) / 2f, r = (outer - inner) / 2f;
            var verts = new List<Vector3>();
            var normals = new List<Vector3>();
            var tris = new List<int>();
            for (int i = 0; i <= rings; i++)
            {
                float a = i * Mathf.PI * 2f / rings;
                var d = new Vector3(Mathf.Cos(a), 0, Mathf.Sin(a));
                for (int j = 0; j <= sides; j++)
                {
                    float b = j * Mathf.PI * 2f / sides;
                    var n = d * Mathf.Cos(b) + Vector3.up * Mathf.Sin(b);
                    verts.Add(d * R + n * r);
                    normals.Add(n);
                }
            }
            int w = sides + 1;
            for (int i = 0; i < rings; i++)
            for (int j = 0; j < sides; j++)
            {
                int a0 = i * w + j, a1 = (i + 1) * w + j, b0 = a0 + 1, b1 = a1 + 1;
                tris.AddRange(new[] { a0, a1, b1, a0, b1, b0 });
            }
            var m = new Mesh();
            m.SetVertices(verts); m.SetNormals(normals); m.SetTriangles(tris, 0);
            m.RecalculateBounds();
            FixWinding(m);
            return m;
        });

        /// <summary>Godot PlaneMesh: flat in XZ facing up, with subdivisions.</summary>
        public static Mesh Plane(Vector2 size, int subdiv = 0) => Cached($"plane{size}/{subdiv}", () =>
        {
            int n = subdiv + 1;
            var verts = new List<Vector3>();
            var uvs = new List<Vector2>();
            var tris = new List<int>();
            for (int z = 0; z <= n; z++)
            for (int x = 0; x <= n; x++)
            {
                verts.Add(new Vector3((x / (float)n - 0.5f) * size.x, 0, (z / (float)n - 0.5f) * size.y));
                uvs.Add(new Vector2(x / (float)n, z / (float)n));
            }
            for (int z = 0; z < n; z++)
            for (int x = 0; x < n; x++)
            {
                int i = z * (n + 1) + x;
                tris.AddRange(new[] { i, i + n + 1, i + n + 2, i, i + n + 2, i + 1 });
            }
            var m = new Mesh { indexFormat = verts.Count > 65000 ? UnityEngine.Rendering.IndexFormat.UInt32 : UnityEngine.Rendering.IndexFormat.UInt16 };
            m.SetVertices(verts); m.SetUVs(0, uvs); m.SetTriangles(tris, 0);
            var normals = new Vector3[verts.Count];
            for (int i = 0; i < normals.Length; i++) normals[i] = Vector3.up;
            m.normals = normals;
            m.RecalculateBounds();
            FixWinding(m);
            return m;
        });

        /// <summary>Godot QuadMesh: in XY facing +Z (towards the viewer once billboarded).</summary>
        public static Mesh Quad(Vector2 size) => Cached($"quad{size}", () =>
        {
            var h = size / 2f;
            var m = new Mesh();
            m.vertices = new[] { new Vector3(-h.x, -h.y), new Vector3(h.x, -h.y), new Vector3(h.x, h.y), new Vector3(-h.x, h.y) };
            m.uv = new[] { new Vector2(0, 0), new Vector2(1, 0), new Vector2(1, 1), new Vector2(0, 1) };
            m.normals = new[] { Vector3.back, Vector3.back, Vector3.back, Vector3.back };
            m.triangles = new[] { 0, 2, 1, 0, 3, 2 };
            m.RecalculateBounds();
            return m;
        });

        /// <summary>Godot SphereMesh (height can squash it).</summary>
        public static Mesh Sphere(float radius, float height, int segments = 16, int rings = 8) => Cached($"sph{radius}/{height}/{segments}/{rings}", () =>
        {
            var verts = new List<Vector3>();
            var normals = new List<Vector3>();
            var tris = new List<int>();
            float sy = height / 2f / radius;
            for (int i = 0; i <= rings; i++)
            {
                float v = i / (float)rings * Mathf.PI;
                for (int j = 0; j <= segments; j++)
                {
                    float u = j / (float)segments * Mathf.PI * 2f;
                    var n = new Vector3(Mathf.Sin(v) * Mathf.Cos(u), Mathf.Cos(v), Mathf.Sin(v) * Mathf.Sin(u));
                    verts.Add(new Vector3(n.x * radius, n.y * radius * sy, n.z * radius));
                    normals.Add(new Vector3(n.x, n.y / Mathf.Max(sy, 0.01f), n.z).normalized);
                }
            }
            int w = segments + 1;
            for (int i = 0; i < rings; i++)
            for (int j = 0; j < segments; j++)
            {
                int a = i * w + j, b = a + w;
                tris.AddRange(new[] { a, a + 1, b + 1, a, b + 1, b });
            }
            var m = new Mesh();
            m.SetVertices(verts); m.SetNormals(normals); m.SetTriangles(tris, 0);
            m.RecalculateBounds();
            FixWinding(m);
            return m;
        });

        /// <summary>Makes every triangle clockwise as seen from the side its normals point to (Unity front faces).</summary>
        static void FixWinding(Mesh m)
        {
            var v = m.vertices;
            var n = m.normals;
            var t = m.triangles;
            for (int i = 0; i < t.Length; i += 3)
            {
                var cross = Vector3.Cross(v[t[i + 1]] - v[t[i]], v[t[i + 2]] - v[t[i]]);
                var avg = n[t[i]] + n[t[i + 1]] + n[t[i + 2]];
                // UNITY FRONT FACE: Cross(b - a, c - a) POINTS ALONG THE NORMAL
                if (Vector3.Dot(cross, avg) < 0f) (t[i + 1], t[i + 2]) = (t[i + 2], t[i + 1]);
            }
            m.triangles = t;
        }
    }
}
