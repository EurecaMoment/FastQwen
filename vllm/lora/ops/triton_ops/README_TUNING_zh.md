[English](README_TUNING.md)

# 多洛拉调整

** 注:通过出口`VLLM_TUNED_CONFIG_FOLDER=/path/to/configs`,应指定LoRA配置文件.
如果没有,shrink/expand内核将使用默认配置.

## 调整过程

多拉 shrink/expand Triton 核调整采用类似的方法
[Triton MoE调整](https://github.com/vllm-project/vllm/blob/main/benchmarks/kernels/benchmark_moe.py).

1. 定义搜索空间. 以下是搜索空间的一个例子:

   ```python
   block_m_range = [16, 32, 64, 128, 256]
   block_n_range = [32, 64, 128, 256]
   block_k_range = [32, 64, 128, 256]
   num_warps_range = [4, 8]
   num_stage_range = [2, 3, 4, 5]
   num_ctas_range = [1]
   split_k_range = [4, 8, 16, 32, 64]
   ```

2. 获取目标模型用于特定TP尺寸的所有hidden_state尺寸和num_slices.

   例如,您可以通过检查获取信息
   [add_lora_linear](https://github.com/vllm-project/vllm/blob/main/vllm/lora/punica_wrapper/punica_gpu.py#L181):

   ```python
   print(f"x_shape: {x.view(-1, x.shape[-1]).shape}")
   print(f"num_slices: {len(output_slices)}")
   for i in range(len(output_slices)):
       print(f"a{i} shape: {lora_a_stacked[i].shape}")
       print(f"b{i} shape: {lora_b_stacked[i].shape}")
   print("y_shape", y.shape)
   ```

3. 根据预定义的搜索空间生成的不同内核配置的shrink/expand内核运行时间进行基准标记
   通过进行网格搜索来找到最佳的内核配置.
   vLLM's [benchmark_lora.py](https://github.com/vllm-project/vllm/blob/main/benchmarks/kernels/benchmark_lora.py)
   可以用于搜索不同形状的配置.

## 配置文件

### 文件命名

| 核类型               | 文件名称模板                          | 举个例子                                      |
| ------------------------- | ------------------------------------------- | -------------------------------------------- |
| 精神科                    | `{gpu_name}_SHRINK.json`                    | `NVIDIA_H200_SHRINK.json`                    |
| 扩展                    | `{gpu_name}_EXPAND_{add_input}.json`        | `NVIDIA_H200_EXPAND_TRUE.json`               |
| fused_moe_lora_w13_shrink | `{gpu_name}_FUSED_MOE_LORA_W13_SHRINK.json` | `NVIDIA_H200_FUSED_MOE_LORA_W13_SHRINK.json` |
| fused_moe_lora_w13_expand | `{gpu_name}_FUSED_MOE_LORA_W13_EXPAND.json` | `NVIDIA_H200_FUSED_MOE_LORA_W13_EXPAND.json` |
| fused_moe_lora_w2_shrink  | `{gpu_name}_FUSED_MOE_LORA_W2_SHRINK.json`  | `NVIDIA_H200_FUSED_MOE_LORA_W2_SHRINK.json`  |
| fused_moe_lora_w2_expand  | `{gpu_name}_FUSED_MOE_LORA_W2_EXPAND.json`  | `NVIDIA_H200_FUSED_MOE_LORA_W2_EXPAND.json`  |

通过调用`torch.cuda.get_device_name()`,可自动检测`gpu_name`.

### JSON 结构

最优的内核配置文件将作为结构`config_data[max_loras][num_slices][m][k][n][i]`的JSON文件保存,
在 `fused_moe_lora`配置中,`i`是可选的尺寸,代表MoE层的中间尺寸.
