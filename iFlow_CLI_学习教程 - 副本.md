# iFlow CLI 学习教程

## 目录

1. [简介与环境准备](#1-简介与环境准备)
2. [安装与配置](#2-安装与配置)
3. [基础命令](#3-基础命令)
4. [进阶功能](#4-进阶功能)
5. [实战应用](#5-实战应用)
6. [常用命令速查表](#6-常用命令速查表)

---

## 1. 简介与环境准备

### 什么是 iFlow CLI？

iFlow CLI 是一款在终端中运行的智能 AI 助手，专注于软件工程任务。

**核心优势：**
- 免费使用多种 AI 模型（Kimi K2、Qwen3 Coder、DeepSeek v3 等）
- 支持代码分析、文件操作、命令执行
- 理解项目上下文，智能辅助开发

### 环境要求

| 项目 | 要求 |
|------|------|
| 操作系统 | macOS 10.15+ / Ubuntu 20.04+ / Windows 10+ |
| 内存 | 4GB+ |
| Node.js | 18+ |
| Shell | Bash / Zsh / Fish / PowerShell |

---

## 2. 安装与配置

### Step 1: 安装 Node.js

**Windows:**
```powershell
# 下载 nvm 安装程序
# https://cloud.iflow.cn/iflow-cli/nvm-setup.exe

# 配置镜像
nvm node_mirror https://npmmirror.com/mirrors/node
nvm npm_mirror https://npmmirror.com/mirrors/npm/

# 安装并使用 Node.js 22
nvm install 22
nvm use 22
```

**Mac:**
```bash
# 使用 Homebrew
brew install node
```

### Step 2: 安装 iFlow CLI

**Mac（一键安装）:**
```bash
bash -c "$(curl -fsSL https://cloud.iflow.cn/iflow-cli/install.sh)"
```

**Windows / 通用:**
```bash
npm install -g @iflow-ai/iflow-cli
```

### Step 3: 启动与认证

```bash
# 启动 iFlow CLI
iflow

# 首次启动会提示输入 API Key
# 获取方式：注册 https://platform.iflow.cn/ 账户，在个人设置中生成
```

---

## 3. 基础命令

### 3.1 启动与退出

```bash
iflow              # 启动 iFlow CLI
exit               # 退出 iFlow CLI
Ctrl + C           # 强制退出
```

### 3.2 基本对话

```bash
# 直接输入问题
请介绍一下你自己

# 明确描述任务
用 Python 写一个计算斐波那契数列的函数

# 指定文件路径
请修改 src/main.py 文件，添加错误处理
```

### 3.3 文件引用 (@ 符号)

```bash
# 引用单个文件
@views/register.tsx 这个文件是做什么的？

# 引用多个文件
@src/app.py @src/utils.py 分析这两个文件的关系

# 引用目录
@src/ 分析这个目录的结构
```

### 3.4 Shell 命令执行

```bash
# 使用 ! 前缀执行系统命令
!dir                        # Windows 查看目录
!ls -la                     # Mac/Linux 查看目录
!python script.py           # 运行 Python 脚本
!npm install                # 安装 npm 包
```

---

## 4. 进阶功能

### 4.1 初始化项目

```bash
# 进入项目目录后运行
/init

# 功能：扫描代码库，创建 IFLOW.md 文件，帮助 AI 理解项目结构
```

### 4.2 YOLO 模式（自动执行）

```bash
# 启动时开启 YOLO 模式
iflow -y

# 启动时直接提问
iflow -y -p "创建一个登录页面"

# 对话中切换 YOLO 模式
Ctrl + Y
```

**注意：** YOLO 模式下 AI 会自动执行所有操作，无需确认。

### 4.3 会话管理

```bash
# 保存当前会话
/chat save my-session

# 恢复已保存的会话
/chat resume my-session

# 查看所有保存的会话
/chat list
```

### 4.4 记忆管理

```bash
# 显示当前上下文
/memory show

# 刷新上下文
/memory refresh

# 清除记忆
/memory clear
```

### 4.5 统计信息

```bash
# 查看模型调用情况
/stats model

# 查看工具使用频率
/stats tools
```

---

## 5. 实战应用

### 场景一：代码分析

```bash
# 分析文件问题
@views/competition/app.tsx 这个文件中用户点击按钮后弹出两次提示，请分析原因并修复

# 分析项目结构
/init
请分析这个项目的架构设计
```

### 场景二：代码生成

```bash
# 创建新功能
请用 HTML 和 CSS 创建一个简洁美观的登录页面

# 添加测试
为 src/utils.py 中的所有函数编写单元测试
```

### 场景三：代码重构

```bash
# 重构代码
@src/old_code.py 请将这个文件重构为更简洁的写法，保持功能不变

# 优化性能
分析 @src/api.py 的性能瓶颈并提出优化建议
```

### 场景四：项目规划

```bash
# 创建项目计划
帮我规划一个电商网站的技术架构

# 分步骤实现
请帮我创建一个 Todo 应用，分步骤实现
```

### 场景五：Web 搜索

```bash
# 搜索技术资料
搜索 Python 异步编程的最佳实践

# 查找解决方案
搜索如何解决 React 中的内存泄漏问题
```

---

## 6. 常用命令速查表

### 启动命令

| 命令 | 说明 |
|------|------|
| `iflow` | 启动 iFlow CLI |
| `iflow -y` | 以 YOLO 模式启动 |
| `iflow -y -p "问题"` | 启动并直接提问 |

### 快捷键

| 快捷键 | 说明 |
|--------|------|
| `Ctrl + C` | 退出 |
| `Ctrl + Y` | 切换 YOLO 模式 |

### 斜杠命令

| 命令 | 说明 |
|------|------|
| `/init` | 初始化项目，扫描代码库 |
| `/chat save <名称>` | 保存当前会话 |
| `/chat resume <名称>` | 恢复会话 |
| `/chat list` | 列出所有会话 |
| `/memory show` | 显示当前上下文 |
| `/memory refresh` | 刷新上下文 |
| `/memory clear` | 清除记忆 |
| `/stats model` | 查看模型调用统计 |
| `/stats tools` | 查看工具使用统计 |
| `/help` | 显示帮助信息 |

### 特殊符号

| 符号 | 说明 | 示例 |
|------|------|------|
| `@` | 引用文件/目录 | `@app.py 分析这个文件` |
| `!` | 执行 Shell 命令 | `!dir` |

---

## 学习路径建议

### 第1天：基础入门
- [ ] 安装 iFlow CLI
- [ ] 完成身份验证
- [ ] 尝试基本对话
- [ ] 使用 `@` 引用文件

### 第2天：项目管理
- [ ] 在项目中使用 `/init`
- [ ] 理解 IFLOW.md 的作用
- [ ] 尝试代码分析和修改

### 第3天：进阶功能
- [ ] 使用 YOLO 模式
- [ ] 会话保存与恢复
- [ ] Shell 命令执行

### 第4天：实战练习
- [ ] 完成一个小型项目
- [ ] 使用 Web 搜索功能
- [ ] 探索更多 AI 模型

---

## 相关链接

- 官网：https://cli.iflow.cn/
- 开放平台：https://platform.iflow.cn/
- GitHub：https://github.com/iflow-ai/iflow-cli
- 社区支持：加入官方社区群获取帮助

---

*最后更新：2026年3月12日*