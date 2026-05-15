using System.Collections;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

public partial class TerrainDrawer 
{
    private TerrainAssetV2 m_terrainAsset;
        
    /// <summary>
    /// 存储最初Lod的Node二维坐标信息
    /// </summary>
    private ComputeBuffer m_maxLODNodeList;
    /// <summary>
    /// 作为临时交换Buffer
    /// </summary>
    private ComputeBuffer m_nodeListA;
    /// <summary>
    /// 作为临时交换Buffer
    /// </summary>
    private ComputeBuffer m_nodeListB;
    private ComputeBuffer m_finalNodeListBuffer;
    private ComputeBuffer m_nodeDescriptors;
        
    private ComputeBuffer m_culledPatchBuffer;
    
    /// <summary>
    /// 地形间接绘制参数Buffer
    /// </summary>
    private ComputeBuffer m_patchIndirectArgs;

    public ComputeBuffer patchIndirectArgs => m_patchIndirectArgs;

    private ComputeBuffer m_patchBoundsBuffer;
    private ComputeBuffer m_patchBoundsIndirectArgs; 
    /// <summary>
    /// 线程组Buffer
    /// </summary>
    private ComputeBuffer m_indirectArgsBuffer;
    
    /// <summary>
    /// 存储每级Lod起始Node的索引
    /// </summary>
    private ComputeBuffer nodeLodIndexBuffer;
    /// <summary>
    /// Kernel函数序号
    /// </summary>
    private int m_kernelOfTraverseQuadTree;
    private int m_kernelOfBuildLodMap;
    private int m_kernelOfBuildPatches;
    private int m_kernelOfDebugHizBounds;

        
    private Plane[] m_cameraFrustumPlanes = new Plane[6];
    private Vector4[] m_cameraFrustumPlanesV4 = new Vector4[6];
    private Vector4[] worldLODParams;
    private int[] nodeIDOffsetLOD;

    private ComputeShader m_computeShader;

    private CommandBuffer cmd;
    private Camera m_MainCamera;

    private Vector4 m_nodeEvaluationC = new Vector4(1,0,0,0);
    
    private Mesh m_mesh;
    
    private RenderTexture _lodMap;
    
    public float m_nodeEvalDistance{
        set{
            m_nodeEvaluationC.x = value;
           
        }
    }
    
    public TerrainDrawer(TerrainAssetV2 terrainAsset,Camera mainCamera)
    {
        cmd = new CommandBuffer();
        cmd.name = "GPUTerrain";
        m_computeShader = terrainAsset.terrainComputeShader;
        this.m_terrainAsset = terrainAsset;
        this.m_MainCamera = mainCamera;
        m_mesh = MeshUtility.CreateQuadMesh(Vector2.one*(int)terrainAsset.sectorSize,17*Vector2Int.one);;
      
        FindKernel();
        InitBuffer();
    }

    private void FindKernel()
    {
        m_kernelOfTraverseQuadTree = m_computeShader.FindKernel("TraverseQuadTree");
        m_kernelOfBuildLodMap = m_computeShader.FindKernel("BuildLodMap");
        m_kernelOfBuildPatches = m_computeShader.FindKernel("BuildPatches");
        m_kernelOfDebugHizBounds = m_computeShader.FindKernel("DebugHizBounds");
    }
    
    private void InitBuffer()
    {
        var patchMaxNum = TerrainUtility.GetNodeNumInLod(0, (int)m_terrainAsset.worldSize.x, m_terrainAsset.sectorSize,m_terrainAsset.nodeDevidePatch);
        _lodMap = TextureUtility.CreateLODMap(patchMaxNum);
        patchMaxNum *= patchMaxNum;

        if (m_maxLODNodeList == null)
        {
            m_maxLODNodeList = new ComputeBuffer(m_terrainAsset.baseNodeNum * m_terrainAsset.baseNodeNum,8,ComputeBufferType.Append);
            InitMaxLODNodeListDatas();
        }
               
           
        if (m_indirectArgsBuffer == null)
        {
            //用111初始化线程组buffer
            m_indirectArgsBuffer = new ComputeBuffer(3,4,ComputeBufferType.IndirectArguments);
            m_indirectArgsBuffer.SetData(new uint[]{1,1,1});
        }

        if (m_nodeListA == null || m_nodeListB == null)
        {
                
            m_nodeListA = new ComputeBuffer(patchMaxNum,8,ComputeBufferType.Append);
            m_nodeListB = new ComputeBuffer(patchMaxNum,8,ComputeBufferType.Append);
        }

        if (m_finalNodeListBuffer == null)
        {
            m_finalNodeListBuffer = new ComputeBuffer(patchMaxNum,12,ComputeBufferType.Append);
        }

        if (m_nodeDescriptors == null)
        {
            m_nodeDescriptors = new ComputeBuffer(patchMaxNum,4);
        }

        nodeLodIndexBuffer = new ComputeBuffer(m_terrainAsset.maxLod + 1, sizeof(int));
        
        
        m_patchIndirectArgs =  new ComputeBuffer(5,4,ComputeBufferType.IndirectArguments);
        m_patchIndirectArgs.SetData(new uint[]{m_mesh.GetIndexCount(0),0,0,0,0});
        
        m_culledPatchBuffer = new ComputeBuffer(patchMaxNum*4,9*4,ComputeBufferType.Append);

        
        InitWorldParams();
        
#if UNITY_EDITOR
        DebugInit();
#endif
    }
    
    private void InitWorldParams()
    {
        float wSize = m_terrainAsset.worldSize.x;
        int baseNode =m_terrainAsset.baseNodeNum;

        worldLODParams = new Vector4[m_terrainAsset.maxLod + 1];
        for(var lod = m_terrainAsset.maxLod; lod >=0; lod --)
        {
            var nodeSize = wSize / baseNode;
            var patchExtent = nodeSize / (2 * m_terrainAsset.nodeDevidePatch);;
            var sectorCountPerNode = (int)Mathf.Pow(2,lod);
            worldLODParams[lod] = new Vector4(nodeSize,patchExtent,baseNode,sectorCountPerNode);
            baseNode *= 2;
        }
        m_computeShader.SetVectorArray(ShaderConstants.WorldLodParams,worldLODParams);
           

        nodeIDOffsetLOD = new int[ (m_terrainAsset.maxLod + 1)];
        int nodeIdOffset = 0;
        for(int lod = m_terrainAsset.maxLod ; lod >=0; lod --){
            nodeIDOffsetLOD[lod ] = nodeIdOffset;
            nodeIdOffset += (int)(worldLODParams[lod].z * worldLODParams[lod].z);
       
        }
        //nodeLodIndexBuffer.SetData(nodeIDOffsetLOD);
       // m_computeShader.SetInt( "_NodeIDOffsetLOD", nodeIDOffsetLOD[0]);
    }
    
    /// <summary>
    /// 对地形进行第一次BaseNode划分
    /// </summary>
    private void InitMaxLODNodeListDatas()
    {
        var maxLODNodeCount = m_terrainAsset.baseNodeNum;
        uint2[] datas = new uint2[maxLODNodeCount *maxLODNodeCount];
        var index = 0;
        for(uint i = 0; i < maxLODNodeCount; i ++)
        {
            for(uint j = 0; j < maxLODNodeCount; j ++)
            {
                datas[index] = new uint2(i,j);
                index ++;
            }
        }
        m_maxLODNodeList.SetData(datas);
           
    }

    public void SetKeyWord()
    {
        if(SystemInfo.usesReversedZBuffer){
            m_computeShader.EnableKeyword("_REVERSE_Z");
        }else{
            m_computeShader.DisableKeyword("_REVERSE_Z");
        }
        
        if(TerrainMangerSystem.Instance.isHizOcclusionCullingEnabled){
            m_computeShader.EnableKeyword("ENABLE_HIZ_CULL");
        }else{
            m_computeShader.DisableKeyword("ENABLE_HIZ_CULL");
        }
        
        if(TerrainMangerSystem.Instance.isFrustumCullEnabled){
            m_computeShader.EnableKeyword("ENABLE_FRUS_CULL");
        }else{
            m_computeShader.DisableKeyword("ENABLE_FRUS_CULL");
        }
    }
    /// <summary>
    /// 传递相机视锥平面参数
    /// </summary>
    /// <param name="camera"></param>
    /// <param name="m_computeShader"></param>
    public void UpdateCameraParam(){
            
        GeometryUtility.CalculateFrustumPlanes(m_MainCamera,m_cameraFrustumPlanes);
            
        for(var i = 0; i < m_cameraFrustumPlanes.Length; i ++){
                
            Vector4 v4 = (Vector4)m_cameraFrustumPlanes[i].normal;
                
            v4.w = m_cameraFrustumPlanes[i].distance;
                
            m_cameraFrustumPlanesV4[i] = v4;
                
        }
            
        m_computeShader.SetVectorArray(ShaderConstants.CameraFrustumPlanes,m_cameraFrustumPlanesV4);
        cmd.SetComputeVectorParam(m_computeShader,ShaderConstants.CameraPositionWS,m_MainCamera.transform.position);
        cmd.SetComputeVectorParam(m_computeShader,ShaderConstants.WorldSize,m_terrainAsset.worldSize);
        cmd.SetComputeVectorParam(m_computeShader,ShaderConstants.NodeEvaluationC,m_nodeEvaluationC);
    }

    
    /// <summary>
    /// 构建地形四叉树Node划分
    /// </summary>
    public void BuildQuadTreeMap()
    {
        //最初lod作为第一次划分的线程组[m_maxLODNodeList,1,1]
        cmd.CopyCounterValue(m_maxLODNodeList,m_indirectArgsBuffer,0);
        ComputeBuffer consumeNodeList = m_nodeListA;
        ComputeBuffer appendNodeList = m_nodeListB;
     
        m_computeShader.SetTexture(m_kernelOfTraverseQuadTree,"_MinMaxHeightTexture",m_terrainAsset.minMaxHeightMap);
        m_computeShader.SetBuffer(m_kernelOfTraverseQuadTree,ShaderConstants.AppendFinalNodeList,m_finalNodeListBuffer);
        m_computeShader.SetBuffer(m_kernelOfTraverseQuadTree,ShaderConstants.NodeDescriptors,m_nodeDescriptors);
    
        cmd.SetComputeIntParams(m_computeShader,ShaderConstants.NodeIDOffsetOfLOD,nodeIDOffsetLOD);
        for(var lod = m_terrainAsset.maxLod; lod >=0; lod --)
        {
            cmd.SetComputeIntParam(m_computeShader,ShaderConstants.PassLOD,lod);
            if(lod == m_terrainAsset.maxLod)
            {
                cmd.SetComputeBufferParam(m_computeShader,m_kernelOfTraverseQuadTree,ShaderConstants.ConsumeNodeList,m_maxLODNodeList);
            }
            else
            {
                cmd.SetComputeBufferParam(m_computeShader,m_kernelOfTraverseQuadTree,ShaderConstants.ConsumeNodeList,consumeNodeList);
            }
            cmd.SetComputeBufferParam(m_computeShader,m_kernelOfTraverseQuadTree,ShaderConstants.AppendNodeList,appendNodeList);
            cmd.DispatchCompute(m_computeShader,m_kernelOfTraverseQuadTree,m_indirectArgsBuffer,0);
            cmd.CopyCounterValue(appendNodeList,m_indirectArgsBuffer,0);
            var temp = consumeNodeList;
            consumeNodeList = appendNodeList;
            appendNodeList = temp;
        }
        #if UNITY_EDITOR
        DebugBuildQuadTreeMapData();
        #endif
      
    }

    public void BuildLodMap()
    {
        m_computeShader.SetTexture(m_kernelOfBuildLodMap,ShaderConstants.LodMap,_lodMap);
        m_computeShader.SetBuffer(m_kernelOfBuildLodMap,ShaderConstants.NodeDescriptors,m_nodeDescriptors);
        cmd.SetComputeIntParam(m_computeShader,"_MaxLOD",m_terrainAsset.maxLod);
        var patchNum = TerrainUtility.GetNodeNumInLod(0,(int)m_terrainAsset.worldSize.x,m_terrainAsset.sectorSize,m_terrainAsset.nodeDevidePatch);
     
        //生成LodMap
        cmd.DispatchCompute(m_computeShader,m_kernelOfBuildLodMap,patchNum/8,patchNum/8,1);

    }

    public void BuildPatchList()
    {
        m_computeShader.SetTexture(m_kernelOfBuildPatches,ShaderConstants.LodMap,_lodMap);
        m_computeShader.SetTexture(m_kernelOfBuildPatches,"_MinMaxHeightTexture",m_terrainAsset.minMaxHeightMap);
        m_computeShader.SetBuffer(m_kernelOfBuildPatches,ShaderConstants.FinalNodeList,m_finalNodeListBuffer);
        m_computeShader.SetBuffer(m_kernelOfBuildPatches,"_CulledPatchList",m_culledPatchBuffer);
        m_computeShader.SetInt("_PatchCountPerNode",m_terrainAsset.nodeDevidePatch);
        cmd.SetComputeIntParam(m_computeShader,"_BoundsHeightRedundance",TerrainMangerSystem.Instance.boundsHeightRedundance);
        m_computeShader.SetInt("_SectorCountWorld",TerrainUtility.GetNodeNumInLod(0,(int)m_terrainAsset.worldSize.x,m_terrainAsset.sectorSize,m_terrainAsset.nodeDevidePatch));
        m_computeShader.SetFloat("_HizDepthBias",Mathf.Clamp(TerrainMangerSystem.Instance.hizDepthBias, 0.01f,1000f));
        cmd.CopyCounterValue(m_finalNodeListBuffer,m_indirectArgsBuffer,0);
        cmd.DispatchCompute(m_computeShader,m_kernelOfBuildPatches,m_indirectArgsBuffer,0);
        cmd.CopyCounterValue(m_culledPatchBuffer,m_patchIndirectArgs,4);
        // if(isBoundsBufferOn){
        //     cmd.CopyCounterValue(m_patchBoundsBuffer,m_patchBoundsIndirectArgs,4);
        // }
    }

 
    
    public void ClearBufferCounter(){
        cmd.SetBufferCounterValue(m_maxLODNodeList,(uint)m_maxLODNodeList.count);
        cmd.SetBufferCounterValue(m_nodeListA,0);
        cmd.SetBufferCounterValue(m_nodeListB,0);
        cmd.SetBufferCounterValue(m_finalNodeListBuffer,0);
        cmd.SetBufferCounterValue(lengthBuffer,0);
        cmd.SetBufferCounterValue(m_culledPatchBuffer,0);
        
        ClearDebugBuffer();
        //cmd.SetBufferCounterValue(m_patchBoundsBuffer,0);
    }

    public void ClearCommandBuffer()
    {
        cmd.Clear();
    }

    public void ExecuteCommandBuffer()
    {
        Graphics.ExecuteCommandBuffer(cmd);
    }

    public void DrawTerrainMesh()
    {
        m_terrainAsset.terrainMaterial.SetVector(ShaderConstants.WorldSize,m_terrainAsset.worldSize);
        m_terrainAsset.terrainMaterial.SetTexture("_HeightMap",m_terrainAsset.heightMap);
        m_terrainAsset.terrainMaterial.SetBuffer("PatchList",m_culledPatchBuffer);
        m_terrainAsset.terrainMaterial.SetVectorArray(ShaderConstants.WorldLodParams,worldLODParams);
        m_terrainAsset.terrainMaterial.SetTexture("_NormalMap",m_terrainAsset.normalMap);
        
        //纹理参数
        Graphics.DrawMeshInstancedIndirect(m_mesh,0,m_terrainAsset.terrainMaterial,new Bounds(Vector3.zero,Vector3.one * 10240),m_patchIndirectArgs);
    }
    
        
    public void Dispose()
    {
        m_culledPatchBuffer.Dispose();
        nodeLodIndexBuffer.Dispose();
        m_patchIndirectArgs.Dispose();
        m_finalNodeListBuffer?.Dispose();
        m_maxLODNodeList?.Dispose();
        m_nodeListA?.Dispose();
        m_nodeListB?.Dispose();
        m_indirectArgsBuffer?.Dispose();
        lengthBuffer?.Dispose();
        //m_patchBoundsBuffer.Dispose();
        //m_patchBoundsIndirectArgs.Dispose();
        m_nodeDescriptors?.Dispose();
        
        Dispose_Debug();
    }
}
