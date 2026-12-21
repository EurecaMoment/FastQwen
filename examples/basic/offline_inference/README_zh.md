[English](README.md)

# 线下推理

`LLM`类提供了首要的Python接口来进行离线推理,该接口是与模型互动的,而不使用单独的模型推理服务器.

## 使用

在本例子中的第一个脚本中显示了vLLM最基本的使用.如果你对Python和vLLM新鲜,你应该从这里开始.

```bash
python examples/basic/offline_inference/basic.py
```

其余的脚本包括[参数解析器](https://docs.python.org/3/library/argparse.html)],你可以使用它来传递与[`LLM`](https://docs.vllm.ai/en/latest/api/offline_inference/llm.html)]兼容的任何参数.尝试使用`--help`运行脚本,以列出所有可用的参数.

```bash
python examples/basic/offline_inference/classify.py
```

```bash
python examples/basic/offline_inference/embed.py
```

```bash
python examples/basic/offline_inference/score.py
```

聊天和生成脚本也接受[采样参数](https://docs.vllm.ai/en/latest/api/inference_params.html#sampling-parameters):`max_tokens`,`temperature` ,`top_p`和`top_k`.

```bash
python examples/basic/offline_inference/chat.py
```

```bash
python examples/basic/offline_inference/generate.py
```

## 特性

在支持传递参数的脚本中,你可以尝试以下功能.

### 默认生成配置

`--generation-config` 参数指定生成配置将从何处加载,当调用 `LLM.get_default_sampling_params()`. 如果设置为 auto,生成配置将由模型路径加载.如果设置为文件路径,生成配置会从指定文件路线加载. 如果没有提供,则将使用vLLM默认.

> 如果生成配置中指定max_new_tokens,则它为所有请求设置了输出代币数量的服务器范围内的限制.

试试下一个论点:

```bash
--generation-config auto
```

### 量化

#### 其他类型

vLLM支持使用GGUF量化模型.

通过使用`repo_id:quant_type`格式直接从HuggingFace上载:

```bash
--model unsloth/Qwen3-0.6B-GGUF:Q4_K_M --tokenizer Qwen/Qwen3-0.6B
```

### 处理器的卸载

其他 `--cpu-offload-gb` 参数可以视为增加GPU内存尺寸的虚拟方法.例如,如果你有一个24GB的GPU并设置到10,实际上你可以把它视为34GB的G GPU.然后你可以加载一个BF16重量的13B模型,这需要至少26GB的GPP内存.请注意,这需要快速的CPU-GPU互连,因为模型的一部分从CPU内存到GPU内在每个模型前进传递中都会在飞行中加载.

试试下以下理由:

```bash
--model meta-llama/Llama-2-13b-chat-hf --cpu-offload-gb 10
```
