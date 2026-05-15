using System;
using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

public class Grass : MonoBehaviour
{
    [SerializeField]
    private ComputeShader computeShader;
    [SerializeField]
    private Material material;

    public Camera cam;

    public float grassSpacing = 0.1f;

    public int resolution = 100;

    [SerializeField,Range(0,2)]
    public float jitterStrength;
    
    public Terrain terrain;

    [Header("Culling")] 
    public float distanceCullStartDistance;

    public float distanceCullEndDistance;
    [Range(0, 1)]
    public float distanceCullMinmumGrassAmount;

    public float frustumCullNearOffset;
    public float fruistumCullEdgeOffset;

    [Header("Clumping")] 
    public int clumpTextureHeight;
    public int clumpTextureWidth;
    public Material clumpingVoronoiMaterial;
    public float clumpScale;
    public List<ClumpParameters> clumpParameters;

    [Header("Wind")] [SerializeField] private Texture2D localWindTex;
    [Range(0.0f,1.0f)] [SerializeField] private float localWindStrength=0.5f;
    [SerializeField] private float localWindScale = 0.01f;
    [SerializeField] private float localWindSpeed = 0.1f;
    [Range(0.0f, 1.0f)] [SerializeField] private float localWindRotateAmount = 0.3f;

    private static readonly int
        grassBladesBufferID = Shader.PropertyToID("_GrassBlades"),
        resolutionID = Shader.PropertyToID("_Resolution"),
        grassSpacingID = Shader.PropertyToID("_GrassSpacing"),
        jitterStrengthID = Shader.PropertyToID("_JitterStrength"),
        heightMapID = Shader.PropertyToID("_HeightMap"),
        detailMapId =Shader.PropertyToID("_DetailMap"),
        terrainPositionID = Shader.PropertyToID("_TerrainPosition"),
        heightMapScaleID = Shader.PropertyToID("_HeightMapScale"),
        heightMapMultiplierID = Shader.PropertyToID("_HeightMapMultiplier"),
        terrainSizeID = Shader.PropertyToID("_TerrainSize"),
        distanceCullStartDistID = Shader.PropertyToID("_DistanceCullStartDist"),
        distanceCullEndDistID = Shader.PropertyToID("_DistanceCullEndDist"),
        distanceCullMinimumGrassAmountID = Shader.PropertyToID("_DistanceCullMinimumGrassAmount"),
        worldSpaceCameraPositionID = Shader.PropertyToID("_WSpaceCameraPos"),
        vpMatrixID = Shader.PropertyToID("_VP_MATRIX"),
        frustumCullNearOffsetID = Shader.PropertyToID("_FrustumCullNearOffset"),
        frustumCullEdgeOffsetID = Shader.PropertyToID("_FrustumCullEdgeOffset"),
        clumpParametersID = Shader.PropertyToID("_ClumpParameters"),
        numClumpParametersID =  Shader.PropertyToID("_NumClumpParameters"),
        clumpTexID=Shader.PropertyToID("_ClumpTex"),
        clumpScaleID = Shader.PropertyToID("_ClumpScale"),
        localwindTexID=Shader.PropertyToID("_LocalWindTex"),
        localWindStrengthID = Shader.PropertyToID("_LocalWindStrength"),
        localWindScaleID = Shader.PropertyToID("_LocalWindScale"),
        localWindRotateAmountID = Shader.PropertyToID("_LocalWindRotateAmount"),
        localWindSpeedID = Shader.PropertyToID("_LocalWindSpeed"),
        timeID=Shader.PropertyToID("_Time");
    
    private ComputeBuffer grassBladesBuffer;
    private ComputeBuffer meshTrianglesBuffer;
    private ComputeBuffer meshPositionsBuffer;
    private ComputeBuffer meshColorsBuffer;
    private ComputeBuffer meshUvsBuffer;
    private ComputeBuffer argsBuffer;
    private ComputeBuffer clumpParametersBuffer;
    private const int ARGS_STRIDE=sizeof(float) * 4;
    private Mesh clonedMesh;
    private Bounds bounds;
    private ClumpParameters[] clumpParametersArray;
    private Texture2D clumpTexture;

    private void Awake()
    {
        Initialize();
        
        bounds = new Bounds(Vector3.zero, Vector3.one * 10000);
    }

    private void Start()
    {
        
    }
    public void Update()
    {
        UpdateGPUParamters();
    }

    private void LateUpdate()
    {
        RenderGrass();
    }

    private void OnDestroy()
    {
        DisposeBuffers();
        DestroyClumpTexture();
    }

    
    private void Initialize()
    {
        InitializeComputeBuffers();
        SetupMeshBuffers();
        CreateClumpTexture();
    }
    public void InitializeComputeBuffers()
    {
        grassBladesBuffer = new ComputeBuffer(resolution*resolution,sizeof(float)*14,ComputeBufferType.Append);
        grassBladesBuffer.SetCounterValue(0);

        argsBuffer = new ComputeBuffer(1, ARGS_STRIDE, ComputeBufferType.IndirectArguments);

        clumpParametersBuffer = new ComputeBuffer(clumpParameters.Count, sizeof(float) * 10);
        UpdateClumpParametersBuffer();
    }

    private void SetupMeshBuffers()
    {
        clonedMesh = GrassMesh.CreateHeightLodMesh();
        clonedMesh.name = "Grass Instance Mesh";

        CreateComputeBuffersForMesh();
        
        argsBuffer.SetData(new int[] {meshTrianglesBuffer.count,0,0,0});//meshColorsBuffer.count三角形索引数量
    }

    /// <summary>
    /// 创建Buffer通用模板函数
    /// </summary>
    /// <param name="data"></param>
    /// <param name="stride"></param>
    /// <typeparam name="T"></typeparam>
    /// <returns></returns>
    private ComputeBuffer CreateBuffer<T>(T[] data, int stride) where T : struct
    {
        ComputeBuffer buffer = new ComputeBuffer(data.Length, stride);
        buffer.SetData(data);
        return buffer;
    }
    
    private void CreateComputeBuffersForMesh()
    {
        int[] triangles = clonedMesh.triangles;
        Vector3[] positions = clonedMesh.vertices;
        Color[] colors = clonedMesh.colors;
        Vector2[] uvs = clonedMesh.uv;

        meshTrianglesBuffer = CreateBuffer<int>(triangles, sizeof(int));
        meshPositionsBuffer = CreateBuffer<Vector3>(positions, sizeof(float)*3);
        meshColorsBuffer = CreateBuffer<Color>(colors, sizeof(float)*4);
        meshUvsBuffer = CreateBuffer<Vector2>(uvs, sizeof(float)*2);
        
        material.SetBuffer("_Triangles", meshTrianglesBuffer);
        material.SetBuffer("_Positions", meshPositionsBuffer);
        material.SetBuffer("_Colors", meshColorsBuffer);
        material.SetBuffer("_Uvs", meshUvsBuffer);
        material.SetBuffer(grassBladesBufferID, grassBladesBuffer);
    }

    private void CreateClumpTexture()
    {
        clumpingVoronoiMaterial.SetFloat("_NumClumpTypes",clumpParameters.Count);
        RenderTexture clumpVoronoiRenderTexture = new RenderTexture(clumpTextureWidth, clumpTextureHeight, 0, RenderTextureFormat.ARGBHalf,
            RenderTextureReadWrite.Linear);
        
        Graphics.Blit(null,clumpVoronoiRenderTexture,clumpingVoronoiMaterial,0);
        RenderTexture.active = clumpVoronoiRenderTexture;
        clumpTexture = new Texture2D(clumpTextureWidth, clumpTextureHeight, TextureFormat.RGBAHalf, false, true);
        clumpTexture.filterMode = FilterMode.Point;
        clumpTexture.ReadPixels(new Rect(0,0,clumpTextureWidth,clumpTextureHeight),0,0,true);
        clumpTexture.Apply();
        RenderTexture.active = null;
        RenderTexture.ReleaseTemporary(clumpVoronoiRenderTexture);
    }
   

    public void UpdateGPUParamters()
    {
        grassBladesBuffer.SetCounterValue(0);

        SetupComputeShader();
        
        int threadGroupsX = Mathf.CeilToInt(resolution/8f);
        int threadGroupsY = Mathf.CeilToInt(resolution/8f);
        
        computeShader.Dispatch(0,threadGroupsX,threadGroupsY,1);
    }

    private void UpdateClumpParametersBuffer()
    {
        if (clumpParameters.Count > 0)
        {
            if (clumpParametersArray == null || clumpParametersArray.Length != clumpParameters.Count)
            {
                clumpParametersArray = new ClumpParameters[clumpParameters.Count];
            }
            clumpParameters.CopyTo(clumpParametersArray);
            clumpParametersBuffer.SetData(clumpParametersArray);
        }
    }

    private void SetupComputeShader()
    {
        computeShader.SetInt(resolutionID, resolution);
        computeShader.SetBuffer(0,grassBladesBufferID,grassBladesBuffer);
        computeShader.SetFloat(grassSpacingID,grassSpacing);
        computeShader.SetFloat(jitterStrengthID,jitterStrength);

        if (terrain != null)
        {
            computeShader.SetVector(terrainPositionID,terrain.transform.position);
            computeShader.SetTexture(0,heightMapID,terrain.terrainData.heightmapTexture);
            if (terrain.terrainData.alphamapTextures.Length > 0)
            {
                computeShader.SetTexture(0,detailMapId,terrain.terrainData.alphamapTextures[0]);
            }
            computeShader.SetFloat(heightMapScaleID,terrain.terrainData.size.x);
            computeShader.SetFloat(heightMapMultiplierID,terrain.terrainData.size.y);
            computeShader.SetVector(terrainSizeID,terrain.terrainData.size);
        }
        
        //CullData
        computeShader.SetFloat(distanceCullStartDistID,distanceCullStartDistance);
        computeShader.SetFloat(distanceCullEndDistID,distanceCullEndDistance);
        computeShader.SetFloat(distanceCullMinimumGrassAmountID,distanceCullMinmumGrassAmount);
        computeShader.SetFloat(frustumCullNearOffsetID,frustumCullNearOffset);
        computeShader.SetFloat(frustumCullEdgeOffsetID,fruistumCullEdgeOffset);
        computeShader.SetVector(worldSpaceCameraPositionID,cam.transform.position);

        Matrix4x4 projectionMatrix = GL.GetGPUProjectionMatrix(cam.projectionMatrix, false);
        Matrix4x4 viewProjectionMatrix = projectionMatrix * cam.worldToCameraMatrix;
        computeShader.SetMatrix(vpMatrixID,viewProjectionMatrix);
        
        //Clump
        UpdateClumpParametersBuffer();
        computeShader.SetBuffer(0,clumpParametersID,clumpParametersBuffer);
        computeShader.SetFloat(numClumpParametersID,clumpParameters.Count);
        computeShader.SetTexture(0,clumpTexID,clumpTexture);
        computeShader.SetFloat(clumpScaleID,clumpScale);
        
        //Wind
        computeShader.SetTexture(0,localwindTexID,localWindTex);
        computeShader.SetFloat(localWindScaleID,localWindScale);
        computeShader.SetFloat(localWindSpeedID,localWindSpeed);
        computeShader.SetFloat(localWindStrengthID,localWindStrength);
        computeShader.SetFloat(localWindRotateAmountID,localWindRotateAmount);
        computeShader.SetFloat(timeID,Time.time);
    }

    private void RenderGrass()
    {
        ComputeBuffer.CopyCount(grassBladesBuffer,argsBuffer,sizeof(int));
        
        //ShadowCastingMode.Off全部草开启阴影投射性能消耗太高，吃不住，只能走trick方式，做模糊音影
        #if UNITY_EDITOR
              Graphics.DrawProceduralIndirect(material,bounds,MeshTopology.Triangles,argsBuffer,0,
            null,null,ShadowCastingMode.Off,true,gameObject.layer);
        #else
        Graphics.DrawProceduralIndirect(material,bounds,MeshTopology.Triangles,argsBuffer,0,
            cam,null,ShadowCastingMode.Off,true,gameObject.layer);
        #endif
  
    }
    
    private void DisposeBuffers()
    {
        DisposeBuffer(grassBladesBuffer);
        DisposeBuffer(meshTrianglesBuffer);
        DisposeBuffer(meshPositionsBuffer);
        DisposeBuffer(meshColorsBuffer);
        DisposeBuffer(meshUvsBuffer);
        DisposeBuffer(argsBuffer);
        DisposeBuffer(clumpParametersBuffer);
    }
    private void DisposeBuffer(ComputeBuffer buffer)
    {
        if (buffer != null)
        {
            buffer.Dispose();
            buffer = null;
        }
    }

    private void DestroyClumpTexture()
    {
        if (clumpTexture != null)
        {
            Destroy(clumpTexture);
            clumpTexture = null;
        }
    }
  
}
