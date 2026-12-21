[English](README.md)

# gputrc2graph.py

这个脚本处理了NVIDIA Nsight Systems (`nsys`) GPU 追踪文件
(`.nsys-rep`) 具有 -t cuda追踪启用,并生成内核水平
简要的GPU和非GPU时间的概述和可视化.
分析系统的配置文件输出

## 使用

### 命令行参数

- `--in_file`
  **需要) **
  输入文件及其元数据列表.每个条目应以以下格式进行:
  `<nsys-rep>,<engine>,<model>,<elapsed_nonprofiled_sec>`
    - `nsys-rep`:向 `.nsys-rep`文件的路径.
    - `engine`:引擎名称 (例如,`vllm`).
    - `model` :模型名称 (例如:  `llama` 现在 `gpt-oss` 现在 `ds` )
    - `elapsed_nonprofiled_sec`:墙钟运行时间 (秒钟) 没有
    profiling. Specify `0` to use the elapsed time from the nsys-rep file
    (this may inflate non-GPU time if actual runtime without profiling is
    less). Multiple entries can be provided, separated by spaces.

- `--out_dir`
  生成的 CSV 和 HTML 文件的输出目录
  如果未指定,结果将存储在当前目录中.

- `--title`
  HTML chart/visualization.的标题

- `--nsys_cmd`
  进入`nsys`命令的路径.
  默认:`nsys` (假设它在您的路径中).
  如果`nsys`不在系统 PATH 中,请使用此.

## 备忘录

- 确保你安装了熊猫.
- 确保 [nsys](https://developer.nvidia.com/nsight-systems/get-started)安装,并使用`--nsys_cmd`指定到`nsys`命令的路径,如果它不在您的PATH中.
- 更多关于可用的发动机和模型的详细信息,请参见
  脚本或运行:

```bash
python3 gputrc2graph.py --help
```

## 例1:分析单个配置文件

分析GPU周期,例如,Gpt-oss模型与vLLM发动机:

1. 运行下列命令来收集nsys的配置文件,为vllm服务配置.

   ```bash
   nsys profile -t cuda -o run1 -f true --trace-fork-before-exec=true \
   --cuda-graph-trace=node --delay <DELAY> --duration <DURATION> \
   vllm serve openai/gpt-oss-120b ...
   ```

   在哪里:

   - 延迟:需要多少秒延迟系统收集个人资料
     that profiles aren't captured till vllm server has come up and load
     generation starts.
   - 持续时间:在生成数据的前,NSys的配置文件需要运行多少秒
     profile. This should be > the duration of the run.

2. 再一次运行,这次没有收集个人资料,并获得总运行
   这个值将被脚本使用来计算
   分析的秒钟.

3. 设运行时间是306秒,从步骤2.运行脚本到
   分析:

   ```bash
   python3 gputrc2graph.py \
   --in_file run1.nsys-rep,vllm,gpt-oss,306 \
   --title "vLLM-gpt-oss profile"
   ```

命令将产生两个文件进行分析:

- result.html:这将内核名称分为不同的类别
  一个堆的行列图表.
- result.csv:显示内核名称如何将其映射到不同的内核内核内存中
  类别.

### 使用 result.html 实现HTML视觉化

由于不同的GPU,HTML文件显示了过去的秒数
由moe_gemm (GEMM专家混合物) 组成的子阶段或类别
最长类别的内核,为148秒,接着是"attn"或注意
这使用户能够优先考虑核心以实现性能.
优化.

![Example GPU Trace Visualization](images/html.png)

在条图下面还有一个附加的数据表,用于复制到其他后处理工具.

![Example GPU Trace Table](images/html_tbl.png)

### 核心到类别映射结果.csv

假设用户想专注于改进三核.
在9.74秒的速度下,它是自行车的最大消费者,但也许还没有得到优化.
下一步是使用result.csv来深入了解哪些核心
下面的图像显示,
triton_poi_fused__to_copy_add_addmm_cat_ 核能是最大的
对于GPU周期的贡献.

![Example GPU Trace csv](images/csv1.png)

## 举例2:分析多个配置文件

假设用户有多个nsys追踪文件,
在这种情况下,说拉马和gpt-oss,并希望比较他们的GPU/non-GPU
时间,可以使用以下命令.

```bash
python3 gputrc2graph.py \
--in_file run1.nsys-rep,vllm,llama,100 run2.nsys-rep,vllm,gpt-oss,102 \
--out_dir results \
--title "Comparison of vLLM Models"
```

分析过程类似于例子1,但现在将会有多个
类别为不同类型的类型.
它们将保持相同,所以很容易比较GPU周期
同样的类别.

一旦一个类别显示为一个配置有更多的周期
下一步是使用CSV文件来查看内核是什么
哪些核子采用最大数量的
对于整个类别而言,这将产生差异.

## 举例3:为新模型添加新的分类

为了创建一个新的引擎DEF与模型ABC,只需添加另一个json文件
gputrc2graph.py 脚本将自动取出所有在同一目录中的json文件. engine/model 规格

然后,对于这个新模型,假设有4个核心被分为"gemm"和"attn",
具有"*H*"或"*I*"的名称,attn核具有"*J*"的名字
在它们中,只需在同一目录中添加另一个 .json文件
具有其他json文件相同的格式的gputrc2graph.py,如下:

```json
{
  "DEF": {
      "ABC": {
          "H|I": "gemm",
          "J|K": "attn",
          "CUDA mem": "non-gpu-H_D_memops",
          ".*": "misc"
      }
  }
}
```

字典中的每一个条目包括:

- 关键:用于分类内核的regex
- 值:将内核分类为类别.

最后的2个输入是所有engine/models的常见,由CUDA内存组成
任何剩余的东西,不能被分类.

在调用gputrc2graph.py时,指定一个跟踪文件与这个新的model/engine
如下列:

```bash
--infile new.nsys-rep,DEF,ABC,<runtime>
```

如果engine_DEF.json文件已经存在,只需添加模型作为一个新的节点
在其他车型之后,现有的发动机文件.
