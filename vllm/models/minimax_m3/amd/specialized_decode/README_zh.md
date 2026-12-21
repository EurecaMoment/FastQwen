[English](README.md)

# 迷你Max M3 专业解码

在MI355X/gfx950上,`--monokernel`运行每一个稀疏层 (3-59) 作为vLLM的输入
标准和注意力,其次是一个持续的FlyDSL发射,
层 (`mono/ffn.py`):注意力TP全部减少和剩余添加,Gemma
关注后的标准,FP32路由器和Top-4,共享和路由专家,
现在,我们要做什么呢?

一个里程碑是故意狭窄的:

- 专用,未分区的GPU (256CU,每CU一个CTA);
- 1-16行的简单解码,从FULL CUDA图表 (图表) 中热情或重复播放
  接行是惰性的);PIECEWISE步骤,较大的和混合的步骤运行
  库存层;
- BF16专家激活对`AITER_MXFP4_MXFP4`后载重
  (AITER `(16, 16)`重量混合,`e8m0_shuffle`秤),相匹配于
  在解码时使用本土AITER计算器.

`runtime/`拥有拒绝,规划,健康和关闭; `mono/`持有
不支持的静态部署被拒绝
所有已知的原因.

## 失败停止

核内等待时间有限 (10秒) 和时间间隔,主机中断或失败
时代重置设置每个级别上一个粘贴性错误字.
在每一个阶层都没有公布自己的失败之前,
在每一个前面 (单或单) 的层循环之后,
预计,在记录和采样之前,
设备侧断言 (`torch._assert_async`) 检查词是清晰的.
它设置,GPU队列陷:没有一步的后续工作运行 (样本,
工作者等待步骤的输出失败
`hipErrorLaunchFailure` 工人工艺和工人工业的流程
发动机停止.

任何发射失败的步骤都不会返回任何代币
任何级别,也不是从任何后续步骤.每步没有主机同步;
检查是两个小的内核前进 (在FULL图中,当一个是
原因 (级别,时代,地点) 仍然存在于设备词:工人
报告仅仅是GPU排队例外.  `test_failstop.py` 检查了
在安装的火架上设置陷.

## 工具链

传递 (`mono/sync.py`) 基于LLVM的AMDGPU内存模型
(`llvm/docs/AMDGPUMemoryModel.md`:可存储/可载可见的操作
和`amdgcn-av`的元数据) 由FLYDSL捆绑的LLVM实现
0.3.4.1:上游木项目
[`e2a39f504fee`](https://github.com/llvm/llvm-project/commit/e2a39f504fee836e4def9581bed817ecc327b9dc)
(FlyDSL `thirdparty/llvm-build-info.json`;车轮报告
`24.0.0git e2a39f504fee...` 通过AITER来传输FlyDSL ( `v0.1.25` 在
`docker/Dockerfile.rocm_base` 像DS V4.1一样,启动不会检查
飞DSL版本;`test_ops.py`检查了链接的gfx950下降
而不是核子.
