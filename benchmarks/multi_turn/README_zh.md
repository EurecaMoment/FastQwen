[English](README.md)

# 用多轮对话的基准KV缓存卸载

对于`benchmark_serving_multi_turn.py`的要求 (pip) 可以在`requirements.txt`中找到

首先开始服务你的模型

```bash
export MODEL_PATH=/models/meta-llama/Meta-Llama-3.1-8B-Instruct/

vllm serve $MODEL_PATH --served-model-name Llama
```

变量`MODEL_PATH`应该是模型文件的路径 (例如从 huggingface下载).

## 合成多轮对话

下载下面的文本文件 (用于生成合成对话)

```bash
wget https://www.gutenberg.org/ebooks/1184.txt.utf-8
mv 1184.txt.utf-8 pg1184.txt
```

文件名`pg1184.txt`在`generate_multi_turn.json`中使用 (见`"text_files"`).

但是,如果您更喜欢,您可以使用其他文本文件 (不需要使用此特定文件).

然后运行基准测试脚本

```bash
export MODEL_PATH=/models/meta-llama/Meta-Llama-3.1-8B-Instruct/

python benchmark_serving_multi_turn.py --model $MODEL_PATH --served-model-name Llama \
--input-file generate_multi_turn.json --num-clients 2 --max-active-conversations 6
```

您可以编辑文件`generate_multi_turn.json`以更改对话参数 (轮数等).

如果成功,您将看到以下输出

```bash
----------------------------------------------------------------------------------------------------
Statistics summary:
runtime_sec = 215.810
requests_per_sec = 0.769
----------------------------------------------------------------------------------------------------
                   count     mean     std      min      25%      50%      75%      90%      99%      max
ttft_ms            166.0    78.22   67.63    45.91    59.94    62.26    64.43    69.66   353.18   567.54
tpot_ms            166.0    25.37    0.57    24.40    25.07    25.31    25.50    25.84    27.50    28.05
latency_ms         166.0  2591.07  326.90  1998.53  2341.62  2573.01  2860.10  3003.50  3268.46  3862.94
input_num_turns    166.0     7.43    4.57     1.00     3.00     7.00    11.00    13.00    17.00    17.00
input_num_tokens   166.0  2006.20  893.56   522.00  1247.75  2019.00  2718.00  3233.00  3736.45  3899.00
output_num_tokens  166.0   100.01   11.80    80.00    91.00    99.00   109.75   116.00   120.00   120.00
output_num_chunks  166.0    99.01   11.80    79.00    90.00    98.00   108.75   115.00   119.00   119.00
----------------------------------------------------------------------------------------------------
```

如果您使用`--warmup-step`,总结还将包含`warmup_runtime_sec`
其他 `total_runtime_incl_warmup_sec` (而 `runtime_sec` 继续反映
只有基准运行时间,因此报告的吞吐量保持可比性.

### 合成对话生成的JSON配置文件

用输入标志`--input-file`来确定基准值的输入对话.<br/>
当输入是包含该字段的JSON文件时  `"filetype": "generate_conversations"` 工具将产生合成多轮 (问题和答案) 对话.

文件`generate_multi_turn.json`是一个示例文件.

文件必须包含`prompt_input`和`prompt_output`节.

在`prompt_input`部分中,必须包含`num_turns`,`prefix_num_tokens`和`num_tokens`:

* `num_turns` - 会话中总转折数 (用户和助理).<br/>
最终值将总是圆到一个偶数,因此每个用户回来都会得到一个答案.
* `prefix_num_tokens` - 仅在谈话中的**第一个用户转**开始时添加的代币 (每个谈话都是唯一的).
* `num_tokens` - 每个**用户**消息的全部代币长度 (一次转).

在`prompt_output`部分中必须包含`num_tokens`:

* `num_tokens` - 每个**助理**消息的全部代币长度 (一次转).

### 合成对话生成的随机分布

在创建输入JSON文件时 (如`generate_multi_turn.json`),<br/>
每个数字字段 (如`num_turns`或`num_tokens`) 都需要分布.<br/>
分布决定了如何随机样本对该领域的值.

下面列出了可用的分布.

** 注:**可使用可选的`max`字段 (用于lognormal,zipf和poisson) 来将样本值限制在上限.</br>
可用于确保每个请求中的代币总数不超过`--max-model-len`.

#### 常数

```json
{
    "distribution": "constant",
    "value": 500
}
```

* `value` - 固定整数值 (总是返回相同的数字).

#### 制服

```json
{
    "distribution": "uniform",
    "min": 12,
    "max": 18
}
```

* `min` - 最低值 (含).
* `max` -最大值 (含),应等于min或大于min.

#### 常态

```json
{
    "distribution": "lognormal",
    "average": 1000,
    "max": 5000
}
```

您可以以两种方式参数定制 lognormal分布:

使用平均和可选的中位数比:

* `average` - 分布的目标平均值.
* `median_ratio` - 中位数与平均值的比例;控制偏性.必须在 (0, 1) 范围内.

使用基本正常分布的参数:

* `mean` - 基本正常分布的平均值.
* `sigma` -基本正常分布的标准偏差.

#### 子

```json
{
    "distribution": "zipf",
    "alpha": 1.2,
    "max": 100
}
```

* `alpha` - 偏差参数 (> 1).较大的值产生更强的偏差,转向较小的整数.

#### 鱼类

```json
{
    "distribution": "poisson",
    "alpha": 10,
    "max": 50
}
```

* `alpha` -预期值 (λ).

## 分享GPT对话

要运行ShareGPT数据,下载下面的ShareGTP数据集:
`https://huggingface.co/datasets/philschmid/sharegpt-raw/blob/main/sharegpt_20230401_clean_lang_split.json`

使用`convert_sharegpt_to_openai.py`脚本将数据集转换为支持`benchmark_serving_multi_turn.py`的格式

```bash
python convert_sharegpt_to_openai.py sharegpt_20230401_clean_lang_split.json sharegpt_conv_128.json --seed=99 --max-items=128
```

脚本将将ShareGPT数据集转换为具有标准user/assistant角色的数据集.

标志 `--max-items=128`用于从原始数据集中采样128次对话 (根据需要更改).

使用输出JSON文件`sharegpt_conv_128.json`作为`--input-file`的`benchmark_serving_multi_turn.py`.
