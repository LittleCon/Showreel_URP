using System;
using System.Collections;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;

public partial class TerrainMangerSystem
{
    /// <summary>
    /// 纹理组
    /// </summary>
    public List<Texture2D> albedos;
    /// <summary>
    /// 法线组
    /// </summary>
    public List<Texture2D> normals;
    /// <summary>
    /// SplitMap
    /// </summary>
    public List<Texture2D> splatMaps;
    /// <summary>
    /// 控制混合纹理缩放
    /// </summary>
    public List<float> blendScaleList;
    /// <summary>
    /// 控制混合纹理锐度
    /// </summary>
    public List<float> blendSharpnessList;
    
    /// <summary>
    /// 混合后的Albedo TextureArray
    /// </summary>
    public Texture2DArray albedoArray;
    /// <summary>
    /// 混合后的Normal TextureArray
    /// </summary>
    public Texture2DArray normalArray;
    
    /// <summary>
    /// 索引权重信息记录纹理
    /// </summary>
    public Texture2D blendTex;
    
    /// <summary>
    /// 临时结构体，用于保存每个材质层的索引和权重。
    /// </summary>
    struct LayerWeight
    {
        /// <summary>
        /// 纹理索引
        /// </summary>
        public int index;
        /// <summary>
        /// 纹理权重
        /// </summary>
        public float weight;
    }
    
    [Tooltip("Splat是否使用RGB通道")]
    public bool isRGBSplat;

    public int splatRGBnums;

    public void CreateTextureArray()
    {
        var heightMap = terrainAsset.heightMap;
        if (blendScaleList == null || blendScaleList.Count == 0)
        {
            blendScaleList = new List<float>();
            for (int i = 0; i < 8; i++)
            {
                blendScaleList.Add(1);
            }
        }

        if (blendSharpnessList == null || blendSharpnessList.Count == 0)
        {
            blendSharpnessList = new List<float>();
            for (int i = 0; i < 8; i++)
            {
                blendSharpnessList.Add(1);
            }
        }

        if (albedos.Count == 0) return;
        //使用首张纹理格式来制作纹理数组
        albedoArray = new Texture2DArray(albedos[0].width, albedos[0].height, albedos.Count, albedos[0].format, true,
            false);
        normalArray = new Texture2DArray(normals[0].width, normals[0].height, normals.Count, normals[0].format, true,
            false);

        //循环纹理，copy到纹理数组
        for (int i = 0; i < albedos.Count; i++)
        {
            for (int j = 0; j < albedos[i].mipmapCount; j++)
            {
                Graphics.CopyTexture(albedos[i], 0, j, albedoArray, i, j);
                Graphics.CopyTexture(normals[i], 0, j, normalArray, i, j);
            }
        }

     

        //生成保存纹理索引和权重信息的纹理
        var width = heightMap.width;
        var height = heightMap.height;
        
        if (blendTex == null)
        {
            blendTex = new Texture2D(width, height, TextureFormat.R16, false, true)
            {
                name = "_BlendTexArray",
                anisoLevel = 0,
                filterMode = FilterMode.Point,
                wrapMode = TextureWrapMode.Clamp
            };
        }
        
        var splatCount = albedos.Count;
        //Weight结构体数组，每个纹理对应一个数组
        var weights = new LayerWeight[isRGBSplat ? splatCount * splatRGBnums : splatCount];
        //纹理索引数组，高度图每个像素对应一个元素
        var tileIndex = new int2[width * height];
        //权重索引数组，高度图每个像素对应一个元素
        var weightVal = new int[width * height];
        var count = 0;

        //遍历每个高度图像素
        for (int i = 0; i < width; i++)
        {
            for (int j = 0; j < height; j++)
            {
                //如果splatmap是rgb格式，那么从每个颜色通道计算权重
                if (isRGBSplat)
                {
                    for (int k = 0; k < splatMaps.Count; k++)
                    {
                        int splatIndex = k;
                        weights[k * splatRGBnums].weight = splatMaps[splatIndex].GetPixel(i, j)[0];
                        weights[k * splatRGBnums + 1].weight = splatMaps[splatIndex].GetPixel(i, j)[1];
                        weights[k * splatRGBnums + 2].weight = splatMaps[splatIndex].GetPixel(i, j)[2];
                        weights[k * splatRGBnums].index = k * splatRGBnums;
                        weights[k * splatRGBnums + 1].index = k * splatRGBnums + 1;
                        weights[k * splatRGBnums + 2].index = k * splatRGBnums + 2;
                    }
                }
                else
                {
                    //如果是单通道格式，只需要读取r即可
                    for (int k = 0; k < splatCount; k++)
                    {
                        int splatIndex = k;
                        weights[k].weight = splatMaps[splatIndex].GetPixel(i, j).r;
                        weights[k].index = k;
                    }
                }
                //权重从大到小排序。
                Array.Sort(weights, (a, b) => { return -a.weight.CompareTo(b.weight); });
                //单个像素只混合两个albedo，因此取前两个权重
                var tw = 0f;
                var blendCount = 2;
                for (int k = 0; k < blendCount; k++)
                {
                    tw += weights[k].weight;
                }
                //如果两个权重之和为 0，强制第一个材质为 1。
                if (tw == 0)
                {
                    tw = 1;
                    weights[0].weight = 1;
                }
                //否则归一化，使权重之和为 1
                else
                {
                    for (int k = 0; k < blendCount; k++)
                    {
                        weights[k].weight /= tw;
                    }
                }
                //填充数据
                tileIndex[i * height + j] = new int2(weights[0].index, weights[1].index);
                float weightDiff = Mathf.Clamp(weights[0].weight - weights[1].weight, 0, 0.9999f);
                weightVal[i * height + j] = Mathf.FloorToInt(64f * weightDiff);
            }
        }
        //把前两个材质索引和权重差编码到 16 位整数：高 5 位：第一个材质索引，中 5 位：第二个材质索引，低 6 位：权重差
        var texByte = new ushort[width * height];
        for (int i = 0; i < tileIndex.Length; i++)
        {
            texByte[i] = (ushort)(weightVal[i] + (tileIndex[i].y << 6) + (tileIndex[i].x << 11));

        }
        
        byte[] texBytes = new byte[texByte.Length * 2];

        Buffer.BlockCopy(texByte, 0, texBytes, 0, texByte.Length * 2);
        blendTex.LoadRawTextureData(texBytes);
        blendTex.Apply(false, false);
       // byte[] pngData = blendTex.EncodeToPNG();

        //File.WriteAllBytes(Path.Combine("Assets/Textures/Environment", "BlendTex.png"), pngData);
    }
    
    private void OnDestroy()
    {
        DestroyImmediate(albedoArray);
        DestroyImmediate(normalArray);
       
    }
}
