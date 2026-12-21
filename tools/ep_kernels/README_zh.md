[English](README.md)

# 专家平行核

大规模集群级专家平行,如[DeepSeek-V3 技术报告](http://arxiv.org/abs/2412.19437)]中所描述,是部署稀少MoE模型的高效方法.然而,这种部署需要除了正常Python包之外的许多组件,包括系统包支持和系统驱动程序支持.不可能将所有这些组件捆绑到Python套件中.

在这里,我们将要求分为两个步骤:

1. 建立和安装Python库 ([DeepEP](https://github.com/deepseek-ai/DeepEP)),包括像NVSHMEM这样的必要依赖.此步骤不需要任何特权访问.任何用户都可以这样做.
2. 设置NVIDIA驱动程序来启用IBGDA. 这个步骤需要根接入,必须在主机上完成.

在多节点部署中,需要采取第二步.

所有脚本都会接受位置参数作为构建阶段的工作空间路径,默认为`$(pwd)/ep_kernels_workspace`.

## 对 DeepEPv2 的NCCL版本要求

深度EPv2 (`--all2all-backend deepep_v2`) 使用NCCL GIN (GPU启动)
网络) 后端,需要NCCL >= 2.30.4在DepEP构建时
在运行时. PyTorch 起一个更老版本作为依赖性 (PyTorch 2.13
点 `nvidia-nccl-cu13==2.29.7`),因此一个简单的 `pip install`或 `uv pip install`
关于 vLLM 没有足够的. vLLM   Docker 现在的图像已经取消了它.

在运行`install_python_libraries.sh`之前升级NCCL. 使用
`nvidia-nccl-cu12` on CUDA 12.

**用UV** (推):

```bash
# Create an override file
echo "nvidia-nccl-cu13>=2.30.4" > /tmp/nccl-override.txt
export UV_OVERRIDE=/tmp/nccl-override.txt

# All subsequent uv pip install commands will respect the override
uv pip install vllm
```

保持`UV_OVERRIDE`设置后续安装在相同的环境中.
任何解决PyTorch的`uv pip install`再次恢复了固定的NCCL.

**使用 pip**,或修复现有环境:

```bash
pip install "nvidia-nccl-cu13>=2.30.4" --no-deps
```

如果安装的NCCL太老了,`install_python_libraries.sh`会警告.
根据NCCL的版本,DeepEP被构建,升级NCCL,然后再运行脚本.
当NCCL在运行时太老时,vLLM在启动时记录原因,
`deepep_v2` 您可以查看:

```bash
python -c "from vllm.utils.import_utils import deep_ep_v2_unavailable_reason; print(deep_ep_v2_unavailable_reason() or 'deepep_v2 is available')"
```

## 使用

```bash
# for hopper
TORCH_CUDA_ARCH_LIST="9.0" bash install_python_libraries.sh
# for blackwell
TORCH_CUDA_ARCH_LIST="10.0" bash install_python_libraries.sh
```

多节点部署的额外步骤:

```bash
sudo bash configure_system_drivers.sh # update-initramfs can take several minutes
sudo reboot # Reboot is required to load the new driver
```
