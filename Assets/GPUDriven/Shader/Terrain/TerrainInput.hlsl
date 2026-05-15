#ifndef TERRAIN_INPUT_PASS
#define TERRAIN_INPUT_PASS

sampler2D _MainTex;
float4 _MainTex_ST;
TEXTURE2D(_HeightMap);SAMPLER(sampler_HeightMap);
TEXTURE2D(_NormalMap);SAMPLER(sampler_NormalMap);
TEXTURE2D(_TerrainShadowmapTexture);SAMPLER(sampler_TerrainShadowmapTexture);

float3 _WorldSize;
float4x4 _WorldToNormalMapMatrix;
uniform float4x4 _HizCameraMatrixVP;

StructuredBuffer<RenderPatch> PatchList;


half MainLightRealtimeShadow_Terrain(float4 shadowCoord)
{
    #if !defined(MAIN_LIGHT_CALCULATE_SHADOWS)
    return half(1.0);
    #elif defined(_MAIN_LIGHT_SHADOWS_SCREEN) && !defined(_SURFACE_TYPE_TRANSPARENT)
    return SampleScreenSpaceShadowmap(shadowCoord);
    #else
    ShadowSamplingData shadowSamplingData = GetMainLightShadowSamplingData();
    half4 shadowParams = GetMainLightShadowParams();
    return SampleShadowmap(TEXTURE2D_ARGS(_TerrainShadowmapTexture, sampler_LinearClampCompare), shadowCoord, shadowSamplingData, shadowParams, false);
    #endif
}

Light GetMainLight_Terrain(float4 shadowCoord)
{
    Light light = GetMainLight();
    light.shadowAttenuation = min(MainLightRealtimeShadow(shadowCoord),MainLightRealtimeShadow_Terrain(shadowCoord));
    return light;
}


#endif