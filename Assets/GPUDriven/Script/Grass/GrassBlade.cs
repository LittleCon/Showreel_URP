using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class GrassBlade : MonoBehaviour
{
    public Material material;
    void Start()
    {
        var cloneMesh = GrassMesh.CreateHeightLodMesh();
        MeshFilter meshFilter = gameObject.AddComponent<MeshFilter>();
        MeshRenderer meshRenderer = gameObject.AddComponent<MeshRenderer>();
        meshFilter.mesh = cloneMesh;
        meshRenderer.material = material;
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}
