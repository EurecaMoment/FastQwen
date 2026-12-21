[English](README.md)

# 分类式预填 V1

这一例子包含了示范vLLM的离线设置中分类预填写的脚本.

## 文件

- `run.sh` - 一个辅助脚本,将连续运行`prefill_example.py`和`decode_example.py`.
    - 在运行`run.sh`之前,请确保您已进入`examples/disaggregated/example_connector`目录.
- `prefill_example.py` - 仅执行预填写的脚本,将KV状态保存到`local_storage`目录和`output.txt`的提示.
- `decode_example.py` - 仅执行解码的脚本,从`local_storage`目录中加载KV状态和来自`output.txt`的提示.
