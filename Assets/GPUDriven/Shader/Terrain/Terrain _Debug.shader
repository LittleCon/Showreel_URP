Shader "Terrain/Lit_Debug"
{
    Properties
    {
        _MainTex ("Texture", 2D) = "white" {}
        _HeightMap ("Texture", 2D) = "white" {}
        _NormalMap ("Texture", 2D) = "white" {}
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "LightMode" = "UniversalForward"}
        LOD 100

        Pass
        {
            Name "ForwardTerrainLit"
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma shader_feature ENABLE_MIP_DEBUG
            #pragma shader_feature ENABLE_PATCH_DEBUG
            #pragma shader_feature ENABLE_LOD_SEAMLESS
            #pragma shader_feature ENABLE_NODE_DEBUG

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "../ComputeShader/CommonInput.hlsl"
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

            StructuredBuffer<RenderPatch>PatchList;
            float4 _WorldSize;
            sampler2D _HeightMap;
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
                inVertex.xyz = ApplyNodeDebug(patch,inVertex.xyz);
                #endif

                float2 heightUV = (inVertex.xz + (_WorldSize.xz * 0.5) + 0.5) / (_WorldSize.xz + 1);
                float height = tex2Dlod(_HeightMap,float4(heightUV,0,0)).r;
                inVertex.y = height * _WorldSize.y;


                
                float4 vertex = TransformObjectToHClip(inVertex.xyz);
                o.positionWS=TransformObjectToWorld(inVertex.xyz);
                o.vertex = vertex;
                o.uv = uv;uv * scale * 8;
                o.heightUV=heightUV;
               

                

                  // o.color = half4(TransformWorldToUVD(inVertex.xyz,_HizCameraMatrixVP).xy,0,1);
                return o;
            }

            half4 frag (v2f i) : SV_Target
            {
                // sample the texture
              float2 texel = i.uv * 1280;
              return i.positionWS.y/_WorldSize.y;
            }
            ENDHLSL
        }

//        Pass
//        {
//            Name "ShadowCaster"
//            HLSLPROGRAM
//            #pragma vertex ShadowPassVertex
//            #pragma fragment ShadowPassFragment
//
//            #pragma shader_feature ENABLE_MIP_DEBUG
//            #pragma shader_feature ENABLE_PATCH_DEBUG
//            #pragma shader_feature ENABLE_LOD_SEAMLESS
//            #pragma shader_feature ENABLE_NODE_DEBUG
//
//            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
//            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
//            #include "../ComputeShader/CommonInput.hlsl"
//            #include "TerrainCasterShadowPass.hlsl"
//            ENDHLSL
//        }
    }
}
