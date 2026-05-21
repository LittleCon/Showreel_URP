#ifndef ROCK_FORWARDPASS
#define ROCK_FORWARDPASS

struct Attributes
{
    float4 positionOS:POSITION;
    float2 uv:TEXCOORD0;
    float2 uv1:TEXCOORD1;
    float3 normalOS:NORMAL;
    float4 tangentOS:TANGENT;
  
};


struct Varings
{
    float4 positionCS:SV_POSITION;
    float2 uv:TEXCOORD1;
    float4 screenPos:TEXCOORD2;
    float3 positionWS:TEXCOORD7;
    
};

float4 _TerrainPosition;
float4 _TerrainSize;
TEXTURE2D(_TerrainSplatMap);SAMPLER(sampler_TerrainSplatMap);
TEXTURE2D(_TerrainAlbedo);SAMPLER(sampler_TerrainAlbedo);
TEXTURE2D(_TerrainHeightMap);SAMPLER(sampler_TerrainHeightMap);
Varings vert(Attributes input)
{
    Varings output;
    output.positionCS=TransformObjectToHClip(input.positionOS);
    output.positionWS = TransformObjectToWorld(input.positionOS);
    output.screenPos=ComputeScreenPos(output.positionCS);
    return output;
}

TEXTURE2D(_TerrainPreTextre);SAMPLER(sampler_TerrainPreTextre);
float4 frag(Varings input):SV_Target
{
    float2 terrainUV =( input.positionWS-_TerrainPosition).xz/_TerrainSize.xz;
    float terrainHeight = SAMPLE_TEXTURE2D(_TerrainHeightMap,sampler_TerrainHeightMap,terrainUV)*_TerrainSize.y;
    terrainHeight+=_TerrainPosition.y;
    float currentHeight = input.positionWS.y;
    float d = saturate(currentHeight-terrainHeight );
    float y = smoothstep(0, 0.5, d);
   


    float2 screenUV = input.screenPos.xy/input.screenPos.w;
    float4 terrainAlbedo = SAMPLE_TEXTURE2D(_TerrainPreTextre,sampler_TerrainPreTextre,screenUV);
    float4 finalAlbedo = lerp(terrainAlbedo,1,y);
    return finalAlbedo;
				
}

#endif // CUBIC_BEZIER_INCLUDED