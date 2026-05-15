using System.Collections;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;

public static class TerrainUtility 
{
    /// <summary>
    /// 计算指定LOD下单个Node的大小
    /// </summary>
    /// <param name="LOD">指定LOD</param>
    /// <param name="sectorSize">最小Patch的边长</param>
    /// <param name="nodeDevidePatch">单个Node划分多少个Patch</param>
    /// <returns></returns>
    public static int GetNodeSizeInLod(int LOD,int sectorSize,int nodeDevidePatch)
    {
        
        return (int)sectorSize * nodeDevidePatch * (1 << LOD);
    }

    /// <summary>
    /// 获取指定LOD下Node的数量
    /// </summary>
    /// <param name="worldSizeXZ">世界大小</param>
    /// <param name="LOD">指定LOD</param>
    /// <param name="sectorSize">最小Patch的边长</param>
    /// <param name="nodeDevidePatch">单个Node划分多少个Patch</param>
    /// <returns></returns>
  
    public static int GetNodeNumInLod(int LOD,int worldSizeXZ,int sectorSize,int nodeDevidePatch)
    {
        return Mathf.FloorToInt(worldSizeXZ / GetNodeSizeInLod(LOD,sectorSize,nodeDevidePatch) + 0.1f) ;
    }

    public static Vector3 GetPatchPositionWS(float2 nodeLoc,int lod,int worldSizeXZ,int sectorSize,int nodeDevidePatch)
    {
        float nodeMeterSize = GetNodeSizeInLod(lod,sectorSize,nodeDevidePatch);
        float nodeCount = GetNodeNumInLod(lod,worldSizeXZ,sectorSize,nodeDevidePatch);
        float2 nodePositionWS = ((float2)nodeLoc - (nodeCount-1)*0.5f) * nodeMeterSize;
        return new Vector3(nodePositionWS.x,0.0f, nodePositionWS.y);
    }
    
    public static Vector3 GetPatchPositionWS(uint2 nodeLoc,uint lod,TerrainAssetV2 terrainAssetV2)
    {
       
       return GetPatchPositionWS(nodeLoc,(int)lod,(int)terrainAssetV2.worldSize.x,terrainAssetV2.sectorSize,terrainAssetV2.nodeDevidePatch);
    }
}
