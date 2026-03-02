Shader "GenshinToon/Base_Body"   //着色器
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
        
        _MetalTex ("Metal Tex", 2D) = "black"{}
        
        _SpecExpon ("Spec Exponent",Range(1, 128)) = 50
        _KsNonMetallic ("Ks Non-Metallic", Range(0, 3)) = 1
        _KsMetallic ("Ks Metallic", Range(0, 3)) = 1
        
        _NormalMap("Normal Map",2D)= "bump"{}   // 法线贴图
        _LightMap ("Light Map", 2D) = "black"{} // 光照贴图

        _RampTex ("Ramp Tex", 2D) = "white" {}  // 色阶阴影贴图
        
        _RampMapRow0 ("Ramp Map Row 0", Range(1,5)) = 1
        _RampMapRow1 ("Ramp Map Row 1", Range(1,5)) = 4
        _RampMapRow2 ("Ramp Map ROw 2", Range(1,5)) = 3
        _RampMapRow3 ("Ramp Map Row 3", Range(1,5)) = 5
        _RampMapRow4 ("Ramp Map Row 4", Range(1,5)) = 2
        
        _OutlineOffset ("Outline 0ffset", Float) = 0.002

        _OutlineMapColor0 ("Outline MapColor 0", Color) = (0,0,0,0)
        _OutlineMapColor1 ("Outline MapColor 1", Color) = (0,0,0,0)
        _OutlineMapColor2 ("Outline MapColor 2", Color) = (0,0,0,0)
        _OutlineMapColor3 ("Outline MapColor 3", Color) = (0,0,0,0)
        _OutlineMapColor4 ("Outline MapColor 4", Color) = (0,0,0,0)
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
                sampler2D _NormalMap;        // 法线贴图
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
                float _RampMapRow0;
                float _RampMapRow1;
                float _RampMapRow2;
                float _RampMapRow3;
                float _RampMapRow4;

                // lim
                float _SpecExpon;   
                float _KsNonMetallic;       // 非金属高光
                float _KsMetallic;          // 金属高光

                //_Alpha
                float _Alpha;       // 处理透明
                float _DoubleSided; // 处理双面

                // 描边
                float _OutlineOffset;
                float4 _BaseTex_ST;

                float4 _OutlineMapColor0;
                float4 _OutlineMapColor1;
                float4 _OutlineMapColor2;
                float4 _OutlineMapColor3;
                float4 _OutlineMapColor4;

            CBUFFER_END     //常用缓冲区结束

            // 根据lightMap的Alpht通道选择Ramp行
            half RampShadowID_1(half input)
            {
                half row = floor(input * 5) * 0.2 + 0.1;     // floor(input * 5) 取整
                return row; 
            }
            // 官方版本的RampShadowID函数
            float RampShadowID(float input, float useShadow2, float useShadow3, float useShadow4, float useShadow5, 
                float shadowValue1, float shadowValue2, float shadowValue3, float shadowValue4, float shadowValue5)
            {
                // 根据input值将模型分为5个区域
                float v1 = step(0.6, input) * step(input, 0.8); // 0.6-0.8区域
                float v2 = step(0.4, input) * step(input, 0.6); // 0.4-0.6区域
                float v3 = step(0.2, input) * step(input, 0.4); // 0.2-0.4区域
                float v4 = step(input, 0.2);                    // 0-0.2区域

                // 根据开关控制是否使用不同材质的值
                float blend12 = lerp(shadowValue1, shadowValue2, useShadow2);
                float blend15 = lerp(shadowValue1, shadowValue5, useShadow5);
                float blend13 = lerp(shadowValue1, shadowValue3, useShadow3);
                float blend14 = lerp(shadowValue1, shadowValue4, useShadow4);

                // 根据区域选择对应的材质值
                float result = blend12;                // 默认使用材质1或2
                result = lerp(result, blend15, v1);    // 0.6-0.8区域使用材质5
                result = lerp(result, blend13, v2);    // 0.4-0.6区域使用材质3
                result = lerp(result, blend14, v3);    // 0.2-0.4区域使用材质4
                result = lerp(result, shadowValue1, v4); // 0-0.2区域使用材质1

                return result;
            }

            struct UniversalAttributes   //顶点输入结构体
            {
                float4 positionOS : POSITION;    //本地空间顶点坐标
                float2 uv0 : TEXCOORD0;         //第一套纹理坐标
                float2 uv1 : TEXCOORD1;         //第二套纹理坐标
                float3 normalOS : NORMAL;         //本地坐标法线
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
                float3 tangentWS : TEXCOOR5;        //目标空间坐标
                float3 bitangentWS : TEXCOOR6;      //
                float4 fogCoord : TEXCOOR7;            //顶点颜色
                float4 shadowCoord : TEXCOOR8;            //顶点颜色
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
                VertexNormalInputs vertexNormalInput = GetVertexNormalInputs(input.normalOS);    // 转换法线
                output.normalWS = vertexNormalInput.normalWS;  // 拿到世界空间法线
                output.tangentWS = vertexNormalInput.tangentWS;  // 拿到世界空间切线
                output.bitangentWS = vertexNormalInput.bitangentWS;  // 拿到世界空间法线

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

                // Normal tex
                float4 normalMap = tex2D(_NormalMap, input.uv0);     //获取法线贴图
                float3 normalTS = float3(normalMap.ag * 2 - 1, 0);
                normalTS.z = sqrt(1 - dot(normalTS.xy, normalTS.xy));

                // Normalize Vector
                float3 N = normalize(mul(normalTS, float3x3(input.tangentWS, input.bitangentWS, input.normalWS)));    //世界空间中的最终表面法线
                float3 V = normalize(mul((float3x3)UNITY_MATRIX_I_V, input.positionVS * (-1)));   //视角向量
                float3 L = normalize(light.direction);       // 归一化光源方向
                float3 H = normalize(L + V);

                float NdotL = dot(N, L);       // 计算光源方向的点积
                float NdotH = dot(N, H);
                float NdotV = dot(N, V);

                // Textures Info
                float3 normalVS = normalize(mul((float3x3)UNITY_MATRIX_V, N));
                float2 matcapUV = normalVS.xy * 0.5 + 0.5;

                // 预设参数
                float4 baseTex = tex2D(_BaseTex, input.uv0);   //从基础纹理中采样颜色
                float4 toonTex = tex2D(_ToonTex,matcapUV);      // 卡通纹理
                float4 sphereTex = tex2D(_SphereTex, matcapUV); // 球面纹理

                // 基础的颜色
                float3 baseColor = _AmbientColor.rgb;
                baseColor = saturate(lerp(baseColor, baseColor + _DiffuseColor.rgb, 0.6));
                baseColor = lerp(baseColor, baseColor * baseTex.rgb, _BaseTexFac);
                baseColor = lerp(baseColor, baseColor * toonTex.rgb, _ToonTexFac);
                baseColor = lerp(lerp(baseColor, baseColor * sphereTex.rgb, _SphereTexFac), lerp(baseColor, baseColor + sphereTex.rgb, _SphereTexFac), _SphereMulAdd);

                float4 ilm = tex2D(_LightMap, input.uv0);

                // Ramp 图
                float matEnum0 = 0.0;
                float matEnum1 = 0.3;
                float matEnum2 = 0.5;
                float matEnum3 = 0.7;
                float matEnum4 = 1.0;

                float ramp0 = _RampMapRow0 / 10.0 - 0.05;
                float ramp1 = _RampMapRow1 / 10.0 - 0.05;
                float ramp2 = _RampMapRow2 / 10.0 - 0.05;
                float ramp3 = _RampMapRow3 / 10.0 - 0.05;
                float ramp4 = _RampMapRow4 / 10.0 - 0.05;

                // 计算Ramp,假定UV采样在左上角
                float dayRampV = lerp(ramp4, ramp3, step(ilm.a, (matEnum3 + matEnum4) / 2));
                dayRampV = lerp(dayRampV, ramp2, step(ilm.a, (matEnum2 + matEnum3) / 2));
                dayRampV = lerp(dayRampV, ramp1, step(ilm.a, (matEnum1 + matEnum2) / 2));
                dayRampV = lerp(dayRampV, ramp0, step(ilm.a, (matEnum0 + matEnum1) / 2));
                float nightRampV = dayRampV + 0.5;

                // Lambert
                // half lambert = max(0, NdotL);        //兰伯特光照（-1 ~ 1）
                float halflambert = pow(NdotL * 0.5 + 0.5, 2);  //半兰伯特光照
                float lambertStep = smoothstep(0.423, 0.450, halflambert);

                float rampClampMin = 0.003;
                float rampClampMax = 0.997;

                float rampGrayU = clamp(smoothstep(0.2, 0.4, halflambert), rampClampMin, rampClampMax);  //Clamp 范围限制 / Smoothstep 平滑阶梯
                float2 rampGrayDayUV = float2(rampGrayU, 1 - dayRampV);       //实际计算Unity的UV采样在左下角，需要进行x轴翻转
                float2 rampGrayNightUV = float2(rampGrayU, 1 - nightRampV);

                float rampDarkU = rampClampMin;
                float2 rampDarkDayUV = float2(rampDarkU, 1 - dayRampV);    //实际计算Unity的UV采样在左下角，需要进行x轴翻转
                float2 rampDarkNightUV = float2(rampDarkU, 1 - nightRampV);

                // 主光源的方向判断白天夜晚
                float isDay = (L.y + 1) / 2;
                float3 rampGrayColor = lerp(tex2D(_RampTex, rampGrayNightUV).rgb, tex2D(_RampTex, rampGrayDayUV).rgb, isDay);
                float3 rampDarkColor = lerp(tex2D(_RampTex, rampDarkNightUV).rgb, tex2D(_RampTex, rampDarkDayUV).rgb, isDay);

                float3 grayShadowColor = baseColor * rampGrayColor * _ShadowColor.rgb;
                float3 darkShadowColor = baseColor * rampDarkColor * _ShadowColor.rgb;

                float3 diffuse = 0;      // 添加阴影
                diffuse = lerp(grayShadowColor, baseColor, lambertStep);
                diffuse = lerp(darkShadowColor, diffuse, saturate(ilm.g * 2));
                diffuse = lerp(diffuse, baseColor, saturate(ilm.g - 0.5) * 2);
                
                // 设置高光
                float blinnPhong = step(0, NdotL) * pow(max(0, NdotH), _SpecExpon);
                float3 nomMetallicSpec = step(1.04 - blinnPhong, ilm.b) * ilm.r * _KsNonMetallic;    // 非金属高光
                float3 metallicSpec = blinnPhong * ilm.b * (lambertStep * 0.8 + 0.2) * baseColor * _KsMetallic;        // 金属高光
                float isMetal = step(0.95, ilm.r);
                float3 specular = lerp(nomMetallicSpec, metallicSpec, isMetal);     // 混合高光
                float3 metallic = lerp(0, tex2D(_MetalTex, matcapUV).r * baseColor, isMetal);    // 混合扫光
                    
                float3 albedo = diffuse + specular + metallic;       // 混合阴影，高光，扫光
                    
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

                // 混合颜色高光
                float alpha = _Alpha * baseTex.a * toonTex.a * sphereTex.a;    // 处理透明通道
                alpha = saturate(min(max(IsFacing, _DoubleSided), alpha));     // 是否处理双面

                float4 col = float4(albedo, alpha);   //用于处理像素的最终颜色
                // clip(col.a - 0.5);          //透明度裁剪
                col.rgb = MixFog(col.rgb, input.fogCoord);   // 应用环境雾效（Fog）

                // return float4(finalColor.rgb, 1);
                return col;
            }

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

                
            ENDHLSL     //着色器程序结束

        }

        Pass    //渲染通道：背面渲染
        {
            Name "BackFaceRendering"     //通道名称
            Tags { 
                "LightMode" = "CustomBackface"  // ← 自定义标签
                "Queue" = "Geometry+1" // 在普通几何体之后渲染
            }

            Cull Front    //剔除模式


            HLSLPROGRAM //着色器程序开始
                #pragma vertex BackMainVS   //声明顶点着色器函数
                #pragma fragment MainFS //声明片源着色器函数

                //重写顶点着色器函数
                UniversalVaryings BackMainVS(UniversalAttributes input)     // : SV_POSITION   //返回裁剪空间坐标
                {
                    UniversalVaryings output = MainVS(input);
                    output.uv0 = TRANSFORM_TEX(input.uv1, _BaseTex);     // 将uv0 替换为 uv1
                    output.normalWS = -output.normalWS; //翻转法线方向
                    return output;
                }
                
            ENDHLSL     //着色器程序结束

        }

       
        
        Pass        // 描边
        {
            Name "DrawOutline"
            Tags{
                "LightMode" = "CustomOutline"      // ← 自定义标签
                "Queue" = "Geometry+100" // 确保在背面渲染之后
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
                    half fogCoord : TEXCOORD1;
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
                    half4 ilm = tex2D(_LightMap, input.uv);

                    // Ramp 图
                    half matEnum0 = 0.0;
                    half matEnum1 = 0.3;
                    half matEnum2 = 0.5;
                    half matEnum3 = 0.7;
                    half matEnum4 = 1.0;

                    half4 color = lerp(_OutlineMapColor4, _OutlineMapColor3, step(ilm.a, (matEnum3 + matEnum4) / 2));
                    color = lerp(color, _OutlineMapColor2, step(ilm.a, (matEnum2 + matEnum3) / 2));
                    color = lerp(color, _OutlineMapColor1, step(ilm.a, (matEnum1 + matEnum2) / 2));
                    color = lerp(color, _OutlineMapColor0, step(ilm.a, (matEnum0 + matEnum1) / 2));

                    half3 albedo = color.rgb;

                    half4 col = half4(albedo, 1);

                    col.rgb = MixFog(col.rgb, input.fogCoord);

                    return col;
                    // return half4(1, 0, 0, 1); // 纯红色
                }
            ENDHLSL     //着色器程序结束
        }


        
        // Pass    // 渲染通道， 阴影投射
        // {
        //     Name "ShadowCaster"
        //     Tags
        //     {
        //         "LightMode" = "ShadowCaster"        // 光照模式： 阴影投射
        //     }

        //     // 渲染阴影固定的设置
        //     ZWrite On   //写入深度缓冲区
        //     ZTest LEqual    // 速度测试：小于等于
        //     ColorMask 0     // 不写入颜色缓冲区
        //     Cull Off    //不裁剪

        //     HLSLPROGRAM     // 着色器程序开始
        //         #pragma multi_compile_instancing // 启用GPU实例化编译
        //         #pragma multi_compile _ DOTS_INSTANCING_ON // 启用DOTS实例化编译
        //         #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW // 启用点光源阴影

        //         #pragma vertex ShadowVS   //声明顶点着色器函数
        //         #pragma fragment ShadowFS //声明片源着色器函数

        //         float3 _LightDirection;     // 光源方向
        //         float3 _LightPosition;      // 光源位置

        //         struct Attributes   //顶点输入结构体
        //         {
        //             float4 positionOS : POSITION;    //本地空间顶点坐标
        //             float3 normalOS : NORMAL;         //本地空间坐标法线
        //         };  

        //         struct Varyings    //片段输入结构体
        //         {
        //             float4 positionCS : SV_POSITION;   //返回裁剪空间坐标
        //             // float3 normalWS : TEXCOOR1;         //世界空间法线
        //         };

                
        //         // 将阴影的世界空间顶点位置转换为适合阴影投射的裁剪空间位置
        //         float4 GetShadowPositionHClip(Attributes input)
        //         {
        //             float3 positionWS = TransformObjectToWorld(input.positionOS.xyz); // 将本地空间顶点坐标转换为世界空间顶点坐标
        //             float3 normalWS = TransformObjectToWorldNormal(input.normalOS); // 将本地空间法线转换为世界空间法线

        //             #if _CASTING_PUNCTUAL_LIGHT_SHADOW // 点光源
        //                 float3 lightDirectionWS = normalize(_LightPosition - positionWS); // 计算光源方向
        //             #else // 平行光
        //                 float3 lightDirectionWS = _LightDirection; // 使用预定义的光源方向
        //             #endif

        //             float4 positionCS = TransformWorldToHClip(ApplyShadowBias(positionWS, normalWS, lightDirectionWS)); // 应用阴影偏移

        //             // 根据平台的Z缓冲区方向调整Z值
        //             #if UNITY_REVERSED_Z // 反转Z缓冲区
        //                 positionCS.z = min(positionCS.z, UNITY_NEAR_CLIP_VALUE); // 限制Z值在近裁剪平面以下
        //             #else // 正向Z缓冲区
        //                 positionCS.z = max(positionCS.z, UNITY_NEAR_CLIP_VALUE); // 限制Z值在远裁剪平面以上
        //             #endif

        //             return positionCS; // 返回裁剪空间顶点坐标
        //         }
                
        //         //顶点着色器函数：返回裁剪空间坐标
        //         Varyings ShadowVS(Attributes input)     // : SV_POSITION   //返回裁剪空间坐标
        //         {
        //             Varyings output;   //定义片段输入结构体变量
        //             output.positionCS = GetShadowPositionHClip(input);

        //             return output;
        //         }

        //         //片源着色器函数：返回颜色（rgba）
        //         half4 ShadowFS(Varyings input) : SV_TARGET    //返回颜色
        //         {

        //             return 0;
        //         }


        //     ENDHLSL     // 着色器程序结束
        // }

    }
}
