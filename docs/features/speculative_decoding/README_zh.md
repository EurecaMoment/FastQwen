[English](README.md)

# 投机式解码

本文说明如何使用[Speculative Decoding](https://arxiv.org/pdf/2302.01318)与vLLM来减少中低QPS (每秒查询) 中间代币间延迟,

为了培训您自己的模特草案, vllm-project/speculators  ](speculators.md) 接的培训和与 vLLM 现在,我们要去.

## vLLM 投机方法

vLLM支持各种投机解码方法.EAGLE,MTP和草案模型等基于模型的方法提供了最佳延迟降低,而n-gram和后音解码等更简单的方法在峰值流量期间提供了温和的速度,而不会增加工作负载.

- [EAGLE](eagle.md)
- 鱼 ](lilicorr.md)
- [多代币预测 (MTP) ](mtp.md)
- [草案模型](draft_model.md)
- [N-Gram](n_gram.md)
- [后置解码](suffix.md)
- [隐藏国家提取](extract_hidden_states.md)
- [定制投机商 (实验性) ](#custom-speculators-experimental)
- [动态投机解码](dynamic_speculative_decoding.md)
- [适应性验证](adaptive_verification.md)
- [飞行验证 (失败) ](fly.md)
- [每次请求接受指标](acceptance_metrics.md)

## 一眼就选择了方法

使用此质量表作为选择方法的起点.
取决于您的模型家庭,交通模式,硬件和样本设置.

| 方法 | 低QPS (聚焦延迟) | 高QPS (产量集中) | 备忘录 |
| --- | --- | --- | --- |
|  | 高利 | 平均到高利 | 强大的一般用途模型方法. |
| 产品 | 高利 | 平均到高利 | 如果目标模型具有本地MTP支持,则最好. |
| 草案模型 | 高利 | 平均收益 | 需要一个单独的草案模型. |
| 子 | 低到中等的收益 | 平均收益 | 轻量,容易启动. |
| 后音解码 | 低到中等的收益 | 平均收益 | 没有额外的草案模型; 与以前的反应相匹配. |
| 动态投机解码 | 高利 | 高于基本SD方法 | 适用于RL或有波动QPS的工作负载 |
| 适应性验证 | 高利 | 高于基本SD方法 | 根据编稿人信任的要求进行尺寸验证;目前仅为DSpark. |

在您的环境中进行可复制的测量,使用
[`examples/features/speculative_decoding/spec_decode_offline.py`](../../../examples/features/speculative_decoding/spec_decode_offline.py)
或 [基准指标CLI指南](../../benchmarking/cli.md).

## 定制投机器 (实验性)

您可以将自己的投机器插入,通过将其注册为投机方法
在一个 [vLLM插件](../../design/plugin_system.md),然后使用它与
`"method": "<name>"`.

一个定制投机器由:

- 投机者本身:
  `vllm.v1.worker.gpu.spec_decode.speculator.BaseSpeculator` 典型的
  `DraftModelSpeculator` (对于一个运行自己的投机模型的投机者,
  然后,模型运行器将输入并分配KV缓存草案,或
  对于`TargetDependentARSpeculator` (从目标中起草的EAGLE/MTP-style)
  它是用`(vllm_config, device)`构建的.
- 它的配置:一个子类
  `vllm.v1.worker.gpu.spec_decode.speculator_config.SpeculatorConfig` 根据
  投机者类的名称,并描述其行为方式 (KV视角插槽,
  它是否需要目标的隐藏状态,
  在所有vLLM过程中使用,包括那些从来没有构建的
  所以它的模块不应该进口投机器.
  投机者的配置 (例如:
  `Eagle3SpeculatorConfig` ),也决定其模型草案的
  由`model`构成.

```python
# my_package/config.py
from vllm.v1.worker.gpu.spec_decode.eagle.config import Eagle3SpeculatorConfig


class MySpeculatorConfig(Eagle3SpeculatorConfig):
    speculator_class = "my_package.speculator.MySpeculator"
    # Accept options in `speculator_options` (validated in `apply_options`).
    supported_options = frozenset({"speculator_options"})

    @classmethod
    def apply_options(cls, spec):
        options = spec.speculator_options or {}
        if unknown := options.keys() - {"my_option"}:
            raise ValueError(f"Unknown speculator_options: {sorted(unknown)}")


# my_package/__init__.py, registered as a `vllm.general_plugins` entry point
def register():
    from vllm.v1.worker.gpu.spec_decode.speculator_config import (
        register_speculative_method,
    )

    register_speculative_method("my_spec", "my_package.config.MySpeculatorConfig")
```

```bash
vllm serve <target-model> \
  --speculative-config '{
    "method": "my_spec",
    "model": "<draft-model>",
    "num_speculative_tokens": 3,
    "speculator_options": {"my_option": 1}
  }'
```

投机者从
`vllm_config.speculative_config.speculator_options` 一旦设置了,
"`speculative_config.custom_method`"是注册名称 (`"my_spec"`),
`speculative_config.method`是内置的方法,它的配置基于
(`"eagle3"`),所以vLLM对待它像内置的投机器.

## `--speculative-config` 方案

使用`--speculative-config`以通过投机解码设置作为JSON
在CLI上的对象:

```bash
vllm serve <target-model> \
  --speculative-config '{
    "method": "draft_model",
    "model": "<draft-model>",
    "num_speculative_tokens": 5
  }'
```

通过`LLM(... speculative_config={...})`接受Python相同的密钥.
下面的表列突出了本JSON中接受的常见用户面向键
它们不是一个完整的方案参考.
更多详情见生成的 [引擎参数参考](../../configuration/engine_args.md)
和 [vllm.config.SpeculativeConfig][的API文件.

### 常见钥匙

这些密钥通常在投机式解码设置中使用,
只适用于基于模型的方法,如`draft_model`,`mtp`和`eagle3`;
`dflash`.

| 关键 | 类型 | 默认 | 允许的值/含义 |
| --- | --- | --- | --- |
| `method` | `string` | `None` | 投机方法. 共同值包括 `draft_model` 现在 `ngram` 现在 `suffix` 现在 `mtp` 现在 `eagle3` 其他 `dflash` 如果没有, vLLM 根据可能的情况,将该方法从所提供的配置中推移. |
| `model` | `string` | `None` | 草案模型,EAGLE头或辅助模型标识符.对于`ngram`,`ngram_gpu` ,`suffix`和`mtp`来说,这通常可以被省略. |
| `num_speculative_tokens` | `integer > 0` | `None` | 每一步提出的投机代币数量. 不需要从模型元数据推断的方法. |
| `draft_tensor_parallel_size` | `integer >= 1` | `None` | 电压平行尺寸为草案模型. |
| `draft_decode_context_parallel_size` | `integer >= 1` | `None` | 对草案模型的文本平行尺寸解码:`1`或目标的`decode_context_parallel_size`. 除了`dflash`/`dspark`草案外,目标的默认,除非它们是完全关注的MLA,否则默认为`1` |
| `max_model_len` | `integer >= 1` | `None` | 预测模型的最大背景长度. 预测限制低于目标值,也可能降低发动机的`max_model_len`. |
| `parallel_drafting` | `boolean` | `null` | 低,没有效果. `dflash` 其他 `dspark` 总是平行地起草,没有其他方法支持它. |
| `rejection_sample_method` | `string` | `standard` | 检测仪:`standard`,`synthetic`和`block`或损失性`fly`验证器. |
| `draft_sample_method` | `string` | `greedy` | 随机请求中,`greedy`仅使用目标接受;`probabilistic`保留了完全的概率比率接受的草案分布. |
| `synthetic_acceptance_rates` | `list[float]` | `None` | 对于`synthetic`拒绝样本的每位位无条件接受率. 在`[0, 1]`中的每个条目;长度必须等于`num_speculative_tokens`;必须不增加. |
| `synthetic_acceptance_length` | `float` | `None` | 在`[1, num_speculative_tokens + 1]`中,`synthetic`的目标平均接受长度.与`synthetic_acceptance_rates`相互排斥. |
| `fly_window_size` | `integer >= 1` | `min(6, num_speculative_tokens - 1)` | FLy 需要至少两个投机代币,窗口必须比`num_speculative_tokens`小.使用`synthetic`,运行FLy的进化计算,而不推迟拒绝 (见[FLy](fly.md#measuring-fly-cost-with-synthetic-acceptance)]. |
| `fly_entropy_threshold` | `float >= 0` | `0.3` | 在`[0, 1]`中,最低正常化顶-k,是FLy推迟本土拒绝所需的. |
| `fly_entropy_top_k` | `integer >= 1` | `3` | 对于FLy的进化门来说,最大的处理目标分数重新正常化, |

记住!
    Gemma 4 assistant checkpoints are handled as Gemma 4 MTP speculators, not
    as generic draft models. Use `"method": "mtp"` with the assistant
    checkpoint in `model`, as shown in the [MTP guide](mtp.md#gemma-4-assistant-models).

    If startup logs show `SpeculativeConfig(method='draft_model', ...)` for a
    Gemma 4 assistant checkpoint, the installed vLLM version does not include
    Gemma 4 MTP support for that path. Upgrade to a version that includes
    Gemma 4 MTP support instead of forcing the assistant checkpoint through
    generic draft-model speculative decoding.

### 具体方法的钥匙

#### 子

| 关键 | 类型 | 默认 | 含义 |
| --- | --- | --- | --- |
| `prompt_lookup_max` | `integer >= 1` | 如果遗漏了两个搜索界限,则`5`;如果遗漏了,则否则会反映`prompt_lookup_min` | 最长的窗口尺寸为 n 克. |
| `prompt_lookup_min` | `integer >= 1` | 如果遗漏了两个搜索界限,则`5`;如果遗漏了,则否则会反映`prompt_lookup_max` | 最低的 n 克的窗户大小. |

例如:

```bash
vllm serve <target-model> \
  --speculative-config '{
    "method": "ngram",
    "num_speculative_tokens": 4,
    "prompt_lookup_min": 2,
    "prompt_lookup_max": 5
  }'
```

#### 后音解码

| 关键 | 类型 | 默认 | 含义 |
| --- | --- | --- | --- |
| `suffix_decoding_max_tree_depth` | `integer` | `24` | 最长的后尾匹配长度. |
| `suffix_decoding_max_cached_requests` | `integer` | `10000` | 设置`0`,以禁用已完成响应的交叉请求. |
| `suffix_decoding_corpus_tokens` | `integer` | `1048576` | 设置`0`仅在每个请求中匹配. |
| `suffix_decoding_max_spec_factor` | `float` | `1.0` | 没有效果. |
| `suffix_decoding_min_token_prob` | `float` | `0.1` | 没有效果. |

例如:

```bash
vllm serve <target-model> \
  --speculative-config '{
    "method": "suffix",
    "num_speculative_tokens": 8,
    "suffix_decoding_max_tree_depth": 24,
    "suffix_decoding_corpus_tokens": 1048576
  }'
```

### 备忘录

- `--speculative-config` 在YAML配置中,
  文件,使用嵌入式地图,而不是逃脱的JSON字符串.
- 在`speculative_config`中,`tensor_parallel_size`不是有效的密钥. 使用
  而是`draft_tensor_parallel_size`.
- 诸如`temperature`和`top_p`等密钥是采样参数,而不是
  `--speculative-config` 其他地方
- 内部场,如`target_model_config`,`draft_model_config`
  `target_parallel_config` 现在 `draft_parallel_config` 其他 `draft_load_config`
  已被vLLM填充,并非被用户设置.

## 投机式解码与流程平行性

采用流程平行 (`pipeline_parallel_size > 1`),草案模型在最后一个流程阶段运行为整个模型,就像`pipeline_parallel_size=1`一样. 定制`VLLM_PP_LAYER_PARTITION`仅适用于目标模型.

## 投机解码的无损保证

在vLLM中,投机解码旨在提高推断效率,同时保持准确性.
投机解码,将保证分为三个关键领域:

1. **理论无损性**
   理论上,在硬件数学的精度限制下,可无损.
   产量分布的微小变化,如讨论
   在 [加快大型语言模型解码使用投机样本测试](https://arxiv.org/pdf/2302.01318)

    !!! warning
        These guarantees apply to the standard rejection sampler. FLy
        deliberately relaxes verification and is not distribution preserving.

2. **算法性无损性**
   算法验证了vLLM的投机解码的实现是无损的.主要验证测试包括:

    > - **Rejection Sampler Convergence**: Ensures that samples from vLLM’s rejection sampler align with the target
    >   distribution. [View Test Code](https://github.com/vllm-project/vllm/blob/47b65a550866c7ffbd076ecb74106714838ce7da/tests/samplers/test_rejection_sampler.py#L252)
    > - **Greedy Sampling Equality**: Confirms that greedy sampling with speculative decoding matches greedy sampling
    >   without it. This verifies that vLLM's speculative decoding framework, when integrated with the vLLM forward pass and the vLLM rejection sampler,
    >   provides a lossless guarantee. Almost all of the tests in [tests/spec_decode/e2e](../../../tests/v1/spec_decode)
    >   verify this property using [this assertion implementation](https://github.com/vllm-project/vllm/blob/b67ae00cdbbe1a58ffc8ff170f0c8d79044a684a/tests/spec_decode/e2e/conftest.py#L291)

3. **vLLM 测试稳定性**
   目前,vLLM不保证稳定的代币日志概率 (logprobs).
   查看更多详情,查看常见问题部分
   标题*在 [FAQs](../../usage/faq.md)]中,一个提示的输出可以在vLLM中的运行中变化吗?

虽然vLLM努力确保投机解码的无损性,但在投机解代码的同时,
可能是由于以下因素:

- **浮点精度**:硬件数值精度差异可能导致输出分布的微小差异.
- **批量大小和数量稳定性**:批量大量的变化可能导致记录测试和输出概率的变化,可能是
  由于在批次运算中不确定性行为或数量不稳定性.

对于减缓策略,请参阅常见问题* 提示输出在各行业中能否变化? vLLM *在 [常见问题] ](../../usage/faq.md) 现在,我们要去.

## 已知特征不兼容性

1. 从`vllm<=0.15.0`开始,流程平行性不能与投机解码相结合
2. 在`vllm<=0.10.0`中不支持使用草案模型进行投机解码

## 对于vLLM贡献者的资源

- [vLLM办公时间#40] 投机者介绍](https://www.youtube.com/watch?v=2ISAr_JVGLs)
- [在vLLM](https://www.youtube.com/watch?v=9wNAgpX6z_4)中进行投机解码的黑客指南
- [vLLM中Lookahead规划是什么?](https://docs.google.com/document/d/1Z9TvqzzBPnh5WHcRwjvK2UEeFeq5zMZb5mFE8jR0HCs/edit#heading=h.1fjfb0donq5a)
- [关于批发扩张](https://docs.google.com/document/d/1T-JaS2T1NRfdP51qzqpyakoCXxSXTtORppiwaj5asxA/edit#heading=h.kk7dq05lc6q8)的信息
- [动态投机解码](https://github.com/vllm-project/vllm/issues/4565)
