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
    float4 tSpace0:TEXCOORD2;
    float4 tSpace1:TEXCOORD3;
    float4 tSpace2:TEXCOORD4;
    half4 fogFactorAndVertexLight : TEXCOORD5;
    float4 lightmapUVOrVertexSH : TEXCOORD6;
    float3 positionWS:TEXCOORD7;
    float4 screenPos:TEXCOORD8;
};

Varings vert(Attributes input)
{
    Varings output;

    float3 positionWS = TransformObjectToWorld(input.positionOS);
    output.positionWS=positionWS;
    float3 normalWS = TransformObjectToWorldNormal(input.normalOS);
    //用于计算覆盖层的高度置换
    float4 triplanar = TriplanarSampling( _CoverageHeight, positionWS, normalWS, _CoverageFalloff, _TilingCoverage );

    float coverage = saturate(normalWS.y*_CoverageAmount);//呈法线y，代表只在法线朝上的地方覆盖，即覆盖在上面

    output.uv=input.uv;
    //置换
    float3 displacement = ( ( triplanar * coverage * float4( input.normalOS , 0.0 ) ) * _DisplacementAmount ).xyz;
    input.positionOS.xyz+=displacement;

    VertexPositionInputs vertexInput = GetVertexPositionInputs( input.positionOS.xyz );
    VertexNormalInputs normalInput = GetVertexNormalInputs( input.normalOS, input.tangentOS );
    output.tSpace0 = float4( normalInput.normalWS, vertexInput.positionWS.x );
    output.tSpace1 = float4( normalInput.tangentWS, vertexInput.positionWS.y );
    output.tSpace2 = float4( normalInput.bitangentWS, vertexInput.positionWS.z );

    #if defined(LIGHTMAP_ON)
    OUTPUT_LIGHTMAP_UV( input.uv1, unity_LightmapST, output.lightmapUVOrVertexSH.xy );
    #endif

    #if !defined(LIGHTMAP_ON)
    OUTPUT_SH( normalInput.normalWS.xyz, output.lightmapUVOrVertexSH.xyz );
    #endif
    half3 vertexLight = VertexLighting( vertexInput.positionWS, normalInput.normalWS );
    half fogFactor = ComputeFogFactor( vertexInput.positionCS.z );
    output.fogFactorAndVertexLight = half4(fogFactor, vertexLight);
    output.positionCS = vertexInput.positionCS;
    output.screenPos = ComputeScreenPos(vertexInput.positionCS);
    return output;
}


float4 frag(Varings input):SV_Target
{
    float3 normalWS = normalize( input.tSpace0.xyz );
    float3 tangentWS = input.tSpace1.xyz;
    float3 biTangentWS = input.tSpace2.xyz;

    float3 positionWS = float3(input.tSpace0.w,input.tSpace1.w,input.tSpace2.w);
    float3 viewDirWS = SafeNormalize(_WorldSpaceCameraPos.xyz  - positionWS);
    float4 ShadowCoords = TransformWorldToShadowCoord( positionWS );
    float2 uv = input.uv;
    float4 albedo = SAMPLE_TEXTURE2D(_AlbedoMap,sampler_AlbedoMap,uv);
  
    float2 detailUV = input.uv*_TilingDetail + _OffsetDetail;
    float2 detailMaskUV = input.uv;
    float4 detailMask = SAMPLE_TEXTURE2D(_DetailMask,sampler_DetailMask,detailMaskUV);
    float4 detailAlbedo = SAMPLE_TEXTURE2D(_DetailAlbedo,sampler_DetailAlbedo,input.uv);
    float4 detailAlbedoMap= albedo * (( detailAlbedo   * detailMask.a ) + ( 1.0 - detailMask.a )) ;

    float4 coveragetriplanar = TriplanarSampling157( _CoverageAlbedo, positionWS, normalWS, _CoverageFalloff, _TilingCoverage, 1.0, 0 );


    float3 normalTS = UnpackNormalScale( SAMPLE_TEXTURE2D( _NormalMap,sampler_NormalMap, uv ), _NormalIntensity );
    //强行修正法线z
    normalTS.z = lerp( 1, normalTS.z, saturate(_NormalIntensity) );
    //覆盖层法线
    float3x3 worldToTangent = float3x3(tangentWS,biTangentWS,normalWS);
    //三重映射采样出的法线默认是在世界空间
    float3 normalTriplanar = TriplanarSampling151( _CoverageNormal, positionWS,normalWS, _CoverageFalloff, _TilingCoverage, 1.0, 0 );
    float3 normalTriplanarTS = mul( worldToTangent, normalTriplanar );

    //正上方融合强度最大，因此使用模型本身的世界空间法线进行融合
    float normalCover = saturate( ( normalWS.y * _CoverageAmount ) );
    float3 normalLerp = lerp( normalTS , normalTriplanarTS , normalCover);
    float3 tanToWorld0 = float3( tangentWS.x, biTangentWS.x, normalWS.x );
    float3 tanToWorld1 = float3( tangentWS.y, biTangentWS.y, normalWS.y );
    float3 tanToWorld2 = float3( tangentWS.z, biTangentWS.z, normalWS.z );
    float3 finalNormalWS = float3(dot(tanToWorld0,normalLerp), dot(tanToWorld1,normalLerp), dot(tanToWorld2,normalLerp));

    //最终法线的y影响颜色融合
    float cover = saturate( ( finalNormalWS.y * _CoverageAmount ) );

    float4 lerpResult182 = lerp( detailAlbedoMap , coveragetriplanar , cover);
 
    float3 detailNormalTS = UnpackNormalScale( SAMPLE_TEXTURE2D( _DetailNormal,sampler_DetailNormal, detailUV ), _DetailNormalIntensity );
    detailNormalTS.z = lerp( 1, detailNormalTS.z, saturate(_DetailNormalIntensity) );
    float3 lerpResult246 = lerp( normalTS , detailNormalTS , detailMask.a);
    float3 DetailNormalMap248 = lerpResult246;
    float3 lerpResult196 = lerp( BlendNormal( DetailNormalMap248 , normalTS ) ,
        BlendNormal( (( _NormalBlur )?( float3(0,0,1) ):( normalTS )) , normalTriplanarTS ) , cover);

    float4 mask = SAMPLE_TEXTURE2D( _MaskMapRGBA,sampler_MaskMapRGBA, uv );
    float4 triplanar289 = TriplanarSampling289( _CoverageMask, positionWS, normalWS, _CoverageFalloff, _TilingCoverage, 1.0, 0 );
    float lerpResult180 = lerp( ( mask.a * _Smoothness ) , ( triplanar289.w * _CoverageSmoothness ) , cover);
				
    float lerpResult293 = lerp( pow( abs( mask.g ) , _Occlusion ) , pow( abs( triplanar289.g ) , _CoverageAO ) , cover);


    float3 BaseColor = lerpResult182.xyz;
    float3 Normal = lerpResult196;
    float3 Emission = 0;
    float3 Specular = 0.5;
    float Metallic = 0;
    float Smoothness = lerpResult180;
    float Occlusion = lerpResult293;
    float Alpha = 1;
    float AlphaClipThreshold = 0.5;
    float AlphaClipThresholdShadow = 0.5;
    float3 BakedGI = 0;
    float3 RefractionColor = 1;
    float RefractionIndex = 1;
    float3 Transmission = 1;
    float3 Translucency = 1;

    InputData inputData = (InputData)0;
    inputData.positionWS = positionWS;
    inputData.viewDirectionWS = viewDirWS;
    
    #ifdef _NORMALMAP
    #if _NORMAL_DROPOFF_TS
    inputData.normalWS = TransformTangentToWorld(Normal, half3x3(tangentWS, biTangentWS, normalWS));
    #elif _NORMAL_DROPOFF_OS
    inputData.normalWS = TransformObjectToWorldNormal(Normal);
    #elif _NORMAL_DROPOFF_WS
    inputData.normalWS = Normal;
    #endif
    inputData.normalWS = NormalizeNormalPerPixel(inputData.normalWS);
    #else
    inputData.normalWS = positionWS;
    #endif

    #if defined(REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR)
    inputData.shadowCoord = ShadowCoords;
    #elif defined(MAIN_LIGHT_CALCULATE_SHADOWS)
    inputData.shadowCoord = TransformWorldToShadowCoord(inputData.positionWS);
    #else
    inputData.shadowCoord = float4(0, 0, 0, 0);
    #endif

    #ifdef ASE_FOG
    inputData.fogCoord = IN.fogFactorAndVertexLight.x;
    #endif
    inputData.vertexLighting = input.fogFactorAndVertexLight.yzw;

    #if defined(ENABLE_TERRAIN_PERPIXEL_NORMAL)
    float3 SH = SampleSH(inputData.normalWS.xyz);
    #else
    float3 SH = input.lightmapUVOrVertexSH.xyz;
    #endif

    #if defined(DYNAMICLIGHTMAP_ON)
    inputData.bakedGI = SAMPLE_GI(IN.lightmapUVOrVertexSH.xy, IN.dynamicLightmapUV.xy, SH, inputData.normalWS);
    #else
    inputData.bakedGI = SAMPLE_GI(IN.lightmapUVOrVertexSH.xy, SH, inputData.normalWS);
    #endif

    #ifdef ASE_BAKEDGI
    inputData.bakedGI = BakedGI;
    #endif
    float2 NormalizedScreenSpaceUV = GetNormalizedScreenSpaceUV(input.positionCS);

    inputData.normalizedScreenSpaceUV = NormalizedScreenSpaceUV;
    inputData.shadowMask = SAMPLE_SHADOWMASK(IN.lightmapUVOrVertexSH.xy);

    #if defined(DEBUG_DISPLAY)
    #if defined(DYNAMICLIGHTMAP_ON)
    inputData.dynamicLightmapUV = IN.dynamicLightmapUV.xy;
    #endif
    #if defined(LIGHTMAP_ON)
    inputData.staticLightmapUV = IN.lightmapUVOrVertexSH.xy;
    #else
    inputData.vertexSH = SH;
    #endif
    #endif

    SurfaceData surfaceData;
    surfaceData.albedo              = BaseColor;
    surfaceData.metallic            = saturate(Metallic);
    surfaceData.specular            = Specular;
    surfaceData.smoothness          = saturate(Smoothness),
    surfaceData.occlusion           = Occlusion,
    surfaceData.emission            = Emission,
    surfaceData.alpha               = saturate(Alpha);
    surfaceData.normalTS            = Normal;
    surfaceData.clearCoatMask       = 0;
    surfaceData.clearCoatSmoothness = 1;

    half4 color = UniversalFragmentPBR( inputData, surfaceData);
   
    float2 screenUV = input.screenPos.xy/ input.screenPos.w;

    color.rgb = lerp (color.rgb,SampleTerrain(input.positionWS,color,screenUV),_TerrainBlender);
    return  color;
				
}

#endif // CUBIC_BEZIER_INCLUDED