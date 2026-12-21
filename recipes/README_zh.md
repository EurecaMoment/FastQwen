[English](README.md)

# 采用vLLM模型的食谱

该目录包含了vLLM提供的模型的部署配方,
在`models/<hf_org>/<hf_repo>.yaml`上每种模型的YAML.
由于 Hugging Face 标识,所以 `models/Qwen/Qwen3.8-27B.yaml` 在
[recipes.vllm.ai/Qwen/Qwen3.8-27B](https://recipes.vllm.ai/Qwen/Qwen3.8-27B).

网站,命令构建器和JSON API由
现在, vllm-project/recipes  ](https://github.com/vllm-project/recipes) 这就是
存储库拥有该方案和共享的词汇库 (硬件配置文件,
提供战略,KV脱载部署) 和将本目录
在vllm-project/vllm-omni中使用Omni (图像,视频,音频) 配方,
升级NPU内容在vllm-project/vllm-ascend中作为合并到
在网站建成时,不要添加上升硬件.
在vllm-ascend中对`recipes/overlays/`的变化.

## 编辑一个食谱

开始一个新的食谱
[`templates/recipe.yaml`](https://github.com/vllm-project/recipes/blob/main/templates/recipe.yaml).
字段定义在
[SCHEMA.md](https://github.com/vllm-project/recipes/blob/main/SCHEMA.md)和
与[`recipe.schema.json`](https://recipes.vllm.ai/recipe.schema.json)]进行检查
在每一个构建中,一个未知或错误拼写的键是错误.
在YAML意识的编辑器中,开始文件
`# yaml-language-server: $schema=https://recipes.vllm.ai/recipe.schema.json`.

不要为CUDA或ROCm硬件设置`--gpu-memory-utilization`,即使一个
在此情况下,vLLM将KV缓存从内存中放大
在加热后测量,默认设置为1.0,因此只有较低的值
将KV缓存缩小. 设置它只为vLLM没有空间.
测量,如其他进程在统一内存上共享GPU或CPU
像DGX Spark这样的设备;见
[GPU内存使用](https://docs.vllm.ai/en/latest/configuration/optimization/#gpu-memory-utilization).
其他硬件 (TPU,XPU,CPU) 的值仍然是KV缓存的尺寸.

按照食谱库的指示
[附加食谱技能](https://github.com/vllm-project/recipes/blob/main/.agents/skills/add-recipe/SKILL.md)
为了验证一个变化,
存储库的`Recipes` PR检查是,从一个检查
`vllm-project/recipes`:

```bash
node scripts/validate-source.mjs --source vllm --dir ~/vllm/recipes
```

为了预览您的网站变更,添加一个被忽视的`sources.local.yaml`
在`overrides: { vllm: ~/vllm/recipes }`的现金结算中运行`pnpm dev`.
这一次就能有效 vllm-project/recipes 读取本目录为其 `vllm`
来源 (vllm-project/recipes#1095).

一个将该目录更改的拉动请求得到了`recipe`标签和
评论链接自己的预览部署,重建几分钟后每个
推进.
