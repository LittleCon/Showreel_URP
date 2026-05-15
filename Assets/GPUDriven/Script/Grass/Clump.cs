using System;
using System.Collections;
using System.Collections.Generic;
using UnityEngine;

[Serializable]
public struct ClumpParameters
{
    public float pullToCenter;//控制草叶朝向簇中心的程度，值越高草叶越集中在簇中心
    public float pointInSameDirection;//控制簇内草叶朝向的一致性，值越高簇内草叶朝向越统一
    public float baseHeight;//草叶基础高度
    public float heightRandom;//控制高度的随机变化范围
    public float baseWidth;//控制草叶的基础宽度
    public float widthRandom;//草叶宽度的随机变化范围
    public float baseTilt;//草叶的基础倾斜度，控制顶端偏离垂直方向的程度
    public float tiltRandom;//倾斜度随机变化范围
    public float baseBend;//基础弯曲
    public float bendRandom;//弯曲度随机变化范围
}

