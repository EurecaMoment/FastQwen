[English](README.md)

# 汇集模式

记住!
    We currently support pooling models primarily for convenience. This is not guaranteed to provide any performance
    improvements over using Hugging Face Transformers or Sentence Transformers directly.
    We plan to optimize pooling models in vLLM. Please comment on <https://github.com/vllm-project/vllm/issues/21796> if you have any suggestions!

## 合集模型是什么?

自然语言处理 (NLP) 可以主要分为以下两类任务:

- 自然语言理解 (NLU)
- 自然语言生成 (NLG)

支持vLLM的生成模型涵盖了各种任务类型,例如我们所使用的大语言模型 (LLM).
已熟悉的多模式模型 (VLM) 处理多模式输入,如图像,视频和音频,语音到文本
它们的共同特点是生成
在此,vLLM-Omni支持多模拟内容的生成,包括图像,视频和音频.

随着生产型号的能力不断提高,这些模型的边界也在不断扩大.
然而,某些应用场景仍然需要专门的小语言模型才能有效地完成特定任务.
这些模型通常具有以下特征:

- 它们不需要生成内容.
- 他们只需要执行非常有限的功能,而不需要强大的通用化,创造力或高智能.
- 它们需要极低的延迟,并且可能在成本有限的硬件上运行.
- 只有文字的模型通常只有不到10亿参数,而多模模型通常只有少于10亿参數.

虽然这些模型规模相对较小,但它们仍然基于类似或类似的变压器架构.
许多最近发布的集成模型也被精细调整,
这种体系结构可以从大型语言模型中获益,从而使它们能够从大型模型中不断改进中获益.
它们的相似性使它们能够重复使用大部分的东西. vLLM 基础设施.如果相容,我们很乐意帮助他们利用
另外,vLLM的最新功能.

### 骗局表

如下图所示,我们将组合模型的关键元素之间的关系作为一个结论.

![Cheat Sheet](../../assets/models/pooling_models/cheat_sheet.svg)

### 序列式任务和符号式任务

序列式任务和代币式任务之间的关键区别在于它们的输出细分性:序列式工作
为整个输入序列产生单个结果,而代币智能任务为每个单独的代币产生结果
在序列中.

许多聚合模型都支持 (序列) 任务和代币任务.当默认的聚合任务 (例如序列式任务)
不是你想要的,你需要手动指定 (例如一个代币智能任务) 通过`PoolerConfig(task=<task>)`离线或
在线的`--pooler-config.task <task>`

当然,我们也有"插件"任务,允许用户定制输入和输出处理器.
请参阅 [IO处理器插件](../../design/io_processor_plugins.md).

### 组建任务

| 组建任务         | 颗粒度   | 输出                                         |
|-----------------------|---------------|-------------------------------------------------|
| `classify` (见注释) | 顺序性 | 每个序列的类的概率向量 |
| `embed`               | 顺序性 | 每个序列的向量表示        |
| `token_classify`      | 标志性    | 每个代币的类的概率向量    |
| `token_embed`         | 标志性    | 每个代币的向量表示           |

记住!
    Within classification tasks, there is a specialized subcategory: Cross-encoder (aka reranker) models. These models
    are a subset of classification models that accept two prompts as input and output num_labels equal to 1.

### 集团类型

![Pooling Types](../../assets/models/pooling_models/pooling_types.svg)

| 组建任务  | 颗粒度   | 描述                                                                                                                                                                                       |
|----------------|---------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 汇集的`CLS`  | 顺序性 | 对于BERT (双向自我注意) 模型,默认情况下使用CLS聚合式,这意味着对应第一个代币的last_hidden_states (CLS) 代币) 作为输出. |
| 汇集的`LAST` | 顺序性 | 对于类似GPT (因果自我注意) 模型,LAST聚合是默认的使用,这意味着对应最后一个代币的last_hidden_states被作为输出.                           |
| 汇集的`MEAN` | 顺序性 | 许多研究表明,在某些下游任务上,平均对所有输入代币进行last_hidden_states的表现更好.因此,越来越多的模型使用MEAN聚合.          |
| 汇集的`ALL`  | 标志性    | 为所有输入代币输出last_hidden_states.                                                                                                                                              |
| 汇集的`STEP` | 标志性    | 过和输出与last_hidden_states返回的代币ID相匹配的returned_token_ids.                                                                                         |

### 评分类型

![Score Types](../../assets/models/pooling_models/score_types.svg)

评分模型是为了计算两个输入提示之间的相似性评分而设计的. 它支持三个模型类型
(也称为`score_type`):`cross-encoder`,`late-interaction`和`bi-encoder`.

| 组建任务         | 颗粒度   | 输出                                      | 评分类型        | 评分函数         |
|-----------------------|---------------|----------------------------------------------|--------------------|--------------------------|
| `classify` (见注释) | 顺序性 | 每个序列的重排分数             | `cross-encoder`    | 线性分类器        |
| `embed`               | 顺序性 | 每个序列的向量表示     | `bi-encoder`       | 方体相似性        |
| `token_classify`      | 标志性    | 每个代币的类的概率向量 | N/A                | N/A                      |
| `token_embed`         | 标志性    | 每个代币的向量表示        | `late-interaction` | 后期互动 (MaxSim) |

记住!
    Only when a classification model outputs num_labels equal to 1 can it be used as a scoring model and have its scoring API enabled.

### 汇集使用方式

| 汇集使用方式              | 描述                                                                                                                                               |
|-----------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------|
| 分类使用方式       | 预测哪个预定义类别,类别或标签最适合给定的输入.                                                                  |
| 嵌入使用方式            | 将非结构化数据 (文字,图像,音频等) 转换为结构化数量向量 (嵌入式).                                                    |
| 标志分类的使用方式 | 根据代币进行分类                                                                                                                                 |
| 符号的使用方式      | 符号智能嵌入                                                                                                                                      |
| 奖励使用方式               | 评估语言模型产生的输出质量,作为人类偏好的代理.                                                  |
| 评分使用方式              | 计算两个输入之间的相似度分数. 它支持三个模型类型 (也称为`score_type`):`cross-encoder`,`late-interaction`和`bi-encoder`.   |
| 插件的使用              | 允许用户定制输入和输出处理器. 更多信息请参阅 [IO Processor Plugins](../../design/io_processor_plugins.md). |

我们还有一些特殊的模型支持多个聚合任务,或者有特定的使用场景,或者支持特殊的输入和输出.

详细信息请参阅下面的链接.

- [分类用途](classify.md)
- [嵌入式使用](embed.md)
- [代币分类使用](token_classify.md)
- [代码嵌入使用](token_embed.md)
- [奖励使用](reward.md)
- [得分使用](scoring.md)
- [具体模型示例](specific_models.md)

## 线下推理

在vLLM中,每个集成模型都支持一个或多个这些任务
的. get_supported_tasks 现在,我们要去做什么? model_executor 子,子,水泳. get_supported_tasks ] ,
启用相应的API.

### 互联网API与集成使用相匹配

| 汇集使用方式              | 专用API       | 对`LLM.encode` API的汇集任务 | 评分类型                | 评分函数         |
|-----------------------------|---------------------|-----------------------------------|----------------------------|--------------------------|
| 分类使用方式       | `LLM.classify(...)` | `classify`                        | `cross-encoder` (见注释) | 线性分类器        |
| 嵌入使用方式            | `LLM.embed(...)`    | `embed`                           | `bi-encoder`               | 方体相似性        |
| 标志分类的使用方式 | N/A                 | `token_classify`                  | N/A                        | N/A                      |
| 符号的使用方式      | `LLM.embed(...)`    | `token_embed`                     | `late-interaction`         | 后期互动 (MaxSim) |
| 奖励使用方式               | N/A                 | `classify` & `token_classify`     | N/A                        | N/A                      |
| 评分使用方式              | `LLM.score(...)`    | N/A                               | N/A                        | N/A                      |
| 插件的使用              | N/A                 | `plugin`                          | N/A                        | N/A                      |

记住!
    Only when a classification model outputs num_labels equal to 1 can it be used as a scoring model and have its scoring API enabled.

### `LLM.classify`

[分类][vllm.LLM.classify]方法为每个提示输出一个概率向量.
它主要用于[分类型](classify.md).
关于`LLM.classify`的更多信息,请参阅[本页](classify.md#offline-inference).

### `LLM.embed`

[embed][vllm.LLM.embed] 方法可以输出一个嵌入向量,每一个提示符的输出是`embed` 任务,或者一个代币向量矩阵的输出都是`token_embed`任务.符合条件的代币嵌入模型也通过这种方法支持[late chunking](token_embed.md#fixed-length-late-chunking)].
它主要用于 [嵌入型号](embed.md).
对于`LLM.embed`的更多信息,请参阅[序列嵌入](embed.md#offline-inference)和[代码嵌入](token_embed.md#offline-inference)指南.

### `LLM.score`

[score][vllm.LLM.score]方法输出了句子对之间的相似度分数.
它主要用于[得分模型](scoring.md).

### `LLM.encode`

[代码][vllm.LLM.encode]方法可用于vLLM的所有集成模型.

请使用更具体的方法之一或直接设置任务,使用`LLM.encode`,请参阅 [上表](#offline-apis-corresponding-to-pooling-usages).

### 举例

```python
from vllm import LLM

llm = LLM(model="intfloat/e5-small", runner="pooling")
(output,) = llm.encode("Hello, my name is", pooling_task="embed")

data = output.outputs.data
print(f"Data: {data!r}")
```

## 在线服务

我们的在线服务器提供与线下API相匹配的终端点:

- 与`LLM.embed`相应:
    - [为`embed`任务嵌入API](embed.md#cohere-embed-api) (`/v2/embed`)
    - [OpenAI兼容的嵌入式API](embed.md#openai-compatible-embeddings-api) (`/v1/embeddings`)
    - [对`token_embed`任务的代币嵌入API](token_embed.md#online-serving) (`/v1/embeddings`),作为vLLM扩展返回代币或零件向量
- 与`LLM.classify`相应:
    - [分类API](classify.md#online-serving)(`/classify`)
- 与`LLM.score`相应:
    - [评分API](scoring.md#score-api) (`/score`,`/v1/score`)
    - [共排API](scoring.md#cohere-rerank-api) (`/rerank`,`/v1/rerank`和`/v2/rerank`)
- 聚合API (`/pooling`) 与`LLM.encode`相似,适用于所有类型的聚合模型.

下面介绍了汇集API. 对于其他API,请参阅上述链接.

### 集成API

我们的聚合API (`/pooling`) 与`LLM.encode`相似,适用于所有类型的聚合模型.

输入格式与[Embeddings API](embed.md#openai-compatible-embeddings-api)]相同,但输出数据可以包含任意嵌入式列表,而不仅仅是1D浮动列表.

请使用一个更具体的API或在使用聚合API时直接设置任务,请参阅 [上表](#offline-apis-corresponding-to-pooling-usages).

代码示例:

- [在线示例](../../../examples/pooling/reward/token_reward_online.py)
- [线下示例](../../../examples/pooling/reward/token_reward_offline.py)

### 举例

```python
# start a supported embeddings model server with `vllm serve`, e.g.
# vllm serve intfloat/e5-small
import requests

host = "localhost"
port = "8000"
model_name = "intfloat/e5-small"

api_url = f"http://{host}:{port}/pooling"

prompts = [
    "Hello, my name is",
    "The president of the United States is",
    "The capital of France is",
    "The future of AI is",
]
prompt = {"model": model_name, "input": prompts, "task": "embed"}

response = requests.post(api_url, json=prompt)

for output in response.json()["data"]:
    data = output["data"]
    print(f"Data: {data!r} (size={len(data)})")
```

## 配置

在vLLM中,集成模型实现[VllmModelForPooling][vllm.model_executor.models.Vllm ModelForPoooling]界面.
这些模型使用[Pooler][vllm.model_executor.layers.pooler.Pooler]来提取输入的最后隐藏状态
在返回它们之前.

### 模型运行器

通过`--runner pooling`选项运行组合模式.

一个小提议
    There is no need to set this option in the vast majority of cases as vLLM can automatically
    detect the appropriate model runner via `--runner auto`.

### 模型转换

vLLM可以通过`--convert <type>`选项来适应各种集成任务的模型.

如果已设置`--runner pooling` (手动或自动),但模型不实现
[VllmModelForPooling][vllm.model_executor.models.Vllm ModelForPoooling]界面,
根据架构名称,vLLM将尝试自动转换模型
在下面表中显示.

| 建筑                                    | `--convert` | 支持的汇集任务      |
|-------------------------------------------------|-------------|------------------------------|
| `*ForTextEncoding`, `*EmbeddingModel`, `*Model` | `embed`     | `token_embed`, `embed`       |
| `*ForRewardModeling`, `*RewardModel`            | `embed`     | `token_embed`, `embed`       |
| `*For*Classification`, `*ClassificationModel`   | `classify`  | `token_classify`, `classify` |

一个小提议
    You can explicitly set `--convert <type>` to specify how to convert the model.

### 较小的配置

#### 预定义的模型

如果该模型所定义的[Pooler][vllm.model_executor.layers.pooler.Pooler]接受`pooler_config`,
您可以通过`--pooler-config`选项取消其某些属性.

#### 转换型号

如果该模型通过`--convert`转换 (参见以上),
每项任务分配的聚合器默认具有以下属性:

| 任务       | 集团类型 | 规范化 | 软max |
| ---------- | ------------ | ------------- | ------- |
| `embed`    | `LAST`       | ✅︎            | ❌      |
| `classify` | `LAST`       | ❌            | ✅︎      |

#### 决议优先级

结合方法和`use_activation`按字段得到解决.
在 `--pooler-config` 中设置的字段优先于句子变换器
转型数据,反过来优先于模型架构或任务
不设置的字段独立连续连接.

现在的`PoolerConfig`没有`normalize`或`activation`场.
`use_activation` 控制任务是否构建正常化或
使用分类激活.

| 领域 | 来源优先级 | 如何更改 |
| ----- | ----------------- | --------------- |
| 聚合方法 (`pooling_type`) | `--pooler-config` > 紧型 `pooling_mode` 或是传统的布尔式 `pooling_mode_*` 语句变换器所引用的汇集模块中的字段  `modules.json` > 建筑默认 ( `LAST` 对于序列集成和 `ALL` 对于代币汇集,除非建筑局局面而言) | 设置`{"pooling_type": "CLS"}`,或明确设置`seq_pooling_type` / `tok_pooling_type`. |
| 嵌入正常化 (`use_activation`) | `--pooler-config` > 语句转换器模块 (当存在正常化模块时,`true`,否则`false`) > 聚合任务默认 (`true`),当没有发现语句转变器聚合模块时 | 设置`{"use_activation": false}`返回非正常嵌入式. |
| 分类激活函数 | Hugging Face `problem_type` > 语句变压器激活元数据 > 标签数量中选择的sigmoid或softmax | 通过`--pooler-config`无法选择函数;设置`{"use_activation": false}`返回记录. |

两者均由句子变换器5.4+编写的紧`pooling_mode`值
支持传统的布尔式`pooling_mode_*`字段.

转换型号和使用标准DispatchPooler的预定义型号
适配器,`embed`和`token_embed`构建L2正常化头,而
`classify` 其他 `token_classify` 构建所选的分类激活.
在两种情况下,`use_activation`控制是否应用该头.
定制的游泳器可以实现不同的行为.

为了检查未加载模型权重的解决场地:

```python
from vllm.config import ModelConfig, PoolerConfig
from vllm.model_executor.layers.pooler.activations import get_act_fn


def inspect(requested: PoolerConfig) -> None:
    model_config = ModelConfig(
        "intfloat/e5-small",
        runner="pooling",
        pooler_config=requested,
    )
    resolved = model_config.pooler_config
    assert resolved is not None
    print(
        {
            "seq_pooling_type": resolved.seq_pooling_type,
            "tok_pooling_type": resolved.tok_pooling_type,
            "use_activation": resolved.use_activation,
            "sequence_classification_activation": type(
                get_act_fn(model_config.hf_config)
            ).__name__,
        }
    )


inspect(PoolerConfig())
inspect(PoolerConfig(pooling_type="CLS", use_activation=False))
```

对于`intfloat/e5-small`,第一个结果包含`MEAN` ,`ALL`和`True`.
第二个包含`CLS`,`ALL`和`False`.
标准序列分类适配器的激活.

## 删除的功能

### 编码任务

我们将`encode`任务分为两个更具体的代币任务:`token_embed`和`token_classify`:

- `token_embed`与 `embed`相同,使用正常化作为激活.
- `token_classify`与 `classify`相同,默认使用 softmax作为激活.

聚合模型现在支持代币智能的任务.

- 提取隐藏状态更喜欢使用`token_embed`任务.
- 命名实体识别 (NER) 和奖励模型更喜欢使用`token_classify`任务.

### 评分任务

在v0.21中删除了`score`任务,使用`classify`代替.只有当分类模型输出num_labels时
可以作为一个分数模型使用,并启用分数 API.

### 集成多任务支持

在v0.21中已经删除了聚合多任务支持.当默认聚合任务不是你想要的时,
您需要通过`PoolerConfig(task=<task>)`离线或`--pooler-config.task <task>`在线手动指定.
