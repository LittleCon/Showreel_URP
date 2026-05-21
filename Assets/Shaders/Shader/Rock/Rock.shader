Shader "FRender Pipeline/Rock"
{
    Properties
    {
        _AlbedoMap("AlbedoMap",2D)="white"{}
        _NormalMap("NormalMap",2D)="bump"{}
        _NormalIntensity("Normal Intensity", Range( -3 , 3)) = 1
        _MaskMapRGBA("MaskMapRGBA",2D)="white"{}
        _Smoothness("Smoothness", Range( 0 , 1)) = 1
        _Occlusion("Ambient Occlusion", Range( 0 , 1)) = 1
        [Toggle]_NormalBlur("Normal Blur", Float) = 1
    	 [Toggle]_TerrainBlender("TerrainBlender", Float) = 1
        _DetailAlbedo("DetailAlbedo",2D)="gray"{}
        [NoScaleOffset][Normal]_DetailNormal("Detail Normal", 2D) = "bump" {}
        _DetailNormalIntensity("DetailNormalIntensity", Range( -3 , 3)) = 1
		[NoScaleOffset]_DetailMask("Detail Mask", 2D) = "white" {}
        _TilingDetail("Tiling Detail", Vector) = (1,1,0,0)
		_OffsetDetail("Offset Detail", Vector) = (1,1,0,0)
        
        _CoverageAlbedo("CoverageAlbedo",2D)="white"{}//岩石覆盖层相当于第二张细节贴图
        _CoverageNormal("CoverageNormal",2D)="bump"{}
        _CoverageMask("Coverage Mask", 2D) = "white" {}
        _CoverageSmoothness("Coverage Smoothness ", Range( 0 , 1)) = 1
        _CoverageAO("Coverage Ao", Range( 0 , 1)) = 1
        _CoverageHeight("CoverageHeight",2D)="wihte"{}  //用于计算覆盖层的高度置换
        _CoverageAmount("Coverage Amount", Range( 0 , 5)) = 1 //细节贴图的覆盖程度
        _CoverageFalloff("CoverageFalloff",Range( 1 , 20)) = 20//越低在垂直拉伸上越平滑
        _TilingCoverage("Tiling Coverage", Vector) = (0.2,0.2,0,0)//细节纹理的tiling
        
        _DisplacementAmount("Displacement Amount", Range( 0 , 1)) = 0//置换贴图强度
        
    }
    SubShader
    {
         Tags
        {
            "RenderType" = "Opaque"
            "RenderPipeline" = "UniversalPipeline"
            "UniversalMaterialType" = "Lit"
            "IgnoreProjector" = "True"
        }
         LOD 300
         Name "Forward"
         Blend One Zero, One Zero
         ZWrite On
         ZTest LEqual
         Offset 0 , 0
         ColorMask RGBA
        	
        Pass
        {
            HLSLPROGRAM
            #define _NORMAL_DROPOFF_TS 1
			#define _NORMALMAP 1
            #pragma shader_feature_local _RECEIVE_SHADOWS_OFF
			#pragma shader_feature_local_fragment _SPECULARHIGHLIGHTS_OFF
			#pragma shader_feature_local_fragment _ENVIRONMENTREFLECTIONS_OFF
#pragma multi_compile_fog
			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
			#pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
			#pragma multi_compile_fragment _ _ADDITIONAL_LIGHT_SHADOWS
			#pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
			#pragma multi_compile_fragment _ _REFLECTION_PROBE_BOX_PROJECTION
			#pragma multi_compile_fragment _ _SHADOWS_SOFT
			#pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
			#pragma multi_compile_fragment _ _DBUFFER_MRT1 _DBUFFER_MRT2 _DBUFFER_MRT3
			#pragma multi_compile_fragment _ _LIGHT_LAYERS
			#pragma multi_compile_fragment _ _LIGHT_COOKIES
			#pragma multi_compile _ _CLUSTERED_RENDERING

            #pragma multi_compile _ DOTS_INSTANCING_ON

			#pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
			#pragma multi_compile _ SHADOWS_SHADOWMASK
			#pragma multi_compile _ DIRLIGHTMAP_COMBINED
			#pragma multi_compile _ LIGHTMAP_ON
			#pragma multi_compile _ DYNAMICLIGHTMAP_ON
			#pragma multi_compile_fragment _ DEBUG_DISPLAY
            
            #pragma vertex vert
            #pragma fragment frag

            
            // make fog work
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "RockInput.hlsl"
            #include "RockForwardPass.hlsl"
            ENDHLSL
        }
    }
}
