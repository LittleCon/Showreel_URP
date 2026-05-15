using System.Collections;
using System.Collections.Generic;
using UnityEngine;

    [CreateAssetMenu(menuName = "GPUDrivenTerrainLearn/TerrainAssetV2")]
    public class TerrainAssetV2 : ScriptableObject
    {
        [SerializeField]
        private ComputeShader m_terrainCompute;
        
        public ComputeShader terrainComputeShader=> m_terrainCompute;
        
        /// <summary>
        /// 最大Lod分级
        /// </summary>
        [SerializeField]
        private  int m_maxLod =5;

        public int maxLod=>m_maxLod;
        
        /// <summary>
        /// MAX LOD下，世界由nxn个区块组成
        /// </summary>
        [SerializeField]
        private int m_baseNodeNum = 5;
        
        public int baseNodeNum => m_baseNodeNum;
        
        [SerializeField]
        private int m_nodeDevidePatch = 8;
        
        public int nodeDevidePatch => m_nodeDevidePatch;
        
        public int sectorSize=>(int)worldSize.x/((1 << maxLod) * nodeDevidePatch*baseNodeNum);
        
        
        /// <summary>
        /// 世界大小
        /// </summary>
        [SerializeField]
        private Vector3 m_worldSize = new Vector3(10240,2048,10240);
        
        public Vector3 worldSize => m_worldSize;
        /// <summary>
        /// 高度图
        /// </summary>
        [SerializeField]
        private Texture2D m_heightMap;
        
        public Texture2D heightMap => m_heightMap;
        /// <summary>
        /// bounds尺寸
        /// </summary>
        [SerializeField]
        private Texture2D m_minMaxHeightMap;
        
        public Texture2D minMaxHeightMap => m_minMaxHeightMap;
        /// <summary>
        /// 法线纹理
        /// </summary>
        [SerializeField]
        private Texture2D m_normalMap;
        
        public Texture2D normalMap => m_normalMap;

      
        
        public RenderTexture hizmap ;
        
        public Material terrainMaterial;
        
        public Material debugMaterial;
        
 

      

    }



