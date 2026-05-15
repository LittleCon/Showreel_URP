Shader "Unlit/Grass"
{
    Properties
    {
        _TopColor("TopColor",Color)=(1,1,1,1)
        _BottomColor("BottomColor",Color)=(1,1,1,1)
        _GrassAlbedo("GrassAlbedo",2D)="white"{}
        _GrassGloss("GrassGloss",2D)="white"{}
        
        [Header(Shape)]
        //控制草叶随着高度升高(越接近草尖）的宽度衰减
        _TaperAmount("Taper Amount",Float)=0
        //法线弯曲变化
        _CurvedNormalAmount("Curverd Normal Amount",Range(0,5))=1
        _P1Offset("P1 Offset",Float)=1
        _P2Offset("P2 Offset",Float)=1
        
        [Header(Wind Animation)]
        _WaveAmplitude("Wave Amplitude",Float)=1
        _WaveSpeed("Wave Speed",Float)=1//额外摆动速度
        _SinOffsetRange("Phase Variation",Range(0,10))=0.3//相位差，作用于p2,p3，使其不要相差太远
        _PushTipForward("Push Tip Forward",Range(0,2))=0//单独控制p3
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" }
        LOD 100
        Cull Off
        Pass
        {
            
            Name "GrassForward"
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            // make fog work
            #pragma multi_compile_fog
            #pragma mutli_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile _ _SHADOWS_SOFT
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "GrassInput.hlsl"
            #include "GrassForwardPass.hlsl"
            ENDHLSL
        }
    }
}
