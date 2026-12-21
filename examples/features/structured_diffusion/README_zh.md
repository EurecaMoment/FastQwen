[English](README.md)

# 在 DiffusionGemma上有结构性阅读

一个单独的扩散模型指的是每次前进传输的整个帆布.
答案的固定文本被种植在布上,只有答案插槽
一个指标步骤给出每个插槽的分布.
`extra_args` 字段 ( `vllm_xargs` 在 OpenAI 服务器) 暴露:

| 字段 | 类型 | 的意思 |
| --- | --- | --- |
| `diffusion_seed_canvas` | `list[int]` 完全是 `canvas_length` 个人身份证 | 在预填后取代随机的初始布 |
| `diffusion_pinned` | 布位置的`list[int]` | 在每个指标步骤上保持其种子值,因此在一个步骤之后的读取保持其模板 |
| `diffusion_max_steps` | `int` | 在布发射之前,说明步骤 |
| `diffusion_read_only` | `bool` | 随着顶的达到,发射 argmax 帆布,结束请求,并在每一个位置返回温度-1 记录检查 |
| `diffusion_constrained` | `bool` | 运行除嵌入,样本和自我调节仅在请求的`logprob_token_ids`上. 记录测试在该集合上正常化. 一步只使用此操作,当每个阅读中都有相同的集合 |

`structured_server.py` 将一个问题方案转化为这些字段,
每次阅读时,`diffusion_constrained`都启动 (`--no-constrained`关闭它).
`/v1/chat/completions` 系统信息是模式,用户信息
是状态JSON,答案内容为每一个问题一个分布
在一些噪音图中出现了标准错误.

```bash
vllm serve google/diffusiongemma-26B-A4B-it \
    --diffusion-config '{"canvas_length": 64}' --enable-prefix-caching
python examples/features/structured_diffusion/structured_server.py \
    --upstream http://127.0.0.1:8000 --tokenizer google/diffusiongemma-26B-A4B-it --canvas 64
curl -s localhost:8011/v1/chat/completions -H 'content-type: application/json' -d '{
  "messages": [
    {"role": "system", "content": "{\"questions\": [{\"id\": \"urgent\", \"type\": \"noul\", \"instructions\": \"Does the customer need a reply within the hour?\"}]}"},
    {"role": "user", "content": "{\"ticket\": \"Everything is down and we have a demo at noon.\"}"}
  ]}'
```

关注后端是像Gemma 4:FlashAttention 4在每个
如果可用,则Triton.
批量混合因果预填料与双向排除),以及
`--attention-backend FLASHINFER`被拒绝.

按要求的布宽度可能比供应的布更小,
同步或异步调度. 删除使用 `diffusion_canvas_length`
服务的布宽度.

问题类型:`noul` (yes/no),`choice`与`options`,`score`
命令 `levels` . 每个标签必须在答案模板中是一个单个代币,
在请求使用该方案时,服务器会与代币器检查.

`POST /v1/systemone`实现了Jev决策API.
`state` 现在 `questions` (一个身份地图 `type` 现在 `instructions` 其他 `criteria` )
其他 `model` 答案以API的形状回来: `noul` 概率
一个`choice`与`probabilities`和`confidence`,或者一个`score`
标记为0 `legend` 上面的方案选项与
扩展.

一个问题可能会声明`depends_on` (在后期阅读
答案在其提示中),`ask_if` (只有当一个命名的问题的答案
在列表中列出的列表中,否则是无效的) 和`alone` (自读).

图像附加为`multipart/form-data`,JSON在一个名为
`request` 像图像,或是文件的一部分 `images` 数据阵列
联系方式.

```bash
curl -s localhost:8011/v1/systemone -H 'content-type: application/json' -d '{
  "model": "jev-latest",
  "state": {"ticket": "Everything is down and we have a demo at noon."},
  "questions": {"urgent": {"type": "noul", "instructions": "Does the customer need a reply within the hour?"}}}'
```

模式中的`"think": N`允许模型在该模式中写到N代币
在阅读之前,思想是一个普通的世代,
聊天模板的思考标记上,然后读取
答案的空隙条件在它上.噪音吸引
对于一个决定,我们都在分享一个想法. `diagnostics.thought` 返回文本,其
在代币中长度,模型是否关闭了频道本身,以及
世代时间.
