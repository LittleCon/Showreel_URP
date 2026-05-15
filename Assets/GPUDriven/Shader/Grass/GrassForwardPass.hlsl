#ifndef GRASS_FORWARD_PASS
#define GRASS_FORWARD_PASS

struct GrassBlade
{
    float3 position;
    float rotAngle;
    float hash;
    float height;
    float width;
    float tilt;
    float bend;
    float3 surfaceNorm;
    float windForce;
    float sideBend;
};

StructuredBuffer<GrassBlade>_GrassBlades;
StructuredBuffer<int> _Triangles;
StructuredBuffer<float4>_Colors;
StructuredBuffer<float2>_Uvs;

struct Attributes
{
    uint vertexID:SV_VertexID;
    uint instanceID:SV_InstanceID;
};

struct Varyings
{
    float4 positionCS : SV_POSITION;
    float2 uv : TEXCOORD0;
    float3 curvedNorm:TEXCOORD1;
    float3 originalNorm:TEXCOORD2;
    float3 positionWS:TEXCOORD3;
    float t :TEXCOORD4;
};


Varyings vert (Attributes input)
{
    Varyings output;
    GrassBlade blade = _GrassBlades[input.instanceID];
    float bend=blade.bend;
    float height=blade.height;
    float tilt=blade.tilt;
    float hash = blade.hash;
    float windForce = blade.windForce;
    
    float3 p0=GetP0();
    float3 p3=GetP3(height,tilt);

    float3 p1 = 0;
    float3 p2 = 0;
    GetP1P2P3(p0,p3,hash,windForce,bend,p1,p2);

    int positionIndex = _Triangles[input.vertexID];
    float4 vertColor = _Colors[positionIndex];
    float2 uv = _Uvs[positionIndex];
  
    //生成网格时 固定的从草根（0）->草尖（1）
    float t =vertColor.r;

    float3 centerPos = CubicBezier(p0,p1,p2,p3,t);

    float width = blade.width*(1-_TaperAmount*t);
    float side = vertColor.g*2-1;
    float3 positionOS = centerPos+float3(0,0,side*width);
    float3 tangent = CubicBezierTangent(p0,p1,p2,p3,t);
    float3 normal = normalize(cross(tangent,float3(0,0,1)));

    float3 curvedNorm = normal;
    curvedNorm.z+=side*_CurvedNormalAmount;
    curvedNorm = normalize(curvedNorm);

    //控制y轴旋转
    float angle=blade.rotAngle;
    //控制草叶被观察时的旋转
    float sideBend=blade.sideBend;
    
    float3x3 rotMat=RotAxis3x3(-angle,float3(0,1,0));
    
    float3x3 sideRot = RotAxis3x3(sideBend,normalize(tangent));
    
    positionOS=positionOS-centerPos;
    normal = mul(sideRot,normal);
    curvedNorm=mul(sideRot,curvedNorm);
    positionOS=mul(sideRot,positionOS);

    positionOS=positionOS+centerPos;
    normal=mul(rotMat,normal);
    curvedNorm=mul(rotMat,curvedNorm);
    positionOS=mul(rotMat,positionOS);

    float3 positionWS=positionOS+blade.position;
    
    output.positionCS=TransformWorldToHClip(positionWS);

    output.curvedNorm=curvedNorm;
    output.originalNorm=normal;
    output.positionWS = positionWS;
    output.uv = uv;
    output.t = t;
    return output;
}



half4 frag (Varyings input,bool isFrontFace:SV_IsFrontFace) : SV_Target
{
    float3 n = isFrontFace ? normalize(input.curvedNorm):-reflect(-normalize(input.curvedNorm),normalize(input.originalNorm));
    Light mainLight = GetMainLight(TransformWorldToShadowCoord(input.positionWS));

    float3 v = normalize(GetCameraPositionWS()-input.positionWS);

    float3 grassAlbedo = saturate(_GrassAlbedo.Sample(sampler_GrassAlbedo,input.uv));
    float4 grassCol = lerp(_BottomColor,_TopColor,input.t);
    float3 albedo = grassCol.rgb*grassAlbedo;
    float gloss=(1-_GrassGloss.Sample(sampler_GrassGloss,input.uv).r)*0.2;
    half3 GI=SampleSH(n);

    BRDFData brdfData;

    half alpha=1;

    InitializeBRDFData(albedo,0,1,gloss,alpha,brdfData);
    float3 directBRDF = DirectBRDF(brdfData,n,mainLight.direction,v)*mainLight.color;
    float3 finalColor = GI*albedo+directBRDF*(mainLight.shadowAttenuation*mainLight.distanceAttenuation);
    float4 col;
    col = float4(finalColor,grassCol.a);

    return col;
}
#endif