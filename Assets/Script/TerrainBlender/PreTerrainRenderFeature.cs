using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

public class PreTerrainRenderFeature : ScriptableRendererFeature
{
    class CustomRenderPass : ScriptableRenderPass
    {
        public RTHandle terrainTex;
        FilteringSettings m_FilteringSettings;
        
        public override void OnCameraSetup(CommandBuffer cmd, ref RenderingData renderingData)
        {
            var desc = renderingData.cameraData.cameraTargetDescriptor;
            desc.colorFormat = RenderTextureFormat.ARGB32;
            desc.depthBufferBits = 0;
            desc.height /= 2;
            desc.width /= 2;
            RenderingUtils.ReAllocateIfNeeded(ref terrainTex, desc,name:"_TerrainPreTextre");
            cmd.SetGlobalTexture(terrainTex.name,terrainTex);
            
            ConfigureTarget(terrainTex);
            ConfigureClear(ClearFlag.All, Color.black);
        }

        public override void Execute(ScriptableRenderContext context, ref RenderingData renderingData)
        {
            var cmd = CommandBufferPool.Get("PreTerrainRender");
            var sortFlags =renderingData.cameraData.defaultOpaqueSortFlags ;
            m_FilteringSettings = new FilteringSettings(RenderQueueRange.opaque, LayerMask.GetMask("Terrain"));
            var filterSettings = m_FilteringSettings;
            
            DrawingSettings drawSettings = RenderingUtils.CreateDrawingSettings(new ShaderTagId("UniversalForward"), ref renderingData, sortFlags);
            context.DrawRenderers(renderingData.cullResults, ref drawSettings, ref m_FilteringSettings);
            context.ExecuteCommandBuffer(cmd);
            cmd.Clear();
        }

        public void OnDispose()
        {
            terrainTex?.Release();
        }
    }

    CustomRenderPass m_ScriptablePass;

    public override void Create()
    {
        m_ScriptablePass = new CustomRenderPass();

        m_ScriptablePass.renderPassEvent = RenderPassEvent.BeforeRenderingOpaques;
    }

    public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData renderingData)
    {
        renderer.EnqueuePass(m_ScriptablePass);
    }

    protected override void Dispose(bool disposing)
    {
        m_ScriptablePass.OnDispose();
    }
}


