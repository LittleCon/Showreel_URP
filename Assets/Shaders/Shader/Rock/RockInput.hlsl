#ifndef ROCK_INPUT
#define ROCK_INPUT

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

sampler2D _CoverageHeight;
sampler2D _CoverageAlbedo;
sampler2D _CoverageNormal;
sampler2D _CoverageMask;

TEXTURE2D(_AlbedoMap);SAMPLER(sampler_AlbedoMap);
TEXTURE2D(_NormalMap);SAMPLER(sampler_NormalMap);
TEXTURE2D(_MaskMapRGBA);SAMPLER(sampler_MaskMapRGBA);
TEXTURE2D(_DetailNormal);SAMPLER(sampler_DetailNormal);
TEXTURE2D(_DetailMask);SAMPLER(sampler_DetailMask);
TEXTURE2D(_DetailAlbedo);SAMPLER(sampler_DetailAlbedo);
float _Smoothness;
float _Occlusion;
float _CoverageSmoothness;
float _CoverageAO;
float _NormalBlur;
float _DisplacementAmount;
float _CoverageAmount;
float _CoverageFalloff;
float _NormalIntensity;
float _DetailNormalIntensity;
float _TerrainBlender;
float4 _TilingCoverage;
float4 _TilingDetail;
float4 _OffsetDetail;


inline float4 TriplanarSampling(sampler2D topTexMap, float3 worldPos, float3 worldNormal, float falloff, float2 tiling )
{
    float3 projNormal = ( pow( abs( worldNormal ), falloff ) );
    projNormal /= ( projNormal.x + projNormal.y + projNormal.z ) + 0.00001;
    float3 nsign = sign( worldNormal );
    half4 xNorm; half4 yNorm; half4 zNorm;
    xNorm = tex2Dlod( topTexMap, float4(tiling * worldPos.zy * float2(  nsign.x, 1.0 ), 0, 0) );
    yNorm = tex2Dlod( topTexMap, float4(tiling * worldPos.xz * float2(  nsign.y, 1.0 ), 0, 0) );
    zNorm = tex2Dlod( topTexMap, float4(tiling * worldPos.xy * float2( -nsign.z, 1.0 ), 0, 0) );
    return xNorm * projNormal.x + yNorm * projNormal.y + zNorm * projNormal.z;
}

inline float4 TriplanarSampling157( sampler2D topTexMap, float3 worldPos, float3 worldNormal, float falloff, float2 tiling, float3 normalScale, float3 index )
{
    float3 projNormal = ( pow( abs( worldNormal ), falloff ) );
    projNormal /= ( projNormal.x + projNormal.y + projNormal.z ) + 0.00001;
    float3 nsign = sign( worldNormal );
    half4 xNorm; half4 yNorm; half4 zNorm;
    xNorm = tex2D( topTexMap, tiling * worldPos.zy * float2(  nsign.x, 1.0 ) );
    yNorm = tex2D( topTexMap, tiling * worldPos.xz * float2(  nsign.y, 1.0 ) );
    zNorm = tex2D( topTexMap, tiling * worldPos.xy * float2( -nsign.z, 1.0 ) );
    return xNorm * projNormal.x + yNorm * projNormal.y + zNorm * projNormal.z;
}

inline float3 TriplanarSampling151( sampler2D topTexMap, float3 worldPos, float3 worldNormal, float falloff, float2 tiling, float3 normalScale, float3 index )
{
    float3 projNormal = ( pow( abs( worldNormal ), falloff ) );
    projNormal /= ( projNormal.x + projNormal.y + projNormal.z ) + 0.00001;
    float3 nsign = sign( worldNormal );
    half4 xNorm; half4 yNorm; half4 zNorm;
    xNorm = tex2D( topTexMap, tiling * worldPos.zy * float2(  nsign.x, 1.0 ) );
    yNorm = tex2D( topTexMap, tiling * worldPos.xz * float2(  nsign.y, 1.0 ) );
    zNorm = tex2D( topTexMap, tiling * worldPos.xy * float2( -nsign.z, 1.0 ) );
    xNorm.xyz  = half3( UnpackNormalScale( xNorm , 1.0 ).xy * float2(  nsign.x, 1.0 ) + worldNormal.zy, worldNormal.x ).zyx;
    yNorm.xyz  = half3( UnpackNormalScale( yNorm , 1.0 ).xy * float2(  nsign.y, 1.0 ) + worldNormal.xz, worldNormal.y ).xzy;
    zNorm.xyz  = half3( UnpackNormalScale( zNorm , 1.0 ).xy * float2( -nsign.z, 1.0 ) + worldNormal.xy, worldNormal.z ).xyz;
    return normalize( xNorm.xyz * projNormal.x + yNorm.xyz * projNormal.y + zNorm.xyz * projNormal.z );
}
			
inline float4 TriplanarSampling289( sampler2D topTexMap, float3 worldPos, float3 worldNormal, float falloff, float2 tiling, float3 normalScale, float3 index )
{
    float3 projNormal = ( pow( abs( worldNormal ), falloff ) );
    projNormal /= ( projNormal.x + projNormal.y + projNormal.z ) + 0.00001;
    float3 nsign = sign( worldNormal );
    half4 xNorm; half4 yNorm; half4 zNorm;
    xNorm = tex2D( topTexMap, tiling * worldPos.zy * float2(  nsign.x, 1.0 ) );
    yNorm = tex2D( topTexMap, tiling * worldPos.xz * float2(  nsign.y, 1.0 ) );
    zNorm = tex2D( topTexMap, tiling * worldPos.xy * float2( -nsign.z, 1.0 ) );
    return xNorm * projNormal.x + yNorm * projNormal.y + zNorm * projNormal.z;
}

float4 _TerrainPosition;
float4 _TerrainSize;
TEXTURE2D(_TerrainSplatMap);SAMPLER(sampler_TerrainSplatMap);
TEXTURE2D(_TerrainPreTextre);SAMPLER(sampler_TerrainPreTextre);
TEXTURE2D(_TerrainHeightMap);SAMPLER(sampler_TerrainHeightMap);
float3 SampleTerrain(float3 positionWS,float3 albedo,float2 screenUV)
{
    float2 terrainUV =( positionWS-_TerrainPosition).xz/_TerrainSize.xz;
    float terrainHeight = SAMPLE_TEXTURE2D(_TerrainHeightMap,sampler_TerrainHeightMap,terrainUV)*_TerrainSize.y;
    terrainHeight+=_TerrainPosition.y;
    float currentHeight = positionWS.y;
    float d = saturate(currentHeight-terrainHeight );
    float y = smoothstep(0, 0.1, d);
   

    float4 terrainAlbedo = SAMPLE_TEXTURE2D(_TerrainPreTextre,sampler_TerrainPreTextre,screenUV);
    float3 finalAlbedo = lerp(terrainAlbedo,albedo,y);
    return finalAlbedo;
}

#endif // CUBIC_BEZIER_INCLUDED