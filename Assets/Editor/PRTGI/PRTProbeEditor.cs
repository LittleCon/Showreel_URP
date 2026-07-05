using System.Collections;
using System.Collections.Generic;
using UnityEditor;
using UnityEngine;

[CustomEditor(typeof(PRTProbe))]
public class PRTProbeEditor : Editor
{
    public override void OnInspectorGUI() 
    {
        DrawDefaultInspector();

        if(GUILayout.Button("Probe Capture")) 
        {
            PRTProbe probe = (PRTProbe)target;
            probe.CaptureGbufferCubemaps();
        }
    }
}
