#ifndef GRASS_INPUT_PASS
#define GRASS_INPUT_PASS

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

TEXTURE2D(_GrassAlbedo);SAMPLER(sampler_GrassAlbedo);
TEXTURE2D(_GrassGloss);SAMPLER(sampler_GrassGloss);
CBUFFER_START(Grass)
float4 _TopColor;
float4 _BottomColor;
float _TaperAmount;
float _P1Offset;
float _P2Offset;
float _CurvedNormalAmount;
float _WaveAmplitude;
float _WaveSpeed;
float _SinOffsetRange;
float _PushTipForward;
CBUFFER_END



float3 CubicBezier(float3 p0, float3 p1, float3 p2, float3 p3,float t)
{
    float omt =1-t;
    float omt2 = omt*omt;
    float t2=t*t;

    return p0*(omt*omt2)+
        p1*(3*omt2*t)+
            p2*(3*omt*t2)+
                p3*(t*t2);
}


float3 CubicBezier2(float3 p0, float3 p1, float3 p2, float3 p3,float t)
{
    float3 a = lerp(p0,p1,t);
    float3 b = lerp(p2,p3,t);
    float3 c = lerp(p1,p2,t);
    float3 d = lerp(a,c,t);
    float3 e = lerp(c,b,t);
    return lerp(d,e,t);
}

//草根部位置
float3 GetP0()
{
    return float3(0,0,0);
}

//草尖部位置
float3 GetP3(float height,float tilt)
{
    float p3y = tilt*height;
    float p3x = sqrt(height*height-p3y*p3y);
    return float3(-p3x,p3y,0);//x取负，统一弯曲方向在右侧
}
void GetP1P2P3(float3 p0,inout float3 p3,float blend, float hash,float windowForce,out float3 p1, out float3 p2)
{
    p1 = lerp(p0,p3,0.33);
    p2 = lerp(p0,p3,0.66);

    float3 bladeDir = normalize(p3-p0);
    float3 bezCtrlOffsetDir = normalize(cross(bladeDir,float3(0,0,1)));

    p1+=bezCtrlOffsetDir*blend*_P1Offset;
    p2+=bezCtrlOffsetDir*blend*_P2Offset;

    float p2WindEffect = sin((_Time.y+hash*2*PI)*_WaveSpeed+0.66*2*PI*_SinOffsetRange)*windowForce;
    p2WindEffect*=0.66*_WaveAmplitude;

    float p3WindEffect = sin((_Time.y+hash*2*PI)*_WaveSpeed+1*2*PI*_SinOffsetRange)*windowForce*_PushTipForward*(1-blend);
    p3WindEffect*=_WaveAmplitude;

    p2+=bezCtrlOffsetDir*p2WindEffect;
    p3+=bezCtrlOffsetDir*p3WindEffect;
}

float3x3 RotAxis3x3(float angle,float3 axis)
{
    axis = normalize(axis);
    float s,c;
    sincos(angle,s,c);

    float t=1.0-c;

    //轴分量
    float x = axis.x;
    float y = axis.y;
    float z = axis.z;

    float xy=x*y;
    float xz=x*z;
    float yz=y*z;
    float xs=x*s;
    float ys=y*s;
    float zs=z*s;

    float m00=t*x*x+c;
    float m01=t*xy-zs;
    float m02=t*xz+ys;

    float m10=t*xy+zs;
    float m11=t*y*y+c;
    float m12 = t*yz-xs;

    float m20=t*xz-ys;
    float m21=t*yz+xs;
    float m22=t*z*z+c;

    return float3x3(
        m00,m01,m02,
        m10,m11,m12,
        m20,m21,m22);
}

float3 CubicBezierTangent(float3 p0, float3 p1, float3 p2,float3 p3, float t)
{
    float omt =1-t;
    float omt2 = omt*omt;
    float t2=t*t;

    float3 tangent =
        p0*-omt2+
            p1*(3*omt2-2*omt)+
                p2*(-3*t2+2*t)+
                    p3*t2;
    return normalize(tangent);
}

#endif