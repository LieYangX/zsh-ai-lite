#!/usr/bin/env zsh
# zsh-ai-lite - 增强版

# 配置 (请确保 OPENAI_API_KEY 已设置)
ZSH_AI_URL="${ZSH_AI_URL:-https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions}"
ZSH_AI_MODEL="${ZSH_AI_MODEL:-qwen-plus}"
ZSH_AI_KEY="${ZSH_AI_KEY:-$OPENAI_API_KEY}"

# 日志配置
ZSH_AI_LOG_DIR="${ZSH_AI_LOG_DIR:-$HOME/.zsh-ai-lite/logs}"
ZSH_AI_LOG_ENABLED="${ZSH_AI_LOG_ENABLED:-1}"  # 1=启用, 0=禁用
mkdir -p "$ZSH_AI_LOG_DIR" 2>/dev/null

_zsh_ai_log() {
    [[ "$ZSH_AI_LOG_ENABLED" == "0" ]] && return
    local timestamp=$(date '+%Y-%m-%dT%H:%M:%S%z')
    local log_file="$ZSH_AI_LOG_DIR/$(date '+%Y-%m').log"
    echo "[$timestamp] $1" >> "$log_file"
}

# 动画帧
typeset -a ZSH_AI_DOTS=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")

_zsh_ai_escape() {
    printf '%s' "$1" | perl -0777 -pe 's/\\/\\\\/g; s/"/\\"/g; s/\n/\\n/g; s/\r/\\r/g'
}

_zsh_ai_query() {
    local query="$1"
    
    # 收集环境信息（别名和函数，不收集环境变量）
    local alias_list=$(alias 2>/dev/null)
    # ${(k)functions} 获取函数名列表（避免完整定义过长）
    local func_list="${(k)functions}"
    
    # 环境信息作为字符串
    local env_info="操作系统: $(uname -s) $(uname -r)
架构: $(uname -m)
当前目录: $(pwd)

已定义的别名：
${alias_list:-无}

已定义的函数名：
${func_list:-无}"
    
    local escaped_query=$(_zsh_ai_escape "$query")
    
    # System Prompt - 包含环境信息 + 行为指令
    local system="$env_info

You are a terminal assistant. 
Return ONLY the shell command to execute. 
If user asks a question, wrap the answer in: echo 'answer'
If user wants an action, return the direct command.
Answer in Chinese. No markdown. No backticks. No explanations."
    
    local escaped_system=$(_zsh_ai_escape "$system")
    local payload="{\"model\":\"$ZSH_AI_MODEL\",\"messages\":[{\"role\":\"system\",\"content\":\"$escaped_system\"},{\"role\":\"user\",\"content\":\"$escaped_query\"}],\"temperature\":0.1}"
    
    # 格式化 JSON 用于日志（保持 payload 紧凑用于请求）
    local pretty_payload=$(echo "$payload" | jq '.' 2>/dev/null || echo "$payload")
    
    # 记录请求日志
    local pretty_system=$(echo "$system" | jq -Rs '.' 2>/dev/null || echo "$system")
    _zsh_ai_log "
========================================
  REQUEST
========================================
[System Prompt]
$system

[用户查询]
$query

[请求体]
$pretty_payload
========================================"
    
    local response=$(curl -s --max-time 15 "$ZSH_AI_URL" \
        -H "Authorization: Bearer $ZSH_AI_KEY" \
        -H "Content-Type: application/json" \
        -d "$payload" 2>/dev/null)
    
    # 格式化响应 JSON
    local pretty_response=$(echo "$response" | jq '.' 2>/dev/null || echo "$response")
    
    # 记录响应日志
    _zsh_ai_log "
========================================
  RESPONSE
========================================
$pretty_response
========================================"
    
    if command -v jq &>/dev/null; then
        echo "$response" | jq -r '.choices[0].message.content // "echo \"API 返回为空\""' 2>/dev/null
    else
        echo "echo \"错误: 需要安装 jq\""
    fi
}

_zsh_ai_accept_line() {
    # 检查是否以 "# " 开头
    if [[ "$BUFFER" =~ ^'# ' ]]; then
        # 提取查询内容
        local query="${BUFFER:2}"
        local saved_buffer="$BUFFER"
        
        # 动画帧
        local dots=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")
        local frame=0
        
        # 创建临时文件
        local tmpfile=$(mktemp)
        
        # 禁用作业控制通知
        setopt local_options no_monitor no_notify
        
        # 后台执行 API 查询
        (_zsh_ai_query "$query" > "$tmpfile" 2>/dev/null) &
        local pid=$!
        
        # 显示动画
        while kill -0 $pid 2>/dev/null; do
            BUFFER="$saved_buffer   ${dots[$((frame % ${#dots[@]} + 1))]}"
            zle redisplay
            ((frame++))
            zle -R && sleep 0.1
        done
        
        # 获取响应并直接设置为命令
        local result=$(cat "$tmpfile")
        rm -f "$tmpfile"
        
        if [[ -n "$result" && "$result" != *"error"* && "$result" != *"Error"* ]]; then
            # 将 AI 返回内容直接作为命令
            BUFFER="$result"
            CURSOR=$#BUFFER
            zle redisplay
        else
            # 错误处理
            BUFFER=""
            zle redisplay
            echo ""
            print -P "%F{red}❌ 无法获取命令或 API 错误%f"
            if [[ -n "$result" ]]; then
                print -P "%F{red}$result%f"
            fi
            echo ""
            zle reset-prompt
        fi
    else
        # 普通命令，正常执行
        zle .accept-line
    fi
}

# 延迟初始化，确保 ZLE 完全加载
_zsh_ai_init_widget() {
    _zsh_ai_do_init() {
        zle -N accept-line _zsh_ai_accept_line
        add-zsh-hook -d precmd _zsh_ai_do_init
    }
    autoload -Uz add-zsh-hook
    add-zsh-hook precmd _zsh_ai_do_init
}

_zsh_ai_init_widget

# 快捷配置查看
ai() {
    echo "AI URL:   $ZSH_AI_URL"
    echo "AI Model: $ZSH_AI_MODEL"
    echo "API Key:  ${ZSH_AI_KEY:0:5}******"
    echo "Log:      ${ZSH_AI_LOG_ENABLED:-1} (1=enabled, 0=disabled)"
}