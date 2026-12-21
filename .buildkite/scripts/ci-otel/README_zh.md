[English](README.md)

# 数据表时间和GPU样本

流程发电器激活了这些助手,
`ci_otel.sh`记录了命令跨度, `ci_pytest.sh`注射了最快的时间
插件.`ci_gpu.py`每一个命令运行一次,在 pytest 工作人员之外,当
`nvidia-smi` 查询到16个容器可见的查询 NVIDIA 设备
每秒一次,不需进口PyTorch或创建CUDA文本.
设置`CI_INFRA_GPU_SAMPLING=0`在工作环境中,以禁用采样.

样本包含设备 UUID,索引,名称,使用率和used/total
它们是 `ci.gpu.sample` OTLP 事件
通过`ci.gpu.samples`跨度,与命令跨度相结合,并通过
现有工作范围的Buildkite OIDC身份. 批量每30秒上传;
最后一批被坏了,以便子正常上传.
或需要长寿命的仪表板代币.仪表板伴侣更改添加
在Builds时间表中,GPU控制与工作,命令和 pytest行.

每个设备查询和定期上传都有两个秒的时间.
连续查询失败停止采样. 失败的定期上传被丢弃;
记忆保持局限,仪表板显示缺失的间隔为空隙.
运载可能会延迟下一次调查. 子停下来,加入样本采集器之前
最多3秒钟的关闭,并保留了
已上传的样本可以存活中断的状态
在强迫终止时,最后一批未经冲洗的产品可能会丢失.

这些是在每个测试的时间间隔中进行的设备读数,而不是过程级别
其他过程和重叠测试可以有助于
下次测试可能没有样本. 缺失的读数永远不会变为
由于MIG母设备的内存和使用量被遗漏,
工作的分类不能归因于工作的分区.
一个分配的MIG UUID,收藏器查询该实例的used/total内存
通过vLLM的单独捆绑 NVML结合在一个有限的子工艺中.
接直接加载,以避免vLLM/Torch进口副作用.
在中,`CUDA_VISIBLE_DEVICES`指数与明确的MIG UUID进行分辨.
`NVIDIA_VISIBLE_DEVICES` 对于没有明确的 UUID 的CDI分配,
助手将CUDA驱动程序初始化,只读取CUDA可见设备 UUID,
没有创建CUDA文本或进口Torch. NVML验证每个MIG手柄.
发现或许可失败仍然是未知的; NVML 兄弟实例从来没有
没有使用MIG.
处理器工作和AMD镜子不收集GPU样本.

运行辅助测试,而不需要加载vLLM或 GPU:

```bash
PATH="$PWD/.venv/bin:$PATH" .venv/bin/python -m pytest \
  .buildkite/scripts/ci-otel/tests/test_ci_otel.py -q
```

套件使用一个假的`nvidia-smi`来执行子生命周期,设备查询
失败处理,禁用开关,事件编码和限制的上传.
在广泛部署之前,硬件采样总费仍然需要进行加拿大运行.
