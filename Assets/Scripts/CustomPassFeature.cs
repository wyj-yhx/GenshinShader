/******************************************************************************
 * 
 *  Description:
 *      1."LightMode" = "CustomBackface" 和 "CustomOutline" 是你自定义的标签，URP 默认不认识它们，
 *      所以不会自动渲染——这正是我们要通过 Renderer Feature 来控制的地方。
 *
 *  Author:  WangYanJiang   （二十廿口北心水工）
 *       
 *  Date:  2025
 * 
 ******************************************************************************/

using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

public class CustomPassFeature : ScriptableRendererFeature
{
    class CustomPass : ScriptableRenderPass
    {
        private string m_ProfilerTag;
        private FilteringSettings m_FilteringSettings;
        private ShaderTagId m_ShaderTagId;

        public CustomPass(string profilerTag, string shaderTag)
        {
            m_ProfilerTag = profilerTag;
            m_ShaderTagId = new ShaderTagId(shaderTag);
            m_FilteringSettings = new FilteringSettings(RenderQueueRange.opaque);
        }

        public override void Execute(ScriptableRenderContext context, ref RenderingData renderingData)
        {
            // 创建 DrawingSettings（自动包含 per-object 数据，无需手动设置）
            var drawSettings = CreateDrawingSettings(m_ShaderTagId, ref renderingData, SortingCriteria.CommonOpaque);

            CommandBuffer cmd = CommandBufferPool.Get(m_ProfilerTag);
            using (new ProfilingScope(cmd, new ProfilingSampler(m_ProfilerTag)))
            {
                context.DrawRenderers(renderingData.cullResults, ref drawSettings, ref m_FilteringSettings);
            }
            context.ExecuteCommandBuffer(cmd);
            CommandBufferPool.Release(cmd);
        }
    }

    private CustomPass m_BackfacePass;
    private CustomPass m_OutlinePass;

    public override void Create()
    {
        // 注册两个自定义 Pass
        m_BackfacePass = new CustomPass("Render Backfaces", "CustomBackface");
        m_OutlinePass = new CustomPass("Render Outline", "CustomOutline");

        // 在不透明物体渲染之后执行// 设置执行时机（在 Opaque 之后）
        m_BackfacePass.renderPassEvent = RenderPassEvent.AfterRenderingOpaques;
        m_OutlinePass.renderPassEvent = RenderPassEvent.AfterRenderingOpaques;
    }

    public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData renderingData)
    {
        renderer.EnqueuePass(m_BackfacePass);
        renderer.EnqueuePass(m_OutlinePass);
    }
}