using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public  static class ShaderConstants 
{
    public static readonly int WorldSize = Shader.PropertyToID("_WorldSize");
    public static readonly int CameraPositionWS = Shader.PropertyToID("_CameraPositionWS");
    public static readonly int CameraFrustumPlanes = Shader.PropertyToID("_CameraFrustumPlanes");
    public static readonly int PassLOD = Shader.PropertyToID("_PassLOD");
    public static readonly int AppendFinalNodeList = Shader.PropertyToID("_AppendFinalNodeList");
    public static readonly int FinalNodeList = Shader.PropertyToID("_FinalNodeList");

    public static readonly int AppendNodeList = Shader.PropertyToID("_AppendNodeList");
    public static readonly int ConsumeNodeList = Shader.PropertyToID("_ConsumeNodeList");
    public static readonly int NodeEvaluationC = Shader.PropertyToID("_NodeEvaluationC");
    public static readonly int WorldLodParams = Shader.PropertyToID("_WorldLodParams");
    public static readonly int NodeIDOffsetOfLOD = Shader.PropertyToID("_NodeIDOffsetOfLOD");
    public static readonly int NodeDescriptors = Shader.PropertyToID("_NodeDescriptors");

    public static readonly int LodMap = Shader.PropertyToID("_LodMap");
}
