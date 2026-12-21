[English](README.md)

# vLLM 配方工具

转换一个vLLM食谱部署染为`vllm serve`的文件.

## 优化部署流量

```mermaid
flowchart LR
    R["vLLM Recipe"] --> C["Recipe Converter"]
    H["Hardware Info (optional)"] --> C
    W["Workload Info (optional)"] --> C
    C --> F["config.yml + env.sh"]
    C -.-> S["Sweep Tuning (optional)"]
    S -.-> F
    F --> D["vLLM Docker Image"]
    D --> E["OpenAI Endpoint"]

    style S stroke-dasharray: 5 5
```

配方是基线. 硬件和工作负载信息可选
扫清调节是可选的.

## 开始

使用`serve_with_recipe.sh`来获取选定的部署
[vLLM食谱](https://recipes.vllm.ai/),生成配置,然后启动
一步中的vLLM:

```bash
tools/recipes/serve_with_recipe.sh \
  --model meta-llama/Llama-3.1-8B-Instruct \
  --hardware xeon6
```

转换器在运行时查询`recipes.vllm.ai`,所以它可以使用最新的
要求的模型和硬件的发布配方,
vLLM 照片

### 查找硬件名称

打开 [vLLM食谱](https://recipes.vllm.ai/),选择模型,然后选择
在**硬件**选民中.所选页面URL包含硬件
例如,`?hardware=xeon6`地图到`--hardware xeon6`.

你也可以运行转换器,
硬件和战略发现:

```bash
python3 tools/recipes/recipe_json_to_vllm_config.py
```

对于`xeon6`,脚本可以自动检测硬件.
文件 `config.yml` 和 `env.sh` 仍然存在于脚本的目录中
他被召唤了.

## 详细部署工作流程

### 1. 只有vLLM食谱

如果配方已经包含了部署,直接使用转换器
这个路径只需要 PyYAML; vLLM Python包是
除非要求选择性运行时间调整或扫描生成外,不需要.

```bash
pip install pyyaml
```

对于非互动的发现,提供模型和硬件,并使用
配方建议的战略:

```bash
python3 tools/recipes/recipe_json_to_vllm_config.py \
  --model meta-llama/Llama-3.1-8B-Instruct \
  --hardware xeon6
```

#### 1.1 互动发现

搜索模型,然后互动地选择硬件和战略:

```bash
python3 tools/recipes/recipe_json_to_vllm_config.py
```

#### 1.2 直接JSON输入

使用Recipes JSON URL或本地 JSON文件:

```bash
python3 tools/recipes/recipe_json_to_vllm_config.py \
  https://recipes.vllm.ai/meta-llama/Llama-3.1-8B-Instruct/hw/xeon6.json

python3 tools/recipes/recipe_json_to_vllm_config.py recipe.json
```

#### 1.3 测试预览配方 API

通过Vercel预览显示相同的JSON API.
使用`--api-base`在配方可生产之前验证:

```bash
PREVIEW=https://vllm-recipes-git-fork-intel-ai-tce-dockerin-f4c148-inferact-inc.vercel.app

python3 tools/recipes/recipe_json_to_vllm_config.py \
  --api-base "$PREVIEW" \
  --model meta-llama/Llama-3.2-1B-Instruct \
  --hardware xeon6
```

查看 [REFERENCE.md](REFERENCE.md)的食谱发现,策略选择,
定制输出文件和部署范围.

### 2. 硬件信息 (可选)

在直接使用转换器和目标主机时添加`--detect-hardware`
有效的CPU/NUMA/memory资源应精炼对部署敏感的值:

```bash
python3 tools/recipes/recipe_json_to_vllm_config.py \
  --model meta-llama/Llama-3.1-8B-Instruct \
  --hardware xeon6 \
  --detect-hardware
```

对于`xeon6`来说,`serve_with_recipe.sh`自动启用此功能.
[RUNTIME_TUNING.md](RUNTIME_TUNING.md#hardware-information)详细信息.

### 3. 工作负载信息 (可选)

添加工作负载提示,当代币长度,同步性或延迟目标应该
种子选择性基准调整:

```bash
python3 tools/recipes/recipe_json_to_vllm_config.py \
  --model meta-llama/Llama-3.1-8B-Instruct \
  --hardware xeon6 \
  --input-tokens 128 \
  --output-tokens 128 \
  --concurrency 32 \
  --ttft-sla-ms 3000 \
  --tpot-sla-ms 100
```

参见支持的[RUNTIME_TUNING.md](RUNTIME_TUNING.md#workload-information)]
输入和运行时间计算.

### 4.扫调整 (可选)

使用`--generate-full-sweep`进行基准支持的TP/DP调整,同时,
和时间表设置:

```bash
python3 tools/recipes/recipe_json_to_vllm_config.py \
  --model meta-llama/Llama-3.1-8B-Instruct \
  --hardware xeon6 \
  --detect-hardware \
  --input-tokens 128 \
  --output-tokens 128 \
  --concurrency 32 \
  --generate-full-sweep
```

参见 [SWEEP_TUNING.md](SWEEP_TUNING.md)针对扫描模式,NUMA绑定,
处理故障,建议,报告和可视化

### 5. 启动vLLM

当直接使用转换器时:

```bash
source env.sh
vllm serve --config config.yml
```
