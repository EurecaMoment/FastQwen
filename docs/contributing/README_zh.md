[English](README.md)

# 贡献vLLM

感谢您对vLLM的贡献!我们的社区向所有人开放,欢迎所有类型的贡献,无论是小还是大.

- 识别并报告任何问题或错误.
- 要求或添加新模型的支持.
- 建议或实施新的功能.
- 改进文档或提供指南.

我们也相信社区支持的力量;因此,回答问题,提供公关评论和帮助他人也是高度重视和有益的贡献.

最后,支持我们最有影响力的方法之一是提高对vLLM的认识. 在博客文章中谈论它,并突出它如何推动您的令人难以置信的项目. 如果您使用vLLM,则在社交媒体上表达您的支持,或者简单地通过主演我们的存储库来表达您对此的赞赏!

## 工作委员会

您不确定要从哪里开始?

- [好第一期](https://github.com/vllm-project/vllm/issues?q=is%3Aissue%20state%3Aopen%20label%3A%22good%20first%20issue%22)
    - [选择的登录任务](https://github.com/orgs/vllm-project/projects/6)
- [新型号要求](https://github.com/vllm-project/vllm/issues?q=is%3Aissue%20state%3Aopen%20label%3A%22new-model%22)
    - [具有多模式能力的车型](https://github.com/orgs/vllm-project/projects/10)

## 许可证

查看 [许可证] ](../../LICENSE) 现在,我们要去.

## 发展

贡献vLLM的第一步是克隆GitHub存储库:

```bash
git clone https://github.com/vllm-project/vllm.git
cd vllm
```

然后,配置Python虚拟环境.

--8<-- "docs/getting_started/installation/python_env_setup.inc.md"

如果您只是开发vLLM的Python代码,请安装vLLM使用:

```bash
VLLM_USE_PRECOMPILED=1 uv pip install -e .
vllm download-kernels
```

只有Rust前端的二进制:

```bash
./tools/build_rust.sh          # release build
./tools/build_rust.sh --debug  # faster build for development
```

如果您正在开发vLLM的Python和CUDA/C++代码,首先安装PyTorch:

```bash
uv pip install torch torchvision torchaudio --extra-index-url https://download.pytorch.org/whl/cu129
```

然后从`requirements/build/cuda.txt`安装必要的构建依赖,跳过之前的步骤中安装的`torch`:

```bash
grep -v '^torch==' requirements/build/cuda.txt | uv pip install -r -
```

最后安装vLLM使用:

```bash
uv pip install -e . --no-build-isolation
```

要了解更多关于从源安装和安装其他硬件的详细信息,请查看 [安装说明](../getting_started/installation/README.md)为您的硬件,然后前往"从源构建轮子"部分.

在C++/CUDA内核上进行代时,请参阅[增量编译工作流程](./incremental_build.md)]建议.
对于JIT内核热化公约,请参见[JIT内 Kernel Warmup](./jit_kernel_warmup.md).

一个小提议
    vLLM is compatible with Python versions 3.11 to 3.14. However, vLLM's default [Dockerfile](../../docker/Dockerfile) ships with Python 3.12 and tests in CI (except `mypy`) are run with Python 3.12.

    Therefore, we recommend developing with Python 3.12 to minimise the chance of your local environment clashing with our CI environment.

### 接

vLLM 使用 `pre-commit` 编程数据库的数据库. <https://pre-commit.com/#usage> 如果 `pre-commit` 设置是你新的一种. `pre-commit` 简单的方法是:

```bash
uv pip install pre-commit>=4.5.1
pre-commit install
```

现在,vLLM的`pre-commit`将自动运行,每当你承诺.

对于包存档哈希,编译要求和GitHub行动承诺
,见 [依赖 Hash Pinning](ci/dependency_hashes.md).

当直接运行ShellCheck或标记列表,或配置编辑器时
在 `tools/pre_commit/` 中使用配置文件:
对于ShellCheck的`--rcfile=tools/pre_commit/.shellcheckrc`
标记线-cli2的`--config tools/pre_commit/.markdownlint.yaml`.

"提示"的提示
    You can manually run the `pre-commit` hooks using:

    ```bash
    pre-commit run     # runs on staged files
    pre-commit run -a  # runs on all files (short for --all-files)
    ```

    Hook revisions in `.pre-commit-config.yaml` are pinned to commit SHAs. To bump them, use:

    ```bash
    pre-commit autoupdate --freeze               # bumps all hooks
    pre-commit autoupdate --freeze --repo <url>  # bumps one hook
    ```

### 文件

MkDocs 是一个快速,简单,直截了当的精彩静态网站生成器,旨在构建项目文档.文档源文件是用Markdown编写的,并配置为单个YAML配置文件, [mkdocs.yaml](../../mkdocs.yaml).

开始说:

```bash
uv pip install -r requirements/docs.txt
```

一个小提议
    Ensure that your Python version is compatible with the plugins
    (e.g. `mkdocs-awesome-nav` requires Python 3.10+)

在MkDocs上,你可以预览你的文档,
从存储库的根,运行以下. 请注意,默认情况下,开发服务器将运行在  `127.0.0.1:8000` 如果您想在不同的端口上运行开发服务器,请使用 `-a` 这样. `mkdocs serve -a localhost:8090` 现在,我们要去.

```bash
mkdocs serve                           # with API ref (~10 minutes)
API_AUTONAV_EXCLUDE=vllm mkdocs serve  # API ref off (~15 seconds)
```

一旦你在日志中看到`Serving on http://<address>:<port>/`线,直播预览就准备好了!
在浏览器中打开该地址,以默认地查看它  `http://127.0.0.1:8000/`,或者您将 host/port转换为 `-a`.

在拉动请求时,只要PR改变影响文件的文件 (例如`docs/`,`examples/`或`mkdocs.yaml`) 和`pre-commit`检查没有失败,阅读文件只会构建文档预览.
仅仅对`vllm/`的变化不会触发构建,所以如果您的 PR 改变API或CLI参考,请添加`build-docs`标签以强加一个.

其他功能和先进配置,请参阅:

- [MkDocs文件](https://www.mkdocs.org/)
- [MKDocs文件的材料 ](https://squidfunk.github.io/mkdocs-material/) (我们使用的MKDocs主题)

### 测试

vLLM使用`pytest`来测试代码基础.

```bash
# Install the test dependencies used in CI (CUDA only)
uv pip install -r requirements/common.txt -r requirements/dev.txt --torch-backend=auto

# Install some common test dependencies (hardware agnostic)
uv pip install pytest pytest-asyncio

# Run all tests
pytest tests/

# Run tests for a single test file with detailed output
pytest -s -v tests/test_logger.py
```

"如果 Python.h 缺失,请安装 python3-dev"
    If any of the above commands fails with `Python.h: No such file or directory`, install
    `python3-dev` with `sudo apt install python3-dev`.

警告"警告"
    Currently, the repository is not fully checked by `mypy`.

    ---

    Currently, not all unit tests pass when run on CPU platforms. If you don't have access to a GPU
    platform to run unit tests locally, rely on the continuous integration system to run the tests for
    now.

## 问题

如果您遇到错误或有功能请求,请 [查找现有问题 ](https://github.com/vllm-project/vllm/issues?q=is%3Aissue) 首先要查看是否已经报告. ](https://github.com/vllm-project/vllm/issues/new/choose) 提供尽可能多的相关信息.

很重要!
    If you discover a security vulnerability, please follow the instructions [here](../../SECURITY.md).

## 拉动请求和代码评论

谢谢您对vLLM的贡献!
请确保PR符合以下标准. 这有助于vLLM保持
编码质量和提高审查过程的效率.

### 经验人员和被签署的经验人员

在为此项目做出贡献时,您必须同意 [DCO](../../DCO).
承诺必须包含一个`Signed-off-by:`标题,证明与
管理员的条款.

使用`-s`与`git commit`将自动添加这个标题.

一个小提议
    You can enable automatic sign-off via your IDE:

    - **PyCharm**:点击`Show Commit Options`图标,在`Commit and Push...`窗口的`Commit`按右边.
      It will bring up a `git` window where you can modify the `Author` and enable `Sign-off commit`.
    - **VSCode**:打开[设置编辑器](https://code.visualstudio.com/docs/configure/settings)]
      and enable the `Git: Always Sign Off` (`git.alwaysSignOff`) field.

### 人工智能辅助贡献

在做出人工智能辅助贡献之前,您必须:

1. **参与**:不要提交"纯剂"的 PR. 提交人负责审查所有改变的线路,验证行为端到端,并执行相关测试.
2. **确保意义**:避免一次性"繁忙"的 PR (单次打字错误,单独的风格清理,一个可变的默认修复等).

当人工智能工具在生成或修改代码方面提供非微不足道的帮助时,您必须:

1. **详细审查**:您仍然负责提交的所有代码. 通过人工智能生成的代码与您手动编写的代码一样仔细审查和理解.
2. **在PR**中披露:总是提到抽取请求包含人工智能生成的代码.在PR描述中添加一个注释.
3. **标志提交**:使用`Co-authored-by:`等提交拖车添加归因 (其他项目使用`Assisted-by:`或`Generated-by:`).例如:

   ```text
   Your commit message here

   Co-authored-by: GitHub Copilot
   Co-authored-by: Claude
   Co-authored-by: gemini-code-assist
   Signed-off-by: Your Name <your.email@example.com>
   ```

人工智能辅助的代码必须符合所有质量标准:适当的测试,文档化,遵守风格指南和彻底的审查. 归类帮助审核人员在文本中评估贡献,并保持对项目的法律清晰性.

### 公共关系标题和分类

公共关系标题必须由一个或多个括号标签开始,然后是一个空间和一个
简单的描述,例如`[Bugfix][Scheduler] Fix priority handling`.
任何描述标签都被接受.下列已知标签改善
它们的连贯性和可发现性;在适合时使用其中一个,或者选择更多的
具体的标签.

**类型标签**描述变化的性质:

- 对于代码变更,使用 `[Bugfix]`, `[Feature]` , `[Perf]` 和 `[Refactor]`.
- 对于项目来说,`[CI]`或`[CI/Build]`, `[Test]`和`[Doc]`或者 `[Docs]`
  基础设施,测试和文档.
- `[Misc]` 如果其他类型的标签不合适.

**视野标签**标识受影响区域:

- 专业的`[Model]`,`[Frontend]`,`[Rust Frontend]` ,`[Core]`和`[Kernel]`
  代码基础的区域.
- `[Model Runner V2]` or `[MRV2]`, `[Attention]`, `[Multimodal]`,
  `[Quantization]` 现在 `[MoE]` 现在 `[Spec Decode]` 现在 `[LoRA]` 现在 `[KV Connector]` 并且
  对于经常变化的子系统,`[KV Offload]`.
- `[ROCm]` 现在 `[XPU]` 现在 `[CPU]` 其他 `[Hardware][Vendor]` 对于硬件特定的
  换取`Vendor`的供应商名称,例如:
  `[Hardware][AMD]`.

类型和范围标签可以组合,
无空格的堆叠.例如, `[Bugfix][KV Offload] 固定区块
计算` or `[Perf][ROCm][Kernel] 优化合并的MoE`.

### 代码质量

公共关系必须符合以下代码质量标准:

- 我们坚持[谷歌Python风格指南](https://google.github.io/styleguide/pyguide.html)和[谷歌C++风格指导](https://google.github.io/styleguide/cppguide.html)].
- 通过所有飞行器检查.
- 该代码需要得到充分的文件,以确保未来的贡献者可以轻松
  了解代码.
- 包括足够的测试,以确保项目保持正确和稳定.
  包括单位测试和集成测试.
- 记录用户可见的相同 PR 的变化;见
  [记录用户可见变化](#documenting-user-visible-changes).

### 记录用户可见的变化

如果一个 PR 改变用户可以运行,配置或观察的内容,
文件在相同的 PR 中;代码评论,测试和 PR 描述本身都不是
由用户或其代理人找到.CLI参数,配置字段和环境
变量在其文档字符串,`help=`文本中记录,或
`environment_variables` 评论,这些评论生成了参考页面.
在其页面上,则进入`docs/` (特征,模型,硬件,减值),
链接到它的索引. 领先说明它是什么,
使用用户搜索的名称.

为了检查,请问一个新的代理人一个用户问题 (例如"`VLLM_FOO`做什么?").
仅限于网页搜索,GitHub,以及本地支票 (之前
如果它找不到和引用了
医生,修复医生.

### 添加或更改核心

在积极开发或修改内核时,使用[Incremental Compilation Workflow](./incremental_build.md)是强烈推的,以更快的构建时间.
每个自定义内核需要一个方案和一个或多个实现,以注册到PyTorch.

- 确保按PyTorch指导方针进行定制操作:
  [定制C++和CUDA运营商](https://pytorch.org/tutorials/advanced/cpp_custom_ops.html#cpp-custom-ops-tutorial)
  和 [定制运营商手册](https://docs.google.com/document/d/1_W62p8WJOQQUzPsJYa7s701JXt0qf2OfLub2sbkHOaU).
- 返回`Tensors`的定制操作需要元函数.
  在Python中应实现和注册的元函数,以便动态
  色可自动处理.
  它们的功能.
- 使用 [火.图书馆.开放检查() ](https://pytorch.org/docs/stable/library.html#torch.library.opcheck)
  测试任何注册的操作的函数注册和元函数.
  查看`tests/kernels`的例子.
- 当改变现有操作的C++签名时,该方案必须更新
  为了反映这些变化.
- 如果需要新的定制类型,请参见以下文件:
  [PT2](https://docs.google.com/document/d/18fBMPuOJ0fY5ZQ6YyrHUppw9FA332CpNtgB6SOIgyuA)中定制类型支持.

### 关于重大变化的说明

请尽可能简洁地进行修改.
没有500个 LOC kernel/data/config/test ),我们预计 GitHub 问题
否则,我们将标签
它与`rfc-required`并可能不会通过公关.

### 预期的评论

目标 vLLM 团队将是一个透明的审查机器.
我们希望审查过程变得透明和高效,
但vLLM团队很小,所以我们
需要优先考虑一些公关.
审查过程:

- 在提交公关后,公关将被分配给一个审查员.
  审查员将根据他们的专业知识和可用性收集公关信息.
  官方审查可以由任何
  [审查者](../community/reviewers.md)或
  [委托人](../governance/committers.md);委托人执行最后的
  找一个审查你的公关,查看评论家的和
  在`#pr-reviews`频道中询问提交人的专业领域
  子 ](https://slack.vllm.ai) 现在,我们要去.
- 在分配PR后,审查员将每2-3次提供状态更新
  如果在7天内未经审查,请随时向
  或是vLLM团队.
- 经过审查后,审查员将将`action-required`标签贴在PR上
  如果有必要的变化. 贡献者应提出评论和
  要求审查员重新审查公关.
- 请在合理的时间内回复所有意见.
  评论员的反片段,包括一个变化或解释.
  不清楚,或者你不同意建议,请问
  如果您和评论员无法达成
  一个委员会成员可以帮助决定.
- 注意,由于计算能力有限,并非所有IC检查都会进行
  资源:具有写入权的评论员和配置可信的贡献者
  对于上游CI来说只能评论`/ci run`或AMDCI来说只有当`/amd-ci run`
  在 PR 准备之前需要IC信号.
  标签`ready`,PR作者可以使用`/ci run` ,`/ci retry`和`/ci cancel`;
  或相应的`/amd-ci`变体. 新的承诺不会起步
  信息自动化.
- 在创建Buildkite构建之前,包括`/ci run`和`/amd-ci run`
  `all`和 `nightly`,对其目标分支机构进行检查.
  您的分支必须包含目前的每一个提交
  在该分支: **零承诺后面**. 这也适用于针对性 PR
  释放分支或其他公关分支.
- 如果公关后面,机器人将目标分支融入您的公关分支
  (如**更新分支**按) 并运行结合提交的CI.
  在推出更多更改之前拉下分支.
  在叉 PRs 上启用的维护器**.如果合并存在冲突或不允许,
  机器人没有创建新的构建报告了数量; 合并或重新建立在
  最新目标分支,然后再执行命令.
- 没有写入访问的公关作者不能开始另一个完整的运行 (包括
  `--allow-stale` ) 已有CI构建的承诺.
  使用`/ci retry`重复失败的工作,或者请有写入权的评论员.
- 为了以自己的风险运行已过时的分支的CI,添加`--allow-stale`到
  任何运行命令,例如`/ci run --allow-stale`或
  `/amd-ci run all --allow-stale`. 同样的授权要求也适用.
  机器人报告延迟,并警告过时的CI配置可能导致
  在合并,合并或转基至最新的目标分支之前,
  在最新的 PR 承诺中,在没有 `--allow-stale` 的 CI 再次运行.
- 针对`main`的 PR,改变`docker/Dockerfile.rocm_base`或
  在维护器之前,`tools/vllm-rocm/therock_wheels.py`失败了`pre-commit`
  使用写入参阅评论`/ci rocm cache`,复制ROCm基图像
  PR 的CI 嵌入`rocm/vllm-ci`,因此`main`在合并后重新使用它,或
  `/ci rocm nocache` 没有,然后再运行失败的 `pre-commit` 查看.
- 再试或取消构建不会检查分支的新鲜性.
- 除了合并之外,这些命令不会修改你的分支或执行
  直接的Buildkite启动是不属于工作流程的.

维护人员必须在最新的PR上配置所需的Buildkite状态检查
承诺并启用GitHub
[需要在合并前保持最新的分支](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches#require-status-checks-before-merging)
为了执行合并政策,相关目标分支机构的保护.
确认完成所需测试的状态,使用Buildkite作为其
预期来源. 报告"通过和被封锁"的总状态没有
确保这些测试进行;验证流程的要求和选择性
在选择状态或更改被阻止构建报告之前阻止的步骤.
控制器命令工作流不配置这些存储库或流程设置.

### 提取要求限制和升级

vLLM 使用 GitHub 取请求限量 ](https://github.blog/open-source/maintainers/how-pull-request-limits-are-cutting-down-the-noise/)
目前的限制是6个开放的公关.
阻止有好意义的关键工作,联系一个负责人要求绕过
访问列表.

如果您需要快速审查,请给我们发电子邮件.
at:

<pr-review-request@vllm.ai>

使用可验证的公司或大学电子邮件,包括:

- 您的生产或研究使用情况
- 你遇到的问题
- 您的贡献如何解决问题

## 谢谢你.

最后,感谢您花时间阅读这些指导方针,并感谢您对vLLM的贡献.
您的贡献使得vLLM成为一个伟大的工具和社区!
