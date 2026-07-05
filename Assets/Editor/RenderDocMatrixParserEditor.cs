using UnityEngine;
using UnityEditor;

[CustomEditor(typeof(RenderDocMatrixParser))]
public class MatrixInputComponentEditor : Editor
{
    public override void OnInspectorGUI()
    {
        RenderDocMatrixParser comp = (RenderDocMatrixParser)target;

        // 输入框（就是你要的“文字框”）
        comp.matrix = EditorGUILayout.TextArea(comp.matrix, GUILayout.Height(120));

        if (GUILayout.Button("Parse Matrix"))
        {
            comp.SetPosition();

     

            EditorUtility.SetDirty(comp);
        }

        GUILayout.Space(10);



        DrawDefaultInspector();
    }
}