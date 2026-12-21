[English](README.md)

# 编译测试文件结构

- `compile/test_*.py`:用于测试特定代码的各种单元测试 path/features. 未来的测试很可能会在这里添加.
- `compile/fullgraph/`:包括以前在 compile/piecewise. 中进行的所有测试的完整模型测试. 这些测试不针对特定的特征. 新的测试文件将自动被添加到CI
- `compile/distributed/`:需要多个GPU的测试.新添加的测试文件将**NOT**自动被包含在CI中,因为这些测试通常需要手动配置,以便在特定GPU的number/type运行中运行.
