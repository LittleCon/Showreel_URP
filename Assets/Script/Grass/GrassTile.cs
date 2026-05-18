using System.Collections;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;

namespace Tutorial604
{
    public partial class Grass : MonoBehaviour
    {
        private struct Tile
        {
            public Terrain terrain;
            public Bounds bounds;
            public Vector2Int gridPosition;
            public float spaceMultiplier;
            public int xResolutionDivisor;
            public int zResolutionDivisor;

            public Tile(Terrain t, Bounds b, Vector2Int pos, float mul = 1, int xd = 1, int zd = 1)
            {
                terrain = t;
                bounds = b;
                gridPosition = pos;
                spaceMultiplier = mul;
                xResolutionDivisor = xd;
                zResolutionDivisor = zd;
            }
        }
      
        public struct GrassBlade
        {
            float3 position;
            float rotAngle;
            float hash;
            float height;
            float width;
            float tilt;
            float bend;
            float3 surfaceNorm;
            float windForce;
            float sideBend;
            float terrainColorBlending;
            
            public static int GetStride(){
            {
                return sizeof(float)*11;
            }}
        };
      
    }

}