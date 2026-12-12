using System.Collections.Generic;
using UnityEngine;

namespace ThinIce
{
    /// <summary>S = standing, X = lying along x, Z = lying along the rows (z).</summary>
    public enum Orientation { S, X, Z }

    /// <summary>
    /// Pure grid rules of the block (ported 1:1 from bloque.gd). Grid: x to the right, z = row index (towards the camera).
    /// World: x right, y up, row z goes to world -z (Unity is left-handed, so the board is mirrored on z).
    /// </summary>
    public static class BlockMath
    {
        /// <summary>Cells covered by a block of length n at (x, z). Lying, it covers n cells in a line.</summary>
        public static List<Vector2Int> Cells(int x, int z, Orientation o, int n = 2)
        {
            var list = new List<Vector2Int>();
            if (o == Orientation.S || n == 1) { list.Add(new Vector2Int(x, z)); return list; }
            for (int i = 0; i < n; i++)
                list.Add(o == Orientation.X ? new Vector2Int(x + i, z) : new Vector2Int(x, z + i));
            return list;
        }

        /// <summary>Where the block ends up after rolling towards dir.</summary>
        public static (int x, int z, Orientation o) Next(int x, int z, Orientation o, Vector2Int dir, int n = 2)
        {
            if (n == 1) return (x + dir.x, z + dir.y, Orientation.S);   // THE CUBE IS ALWAYS "STANDING"
            switch (o)
            {
                case Orientation.S:
                    if (dir.x == 1) return (x + 1, z, Orientation.X);
                    if (dir.x == -1) return (x - n, z, Orientation.X);
                    if (dir.y == 1) return (x, z + 1, Orientation.Z);
                    return (x, z - n, Orientation.Z);
                case Orientation.X:
                    if (dir.x == 1) return (x + n, z, Orientation.S);
                    if (dir.x == -1) return (x - 1, z, Orientation.S);
                    return (x, z + dir.y, Orientation.X);
                default:
                    if (dir.y == 1) return (x, z + n, Orientation.S);
                    if (dir.y == -1) return (x, z - 1, Orientation.S);
                    return (x + dir.x, z, Orientation.Z);
            }
        }

        /// <summary>World position of the centre of a grid cell, at height y.</summary>
        public static Vector3 World(Vector2Int c, float y = 0f) => new(c.x + 0.5f, y, -(c.y + 0.5f));

        /// <summary>A grid direction as a world vector.</summary>
        public static Vector3 WorldDir(Vector2Int d) => new(d.x, 0f, -d.y);

        /// <summary>The grid cell under a world point.</summary>
        public static Vector2Int CellOf(Vector3 p) => new(Mathf.FloorToInt(p.x), Mathf.FloorToInt(-p.z));

        /// <summary>Pose (centre, rotation) of the block resting at (x, z) with its base at height h.</summary>
        public static (Vector3 pos, Quaternion rot) Pose(int x, int z, Orientation o, int n, float h)
        {
            float half = n / 2f;
            if (o == Orientation.S || n == 1)
                return (new Vector3(x + 0.5f, h + half, -(z + 0.5f)), Quaternion.identity);
            if (o == Orientation.X)
                return (new Vector3(x + half, h + 0.5f, -(z + 0.5f)), Quaternion.Euler(0f, 0f, 90f));
            return (new Vector3(x + 0.5f, h + 0.5f, -(z + half)), Quaternion.Euler(90f, 0f, 0f));
        }

        public static readonly Vector2Int[] Dirs = { new(1, 0), new(-1, 0), new(0, 1), new(0, -1) };
    }
}
