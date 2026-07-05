Shader "JJ/JJ_RotationWeaponTest"
{
    Properties
    {
        _NoiseTex("NoiseTex", 2D) = "white" {}  
        _OriginNormalOS_Tex("OriginNormalOS", 2D) = "white" {}  
        _BaseColor("BaseColor",Color) = (0.5,0.5,0.5,1)
        
        [Header(Rotation)] 
        [Space(10)]
        _RotateSpeed ("RotateSpeed", Range(-10,10))  = 1.0
        _RotateCycle ("RotateCycle", Range(0,3))  = 0.2
        _RotateOffset("RotateOffset", Range(0,3))  = 0.2
        
        [Header(Expand)] 
        [Space(10)]
        _ExpandSpeed ("ExpandSpeed", Range(-10,10))  = 1.0
        _ExpandCycle ("ExpandCycle", Range(0,3))  = 0.2
        _ExpandStrength ("ExpandStrength", Range(0,3))  = 0.2
        _ExpandOffset("ExpandOffset", Range(0,3))  = 0.2
        
    }

    SubShader
    {
        Tags
        {
           "Queue" = "AlphaTest" "IgnoreProjector" = "True" "RenderType" = "TransparentCutout"
        }
        LOD 100

        Pass
        {
            Tags
            {
                "LightMode" = "UniversalForward"  "RenderPipeline"="UniversalRenderPipeline"
            }
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            // #include"AutoLight.cginc"
            #pragma multi_compile_fwdbase
            #pragma multi_compile_fwdadd_fullshadows

            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS    //接受阴影 
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN      // URP 主光阴影、联机阴影、屏幕空间阴影
            #pragma multi_compile_fragment _ _SHADOWS_SOFT      // URP 软阴影

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            sampler2D _ParallaxMap, _MipMap, _MainTex, _NormalMap,_ColorGradient,_MaskAlpha,_NoiseTex,_OriginNormalOS_Tex;
            sampler2D _CameraOpaqueTexture; //相机不透明物体的渲染完成的采样
            
            float4 _NoiseTex_ST;
            float4 _BaseColor;
            float _RotateSpeed,_ExpandSpeed,_RotateCycle,_ExpandCycle, _ExpandStrength, _RotateOffset, _ExpandOffset;
            float _RimPower, _RimIntensity, _specsparkleRate, _rimsparkleRate, _diffsparkleRate, _SparklePower,_Color_pow;
            float _HeightFactor , _DepthStep, _Iteration,  _DieValue02, _DieValue01 ,_DepthStep_02 ,_DepthStep_03;
            float2 _OffsetSecond,_OffsetThird;
            uniform float4 _RotateAxisWorld;

            // TEXTURE2D(_NoiseTex);        SAMPLER(sampler_NoiseTex);

            struct appdata
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 uv : TEXCOORD0;
                float4 tangent : TANGENT;
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
            
                float2 uv : TEXCOORD0;
                float3 posWorld : TEXCOORD1;
                float3 normaTangent : TEXCOORD2;
                float3 lightDir : TEXCOORD3;
                float3 viewDir : TEXCOORD4;
                float3 lightDir_tangent : TEXCOORD5;
                float3 viewDir_tangent : TEXCOORD6;
                float3 normalWorld : TEXCOORD7;
                float3 normalOrigin_OS : TEXCOORD8;
                // LIGHTING_COORDS(7, 8)
                float4 SHADOW_COORDS : TEXCOORD9;
                // UNITY_FOG_COORDS(8)
            };

            float3 RotateAroundAxis( float3 center, float3 original, float3 u, float angle )  //旋转中心点、当前顶点、旋转轴、旋转角
            {
                original -= center;
                float C = cos( angle );
                float S = sin( angle );
                float t = 1 - C;
                float m00 = t * u.x * u.x + C;
                float m01 = t * u.x * u.y - S * u.z;
                float m02 = t * u.x * u.z + S * u.y;
                float m10 = t * u.x * u.y + S * u.z;
                float m11 = t * u.y * u.y + C;
                float m12 = t * u.y * u.z - S * u.x;
                float m20 = t * u.x * u.z - S * u.y;
                float m21 = t * u.y * u.z + S * u.x;
                float m22 = t * u.z * u.z + C;
                float3x3 finalMatrix = float3x3( m00, m01, m02, m10, m11, m12, m20, m21, m22 );
                return mul( finalMatrix, original ) + center;
            }

            v2f vert(appdata v)
            {
                v2f o;
              
                //顶点移动
                half3 axisVertexLocal = half3(0,0,v.vertex.z);
                half dis = distance(v.vertex,axisVertexLocal);
                half3 posObjNoise = v.vertex;

                //扩张用
                half2 noiseuv = half2(posObjNoise.z *_ExpandCycle  + _Time.y *_ExpandSpeed  +_ExpandOffset   ,0.5);
                half noiseValue = tex2Dlod(_NoiseTex,float4(noiseuv,0,0)).x *2 -1;   //在顶点函数中采样要用lod，不然会报错

                //移动用
                half2 noiseuv2 = half2(posObjNoise.z * _RotateCycle  +_RotateOffset,0.5);   //旋转控制参数
                half noiseValue2 = tex2Dlod(_NoiseTex,float4(noiseuv2,0,0)).x * 2 - 1 ;   
    
                half3 vecPosObj = 0;
                if (dis > 0.1)
                {
                     vecPosObj = v.vertex + v.tangent.xyz * noiseValue *  _ExpandStrength;  //平滑后的法线储存在切线中
                }else{
                     vecPosObj = v.vertex ;
                }

                 // //世界空间(rotate有问题)
                 // half3 centerWorld = TransformObjectToWorld( half3(0,0,0));
                 // half3 posworld = TransformObjectToWorld(vecPosObj);
                 // //开始旋转，旋转轴为（0，0，1）
                 // vecPosObj = TransformWorldToObject(RotateAroundAxis(centerWorld,posworld,_RotateAxisWorld,_Time.y * _RotateSpeed + noiseValue2));
                 // half3 normalWS = RotateAroundAxis(posworld,TransformObjectToWorldNormal(v.normal),_RotateAxisWorld,_Time.y * _RotateSpeed + noiseValue2);

                //坐标空间
                half3 centerObj = half3(0,0,0);
                half3 posObj = vecPosObj;
                //开始旋转，旋转轴为（0，0，1）
                vecPosObj = RotateAroundAxis(centerObj,posObj,TransformWorldToObjectNormal(_RotateAxisWorld),_Time.y * _RotateSpeed + noiseValue2);
                half3 normalrotate = RotateAroundAxis(centerObj,v.normal,TransformWorldToObjectNormal(_RotateAxisWorld),_Time.y * _RotateSpeed + noiseValue2);
                

                o.pos = TransformObjectToHClip(vecPosObj);
                o.posWorld = TransformObjectToWorld(vecPosObj);
                o.uv = v.uv; //uv1

                o.viewDir = normalize(_WorldSpaceCameraPos.xyz - o.posWorld.xyz);
                Light mainLight = GetMainLight();
                o.lightDir = normalize(mainLight.direction); //灯光世界方向;
                o.normalWorld = TransformObjectToWorldNormal(normalrotate);
                // o.normalWorld = normalWS;

                VertexPositionInputs vertexinput = GetVertexPositionInputs(vecPosObj);
                o.SHADOW_COORDS = TransformWorldToShadowCoord(o.posWorld);
               
                return o;
            }

            float4 frag(v2f i) : SV_Target
            {
                // half3 normalOrigin_OS = tex2D(_OriginNormalOS_Tex,i.uv);
                // half3 normalOrigin_WS = TransformObjectToWorldNormal(normalOrigin_OS);
                Light mainLight = GetMainLight(i.SHADOW_COORDS);
                half shadow = mainLight.shadowAttenuation;
               
                half3 diffuse = saturate(dot(i.lightDir, i.normalWorld))*_BaseColor * saturate(shadow+0.1); 

                half4 finalColor = float4(diffuse,1);
                return finalColor ;
            }
            ENDHLSL
        }
        
       // Pass-手动计算阴影--解决clip带来的阴影问题
        Pass
        {
            Tags { "LightMode" = "ShadowCaster" }

            Cull Off
            ZWrite On
            ZTest LEqual
            ColorMask 0     // 不输出Color

            HLSLPROGRAM

            // 设置关键字
            #pragma shader_feature _ALPHATEST_ON

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"


            float3 _LightDirection;

            sampler2D _ParallaxMap, _MipMap, _MainTex, _NormalMap,_ColorGradient,_MaskAlpha,_NoiseTex,_OriginNormalOS_Tex;
            sampler2D _CameraOpaqueTexture; //相机不透明物体的渲染完成的采样
            
            float4 _NoiseTex_ST;
            float4 _BaseColor;
            float _RotateSpeed,_ExpandSpeed,_RotateCycle,_ExpandCycle, _ExpandStrength, _RotateOffset, _ExpandOffset;
            float _RimPower, _RimIntensity, _specsparkleRate, _rimsparkleRate, _diffsparkleRate, _SparklePower,_Color_pow;
            float _HeightFactor , _DepthStep, _Iteration,  _DieValue02, _DieValue01 ,_DepthStep_02 ,_DepthStep_03;
            float2 _OffsetSecond,_OffsetThird;
            uniform float4 _RotateAxisWorld;
            
             struct appdata
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 uv : TEXCOORD0;
                float4 tangent : TANGENT;
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 posWorld : TEXCOORD1;
                float3 normaTangent : TEXCOORD2;
                float3 lightDir : TEXCOORD3;
                float3 viewDir : TEXCOORD4;
                float3 lightDir_tangent : TEXCOORD5;
                float3 viewDir_tangent : TEXCOORD6;
                float3 normalWorld : TEXCOORD7;
                float3 normalOrigin_OS : TEXCOORD8;
                // LIGHTING_COORDS(7, 8)
                // SHADOW_COORDS(7)
                // UNITY_FOG_COORDS(8)
            };

             float3 RotateAroundAxis( float3 center, float3 original, float3 u, float angle )  //旋转中心点、当前顶点、旋转轴、旋转角
            {
                original -= center;
                float C = cos( angle );
                float S = sin( angle );
                float t = 1 - C;
                float m00 = t * u.x * u.x + C;
                float m01 = t * u.x * u.y - S * u.z;
                float m02 = t * u.x * u.z + S * u.y;
                float m10 = t * u.x * u.y + S * u.z;
                float m11 = t * u.y * u.y + C;
                float m12 = t * u.y * u.z - S * u.x;
                float m20 = t * u.x * u.z - S * u.y;
                float m21 = t * u.y * u.z + S * u.x;
                float m22 = t * u.z * u.z + C;
                float3x3 finalMatrix = float3x3( m00, m01, m02, m10, m11, m12, m20, m21, m22 );
                return mul( finalMatrix, original ) + center;
            }
            // 获取裁剪空间下的阴影坐标
            float4 GetShadowPositionHClips(appdata v)
            {
             
                //顶点移动
                half3 axisVertexLocal = half3(0,0,v.vertex.z);
                half dis = distance(v.vertex,axisVertexLocal);
                half3 posObjNoise = v.vertex;

                //扩张用
                half2 noiseuv = half2(posObjNoise.z *_ExpandCycle  + _Time.y *_ExpandSpeed  +_ExpandOffset   ,0.5);
                half noiseValue = tex2Dlod(_NoiseTex,float4(noiseuv,0,0)).x *2 -1;   //在顶点函数中采样要用lod，不然会报错

                //移动用
                half2 noiseuv2 = half2(posObjNoise.z * _RotateCycle  +_RotateOffset,0.5);   //旋转控制参数
                half noiseValue2 = tex2Dlod(_NoiseTex,float4(noiseuv2,0,0)).x * 2 - 1 ;   
    
                half3 vecPosObj = 0;
                if (dis > 0.1)
                {
                     vecPosObj = v.vertex + v.tangent.xyz * noiseValue *  _ExpandStrength;  //平滑后的法线储存在切线中
                }else{
                     vecPosObj = v.vertex ;
                }

                //坐标空间
                half3 centerObj = half3(0,0,0);
                half3 posObj = vecPosObj;
                //开始旋转，旋转轴为（0，0，1）
                vecPosObj = RotateAroundAxis(centerObj,posObj,TransformWorldToObjectNormal(_RotateAxisWorld),_Time.y * _RotateSpeed + noiseValue2);
                half3 normalrotate = RotateAroundAxis(centerObj,v.normal,TransformWorldToObjectNormal(_RotateAxisWorld),_Time.y * _RotateSpeed + noiseValue2);
                 
    
                //-------TecrayC:顶点缩放部分----需要和主pass一样-----
                // 权重：前端缩放
                // float grow = 1.0 - (v.texcoord.y - _Grow);
                // float weight = 1.0 - Smootherstep(_GrowMin,_GrowMax, grow);
                // float endWeight = Smootherstep(_EndMin,_EndMax,v.texcoord.y);
                // weight = max(weight, endWeight);
                // // 顶点缩放
                // float3 finalOffset = v.normal * _ExpandScale * weight * 0.1;
                // vertex_OS.xyz = vertex_OS + finalOffset;
                //----TecrayC:顶点缩放完成-------------------------------------

                //阴影
                float3 positionWS = TransformObjectToWorld(vecPosObj);
                float3 normalWS = TransformObjectToWorldNormal(normalrotate);
                // 获取阴影专用裁剪空间下的坐标
                float4 positionCS = TransformWorldToHClip(ApplyShadowBias(positionWS, normalWS, _LightDirection));

                // 判断是否是在DirectX平台翻转过坐标
                #if UNITY_REVERSED_Z
                    positionCS.z = min(positionCS.z, positionCS.w * UNITY_NEAR_CLIP_VALUE);
                #else
                    positionCS.z = max(positionCS.z, positionCS.w * UNITY_NEAR_CLIP_VALUE);
                #endif

                return positionCS;
            }

            v2f vert(appdata v)
            {
                v2f o;
                o.uv =  v.uv;
                o.pos = GetShadowPositionHClips(v);
                
                return o;
            }


            half4 frag(v2f i): SV_TARGET
            {
                // Alpha(SampleAlbedoAlpha(i.uv, TEXTURE2D_ARGS(_BaseMap, sampler_BaseMap)).a, _BaseColor, _Cutoff);
                // half4 texColor = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);

                //--------TecrayC:clip()内容和上边Pass一致-----------
                // float grow = 1.0 - (i.uv.y - _Grow);
                // clip(grow);
                //--------TecrayC:clip完成-----------------------------
                
                return 0;
            }
            ENDHLSL
        }
    }
    Fallback "Transparent/Cutout/VertexLit"
}