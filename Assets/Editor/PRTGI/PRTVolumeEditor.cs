using System.Collections;
using System.Collections.Generic;
using UnityEditor;
using UnityEngine;

[CustomEditor(typeof(PRTProbeVolume))]
public class PRTVolumeEditor : Editor
{
    public override void OnInspectorGUI()
    {
        DrawDefaultInspector();

        if (GUILayout.Button("Generate Probes"))
        {
            PRTProbeVolume probeVolume = (PRTProbeVolume)target;
            probeVolume.GenerateProbes();
        }

        if (GUILayout.Button("Capture Scene Probes"))
        {
            PRTProbeVolume probeVolume = (PRTProbeVolume)target;
            probeVolume.ProbeCapture();
        }
    }

}
