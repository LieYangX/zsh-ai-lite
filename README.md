# zsh-ai-lite

z shell 集成AI，智能生成命令

## 使用方法

### 1. 安装

从 GitHub 克隆到用户目录：

```bash
cd ~
git clone https://github.com/lieyang/zsh-ai-lite.git
```

### 2. 配置环境变量

在 `~/.zshrc` 中添加以下配置（以 DeepSeek 为例）：

```bash
# DeepSeek 配置示例
export ZSH_AI_URL="https://api.deepseek.com/chat/completions"
export ZSH_AI_KEY="sk-********************"
export ZSH_AI_MODEL="deepseek-chat"

# 日志配置（可选）
export ZSH_AI_LOG_ENABLED="1"  # 1=启用日志, 0=禁用日志
export ZSH_AI_LOG_DIR="$HOME/.zsh-ai-lite/logs"  # 自定义日志目录（可选）

# 加载插件
source ~/.zsh-ai-lite/lib/zsh-ai-lite.plugin.zsh
```

其他服务商配置示例：

**阿里云 DashScope（通义千问）：**
```bash
export ZSH_AI_URL="https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions"
export ZSH_AI_KEY="sk-xxxxxxxxxxxxxxxx"
export ZSH_AI_MODEL="qwen-plus"
```

**OpenAI：**
```bash
export ZSH_AI_URL="https://api.openai.com/v1/chat/completions"
export ZSH_AI_KEY="sk-xxxxxxxxxxxxxxxx"
export ZSH_AI_MODEL="gpt-4"
```

### 3. 加载配置

```bash
source ~/.zshrc
```

### 4. 使用方法

- **生成命令**：在命令行输入 `# 描述你要做的事情`，按回车后 AI 会自动生成命令
  - 例如：`# 查找当前目录下最大的10个文件` → 生成 `du -h . | sort -rh | head -n 10`
  
- **问答对话**：输入 `# 问题内容`，AI 会以对话形式回答

- **查看配置**：运行 `ai` 命令查看当前配置

## 环境变量

| 变量名 | 说明 | 默认值 |
|---|---|---|
| `ZSH_AI_URL` | API 接口地址 | 阿里云 DashScope |
| `ZSH_AI_KEY` | API 密钥 | 读取 `$OPENAI_API_KEY` |
| `ZSH_AI_MODEL` | 模型名称 | `qwen-plus` |
| `ZSH_AI_LOG_ENABLED` | 是否启用日志：`1`=启用，`0`=禁用 | `1`（启用） |
| `ZSH_AI_LOG_DIR` | 日志文件存储目录 | `~/.zsh-ai-lite/logs` |

## 依赖

- `zsh` 终端
- `curl` 用于 API 请求
- `jq` 用于解析 JSON 响应
- `perl` 用于字符串转义

## 注意事项

- 确保 API Key 已正确配置并具有访问权限
- 首次使用前请安装 `jq`：`brew install jq` (macOS) 或 `apt-get install jq` (Ubuntu)
- 插件默认使用阿里云 DashScope，可通过环境变量覆盖

## 许可证

MIT
