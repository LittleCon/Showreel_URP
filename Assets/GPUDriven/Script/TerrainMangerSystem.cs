using System;
using System.Collections;
using System.Collections.Generic;
using UnityEditor;
using UnityEngine;


public partial class TerrainMangerSystem : BaseMangerSystem<TerrainMangerSystem>
{
   public TerrainAssetV2 terrainAsset;
   
   public Camera mainCamera;
   /// <summary>
   /// 是否开启视锥裁剪
   /// </summary>
   public bool isFrustumCullEnabled = true;
   
   /// <summary>
   /// 是否开启HizCulling
   /// </summary>
   public bool isHizOcclusionCullingEnabled = true;
   
   [Range(0.01f,1000)]
   public float hizDepthBias = 1;

   [Range(0,100)]
   public int boundsHeightRedundance = 5;

   [Range(0.1f,1.9f)]
   public float distanceEvaluation = 1.2f;
   
   /// <summary>
   /// 是否处理LOD之间的接缝问题
   /// </summary>
   public bool seamLess = true;
   
   public TerrainDrawer terrainDrawer;


   private void Start()
   {
      CreateTextureArray();
      if(mainCamera == null)
         mainCamera = Camera.main;
      terrainDrawer = new TerrainDrawer(terrainAsset,mainCamera);
   }

   private void Update()
   {
      RenderTerrain();
      
      terrainAsset.terrainMaterial.SetTexture("_BlendTexArray",blendTex);
      //传递纹理数组
      terrainAsset.terrainMaterial.SetTexture("_AlbedoArray", albedoArray);
      //传递法线数组
      terrainAsset.terrainMaterial.SetTexture("_NormalArray", normalArray);
      terrainAsset.terrainMaterial.SetVector("_AlbedoTexelSize",new Vector4(albedos[0].width,(float)1/albedos[0].width,0,0));
      terrainAsset.terrainMaterial.SetTexture("_NormalMap",terrainAsset.normalMap);
      terrainAsset.terrainMaterial.SetMatrix("_WorldToNormalMapMatrix",Matrix4x4.Scale(this.terrainAsset.worldSize).inverse);
   }

   private void RenderTerrain()
   {
      terrainDrawer.ClearCommandBuffer();
      terrainDrawer.ClearBufferCounter();
      terrainDrawer.SetKeyWord();
      terrainDrawer.UpdateCameraParam();
      terrainDrawer.BuildQuadTreeMap();
      terrainDrawer.BuildLodMap();
      terrainDrawer.BuildPatchList();
     //terrainDrawer.DebugHizBounds();
      terrainDrawer.ExecuteCommandBuffer();
      terrainDrawer.DrawTerrainMesh();
   }

   private void OnDisable()
   {
      terrainDrawer.Dispose();
   }

   private Color[] cubeLodColor=new []{Color.red, Color.blue,Color.yellow, Color.green,Color.white, Color.black,  };
   private void OnDrawGizmos()
   {
      foreach (var data in terrainDrawer.BuildQuadTreeMapDataArr)
      {
         var positionWS = TerrainUtility.GetPatchPositionWS(data.xy, data.z, terrainAsset);
         var nodeSize = TerrainUtility.GetNodeSizeInLod((int)data.z,terrainAsset.sectorSize, terrainAsset.nodeDevidePatch);
         Gizmos.color= cubeLodColor[(int)data.z];
         var size = Vector3.one * nodeSize;
         size.y = 0;
         Gizmos.DrawWireCube(positionWS, size);
         Handles.Label(positionWS + Vector3.up * nodeSize * 0.5f, data.xy.ToString()+data.z.ToString());
      }
   }
}
