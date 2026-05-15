using System.Collections;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

#if UNITY_EDITOR
public partial class TerrainDrawer
{
    public uint[] BuildQuadTreeMapDataLengthArr;

    public uint3[] BuildQuadTreeMapDataArr;

    public ComputeBuffer lengthBuffer;

    public ComputeBuffer hizBoundsBuffer;
    
    public ComputeBuffer hizCullingResultBuffer;

    public struct HizBounds{
        public float3 minPosition;
        public float3 maxPosition;

        public override string ToString()
        {
            return "Min: " + minPosition + " Max: " + maxPosition;
        }
    };

    
    public void DebugInit()
    {
        lengthBuffer = new ComputeBuffer(5,4,ComputeBufferType.IndirectArguments);
        BuildQuadTreeMapDataLengthArr= new uint[5]{0,0,0,0,0};
        
        hizBoundsBuffer = new ComputeBuffer(1024*5,sizeof(float)*6,ComputeBufferType.Append);
        hizCullingResultBuffer = new ComputeBuffer(1024*5,sizeof(int),ComputeBufferType.Append);
    }

    public void DebugBuildQuadTreeMapData()
    {
        
        AsyncGPUReadback.Request(m_finalNodeListBuffer, (request) => {
            var count = request.GetData<uint3>().Length;
          
            // cmd.CopyCounterValue(m_finalNodeListBuffer, lengthBuffer,0);
            // lengthBuffer.GetData(BuildQuadTreeMapDataLengthArr);
            // Debug.LogError(BuildQuadTreeMapDataLengthArr[0]);
            BuildQuadTreeMapDataArr = new uint3[count];
            m_finalNodeListBuffer.GetData(BuildQuadTreeMapDataArr);
          
              
        });
    }

    public HizBounds[] hizBoundsDataArr;
    public int[] hizCullingResultArr;
    public struct RenderPatch{
        public float2 position;
        public float2 minMaxHeight;
        public  uint lod;
        public uint4 lodTrans;

        public string ToString()
        {
            return "position: " + position.ToString() + " lod: " + lod.ToString()+" minMaxHeight: "+minMaxHeight.ToString();
        }
    };
    
    public RenderPatch[] renderPatches;
    public void DebugHizBoundsData()
    {
        
        // AsyncGPUReadback.Request(hizBoundsBuffer, (request) => {
        //     var count = request.GetData<HizBounds>().Length;
        //     
        //     // cmd.CopyCounterValue(m_finalNodeListBuffer, lengthBuffer,0);
        //     // lengthBuffer.GetData(BuildQuadTreeMapDataLengthArr);
        //     // Debug.LogError(BuildQuadTreeMapDataLengthArr[0]);
        //     hizBoundsDataArr = new HizBounds[count];
        //     hizBoundsBuffer.GetData(hizBoundsDataArr);
        //  
        //     foreach (var data in hizBoundsDataArr)
        //     {
        //         float3 minP = data.minPosition;
        //         float3 maxP = data.maxPosition;
        //         float2 size = (maxP.xy - minP.xy) * 2048;
        //         uint2 mip2 = new uint2((uint)math.ceil(math.log2(size.x)),(uint)math.ceil(math.log2(size.y)));
        //         uint mip = math.clamp(math.max(mip2.x,mip2.y),1,11 - 1);
        //       
        //     
        //     
        //         Debug.LogError(data.ToString()+"Mip: "+mip);
        //     }
        //    
        // });
        
        // AsyncGPUReadback.Request(hizCullingResultBuffer, (request) => {
        //     var count = request.GetData<int>().Length;
        //     hizCullingResultArr = new int[count];
        //     hizCullingResultBuffer.GetData(hizCullingResultArr);
        //     foreach (var VARIABLE in hizCullingResultArr)
        //     {
        //         Debug.Log(VARIABLE);
        //     }
        //
        // });
        
        // AsyncGPUReadback.Request(m_culledPatchBuffer, (request) => {
        //     var count = request.GetData<RenderPatch>().Length;
        //     renderPatches = new RenderPatch[count];
        //     m_culledPatchBuffer.GetData(renderPatches);
        //     foreach (var VARIABLE in renderPatches)
        //     {
        //         Debug.Log(VARIABLE.ToString());
        //     }
        //
        // });
    }

    public void ClearDebugBuffer()
    {
        cmd.SetBufferCounterValue(hizBoundsBuffer,0);
        cmd.SetBufferCounterValue(hizCullingResultBuffer,0);
    }
    
    public void DebugHizBounds()
    {
        m_computeShader.SetTexture(m_kernelOfDebugHizBounds,"_MinMaxHeightTexture",m_terrainAsset.minMaxHeightMap);
        m_computeShader.SetBuffer(m_kernelOfDebugHizBounds,ShaderConstants.FinalNodeList,m_finalNodeListBuffer);
        m_computeShader.SetBuffer(m_kernelOfDebugHizBounds,"_PatchBoundsList",hizBoundsBuffer);
        m_computeShader.SetInt("_PatchCountPerNode",m_terrainAsset.nodeDevidePatch);
        m_computeShader.SetBuffer(m_kernelOfDebugHizBounds,"_CulledPatchList",m_culledPatchBuffer);
        m_computeShader.SetBuffer(m_kernelOfDebugHizBounds,"_HizCullResultList",hizCullingResultBuffer);
        
        cmd.SetComputeIntParam(m_computeShader,"_BoundsHeightRedundance",TerrainMangerSystem.Instance.boundsHeightRedundance);
        m_computeShader.SetInt("_SectorCountWorld",TerrainUtility.GetNodeNumInLod(0,(int)m_terrainAsset.worldSize.x,m_terrainAsset.sectorSize,m_terrainAsset.nodeDevidePatch));
        m_computeShader.SetFloat("_HizDepthBias",Mathf.Clamp(TerrainMangerSystem.Instance.hizDepthBias, 0.01f,1000f));
        cmd.CopyCounterValue(m_finalNodeListBuffer,m_indirectArgsBuffer,0);
        cmd.DispatchCompute(m_computeShader,m_kernelOfDebugHizBounds,m_indirectArgsBuffer,0);

        DebugHizBoundsData();
    }

    public void Dispose_Debug()
    {
        hizCullingResultBuffer?.Dispose();
        hizBoundsBuffer?.Dispose();
    }
}
#endif