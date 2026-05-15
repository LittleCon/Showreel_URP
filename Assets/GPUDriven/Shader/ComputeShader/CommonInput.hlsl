#ifndef TERRAIN_COMMON_INPUT
#define TERRAIN_COMMON_INPUT

struct NodeDescriptor{
    uint branch;
};

struct RenderPatch{
    float2 position;
    float2 minMaxHeight;
    uint lod;
    uint4 lodTrans;
};

struct Bounds{
    float3 minPosition;
    float3 maxPosition;
};


/**
其中:
- nodeSize为Node的边长(米)
- patchExtent等于nodeSize/16
- nodeCount等于WorldSize/nodeSize
- sectorCountPerNode等于2^lod
**/
uniform float4 _WorldLodParams[6];


float GetNodeSize(uint lod)
{
    return _WorldLodParams[lod].x;
}

float GetNodeCount(uint lod)
{
    return _WorldLodParams[lod].z;
}




#endif