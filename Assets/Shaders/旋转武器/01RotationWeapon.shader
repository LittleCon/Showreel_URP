Shader "JJ/JJ_RotationWeapon"
{
    Properties
    {
        _NoiseTex("NoiseTex", 2D) = "white" {}  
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
        
        
//        _ShiningSpeed ("Shining Speed", Float) = 0.1
//        _ShiningSpeed_02 ("Shining Speed_02", Float) = 0.1 
//        _ShiningSpeed_03 ("Shining Speed_03", Float) = 0.1
//        [HDR]_SparkleColor("sparkle Color", Color) = (1,1,1,1)
//        _SparklePower ("sparkle Power", Float) = 10
//        
//        _NormalMap ("NormalMap", 2D) = "white" {}
//        _NormalScale ("NormalScale", Range(0,3)) = 1
//
//        _SpecularColor ("SpecularColor",Color) = (1,1,1,1)
//        _SpecularPow ("SpecularPow", Range(1,150)) = 1
//
//        _RimColor ("Rim Color", Color) = (0.17,0.36,0.81,0.0)
//        _RimPower ("Rim Power", Range (0.6,36.0)) = 8.0
//        _RimIntensity ("Rim Intensity", Range(0.0,100.0)) = 1.0
//
//        _ParallaxMap ("Parallax Map",2D) = "white" {}
//        _DepthStep ("DepthStep", Range(0,300)) = 20
//        _DepthStep_02 ("DepthStep02", Range(0,300)) = 20
//        _DepthStep_03 ("DepthStep03", Range(0,300)) = 20
//        _Iteration ("Iteration", Range(1,15)) = 3
//        _DieValue01 ("DieValue速度", Range(0.01,1)) = 0.5
//        _DieValue02 ("DieValue亮度", Range(0,5)) = 3
//        _OffsetSecond ("LayerOffset第二个纹理", vector) = (0.5,0.5,0,0)
//        _OffsetThird ("LayerOffset第三个纹理", vector) = (0.5,0.5,0,0)
//        
//         _MaskAlpha ("MaskAlpha", 2D) = "white" {}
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
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS_CASCADE    //产生阴影
            #pragma multi_compile _ _SHADOWS_SOFT    //软阴影

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            sampler2D _ParallaxMap, _MipMap, _MainTex, _NormalMap,_ColorGradient,_MaskAlpha,_NoiseTex;
            sampler2D _CameraOpaqueTexture; //相机不透明物体的渲染完成的采样
            
            float4 _NoiseTex_ST;
            float4 _BaseColor;
            float _RotateSpeed,_ExpandSpeed,_RotateCycle,_ExpandCycle, _ExpandStrength, _RotateOffset, _ExpandOffset;
            float _RimPower, _RimIntensity, _specsparkleRate, _rimsparkleRate, _diffsparkleRate, _SparklePower,_Color_pow;
            float _HeightFactor , _DepthStep, _Iteration,  _DieValue02, _DieValue01 ,_DepthStep_02 ,_DepthStep_03;
            float2 _OffsetSecond,_OffsetThird;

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
                float4 posWorld : TEXCOORD1;
                float3 normaTangent : TEXCOORD2;
                float3 lightDir : TEXCOORD3;
                float3 viewDir : TEXCOORD4;
                float3 lightDir_tangent : TEXCOORD5;
                float3 viewDir_tangent : TEXCOORD6;
                float3 normalWorld : TEXCOORD7;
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

            v2f vert(appdata v)
            {
                v2f o;
             
                //顶点移动
                half3 axisVertexLocal = half3(0,0,v.vertex.z);
                half dis = distance(v.vertex,axisVertexLocal);
                half3 posWorldNoise = mul(unity_ObjectToWorld, v.vertex);

                //扩张用
                half2 noiseuv = half2(posWorldNoise.z *_ExpandCycle  + _Time.y *_ExpandSpeed  +_ExpandOffset   ,0.5);
                half noiseValue = tex2Dlod(_NoiseTex,float4(noiseuv,0,0)).x *2 -1;   //在顶点函数中采样要用lod，不然会报错

                //移动用
                half2 noiseuv2 = half2(posWorldNoise.z * _RotateCycle  +_RotateOffset,0.5);   //旋转控制参数
                half noiseValue2 = tex2Dlod(_NoiseTex,float4(noiseuv2,0,0)).x * 2 - 1 ;   
    
                half3 vecPosObj = 0;
                if (dis > 0.1)
                {
                     vecPosObj = v.vertex + v.normal * noiseValue *  _ExpandStrength;  //
                }else{
                     vecPosObj = v.vertex ;
                }

                half3 centerWorld = mul(unity_ObjectToWorld, half3(0,0,0));
                half3 posworld = mul(unity_ObjectToWorld, vecPosObj);
                //开始旋转，旋转轴为（0，0，1）
                vecPosObj = RotateAroundAxis(centerWorld,posworld,half3(0,0,1),_Time.y * _RotateSpeed + noiseValue2);
                half3 normalrotate = RotateAroundAxis(centerWorld,v.normal,half3(0,0,1),_Time.y * _RotateSpeed + noiseValue2);


              
                

                o.pos = TransformObjectToHClip(vecPosObj);
                o.posWorld = mul(unity_ObjectToWorld, vecPosObj);
                o.uv = v.uv; //uv1

                o.viewDir = normalize(_WorldSpaceCameraPos.xyz - o.posWorld.xyz);
                Light mainLight = GetMainLight();
                o.lightDir = normalize(mainLight.direction); //灯光世界方向;
                o.normalWorld = TransformObjectToWorldNormal(normalrotate);

                //获取切线空间数据------------------------------------------------------------------
                float3 binormal = cross(v.normal, v.tangent.xyz) * v.tangent.w; //模型空间副切线
                float3x3 rotation = float3x3(v.tangent.xyz, binormal, v.normal); //模型到切线转置矩阵
                // URP 中没有 ObjSpaceLightDir
                half3 objectSpaceLightDir = TransformWorldToObjectDir(mainLight.direction.xyz);
                o.lightDir_tangent = mul(rotation, objectSpaceLightDir).xyz;
                // URP 中没有 ObjSpaceViewDir
                half3 objectSpaceViewDir = half3(TransformWorldToObject(_WorldSpaceCameraPos.xyz) - v.vertex.xyz);
                o.viewDir_tangent = normalize(mul(rotation, objectSpaceViewDir).xyz);
                //模型空间切线
                half3 objectSpaceNormal = v.normal;
                o.normaTangent =  normalize(mul(rotation, objectSpaceNormal).xyz);

               
                return o;
            }

          
               

            float4 frag(v2f i) : SV_Target
            {
               
               
                half3 diffuse = saturate(dot(i.lightDir,i.normalWorld))*_BaseColor; 

                half4 finalColor = float4(diffuse,1);
                return finalColor ;
            }
            ENDHLSL
        }
    }
    Fallback "Transparent/Cutout/VertexLit"
}