#!/usr/bin/env zsh
# zsh-ai-lite - 增强版

# 配置 (请确保 OPENAI_API_KEY 已设置)
ZSH_AI_URL="${ZSH_AI_URL:-https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions}"
ZSH_AI_MODEL="${ZSH_AI_MODEL:-qwen-plus}"
ZSH_AI_KEY="${ZSH_AI_KEY:-$OPENAI_API_KEY}"

# 动画帧
typeset -a ZSH_AI_DOTS=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")

_zsh_ai_escape() {
    printf '%s' "$1" | perl -0777 -pe 's/\\/\\\\/g; s/"/\\"/g; s/\n/\\n/g; s/\r/\\r/g'
}

_zsh_ai_query() {
    local query="$1"
    local escaped_query=$(_zsh_ai_escape "$query")
    
    # System Prompt
    local system="You are a terminal assistant. 
    If user asks for a command/action, return: CMD:<command> (e.g. CMD:ls -la)
    If user asks a question, return: TXT:<answer> (e.g. TXT:你好，我是助手)
    Answer briefly in Chinese. No markdown. No backticks."
    
    local escaped_system=$(_zsh_ai_escape "$system")
    local payload="{\"model\":\"$ZSH_AI_MODEL\",\"messages\":[{\"role\":\"system\",\"content\":\"$escaped_system\"},{\"role\":\"user\",\"content\":\"$escaped_query\"}],\"temperature\":0.1}"
    
    local response=$(curl -s --max-time 15 "$ZSH_AI_URL" \
        -H "Authorization: Bearer $ZSH_AI_KEY" \
        -H "Content-Type: application/json" \
        -d "$payload" 2>/dev/null)
    
    if command -v jq &>/dev/null; then
        echo "$response" | jq -r '.choices[0].message.content // "TXT:API 返回为空"' 2>/dev/null
    else
        echo "TXT:错误: 需要安装 jq"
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
        
        # 获取响应
        local result=$(cat "$tmpfile")
        rm -f "$tmpfile"
        
        if [[ "$result" == CMD:* ]]; then
            # 如果是命令：替换当前行
            BUFFER="${result#CMD:}"
            CURSOR=$#BUFFER
            zle redisplay
        elif [[ "$result" == TXT:* ]]; then
            # 如果是对话：清空当前行，然后在新行显示回复
            BUFFER=""
            zle redisplay
            echo ""
            echo -e "\e[36m问:${query}\e[0m"
            echo -e "\e[36m答:${result#TXT:}\e[0m"
            echo ""
            zle reset-prompt
        else
            # 错误处理
            BUFFER=""
            zle redisplay
            echo ""
            print -P "%F{red}❌ 无法获取结果或 API 错误%f"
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
}