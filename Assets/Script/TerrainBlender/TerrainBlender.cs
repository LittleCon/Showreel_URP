using System.Collections;
using System.Collections.Generic;
using UnityEngine;

[ExecuteAlways]
public class TerrainBlender : MonoBehaviour
{
    public Terrain terrain;
    public Material material;

    public void Update()
    {
        UpTerrainData();
    }
    // TEXTURE2D(_TerrainSplatMap);SAMPLER(sampler_TerrainSplatMap);
    // TEXTURE2D(_TerrainAlbedo);SAMPLER(sampler_TerrainAlbedo);

    private void UpTerrainData()
    {
        if (terrain != null && material!= null)
        {
            material.SetTexture("_TerrainHeightMap", terrain.terrainData.heightmapTexture);
            material.SetVector("_TerrainPosition",terrain.transform.position);
            material.SetVector("_TerrainSize",terrain.terrainData.size);
        }
    }
}
