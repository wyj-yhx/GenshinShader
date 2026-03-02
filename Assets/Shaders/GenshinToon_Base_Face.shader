Shader "GenshinToon/Base_Face"   //着色器
{
    Properties  // 外放给外界的属性 C#里面的公共成员变量
    {
        [Header(Textures)]

        _AmbientColor ("Ambient Color",Color) = (0.667,0.667,0.667,1)  // 环境颜色
        _DiffuseColor ("Diffuse Color",Color) = (0.906,0.906,0.906,1)  // 扩散颜色
        _ShadowColor ("Shadow Color", Color) = (0.737,0.737,0.737,1)    // 阴影颜色

        _BaseTexFac("Base Tex Fac",Range(0,1)) = 1
        _BaseTex("Base Tex", 2D) = "white"{}        // 基础纹理
        _ToonTexFac ("Toon Tex Fac",Range(0,1)) = 1
        _ToonTex ("Toon Tex", 2D) = "white"{}       // 卡通纹理
        _SphereTexFac ("Sphere Tex Fac", Range(0,1)) = 0
        _SphereTex ("Sphere Tex", 2D) = "white" {}      //球面纹理
        _SphereMulAdd ("Sphere Mul/Add", Range(0,1)) = 0

        _DoubleSided ("Double Sided", Range(0,1)) = 0
        _Alpha ("Alpha", Range(0,1)) = 1
        
        _SDF ("SDF", 2D) = "black"{}
        [HideInInspector] _HeadForward ("Forward Vector", Vector) =  (0, 0, 1, 0)   // 指向头前方的向量
        [HideInInspector] _HeadRight ("Right Vector", Vector) = (1, 0, 0, 0)       // 指向头右方的向量

        _ShadowTex ("Shadow Tex", 2D) = "black"{} // 阴影贴图
        
        _RampTexRow ("Ramp Map Row 0", Range(1,5)) = 5
        _RampTex ("Ramp Tex", 2D) = "white" {}  // 色阶阴影贴图
        
        _OutlineOffset ("Outline Offset", Float) = 0.002
        _OutlineColor ("Outline Map Color", Color) = (0,0,0,0)
    }
    SubShader   //子着色器
    {
        LOD 100     //100 代表这是一个基础、低复杂度的渲染方案。

        Tags    //标签
        {
            "RenderPipeline" = "UniversalRenderPipeline"    //指定渲染管线：URP
            "RenderType" = "Opaque"     //指定渲染类型：不透明
        }

        HLSLINCLUDE     //公共代码块
            //预处理指令、头文件、常量定义、函数定义#pragma multi_compile _MAIN_LIGHT_SHADOWS // 主光源阴影
            #pragma multi_compile _MAIN_LIGHT_SHADOWS_CASCADE // 主光源阴影级联
            #pragma multi_compile _MAIN_LIGHT_SHADOWS_SCREEN // 主光源阴影屏幕空间

            #pragma multi_compile_fragment _LIGHT_LAYERS // 光照层
            #pragma multi_compile_fragment _LIGHT_COOKIES // 光照饼干
            #pragma multi_compile_fragment _SCREEN_SPACE_OCCLUSION // 屏幕空间遮挡
            #pragma multi_compile_fragment _ADDITIONAL_LIGHT_SHADOWS // 额外光源阴影
            #pragma multi_compile_fragment _SHADOWS_SOFT // 阴影软化
            // #pragma multi_compile_fragment _REFLECTION_PROBE_BLENDING // 反射探针混合
            // #pragma multi_compile_fragment _REFLECTION_PROBE_BOX_PROJECTION // 反射探针盒投影

            #pragma shader_feature_local _USE_LIGHTMAP_AO   // AO开关
            #pragma shader_feature_local _USE_RAMP_SHADOW   // 色阶阴影开关

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl" // 核心库
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl" // 光照库
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl" 
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl" 

        
            CBUFFER_START(UnityPerMaterial) //常用缓冲区开始
                // Textures
                sampler2D _LightMap;        // 光照贴图
                sampler2D _BaseTex;        // 基础纹理
                sampler2D _ToonTex;        // 卡通纹理
                sampler2D _SphereTex;        // 球面纹理
                sampler2D _MetalTex;        // 扫光纹理

                // Tex Color
                float3 _ShadowColor;    // 阴影颜色
                float3 _AmbientColor;    // 环境颜色
                float3 _DiffuseColor;    // 扩散颜色

                // Tex 
                float _BaseTexFac;      // 基础纹理参数
                float _ToonTexFac;      // 卡通纹理参数
                float _SphereTexFac;    // 球面纹理参数
                float _SphereMulAdd;    // 球面纹理叠加

                // Ramp Shadow
                sampler2D _RampTex;     // 色阶阴影贴图
                float _RampTexRow;

                // SDF
                sampler2D _SDF;
                sampler2D _ShadowTex;
                float3 _HeadForward;
                float3 _HeadRight;

                //_Alpha
                float _Alpha;       // 处理透明
                float _DoubleSided; // 处理双面

                // 描边
                float _OutlineOffset;
                float4 _BaseTex_ST;

                float4 _OutlineColor;

            CBUFFER_END     //常用缓冲区结束

        ENDHLSL         //公共代码块结束


        Pass        // 绘制阴影
        {
            Name "ShadowCaster"
            Tags
            {
                "LightMode" = "ShadowCaster"
            }

            // -------------------------------------
            // Render State Commands
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Off

            HLSLPROGRAM
            #pragma exclude_renderers gles gles3 glcore
            #pragma target 4.5

            // -------------------------------------
            // Material Keywords
            #pragma shader_feature_local_fragment _ALPHATEST_ON
            #pragma shader_feature_local_fragment _SMOOTHNESS_TEXTURE_ALBEDO_CHANNEL_A

            //--------------------------------------
            // GPU Instancing
            #pragma multi_compile_instancing
            #pragma multi_compile _ DOTS_INSTANCING_ON

            // -------------------------------------
            // Universal Pipeline keywords

            // -------------------------------------
            // Unity defined keywords

            // This is used during shadow map generation to differentiate between directional and punctual light shadows, as they use different formulas to apply Normal Bias
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW

            
            // -------------------------------------
            // Shader Stages
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment

            // -------------------------------------
            // Includes
            #include "Packages/com.unity.render-pipelines.universal/Shaders/LitInput.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/ShadowCasterPass.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "DepthNormals"
            Tags
            {
                "LightMode" = "DepthNormals"
            }

            // -------------------------------------
            // Render State Commands
            ZWrite On
            Cull Off

            HLSLPROGRAM
            #pragma exclude_renderers gles gles3 glcore
            #pragma target 4.5

            // -------------------------------------
            // Material Keywords
            #pragma shader_feature_local _NORMALMAP
            #pragma shader_feature_local _PARLLAXMAP
            #pragma shader_feature_local _ _DETAIL_MULX2 _DETAIL_SCALED
            #pragma shader_feature_local_fragment _ALPHATEST_ON
            #pragma shader_feature_local_fragment _SMOOTHNESS_TEXTURE_ALBEDO_CHANNEL_A

            //--------------------------------------
            // GPU Instancing
            #pragma multi_compile_instancing
            #pragma multi_compile _ DOTS_INSTANCING_ON

            
            // -------------------------------------
            // Shader Stages
            #pragma vertex DepthNormalsVertex
            #pragma fragment DepthNormalsFragment

            // -------------------------------------
            // Includes
            #include "Packages/com.unity.render-pipelines.universal/Shaders/LitInput.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/LitDepthNormalsPass.hlsl"
            ENDHLSL
        }


        Pass    //渲染通道
        {
            Name "UniversalForward"     //通道名称
            Tags    //标签
            {
                "LightMode" = "UniversalForward"    //光照模型：向前渲染
            }

            Cull Back    //剔除模式


            HLSLPROGRAM //着色器程序开始
                #pragma vertex MainVS   //声明顶点着色器函数
                #pragma fragment MainFS //声明片源着色器函数

                
                struct UniversalAttributes   //顶点输入结构体
                {
                    float4 positionOS : POSITION;    //本地空间顶点坐标
                    float2 uv0 : TEXCOORD0;         //第一套纹理坐标
                    float3 normalOS : NORMAL;         //本地坐标法线
                    float4 tangent : TANGENT;       //切线
                    float4 color : COLOR0;          //顶点颜色
                };  

                struct UniversalVaryings    //片段输入结构体
                {
                    float2 uv0 : TEXCOORD0;             //第一套纹理坐标
                    float3 positionWS : TEXCOORD1;   //返回裁剪世界坐标
                    float3 positionVS : TEXCOORD2;   //返回裁剪空间坐标
                    float4 positionCS : SV_POSITION;   //返回裁剪空间坐标
                    float4 positionNDC : TEXCOORD3;     //返回裁剪空间坐标
                    float3 normalWS : TEXCOOR4;         //世界空间法线
                    float4 fogCoord : TEXCOOR5;            //顶点颜色
                    float4 shadowCoord : TEXCOOR6;            //顶点颜色
                };

            
                //顶点着色器函数：返回裁剪空间坐标
                UniversalVaryings MainVS(UniversalAttributes input)     // : SV_POSITION   //返回裁剪空间坐标
                {
                    UniversalVaryings output;   //定义片段输入结构体变量

                    // position
                    VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);   //获取顶点位置输入，包含本地空间坐标、世界空间坐标、视图空间坐标和裁剪空间坐标
                    output.positionWS = vertexInput.positionWS;   //将顶点位置转换为裁剪空间坐标
                    output.positionVS = vertexInput.positionVS;   //将顶点位置转换为裁剪空间坐标
                    output.positionCS = vertexInput.positionCS;   //将顶点位置转换为裁剪空间坐标
                    output.positionNDC = vertexInput.positionNDC;   //将顶点位置转换为裁剪空间坐标
                    
                    // NORMAL
                    VertexNormalInputs vertexNormalInput = GetVertexNormalInputs(input.normalOS, input.tangent);    // 转换法线
                    output.normalWS = vertexNormalInput.normalWS;  // 拿到世界空间法线
                
                    // uv
                    output.uv0 = TRANSFORM_TEX(input.uv0, _BaseTex);   //传递纹理坐标

                    // coord
                    output.fogCoord = ComputeFogFactor(vertexInput.positionCS.z);
                    output.shadowCoord = TransformWorldToShadowCoord(vertexInput.positionWS);


                    return output;
                }

            

                //片源着色器函数：返回颜色（rgba）
                float4 MainFS(UniversalVaryings input, bool IsFacing : SV_IsFrontFace) : SV_TARGET    //返回颜色
                {
                    Light light = GetMainLight();       // 获取主光源

                    // Normalize Vector
                    float3 N = normalize(input.normalWS);    //世界空间中的最终表面法线
                    float3 V = normalize(mul((float3x3)UNITY_MATRIX_I_V, input.positionVS * (-1)));   //视角向量
                    float3 L = normalize(light.direction);       // 归一化光源方向

                    float NdotV = dot(N, V);

                    // Textures Info
                    float3 normalVS = normalize(mul((float3x3)UNITY_MATRIX_V, N));
                    float2 matcapUV = normalVS.xy * 0.5 + 0.5;

                    // 预设参数
                    float4 baseTex = tex2D(_BaseTex, input.uv0);   //从基础纹理中采样颜色
                    float4 toonTex = tex2D(_ToonTex, matcapUV);      // 卡通纹理
                    float4 sphereTex = tex2D(_SphereTex, matcapUV); // 球面纹理

                    // 基础的颜色
                    float3 baseColor = _AmbientColor.rgb;
                    baseColor = saturate(lerp(baseColor, baseColor + _DiffuseColor.rgb, 0.6));
                    baseColor = lerp(baseColor, baseColor * baseTex.rgb, _BaseTexFac);
                    baseColor = lerp(baseColor, baseColor * toonTex.rgb, _ToonTexFac);
                    baseColor = lerp(lerp(baseColor, baseColor * sphereTex.rgb, _SphereTexFac), lerp(baseColor, baseColor + sphereTex.rgb, _SphereTexFac), _SphereMulAdd);

                    // 读取Ramp图
                    float rampV = _RampTexRow/ 10 - 0.05;
                    float rampClampMin = 0.003;
                    float2 rampDayUV = float2(rampClampMin, 1 - rampV);   // 反向
                    float2 rampNightUV = float2(rampClampMin, 1 - (rampV + 0.5));  

                    float isDay = (L.y + 1) / 2;
                    float3 rampColor = lerp(tex2D(_RampTex, rampNightUV).rgb, tex2D(_RampTex, rampDayUV).rgb, isDay);

                    // 根据人方向的阴影变换
                    float3 forwardVec = normalize(_HeadForward);
                    float3 rightVec = normalize(_HeadRight);
                    float3 upVector = cross(forwardVec, rightVec);

                    // float3 LpU = lentgh(L) * (dot(L, upVector)/(length(L) * length(upVector))) * (upVector / length(upVector));
                    float3 LpU = dot(L, upVector) / pow(length(upVector), 2) * upVector;
                    float3 LpHeadHorizon = normalize(L - LpU);

                    // 计算面部阴影
                    float pi = 3.141592654;
                    float value = acos(dot(LpHeadHorizon, rightVec)) / pi;
                    float exposeRight = step(value, 0.5);// 0 ~ 0.5， expose ight, 0.5 ~ 1, expose left
                    float valueR = pow(1 - value * 2, 3); // right : 1 ~ 0
                    float valueL = pow(value * 2 - 1, 3); // left : 0 ~ 1
                    float mixValue = lerp(valueL, valueR, exposeRight);
                
                    float sdfRembrandtLeft = tex2D(_SDF, float2(1 - input.uv0.x, input.uv0.y)).r;
                    float sdfRembrandtRight = tex2D(_SDF, input.uv0).r;
                    float mixSdf = lerp(sdfRembrandtRight, sdfRembrandtLeft, exposeRight);

                    float sdf = step(mixValue, mixSdf);
                    sdf = lerp(0, sdf, step(0, dot(LpHeadHorizon, forwardVec)));

                    float4 shadowTex = tex2D(_ShadowTex, input.uv0);
                    sdf *= shadowTex.g;
                    sdf = lerp(sdf, 1, shadowTex.a);

                    float3 shadowColor = baseColor * rampColor * _ShadowColor.rgb;  // 混合颜色
                    float3 diffuse = lerp(shadowColor, baseColor, sdf);

                    float3 albedo = diffuse;
                    float alpha = _Alpha * baseTex.a * toonTex.a * sphereTex.a;    // 处理透明通道
                    alpha = saturate(min(max(IsFacing, _DoubleSided), alpha));     // 是否处理双面

                    // 边缘光
                    float rimOffset = 1;
                    float rimThreshold = 0.03;
                    float rimStrength = 0.6;   //设置门限
                    float rimMax = 0.3;     //设置最大值

                    float2 screenUV = input.positionNDC.xy / input.positionNDC.w;       // 通过ndc坐标获取屏幕UV坐标
                    float rawDepth = SampleSceneDepth(screenUV);             //采样深度
                    float linearDepth = LinearEyeDepth(rawDepth, _ZBufferParams);       // _ZBufferParams
                    float2 screenOffset = float2(lerp(-1, 1, step(0, normalVS.x)) * rimOffset / _ScreenParams.x / max(1, pow(linearDepth, 2)), 0);  // 文数自带 _ScreenParams，
                    float offsetDepth = SampleSceneDepth(screenUV + screenOffset);     //深度图里面采样深度图的深度
                    float offsetLinearDepth = LinearEyeDepth(offsetDepth, _ZBufferParams);

                    float rim = saturate(offsetLinearDepth - linearDepth);      //求深度差
                    rim = step(rimThreshold, rim) * clamp(rim * rimStrength, 0, rimMax);   

                    float fresnelPower = 6;
                    float fresnelClamp = 0.5;
                    float fresnel = 1 - saturate(NdotV);    // 软化边缘
                    fresnel = pow(fresnel, fresnelClamp);
                    fresnel = fresnel * fresnelClamp + (1 - fresnelClamp);

                    albedo = 1 - (1 - rim * fresnel) * (1 - albedo);


                    float4 col = float4(albedo, alpha);   //用于处理像素的最终颜色
                    // clip(col.a - 0.5);          //透明度裁剪
                    col.rgb = MixFog(col.rgb, input.fogCoord);   // 应用环境雾效（Fog）

                    return col;
                }

            ENDHLSL     //着色器程序结束

        }

        
        Pass        // 描边
        {
            Name "DrawOutline"
            Tags{
                "LightMode" = "SRPDefaultUnlit" 
            }
            Cull Front
            // ZWrite Off 
            // ZTest On            // 启用深度测试（默认 LEqual）

            HLSLPROGRAM //着色器程序开始

                #pragma vertex DrawOutlineVS
                #pragma fragment DrawOutlineFS

                #pragma multi_compile_fog

                #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

                struct Attributes   //顶点输入结构体
                {
                    float4 positionOS : POSITION;    //本地空间顶点坐标
                    float2 uv : TEXCOORD0;         //本地空间坐标法线
                    half3 normal : NORMAL;       // 法线贴图
                    half4 tangent : TANGENT;
                    half4 color : COLOR0;
                };  

                struct Varyings    //片段输入结构体
                {
                    float2 uv : TEXCOORD0;  
                    float4 positionCS : SV_POSITION;  
                    float fogCoord : TEXCOORD1;
                };
                 

                //顶点着色器函数：返回裁剪空间坐标
                Varyings DrawOutlineVS(Attributes input)     // : SV_POSITION   //返回裁剪空间坐标
                {
                    Varyings output;

                    VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz + input.normal.xyz * _OutlineOffset);
                    // VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz + input.tangent.xyz * _OutlineOffset);
                    
                    output.uv = TRANSFORM_TEX(input.uv, _BaseTex);
                    output.positionCS = vertexInput.positionCS;
                    output.fogCoord = ComputeFogFactor(vertexInput.positionCS.z);

                    return output;
                }

                //片源着色器函数：返回颜色（rgba）
                half4 DrawOutlineFS(Varyings input) : SV_TARGET    //返回颜色
                {
                    half4 col = _OutlineColor;
                    col.rgb = MixFog(col.rgb, input.fogCoord);

                    return col;
                }
            ENDHLSL     //着色器程序结束
        }

    }
}
