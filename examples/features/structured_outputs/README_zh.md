[English](README.md)

# 结构化输出

该脚本展示了vLLM的OpenAI兼容服务器的各种结构化输出功能.
它可以运行单个限制类型或全部.
它支持流媒体响应和同时非流媒体请求.

要使用这个例子,你必须使用你选择的任何模型启动一个vLLM服务器.

```bash
vllm serve Qwen/Qwen2.5-3B-Instruct
```

为了提供一个推理模型,你可以使用以下命令:

```bash
vllm serve deepseek-ai/DeepSeek-R1-Distill-Qwen-7B \
    --reasoning-parser deepseek_r1
```

如果您想使用`uv`独立运行这个脚本,您可以使用以下方法:

```bash
uvx --from git+https://github.com/vllm-project/vllm#subdirectory=examples/features/structured_outputs \
    structured-outputs
```

查看[特征 doc](https://docs.vllm.ai/en/latest/features/structured_outputs.html)]更多信息.

一个小提议
    If vLLM is running remotely, then set `OPENAI_BASE_URL=<remote_url>` before running the script.

## 使用

运行所有限制,不播放:

```bash
uv run structured_outputs_offline.py
```

运行所有限制,流媒体:

```bash
uv run structured_outputs_offline.py --stream
```

运行某些限制,例如`structural_tag`和`regex`,播放:

```bash
uv run structured_outputs_offline.py \
    --constraint structural_tag regex \
    --stream
```

运行所有限制,使用推理模型和流媒体:

```bash
uv run structured_outputs_offline.py --reasoning --stream
```
