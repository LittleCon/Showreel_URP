using System;
using System.Collections;
using System.IO;
using UnityEditor;
using UnityEditor.EditorTools;
using UnityEngine;
using UnityEngine.UI;

[CustomEditor(typeof(PaintTool))]
[CanEditMultipleObjects]
public class PaintToolEditor : Editor
{
    /// <summary>
    /// 是否开始绘制
    /// </summary>
    bool isPaint;
    
    float brushSize = 16f;
    float brushStronger = 0.5f;
    
    Texture[] brushTex;
    Texture[] texLayer;
    
    int selBrush = 0;
    int selTex = 0;
    
    Texture2D MaskTex;
    Texture2D FlowMapTex; 
    int brushSizeInPourcent;
    // 在类中添加一个私有变量来存储前一帧的UV坐标
    private Vector2 previousUV = Vector2.zero;
    //flow
    public Vector2 furDir = new Vector2(0, 1);
    
    private PaintTool PaintTool;
    Texture2D currentEditorTexture;
    private bool clear;
    private Color brushColor;
    private void ShowCommonProperties()
    {
        IniBrush(); //获取笔刷
        GUILayout.BeginHorizontal();
        GUILayout.FlexibleSpace();
        GUIStyle boolBtnOn = new GUIStyle(GUI.skin.GetStyle("Button"));
        isPaint = GUILayout.Toggle(isPaint, EditorGUIUtility.IconContent("EditCollider"), boolBtnOn, GUILayout.Width(35), GUILayout.Height(25));
        GUILayout.FlexibleSpace();
        GUILayout.EndHorizontal();
        brushSize = (int)EditorGUILayout.Slider("Brush Size", brushSize, 1, 36);
        brushStronger = EditorGUILayout.Slider("Brush Stronger", brushStronger, 0, 1f);
        clear = EditorGUILayout.Toggle("Clear", clear);
        GUILayout.BeginHorizontal();
        GUILayout.FlexibleSpace();
        GUILayout.BeginHorizontal("box", GUILayout.Width(318));
        selBrush = GUILayout.SelectionGrid(selBrush, brushTex, 9, "gridlist", GUILayout.Width(340), GUILayout.Height(70));
        GUILayout.EndHorizontal();
        GUILayout.FlexibleSpace();
        GUILayout.EndHorizontal();
        
    }
    private void ShowPaintTool()
    {
        ShowCommonProperties();
    }
    public override void OnInspectorGUI()
    {
        serializedObject.Update();
        PaintTool = (PaintTool)target;
        PaintTool.drawType=(PaintTool.DrawType)EditorGUILayout.EnumPopup("Draw Type", PaintTool.drawType);
       
        switch (PaintTool.drawType)
        {
            case PaintTool.DrawType.Grass:
                PaintTool.textureType=(PaintTool.TextureType)EditorGUILayout.EnumPopup("遮罩类型", PaintTool.textureType);
                if (PaintTool.textureType == PaintTool.TextureType.MaskMap)
                {
                    PaintTool.growMaskMap=(Texture2D)EditorGUILayout.ObjectField("草生成区域遮罩",
                        PaintTool.growMaskMap,typeof(Texture2D),false);
                    ShowPaintTool();
                    currentEditorTexture = PaintTool.growMaskMap;
                   
                }
                else if (PaintTool.textureType == PaintTool.TextureType.ColorMap)
                {
                    PaintTool.colorMap=(Texture2D)EditorGUILayout.ObjectField("草颜色遮罩",
                        PaintTool.colorMap,typeof(Texture2D),false);
                    brushColor = EditorGUILayout.ColorField("草颜色", brushColor);
                    ShowPaintTool();
                    currentEditorTexture = PaintTool.colorMap;
                }
                break;
            case PaintTool.DrawType.SkinnedMesh:
                if(PaintTool.textureType==PaintTool.TextureType.ColorMap)return;
                PaintTool.textureType=(PaintTool.TextureType)EditorGUILayout.EnumPopup("遮罩类型", PaintTool.textureType);
                PaintTool.MaskMapTexture=(Texture2D)EditorGUILayout.ObjectField("区域遮罩",
                    PaintTool.MaskMapTexture,typeof(Texture2D),false);
                ShowPaintTool();
                currentEditorTexture = PaintTool.MaskMapTexture;
                break;
            case PaintTool.DrawType.Mesh:
                PaintTool.textureType=(PaintTool.TextureType)EditorGUILayout.EnumPopup("遮罩类型", PaintTool.textureType);
                if(PaintTool.textureType==PaintTool.TextureType.ColorMap)return;
                PaintTool.MaskMapTexture=(Texture2D)EditorGUILayout.ObjectField("区域遮罩",
                    PaintTool.MaskMapTexture,typeof(Texture2D),false);
                ShowPaintTool();
                currentEditorTexture = PaintTool.MaskMapTexture;
                break;

        }
        if(currentEditorTexture!=null)
            SaveTexture(currentEditorTexture);
        else
            CreateBlackTexture(512,512,PaintTool.drawType);
       
        serializedObject.ApplyModifiedProperties();
    }
    
    void OnSceneGUI()
    {
        if (isPaint&&currentEditorTexture!=null)
        {
            PaintTool painter = Selection.activeTransform.gameObject.GetComponent<PaintTool>();
            Painter(currentEditorTexture,painter.textureType);
        
        
        }
    }

    void Painter(Texture2D tex, PaintTool.TextureType type)
    {
        Transform CurrentSelect = Selection.activeTransform;
        float orthographicSize=10f;
        
        if ( PaintTool.drawType == PaintTool.DrawType.Mesh )
        {
            MeshFilter temp = CurrentSelect.GetComponent<MeshFilter>();//获取当前模型的MeshFilter
            orthographicSize = (brushSize * CurrentSelect.localScale.x) * (temp.sharedMesh.bounds.size.x / 200);//笔刷在模型上的正交大小
        }
        else if( PaintTool.drawType== PaintTool.DrawType.SkinnedMesh)
        {
            SkinnedMeshRenderer temp = CurrentSelect.GetComponent<SkinnedMeshRenderer>();//获取当前模型的MeshFilter
           
            temp.TryGetComponent<MeshCollider>(out MeshCollider meshCollider);
            if (meshCollider != null&& meshCollider.sharedMesh!=null)
            {
                Mesh bakedMesh = new Mesh();
                temp.BakeMesh(bakedMesh);
                meshCollider.sharedMesh = bakedMesh;
            }
            
           
            orthographicSize = (brushSize * CurrentSelect.localScale.x) * (temp.sharedMesh.bounds.size.x / 200);//笔刷在模型上的正交大小
        }else if (PaintTool.drawType ==PaintTool.DrawType.Grass)
        {
            Terrain terrain = CurrentSelect.GetComponent<Terrain>();
            orthographicSize = (brushSize * CurrentSelect.localScale.x) ;
        }
      
        brushSizeInPourcent = (int)Mathf.Round((brushSize * tex.width) / 100);//笔刷在模型上的大小
        bool ToggleF = false;
        Event e = Event.current;
        HandleUtility.AddDefaultControl(0);
        RaycastHit raycastHit = new RaycastHit();
        Ray ray = HandleUtility.GUIPointToWorldRay(e.mousePosition);//从鼠标位置发射一条射线
    
        if (Physics.Raycast(ray, out raycastHit, Mathf.Infinity)) //射线检测名为"ground"的层
        {
            Handles.color = new Color(1f, 1f, 0f, 1f);//颜色
            Handles.DrawWireDisc(raycastHit.point, raycastHit.normal, orthographicSize);//根据笔刷大小在鼠标位置显示一个圆
            if ((e.type == EventType.MouseDrag && e.alt == false && e.control == false && e.shift == false &&
                 e.button == 0) || (e.type == EventType.MouseDown && e.shift == false && e.alt == false &&
                                    e.control == false && e.button == 0 && ToggleF == false))
            {
                Color targetColor = new Color(1f, 0f, 0f, 0f);
                if (PaintTool.drawType == PaintTool.DrawType.Grass)
                {
                    if(PaintTool.textureType == PaintTool.TextureType.MaskMap)
                        targetColor = new Color(1f, 0f, 0f, 0f);
                    else if (PaintTool.textureType == PaintTool.TextureType.ColorMap)
                        targetColor = brushColor;
                }else if (PaintTool.drawType == PaintTool.DrawType.SkinnedMesh||PaintTool.drawType == PaintTool.DrawType.Mesh)
                {
                    if (type == PaintTool.TextureType.FlowMap)
                    {
                        Vector2 currentUV = raycastHit.textureCoord;
                        currentUV.x *= tex.width;
                        currentUV.y *= tex.height;
                
                        if (previousUV != Vector2.zero)
                        {
                            // 计算滑动方向
                            Vector2 direction = currentUV - previousUV;
                            furDir = direction.normalized;
                
                            targetColor = new Color(-furDir.x * 0.5f + 0.5f, -furDir.y * 0.5f + 0.5f, 0);
                        }
                
                        previousUV = currentUV;
                    }
                    else
                    {
                        targetColor = Color.red;
                    }
                   
                }
                if(clear)
                    targetColor = new Color(0f, 0f, 0f, 0f);
                Vector2 pixelUV = raycastHit.textureCoord;
                
           
                //计算笔刷所覆盖的区域
                int PuX = Mathf.FloorToInt(pixelUV.x * tex.width);
                int PuY = Mathf.FloorToInt(pixelUV.y * tex.height);
                int x = Mathf.Clamp(PuX - brushSizeInPourcent / 2, 0, tex.width - 1);
                int y = Mathf.Clamp(PuY - brushSizeInPourcent / 2, 0, tex.height - 1);
                int width = Mathf.Clamp((PuX + brushSizeInPourcent / 2), 0, tex.width) - x;
                int height = Mathf.Clamp((PuY + brushSizeInPourcent / 2), 0, tex.height) - y;
                
                Color[] terrainBay = tex.GetPixels(x, y, width, height, 0);//获取Control贴图被笔刷所覆盖的区域的颜色
              
                Texture2D TBrush = brushTex[selBrush] as Texture2D;//获取笔刷性状贴图
                float[] brushAlpha = new float[brushSizeInPourcent * brushSizeInPourcent];//笔刷透明度
                
                //根据笔刷贴图计算笔刷的透明度
                for (int i = 0; i < brushSizeInPourcent; i++)
                {
                    for (int j = 0; j < brushSizeInPourcent; j++)
                    {
                        brushAlpha[j * brushSizeInPourcent + i] = TBrush.GetPixelBilinear(((float)i) / brushSizeInPourcent, ((float)j) / brushSizeInPourcent).a;
                    }
                }
                
                //计算绘制后的颜色
                for (int i = 0; i < height; i++)
                {
                    for (int j = 0; j < width; j++)
                    {
                        int index = (i * width) + j;
                        float Stronger = brushAlpha[Mathf.Clamp((y + i) - (PuY - brushSizeInPourcent / 2), 0, brushSizeInPourcent - 1) * brushSizeInPourcent + Mathf.Clamp((x + j) - (PuX - brushSizeInPourcent / 2), 0, brushSizeInPourcent - 1)] * brushStronger;

                        terrainBay[index] = Color.Lerp(terrainBay[index], targetColor, Stronger);
                    }
                }
                Undo.RegisterCompleteObjectUndo(tex, "meshPaint");//保存历史记录以便撤销
                tex.SetPixels(x, y, width, height, terrainBay, 0);//把绘制后的Control贴图保存起来
                
              
                tex.Apply();
                ToggleF = true;
                e.Use(); // 标记事件为已使用
            }
            
            if (Input.GetMouseButtonUp(0))
            {
                previousUV = Vector2.zero;
            }
        }

    }
    
    public void CreateBlackTexture(int width, int height, PaintTool.DrawType type,bool mipChain = false)
    {
        if (GUILayout.Button("Create Map"))
        {
            var format = TextureFormat.RGBA32;
            var pxielColor = Color.black;
            if (type == PaintTool.DrawType.Grass)
            {
                format = TextureFormat.R8;
                pxielColor=Color.white;
            }
    
            
            // 创建Texture2D
            Texture2D tex = new Texture2D(width, height, format, mipChain);
            tex.wrapMode = TextureWrapMode.Clamp;
            tex.filterMode = FilterMode.Bilinear;
       
      
            // 创建黑色像素数组
            Color[] blackPixels = new Color[width * height];
            for (int i = 0; i < blackPixels.Length; i++)
            {
                blackPixels[i] = pxielColor;
            }

            // 设置像素并应用
            tex.SetPixels(blackPixels);
            tex.Apply();

            string path = "Assets/Terrain/Grass/Black.png";
            byte[] bytes = tex.EncodeToPNG();
            File.WriteAllBytes(path, bytes);

            EditorApplication.delayCall += () =>
            {
                AssetDatabase.ImportAsset(path, ImportAssetOptions.ForceUpdate);
                TextureImporter ti = AssetImporter.GetAtPath(path) as TextureImporter;
                if (ti != null)
                {
                    ti.textureCompression = TextureImporterCompression.Uncompressed; // 不压缩
                    ti.isReadable = true; // CPU 可读写
                    ti.mipmapEnabled = false; // 可选：不生成mipmap
                    AssetDatabase.ImportAsset(path, ImportAssetOptions.ForceUpdate);
                }
            };
        }

    }
    
    //获取笔刷
    void IniBrush()
    {
        string T4MEditorFolder = "Assets/Editor/GrassPaint/";
        ArrayList BrushList = new ArrayList();
        Texture BrushesTL;
        int BrushNum = 0;
        //从Brush0.png这个文件名开始对Assets/MeshPaint/Editor/Brushes文件夹进行搜索，把搜到的图片加入到ArrayList里
        do
        {
            BrushesTL = (Texture)AssetDatabase.LoadAssetAtPath(T4MEditorFolder + "Brushes/Brush" + BrushNum + ".png",
                typeof(Texture));

            if (BrushesTL)
            {
                BrushList.Add(BrushesTL);
            }

            BrushNum++;
        } while (BrushesTL);

        brushTex = BrushList.ToArray(typeof(Texture)) as Texture[]; //把ArrayList转为Texture[]
    }
    
    //需要绘制的纹理
    void layerTex()
    {
        Transform Select = Selection.activeTransform;

        texLayer = new Texture[2];
        texLayer[0] = Select.gameObject.GetComponent<PaintTool>().MaskMapTexture as Texture;
        texLayer[1] = Select.gameObject.GetComponent<PaintTool>().flowMapTexture as Texture;
    }

    bool Cheak()
    {
        bool Cheak = false;

        if (Selection.activeTransform == null)
        {
            EditorGUILayout.HelpBox("没有选中任何对象！", MessageType.Warning);
            return false;
        }

        PaintTool painter = Selection.activeTransform.gameObject.GetComponent<PaintTool>();
        if (painter == null)
        {
            EditorGUILayout.HelpBox("选中的GameObject上没有PaintTool组件！", MessageType.Warning);
            return false;
        }

        if (painter.flowMapTexture == null&&painter.MaskMapTexture==null)
        {
            EditorGUILayout.HelpBox("当前模型未设置FlowMap，绘制功能不可用！", MessageType.Error);
            // 其他代码...
            return false;
        }
        else
        {
            Cheak = true;
        }

        return Cheak;
    }
    
    public void SaveTexture(Texture2D tex)
    {
        if (GUILayout.Button("SaveMap"))
        {
            if (tex == null)
            {
                Debug.LogError("Tex is null, cannot save texture.");
                return;
            }

            string path = AssetDatabase.GetAssetPath(tex);
            byte[] bytes = tex.EncodeToPNG();
            File.WriteAllBytes(path, bytes);
            Debug.Log("Texture saved at " + path);

            // 使用延迟调用进行资源导入
            EditorApplication.delayCall += () => {
                AssetDatabase.ImportAsset(path, ImportAssetOptions.ForceUpdate);
                Debug.Log("Asset database updated.");
            };
        }
       
    }
}