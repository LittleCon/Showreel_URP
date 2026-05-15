#ifndef TERRAIN_FORWARD_PASS
#define TERRAIN_FORWARD_PASS

struct appdata
{
    float4 vertex : POSITION;
    float2 uv : TEXCOORD0;
    uint instanceID : SV_InstanceID;
};

struct v2f
{
    float2 uv : TEXCOORD0;
    float2 heightUV:TEXCOORD1;
    float4 vertex : SV_POSITION;
    float3 positionWS:TEXCOORD2;
    half3 color: TEXCOORD3;
};


v2f vert (appdata v)
{
      v2f o;
      
      float4 inVertex = v.vertex;
      float2 uv = v.uv;

      RenderPatch patch = PatchList[v.instanceID];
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

    
      float4 vertex = TransformObjectToHClip(inVertex.xyz);
        o.positionWS=TransformObjectToWorld(inVertex.xyz);
      o.vertex = vertex;
      o.uv = uv;uv * scale * 8;
      o.heightUV=heightUV;
      o.color=1;

      #if ENABLE_MIP_DEBUG
      
      uint4 lodColorIndex = lod + lodTrans;

      half3 c =
          GetMipColor(lodColorIndex.x) +
          GetMipColor(lodColorIndex.y) +
          GetMipColor(lodColorIndex.z) +
          GetMipColor(lodColorIndex.w);

      o.color *= c * 0.25;
      #endif

      // o.color = half4(TransformWorldToUVD(inVertex.xyz,_HizCameraMatrixVP).xy,0,1);
      return o;
}

float3 GetTerrainNormal(float2 uv, float2 terrainScale, float2 texel)
{
	// 采样高度图
	float Hc = _HeightMap.Sample(sampler_HeightMap, uv).r;
	float Hx = _HeightMap.Sample(sampler_HeightMap, uv + float2(texel.x, 0)).r;
	float Hz = _HeightMap.Sample(sampler_HeightMap, uv + float2(0, texel.y)).r;

	// 高度梯度 -> 世界单位
	float dHdx = (Hx - Hc) * terrainScale.x;
	float dHdz = (Hz - Hc) * terrainScale.y;

	// 法线
	float3 normal = normalize(float3(-dHdx, 1, -dHdz));

	return normal;
}

float4 _AlbedoTexelSize;
TEXTURE2D(_Albedo);SAMPLER(sampler_Albedo);
TEXTURE2D_ARRAY(_AlbedoArray);SAMPLER(sampler_AlbedoArray);
TEXTURE2D_ARRAY(_NormalArray);SAMPLER(sampler_NormalArray);
Texture2D _BlendTexArray;

float3 TransformNormalToWorldSpace(float3 normal){
	return SafeNormalize(mul(normal,(float3x3)_WorldToNormalMapMatrix));
}

float3 SampleNormal(float3 normal){
	normal.xz = normal.xy * 2 - 1;
	normal.y = sqrt(max(0,1 - dot(normal.xz,normal.xz)));
	normal = TransformNormalToWorldSpace(normal);
	return normal;
}

half4 frag (v2f input) : SV_Target
 {
     float2 albedoUV = input.heightUV*_AlbedoTexelSize.x/64*3;//64是SectorSize，代表最小一块SectorSize采样一次贴图，3是UVTilling
     //half4 albedo = SAMPLE_TEXTURE2D(_Albedo,sampler_Albedo, albedoUV);
     //地形的归一化uv转化成 纹理的像素坐标
     float2 pixelUV =input.heightUV * _AlbedoTexelSize.x;
     
     //钳制到0-1，构建三角形插值uv，默认原坐标为三角形左下角，+（0，1）为三角形右下角坐标，+11为右上
     int2 uvInt1 = floor(pixelUV);
     int2 uvInt2 = uvInt1 + uint2(0, 1);
     if (pixelUV.x - uvInt1.x > pixelUV.y - uvInt1.y) {
         uvInt2 = uvInt1 + uint2(1, 0);
     }
     uint2 uvInt3 = uvInt1 + uint2(1, 1);
	
     //从纹理索引权重图中读取数据
     //* 0xFFFF是把归一化的纹理数据转换成16bit的整数
     uint blendData1 = _BlendTexArray.Load(uint3(uvInt1, 0)).r * 0xFFFF;
     uint blendData2 = _BlendTexArray.Load(uint3(uvInt2, 0)).r * 0xFFFF;
     uint blendData3 = _BlendTexArray.Load(uint3(uvInt3, 0)).r * 0xFFFF;
     //用于从16bit整数数据从提取5bit数据的工具
     int and5 = (1 << 5) - 1;
     //拆解16bit整数，前5位是材质索引，中间5位是二号材质索引
     int2 blend1 = int2(blendData1 >> 11, (blendData1 >> 6) & and5);
     int2 blend2 = int2(blendData2 >> 11, (blendData2 >> 6) & and5);
     int2 blend3 = int2(blendData3 >> 11, (blendData3 >> 6) & and5);

 
     //将像素索引转化到纹理空间归一化坐标，_AlbedoTexelSize是纹理尺寸的倒数
     float2 uv1 = uvInt1 * _AlbedoTexelSize.y;
     float2 uv2 = uvInt2 * _AlbedoTexelSize.y;
     float2 uv3 = uvInt3 * _AlbedoTexelSize.y;
    //计算当前像素在构建的三角形的重心权重
     float w3 = ((uv1.y - uv2.y) *input.heightUV.x + (uv2.x - uv1.x) * input.heightUV.y + uv1.x * uv2.y - uv2.x * uv1.y) /
           ((uv1.y - uv2.y) * uv3.x + (uv2.x - uv1.x) * uv3.y + uv1.x * uv2.y - uv2.x * uv1.y);
     float w2 = ((uv1.y - uv3.y) * input.heightUV.x + (uv3.x - uv1.x) * input.heightUV.y + uv1.x * uv3.y - uv3.x * uv1.y) /
           ((uv1.y - uv3.y) * uv2.x + (uv3.x - uv1.x) * uv2.y + uv1.x * uv3.y - uv3.x * uv1.y);
     float w1 = 1 - w2 - w3;

     int and6 = (1 << 6) - 1;  // 0b111111 = 63
     float inv64 = 0.015625; // 1/64
     //取一二材质混合权重，* inv64代表归一化权重
     float diff1 = ((blendData1 & and6) + 1) * inv64;
     float2 weight1 = float2(0.5*(1 + diff1), 0.5*(1 - diff1)) * w1;
     float diff2 =  ((blendData2 & and6) + 1) * inv64;
     float2 weight2 = float2(0.5*(1 + diff2), 0.5 *(1-diff2)) * w2;
     float diff3 =  ((blendData3 & and6) + 1) * inv64;
     float2 weight3 = float2(0.5*(1 + diff3), 0.5 *(1-diff3)) * w3;
     //每个材质的累积权重，x材质索引,y当前 UV 对应的权重
     float2 m[8];
     int i,j;
     for(i=0;i<8;i++)
         m[i] = float2(i, 0);

     #if _HeightBlend
 	//计算相机到当前像素的距离
 	float dis = distance(input.positionWS, _WorldSpaceCameraPos);
 	//距离衰减因子，用于 远距离降低高度混合影响
 	float blendA = saturate((_HeightBlendEnd - dis) / _HeightBlendEnd);
 	//return blendA;
 	float height0,height1,bf1,bf2,bf12;
 	//材质索引不同才进行高度混合
 	if(blend1.x != blend1.y)
 	{
 		//读取材质对应的高度信息
 		height0 = SAMPLE_TEXTURE2D_ARRAY(_HeightArray, sampler_HeightArray, albedoUV, blend1.x).a;//此处应该使用alpha8的HeightMap,测试暂用AlbedoArray
 		height1 = SAMPLE_TEXTURE2D_ARRAY(_HeightArray, sampler_HeightArray, albedoUV, blend1.y).a;//此处应该使用alpha8的HeightMap,测试暂用AlbedoArray
 		bf1 = saturate((blendA * (height0 - height1) + (weight1.x - 0.5) * _BlendScale[blend1.x]) * _BlendSharpness[blend1.x] + 0.5);
 		bf2 = saturate((blendA * (height1 - height0) + (weight1.y - 0.5) * _BlendScale[blend1.y]) * _BlendSharpness[blend1.y] + 0.5);
 		bf12 = max(bf1 + bf2, 0.001);bf1 /= bf12;bf2 /=bf12;
 		weight1.x *= bf1;
 		weight1.y *= bf2;
 	}

 	if(blend2.x != blend2.y)
 	{
 		height0 = SAMPLE_TEXTURE2D_ARRAY(_HeightArray, sampler_HeightArray, albedoUV, blend2.x).a;//此处应该使用alpha8的HeightMap,测试暂用AlbedoArray
 		height1 = SAMPLE_TEXTURE2D_ARRAY(_HeightArray, sampler_HeightArray, albedoUV, blend2.y).a;//此处应该使用alpha8的HeightMap,测试暂用AlbedoArray
 		bf1 = saturate((blendA * (height0 - height1) + (weight2.x - 0.5) * _BlendScale[blend2.x]) * _BlendSharpness[blend2.x] + 0.5);
 		bf2 = saturate((blendA * (height1 - height0) + (weight2.y - 0.5) * _BlendScale[blend2.y]) * _BlendSharpness[blend2.y] + 0.5);
 		bf12 = max(bf1 + bf2, 0.001);bf1 /= bf12;bf2 /=bf12;
 		weight2.x *= bf1;
 		weight2.y *= bf2;
 	}

 	if(blend3.x != blend3.y)
 	{
 		height0 = SAMPLE_TEXTURE2D_ARRAY(_HeightArray, sampler_HeightArray, albedoUV, blend3.x).a;//此处应该使用alpha8的HeightMap,测试暂用AlbedoArray
 		height1 = SAMPLE_TEXTURE2D_ARRAY(_HeightArray, sampler_HeightArray, albedoUV, blend3.y).a;//此处应该使用alpha8的HeightMap,测试暂用AlbedoArray
 		bf1 = saturate((blendA * (height0 - height1) + (weight3.x - 0.5) * _BlendScale[blend3.x]) * _BlendSharpness[blend3.x] + 0.5);
 		bf2 = saturate((blendA * (height1 - height0) + (weight3.y - 0.5) * _BlendScale[blend3.y]) * _BlendSharpness[blend3.y] + 0.5);
 		bf12 = max(bf1 + bf2, 0.001);bf1 /= bf12;bf2 /=bf12;
 		weight3.x *= bf1;
 		weight3.y *= bf2;
 	}
 	#endif

 	//权重累加（冒泡排序）
 	m[blend1.x].y += weight1.x;
 	m[blend1.y].y += weight1.y;
 	m[blend2.x].y += weight2.x;
 	m[blend2.y].y += weight2.y;
 	m[blend3.x].y += weight3.x;
 	m[blend3.y].y += weight3.y;
	//权重排序
 	float2 temp;
 	for(j = 0;j < 3;j++)
 	{
 		for(i = 0; i < 7 - j;i++)
 		{
 			if(m[i].y > m[i+1].y)
 			{
 				temp = m[i+1];
 				m[i+1] = m[i];
 				m[i] = temp;
 			}
 		}
 	}

 	//选取权重最大的
 	int index1 = round(m[7].x);
 	int index2 = round(m[6].x);
 	int index3 = round(m[5].x);
 	//采样纹理
 	half4 albedo1 = SAMPLE_TEXTURE2D_ARRAY(_AlbedoArray, sampler_AlbedoArray, albedoUV, index1);
 	half4 albedo2 = SAMPLE_TEXTURE2D_ARRAY(_AlbedoArray, sampler_AlbedoArray, albedoUV, index2);
 	half4 albedo3 = SAMPLE_TEXTURE2D_ARRAY(_AlbedoArray, sampler_AlbedoArray, albedoUV, index3);

 	w1 = m[7].y;
 	w2 = m[6].y;
 	w3 = m[5].y;
 	//归一化前三大材质的权重，使总和为 1
 	float tt = 1.0/ (w1 + w2 + w3);
 	w1 *=tt;w2*=tt;w3*=tt;
 	half3 albedo = albedo1.rgb * w1 + albedo2.rgb * w2  + albedo3 * w3;
 	//采样法线
 	half3 normal1 = (SAMPLE_TEXTURE2D_ARRAY(_NormalArray, sampler_NormalArray, albedoUV, index1));
 	half3 normal2 =(SAMPLE_TEXTURE2D_ARRAY(_NormalArray, sampler_NormalArray, albedoUV, index2));
 	half3 normal3 = (SAMPLE_TEXTURE2D_ARRAY(_NormalArray, sampler_NormalArray, albedoUV, index3));
 	half3 baseNormal= (SAMPLE_TEXTURE2D(_NormalMap, sampler_NormalMap, input.heightUV));
 	//法线混合
 	half3 normal =  normal1.rgb * w1 + normal2.rgb * w2  + normal3 * w3;
 	normal=SampleNormal(normal);
	 //
 	// normal.xy = normal.xy * 2 - 1;
 	// normal.z = sqrt(1.0 - saturate(dot(normal.xy, normal.xy)));
 	normal = normalize(baseNormal);
 	Light mainLight =GetMainLight(TransformWorldToShadowCoord(input.positionWS));
 	half NdotL = saturate(dot(normal, _MainLightPosition));
 	half3 radiance = _MainLightColor * (mainLight.shadowAttenuation * NdotL);
 	float3 viewDirWS = normalize(GetWorldSpaceViewDir(input.positionWS));
 	BRDFData brdfData;
 	half alpha = 1;
 	half smoothness=(albedo1.w+albedo2.w+albedo3.w)/3;
 	InitializeBRDFData(albedo, 0, half3(0,0,0), smoothness, alpha, brdfData);
 	half4 shadowCoord = TransformWorldToShadowCoord(input.positionWS);
 	// Light mainLight = GetMainLight(shadowCoord, input.positionWS, 0);
 	return  half4( (brdfData.diffuse)*radiance, 1);
 	BRDFData brdfDataClearCoat = (BRDFData)0;
 	
 	half3 color = LightingPhysicallyBased(brdfData, brdfDataClearCoat,
					 mainLight,
					 normal.xzy, viewDirWS,
					 0, false);
 	return  half4(color, 1);
     
}
#endif