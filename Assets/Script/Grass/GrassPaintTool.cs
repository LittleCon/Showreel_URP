using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class PaintTool : MonoBehaviour
{
    public DrawType drawType;
    public Texture2D flowMapTexture;
    public Texture2D MaskMapTexture;
    
    public TextureType textureType;
    public LayerMask layerMask;
    

    public RGBSplit rgbSplit;

    #region Grass

    public Texture2D growMaskMap;
    public Texture2D colorMap;

    #endregion
    
    
    public enum DrawType
    {
        SkinnedMesh,
        Mesh,
        Grass
    }
    public enum TextureType
    {
        MaskMap,
        ColorMap,
        FlowMap,
    }

    public enum RGBSplit
    {
        R,
        G,
        B,
        A,
    }
}
