[English](README.md)

# 电脑电脑的正确性测试

该测试验验证EPD (编码器-预填-解码) 分类对基线单个实例产生相同的输出.

## 考验

- **基线**:用于多模式模型的单个vLLM实例
- **EPD (1E+1PD) **: 1个编码器+1个预填解码实例
- **基线 (1P+1D) **: 1 预填+1 解码实例
- **EPD (1E+1P+1D) **: 1个编码器+1个预填+1个解码实例

测试确保分类编码与基线产生**相同**输出.

因此,我们需要从1P+1D的结果作为1E+1P+2D的基线.

请参阅 [分类编码功能](../../../../docs/features/disagg_encoder.md),详细说明EPD功能.

## 文件

- `run_epd_correctness_test.sh` - 主要测试脚本 (启动所有实例并运行测试)
- 测试脚本:`test_epd_correctness.py` - Python (比较输出)

## 使用

### 多动态提示 (默认)

```bash
cd vllm
./tests/v1/ec_connector/integration/run_epd_correctness_test.sh
```

通过实际的多模式 (图像) 提示进行了测试.

### 只有短信的提示

```bash
cd vllm
USE_MM_PROMPTS=0 ./tests/v1/ec_connector/integration/run_epd_correctness_test.sh
```

这是一个快速的测试,只使用文字提示来验证设置工作.

### 定制配置

```bash
# Use specific GPUs
GPU_E=0 GPU_PD=1 GPU_P=1 GPU_D=2 bash ./tests/v1/ec_connector/integration/run_epd_correctness_test.sh

# Use specific ports
ENDPOINT_PORT=10001 bash ./tests/v1/ec_connector/integration/run_epd_correctness_test.sh

# Use specific model
MODEL="Qwen/Qwen2.5-VL-3B-Instruct" bash ./tests/v1/ec_connector/integration/run_epd_correctness_test.sh

# Use specific storage path
EC_SHARED_STORAGE_PATH="/tmp/my_ec_cache" bash ./tests/v1/ec_connector/integration/run_epd_correctness_test.sh
```

## 它是如何工作的

### NIXL EC故障隔离 (1E + 1PD)

```bash
PATH="$PWD/.venv/bin:$PATH" CUDA_VISIBLE_DEVICES=0,1 \
  .venv/bin/python -m pytest \
  tests/v1/ec_connector/integration/test_nixl_failure.py -v -s
```

需要两个CUDAGPU和NIXL.`MODEL`取消默认
`Qwen/Qwen2.5-VL-3B-Instruct` 试验开始了. E/PD 服务器 CUDA
只有失败的请求是
控制终点被取代为:一个ZMQ同行返回`NACK_MISSING`并验证
消费者实际要求编码.

仅为元数据的请求必须返回请求级错误;保留请求
在每个案例之后,一个新的
仅仅采用元数据的图像请求必须通过真正的NIXL传输路径取得成功.
没有服务器重启,代理重试,缓存击中,或时间限赛可以掩盖结果.
这是一个正确性测试,而不是吞吐量基准.

### 月饼 EC (1E + 1PD)

```bash
PYTHON_BIN="$PWD/.venv/bin/python" \
  bash tests/v1/ec_connector/integration/run_epd_mooncake_ec_full_pipeline.sh
```

需要两个GPU和MooncakeTransferEngine. TCP是默认的运输;
不需要具有RDMA能力的网络硬件.
脚本将`MC_FORCE_TCP=1`设置为TCP模式,所以Mooncake不能自动选择RDMA.
基线首先运行在GPU0上,然后是GPU0上的E,GPU1上的PD.
而是`MOONCAKE_EC_PROTOCOL=rdma`选择RDMA;宿主特定的运输
调用者应设置环境变量.

三个黑盒案例检查固定短答案,并与基线进行比较:

- 一张图片:阅读STOP标志.
- 两个不同的图像 (包括一个本地文件):识别花朵和鸟类.
- 两次读出两个STOP标志.

默认情况下,三个请求同时进行两个轮,
在请求中共享哈希,并在完成后重复使用.
设置`CONCURRENCY`和`REPEAT`来覆盖.
预写缓存被禁用,并且CUDA图表仍然被启用.
正确性套件,而不是性能基准或故障注射套件.

`LOG_PATH` 和 `BASELINE_FILE` 选择日志目录和参考输出.
`SKIP_BASELINE=1`重复使用相同模型和测试生成的参考
`USE_MM_PROMPTS=0`只检查文本路由,而不是EC转移.

在两个L4GPU上运行这个脚本为`mooncake-ec-tcp-e2e-2-gpus`.
职位定义在`.buildkite/test_areas/disaggregated_mooncake.yaml`和
选为EC变更,多模加工,scheduler/model-runner
集成,代理或这些测试 (须经正常 PR CI 批准).
它通过系统-现场-数据集 (system-site-packages venv) 再利用IC图像的Python包
并且安装了 CUDA 通过循环网络,
只有TCP,没有RDMA设备或同行内存设置.

在启动错误,请求错误或回答不匹配问题上.
失败,脚本将每一个server/proxy日志的最后100行打印到
在容器存在期间,完整的文件仍然存在`LOG_PATH`下.

### 第一个步骤:基线

1. 在 GPU 上启动单个 vLLM 实例
2. 运行测试提示 (多模或仅用文字)
3. 保存输出到`.vllm_epd_baseline.txt`
4. 关闭实例

### 第二步:EPD (1E + 1PD)

1. 清除编码器缓存
2. 启动实例和代理
3. 运行相同的测试提示
4. 断言输出与基线完全一致
5. 关闭情况

### 第三步:EPD (1E + 1P + 1D)

1. 清除编码器缓存
2. 启动实例和代理
3. 运行相同的测试提示
4. 断言输出与基线完全一致
5. 关闭情况

## 测试场景

### 多模特提示器 (--use_mm_prompts)

测试编码缓存传输:

- 单个图像查询
- 一个请求中的多个图像
- 混合图像和文本
- 详细问题图片

### 只有文本提示 (默认)

快速检查智力:

- 简单的文本查询
- 仅含文本的解释
- 验证代理路由工作

## 预期的行为

### ✅测试通过时

- 所有分类输出都与基线输出完全一致
- 在实例启动中没有错误
- 编码缓存正确保存和加载
- 代理正确路由请求

### 测试失败时

- 基线和分类之间的输出不同
- 服务器启动失败
- 编码器缓存未找到 (应该回到本地执行中)
- 代理路由错误

## 备忘录

- 测试使用确定性生成 (`temperature=0.0`,`seed=42`)
- 编码器缓存应该允许精确的输出复制
- 测试完成后清除所有实例和缓存文件
- 安全多次运行 (无效)
- 我们将NixlConnector设置为PD分断部分.请在`examples/disaggregated/disaggregated_encoder/README.md`中阅读有关EPD的详细信息

## 要求

- 多个GPU (3个为1E+1P+1D,2个为1 E+1PD,1个为基线)
    - 1E+1P+1D可以通过将E和P分配给同一GPU来运行2个GPU.
- 多型模型 (例如Qwen2.5-VL-3B-Instruct)
- 互联网访问 (用于访问vllm测试图像)

## 调试问题

### 检查日志

在 `/tmp/` 中默认保存日志和基线输出.
可以通过改变环境变量来定制.

### 检查编码器缓存

```bash
# Verify cache files are created
ls -la $EC_SHARED_STORAGE_PATH/

# Should see directories with mm_hash names
# Each containing encoder_cache.safetensors
```

### 手动测试

运行单个组件:

```bash
# Baseline only
python test_epd_correctness.py \
    --service_url http://localhost:8000 \
    --model_name Qwen/Qwen2.5-VL-3B-Instruct \
    --mode baseline \
    --baseline_file test_output.txt \
    --use_mm_prompts

# Disagg only (requires baseline output file!)
python test_epd_correctness.py \
    --service_url http://localhost:8000 \
    --model_name Qwen/Qwen2.5-VL-3B-Instruct \
    --mode disagg \
    --baseline_file test_output.txt \
    --use_mm_prompts
```
