#ifndef TERRAIN_CASTER_SHADOW_PASS
#define TERRAIN_CASTER_SHADOW_PASS

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"

float3 _LightDirection;
float3 _LightPosition;


struct Attributes
{
    // float4 positionOS   : POSITION;
    // float3 normalOS     : NORMAL;
    // float2 texcoord     : TEXCOORD0;
    // UNITY_VERTEX_INPUT_INSTANCE_ID
    float4 positionOS : POSITION;
    float2 uv : TEXCOORD0;
    uint instanceID : SV_InstanceID;
};

struct Varyings
{
    // #if defined(_ALPHATEST_ON)
    // float2 uv       : TEXCOORD0;
    // #endif
    // float4 positionCS   : SV_POSITION;
    // UNITY_VERTEX_INPUT_INSTANCE_ID

    float2 uv : TEXCOORD0;
    float2 heightUV:TEXCOORD1;
    float4 positionCS : SV_POSITION;
    half3 color: TEXCOORD2;
};



float4 GetShadowPositionHClip(Attributes input)
{
    float3 positionWS = TransformObjectToWorld(input.positionOS.xyz);
    float3 normalWS = TransformObjectToWorldNormal(float3(0,1,0));

    #if _CASTING_PUNCTUAL_LIGHT_SHADOW
    float3 lightDirectionWS = normalize(_LightPosition - positionWS);
    #else
    float3 lightDirectionWS = _LightDirection;
    #endif

    float4 positionCS = TransformWorldToHClip(ApplyShadowBias(positionWS, normalWS, lightDirectionWS));

    #if UNITY_REVERSED_Z
    positionCS.z = min(positionCS.z, UNITY_NEAR_CLIP_VALUE);
    #else
    positionCS.z = max(positionCS.z, UNITY_NEAR_CLIP_VALUE);
    #endif

    return positionCS;
}


Varyings ShadowPassVertex(Attributes input)
{
    Varyings output;
    float4 inVertex = input.positionOS;
    float2 uv = input.uv;

    RenderPatch patch = PatchList[input.instanceID];
    #if ENABLE_LOD_SEAMLESS
    FixLODConnectSeam(inVertex,uv,patch);
    #endif
    uint lod = patch.lod;
    float scale = pow(2,lod);
    uint4 lodTrans = patch.lodTrans;
    inVertex.xz *= scale;
    #if ENABLE_PATCH_DEBUG
    inVertex.xz *= 0.9;
    #endif
    inVertex.xz += patch.position;

    #if ENABLE_NODE_DEBUG
    inVertex.xyz = ApplyNodeDebug(patch,inVertex.xyz,_WorldSize);
    #endif

    float2 heightUV = (inVertex.xz + (_WorldSize.xz * 0.5) + 0.5) / (_WorldSize.xz + 1);
    float height = SAMPLE_TEXTURE2D_LOD(_HeightMap,sampler_HeightMap,heightUV,0);
    inVertex.y = height * _WorldSize.y;

    
    input.positionOS.xyz =inVertex.xyz;
    output.positionCS = GetShadowPositionHClip(input);
    output.uv = uv * scale * 8;
    output.heightUV=heightUV;
    output.color=1;
    return output;
    // Varyings output;
    // UNITY_SETUP_INSTANCE_ID(input);
    // UNITY_TRANSFER_INSTANCE_ID(input, output);
    //
    // #if defined(_ALPHATEST_ON)
    // output.uv = TRANSFORM_TEX(input.texcoord, _BaseMap);
    // #endif
    //
    // output.positionCS = GetShadowPositionHClip(input);
    // return output;
}

half4 ShadowPassFragment(Varyings input) : SV_TARGET
{
    UNITY_SETUP_INSTANCE_ID(input);

    #if defined(_ALPHATEST_ON)
    Alpha(SampleAlbedoAlpha(input.uv, TEXTURE2D_ARGS(_BaseMap, sampler_BaseMap)).a, _BaseColor, _Cutoff);
    #endif

    #if defined(LOD_FADE_CROSSFADE)
    LODFadeCrossFade(input.positionCS);
    #endif

    return 0;
}

#endif