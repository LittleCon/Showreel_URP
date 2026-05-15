using System.Collections;
using System.Collections.Generic;
using UnityEditor;
using UnityEngine;

[CustomEditor(typeof(TerrainMangerSystem))]
public class TerrainMangerSystemEditor : Editor
{
    SerializedProperty terrainAssetProp;
    private void OnEnable()
    {
        terrainAssetProp = serializedObject.FindProperty("terrainAsset");
    }

    public override void OnInspectorGUI()
    {
        // 绘制原本默认 Inspector
        DrawDefaultInspector();

        TerrainMangerSystem manager = (TerrainMangerSystem)target;
        EditorGUILayout.PropertyField(terrainAssetProp);
        if (terrainAssetProp.objectReferenceValue != null)
        {
            TerrainAssetV2 asset = (TerrainAssetV2)terrainAssetProp.objectReferenceValue;
            EditorGUILayout.Space();
            EditorGUILayout.LabelField("TerrainAssetV2 Details", EditorStyles.boldLabel);

            // 用 SerializedObject 包裹 asset 来实现修改同步
            SerializedObject assetSO = new SerializedObject(asset);

            EditorGUILayout.PropertyField(assetSO.FindProperty("m_worldSize"));
            EditorGUILayout.PropertyField(assetSO.FindProperty("m_maxLod"));
            EditorGUILayout.PropertyField(assetSO.FindProperty("m_baseNodeNum"));
            EditorGUILayout.PropertyField(assetSO.FindProperty("m_heightMap"));
            EditorGUILayout.PropertyField(assetSO.FindProperty("m_minMaxHeightMap"));
            EditorGUILayout.PropertyField(assetSO.FindProperty("m_normalMap"));
            EditorGUILayout.PropertyField(assetSO.FindProperty("terrainMaterial"));
            EditorGUILayout.PropertyField(assetSO.FindProperty("debugMaterial"));

            assetSO.ApplyModifiedProperties(); // 应用修改
        }

        // 应用 TerrainMangerSystem 修改
        serializedObject.ApplyModifiedProperties();
    }
}
