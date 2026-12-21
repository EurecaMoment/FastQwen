[English](README.md)

# 在线服务

vLLM提供了一个与许多界面兼容的HTTP服务器!

## 兼容 OpenAI服务器

我们目前支持以下OpenAIAPI:

- [填写API](./openai_compatible_server.md#completions-api) (`/v1/completions`)
    - 仅适用于[文字生成模型](../../models/generative_models.md).
    - * 注:`suffix`参数不支持.*
- [聊天完结 API](./openai_compatible_server.md#chat-api) (`/v1/chat/completions`) ]
    - 仅适用于[文字生成模型](../../models/generative_models.md)与[聊天模板](#chat-template)].
    - * 注: 忽略了`user`参数.*
    - *注意:* 设置`parallel_tool_calls`参数为`false`确保vLLM每次请求只返回零或一个工具调用.设置到`true` (默认) 允许每次请求返回多个工具调用,如果设置为`true`,则没有保证将返回多于一个工具调用的,因为这种行为是模型依赖的,而不是所有模型都旨在支持并行工具调用
- [聊天完成分组API](./openai_compatible_server.md#chat-api) (`/v1/chat/completions/batch`)
- [答案API](./openai_compatible_server.md#responses-api) (`/v1/responses`,`/v1/responses/{response_id}`和`/v1/responses/{response_id}/cancel`)
    - 仅适用于[文字生成模型](../../models/generative_models.md).
- [决定API](../../models/structured_decisions_models.md#openai-decisions-api) (`/v1/decisions`)
    - 在支持的生成模型上支持仅为文本的预言,选择和分数问题.
- [嵌入式API](../../models/pooling_models/embed.md#openai-compatible-embeddings-api) (`/v1/embeddings`)
    - 只适用于 [嵌入型](../../models/pooling_models/embed.md).
- [转载API](./speech_to_text.md#transcriptions-api) (`/v1/audio/transcriptions`)
    - 仅适用于 [自动语音识别 (ASR) 模型](../../models/supported_models.md#transcription).
- [翻译API](./speech_to_text.md#translations-api) (`/v1/audio/translations`)
    - 仅适用于 [自动语音识别 (ASR) 模型](../../models/supported_models.md#transcription).

## 人类API

- 人类信息API (`/v1/messages`,`/v1/messages/count_tokens`)
    - 拒绝`max_tokens=0` (Anthropic的快速缓存预热请求)
      with a 400. vLLM samples at least one token per request, so warm the cache
      with `max_tokens=1` instead.

## 相关 API

- [共嵌API](../../models/pooling_models/embed.md#cohere-embed-api) (`/v2/embed`)
    - 与 [Cohere's Embed API](https://docs.cohere.com/reference/embed)] 兼容
    - 与任何 [嵌入式模型](../../models/pooling_models/embed.md#supported-models),包括多模型模型,都能运行.
- [共排API](../../models/pooling_models/scoring.md#cohere-rerank-api) (`/rerank`,`/v1/rerank`和`/v2/rerank`)
    - 实现了 [Jina AI的v1重新排名API](https://jina.ai/reranker/)
    - 与 [Cohere's v1 & v2重新排名APIs](https://docs.cohere.com/v2/reference/rerank) 兼容

## 汇集API

关于集成模型的详细信息请参阅 [本页](../../models/pooling_models/README.md).

- [分类用途](../../models/pooling_models/classify.md)
    - [分类API](../../models/pooling_models/classify.md#online-serving) (`/classify`)
    - 仅适用于[分类型](../../models/pooling_models/classify.md).
- [嵌入式使用](../../models/pooling_models/embed.md)
    - [共嵌API](../../models/pooling_models/embed.md#cohere-embed-api) (`/v2/embed`)
    - [OpenAI兼容的嵌入式API](../../models/pooling_models/embed.md#openai-compatible-embeddings-api) (`/v1/embeddings`)
    - 只适用于 [嵌入型](../../models/pooling_models/embed.md).
- [得分使用](../../models/pooling_models/scoring.md)
    - [评分API](../../models/pooling_models/scoring.md#score-api) (`/score`,`/v1/score`)
    - [共排API](../../models/pooling_models/scoring.md#cohere-rerank-api) (`/rerank`,`/v1/rerank`和`/v2/rerank`)
    - 适用于[得分模型](../../models/pooling_models/scoring.md) (跨码码,双码码,晚交互).
- [水泳API](../../models/pooling_models/README.md#pooling-api) (`/pooling`)
    - 适用于所有 [聚合型号](../../models/pooling_models/README.md).

## 语音与文本API

更多关于语音与文字的详细信息请参阅 [本页]](speech_to_text.md).

- [转载API](./speech_to_text.md#transcriptions-api) (`/v1/audio/transcriptions`)
    - 仅适用于 [自动语音识别 (ASR) 模型](../../models/supported_models.md#transcription).
- [翻译API](./speech_to_text.md#translations-api) (`/v1/audio/translations`)
    - 仅适用于 [自动语音识别 (ASR) 模型](../../models/supported_models.md#transcription).
- [实时API](./speech_to_text.md#realtime-api) (`/v1/realtime`)
    - 仅适用于 [自动语音识别 (ASR) 模型](../../models/supported_models.md#realtime-transcription).

## 定制API

- [分类API](../../models/pooling_models/classify.md#classification-api) (`/classify`)
    - 仅适用于[分类型](../../models/pooling_models/classify.md).
- [评分API](../../models/pooling_models/scoring.md#score-api) (`/score`,`/v1/score`)
    - 适用于[得分模型](../../models/pooling_models/scoring.md) (跨码码,双码码,晚交互).
- [水泳API](../../models/pooling_models/README.md#pooling-api) (`/pooling`)
    - 适用于所有 [聚合型号](../../models/pooling_models/README.md).
- [生成分数API](generative_scoring.md) (`/generative_scoring`)
    - 适用于[因果LM模型](../../models/generative_models.md) (任务`"generate"`).
    - 计算指定`label_token_ids`的下一个代码概率.
- [结构性决定API](../../models/structured_decisions_models.md#typesafe-system-one-endpoint) (`/v1/systemone`)
    - 适用于[文字生成模型](../../models/generative_models.md)与[聊天模板](#chat-template).
    - 答案 typed 关于一个状态的问题,每个允许答案的概率.

## 仪器API

### 基本的API

- `/version` -版本信息
- `/load` - 服务器负载指标
- `/v1/models` - 现有模型列表
- `/health` - 健康检查

### 测量 API

详细信息请参阅 [本页](../../design/metrics.md).

- `/metrics` - Prometheus兼容的指标HTTP终端点

### 离线 API 文件

快速准 `/docs` 为了在空气间隙环境中实现离线访问,请使用  `--enable-offline-docs` 标志:

```bash
vllm serve NousResearch/Meta-Llama-3-8B-Instruct --enable-offline-docs
```

### 动态加载 LoRA

在API服务器中启用了LoRA动态加载和卸载.

- `/v1/load_lora_adapter` - LoRA动态加载
- `/v1/unload_lora_adapter` - LoRA动态卸载

### 配置 API

详细了解vLLM的个人资料,请参阅[本页](../../contributing/profiling.md).

- `/start_profile` - 启动PyTorch配置文件 (接受采用`profiler_kwargs`的可选JSON体来将关键字参数传递给底层配置文件)
- `/stop_profile` - 停止PyTorch配置文件

### 智能化器API

- `/ping` - SageMaker健康检查
- `/invocations` - 与SageMaker兼容的终端点 (与 `/v1`终端点相同的推断函数的路线)

## 规模化API

在`vllm serve`上默认禁用扩展API.设置`--enable-scale-out`以注册下面的终点;`VLLM_SERVER_DEV_MODE=1`也会激活它,除非通过`--disable-scale-out`.专用`vllm launch render`和`vllm serve --tokens-only`模式始终记录其所需的终点,无论是`--enable-scale-out`

### 在 <> 中的代币

- [生成API](token_in_token_out.md) (`/inference/v1/generate`)
    - 通过代币ID生成完成,可选择使用解代币文本 (`output_mode`)
- `/inference/v1/abort_requests` - 在飞行中取消请求 (无论`/inference/v1/generate`在哪里注册)
- `/abort_requests` - `/inference/v1/abort_requests`的未认证别名 (仅为 `--tokens-only`)

### 发射器API

发射器API预处理完成,聊天和响应未运行的请求
它们处理标记化,模型特定的提示格式化,
多元式预处理,返回即时代币ID,采样参数,
任何用于发电的加工多模式输入.

查看[发射器指南](renderer.md)的设置说明和示例.

- [补充表 API](renderer.md) (`/v1/completions/render`)
    - 提交完成要求
- [聊天完结提供API](renderer.md) (`/v1/chat/completions/render`)
    - 提供聊天完成
- [答案提供API](renderer.md) (`/v1/responses/render`)
    - 提供自主回复请求

### 发射器API

对于 derenderer API的更多详细信息,请参阅 [本页](derenderer.md).

- [聊天完结] 达伦特API](derenderer.md) (`/v1/chat/completions/derender`)
    - 下载聊天完成请求
- [补充 Derender API](derenderer.md) (`/v1/completions/derender`)
    - 提交完成要求

## 标记化API

- `/tokenize` - 标记文字
- `/detokenize` - 解代码代码
- `/tokenizer_info` - 获取包括聊天模板和配置在内的全面的代币信息

## 弹性专家平行 (EEP)

- `/scale_elastic_ep` - 触发器扩展操作
- `/is_scaling_elastic_ep` - 检查是否正在进行扩展

## 过程检查点API

对于外部checkpoint/restore管弦器,可用`--enable-sleep-mode`. 准备耗尽引擎并释放其KV缓存和其他外部状态,任意数次.直到`/checkpoint/restore`,新的请求得到可重复的错误,`/health`仍然返回200,就像在睡觉时一样.`--checkpoint-prepare-on-startup`准备每一个引擎一旦启动.

- `/checkpoint/prepare` - 开始准备,使用`?mode=wait` (默认),`abort`或`keep`排水; 200 开始或已经准备, 400 如果发动机现在无法准备
- `/checkpoint/status` - 返回状态:200一旦准备,503直到那时,500次故障后
- `/checkpoint/restore` - 恢复释放的状态和服务; 200 如果已经恢复或服务, 400 在准备或失败后

## 开发模式中的服务器

在使用VLLM_SERVER_DEV_MODE=1的旗时,您启用开发终点.

**安全性警告:这些终端点不应在生产中使用!**

### 缓存管理API

- `/reset_prefix_cache` - 重新设置前置缓存 (可以破坏服务)
- `/reset_mm_cache` - 重新设置多模式缓存 (可破坏服务)
- `/reset_encoder_cache` - 重新设置编码器缓存 (可以破坏服务)

### 重量转移API (RL培训)

关于重量转移的详细信息请参阅 [本页](../../training/weight_transfer/README.md).

- `/pause` - 暂停生成 (导致拒绝服务)
- `/resume` -简历生成
- `/is_paused` - 检查发电是否暂停
- `/abort_requests` - 无需暂停调度器的飞行时请求 (所有飞行时的请求或给定的 `request_ids`)
- `/init_weight_transfer_engine` - 启动RLHF重量转移引擎
- `/start_weight_update` - 准备推断引擎进行重量更新.
- `/update_weights` - 更新模型权重 (可以改变模型行为)
- `/finish_weight_update` - 完成重量更新
- `/update_weight_version` - 设置重量版本而不更新模型权重
- `/weight_info` - 获取最新的承诺权重版本
- `/get_world_size` - 得到世界规模的分布

### 集体 RPC

- `/collective_rpc` - 在发动机上执行任意的RPC方法 (极其危险)

### 服务器信息

- `/server_info` - 获取详细服务器配置

### 睡眠模式 API

更多关于睡眠模式的详细信息请参阅 [本页](../../features/sleep_mode.md).

- `/sleep` - 停机引擎 (导致拒绝使用)
- `/wake_up` - 引擎从睡眠中醒来
- `/is_sleeping` - 检查发动机是否在睡觉

## 聊天模板

为了使语言模型支持聊天协议,vLLM要求模型包括
聊天模板是一个Jinja2模板,
指定在输入中如何编码角色,消息和其他聊天特定代币.

对于`NousResearch/Meta-Llama-3-8B-Instruct`的聊天模板可以找到 [这里](https://llama.com/docs/model-cards-and-prompt-formats/meta-llama-3/#prompt-template-for-meta-llama-3)

有些模型没有提供聊天模板,尽管它们是instruction/chat细调.
您可以在 `--chat-template`参数中手动指定他们的聊天模板
如果没有聊天模板,服务器将无法处理聊天
所有聊天请求都会出现错误.

```bash
vllm serve <model> --chat-template ./path-to-chat-template.jinja
```

vLLM 社区为受欢迎的模型提供了一套聊天模板. ](../../../examples) 文件目录

随着多模式聊天API的加入,OpenAI规范现在接受了新的格式的聊天消息,
一个 `type` 和一个 `text` 字段. 下面举个例子:

```python
completion = client.chat.completions.create(
    model="NousResearch/Meta-Llama-3-8B-Instruct",
    messages=[
        {
            "role": "user",
            "content": [
                {"type": "text", "text": "Classify this sentiment: vLLM is wonderful!"},
            ],
        },
    ],
)
```

大多数LLM聊天模板都预计`content`字段是一个字符串,但有些新型模型如
`meta-llama/Llama-Guard-3-1B` 预计内容将按照  OpenAI 方案中的
要求. vLLM提供最佳努力支持,以自动检测,
*"检测到聊天模板内容格式是..."*,并内部将接入的请求转换为匹配
检测到的格式,可能是:

- `"string"` 子.
    - 例如:`"Hello world"`
- `"openai"`:字典列表,类似于OpenAI方案.
    - 例如:`[{"type": "text", "text": "Hello world!"}]`

如果结果不是你预期的,你可以设置`--chat-template-content-format` CLI参数
取消使用哪个格式.

## 雷服务法师

Ray Serve LLM可扩展,生产级的vLLM发动机.它与vLLM紧密集成,并通过自动扩展,负载平衡和反压等功能扩展.

主要功能:

- 暴露一个OpenAI兼容的HTTPAPI以及Pythonic API.
- 从单个GPU到多节点集群的尺度,没有代码更改.
- 通过Ray仪表板和指标提供可观和自动扩展政策.

下面的例子显示了如何部署像Ray Serve LLM这样的大型模型: [examples/ray_serving/ray_serve_deepseek.py](../../../examples/ray_serving/ray_serve_deepseek.py).

了解更多关于Ray Serve LLM的官方文件](https://docs.ray.io/en/latest/serve/llm/index.html).
