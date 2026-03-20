#!/bin/bash
echo "╔══════════════════════════════════════════════════════╗"
echo "║  🔧 书法机器人笔画库目录修复                         ║"
echo "╚══════════════════════════════════════════════════════╝"

cd ~/demo08_ws/src/HRG_calligraphy_robot

# 1. 创建目录结构
echo -e "\n📁 步骤 1: 创建目录结构..."
mkdir -p calligraphy_lib/strokes
mkdir -p calligraphy_lib/fonts
mkdir -p calligraphy_lib/characters
mkdir -p calligraphy_lib/workspace
mkdir -p misc/default_strokes
mkdir -p misc/fonts
mkdir -p misc/characters
mkdir -p misc/workspace

# 2. 创建笔画库初始化文件
echo -e "\n📝 步骤 2: 创建笔画库文件..."
cat > calligraphy_lib/strokes/stroke_list.json << 'JSONEOF'
{
    "strokes": [
        {
            "name": "横",
            "type": "basic",
            "points": []
        },
        {
            "name": "竖",
            "type": "basic",
            "points": []
        },
        {
            "name": "撇",
            "type": "basic",
            "points": []
        },
        {
            "name": "捺",
            "type": "basic",
            "points": []
        },
        {
            "name": "点",
            "type": "basic",
            "points": []
        }
    ]
}
JSONEOF
echo "  ✓ stroke_list.json 已创建"

# 3. 创建字体库文件
cat > calligraphy_lib/fonts/font_list.json << 'JSONEOF'
{
    "fonts": [
        {"name": "楷书", "id": 1},
        {"name": "行书", "id": 2},
        {"name": "草书", "id": 3}
    ]
}
JSONEOF
echo "  ✓ font_list.json 已创建"

# 4. 创建字符库文件
cat > calligraphy_lib/characters/char_list.json << 'JSONEOF'
{
    "characters": []
}
JSONEOF
echo "  ✓ char_list.json 已创建"

# 5. 创建工作空间文件
cat > calligraphy_lib/workspace/workspace_list.json << 'JSONEOF'
{
    "workspaces": []
}
JSONEOF
echo "  ✓ workspace_list.json 已创建"

# 6. 创建 misc 目录的配置文件
echo -e "\n📝 步骤 3: 创建 misc 配置文件..."

# default_workspace.json（参考上传的 JSON 格式）
cat > misc/default_workspace.json << 'JSONEOF'
{
    "items": [
        {"position": [247.85, 31.80], "rectangle_size": [67.03, 71.76], "type": "font", "name": "在", "canvas_id": 90},
        {"position": [313.91, 63.46], "rectangle_size": [90.19, 83.09], "type": "font", "name": "湖", "canvas_id": 91},
        {"position": [243.19, 115.24], "rectangle_size": [63.62, 83.51], "type": "font", "name": "州", "canvas_id": 94},
        {"position": [307.46, 139.58], "rectangle_size": [69.07, 88.85], "type": "font", "name": "看", "canvas_id": 92},
        {"position": [368.37, 156.10], "rectangle_size": [61.25, 63.79], "type": "font", "name": "见", "canvas_id": 93},
        {"position": [276.71, 213.83], "rectangle_size": [62.43, 72.25], "type": "font", "name": "美", "canvas_id": 95},
        {"position": [341.34, 229.00], "rectangle_size": [69.32, 58.00], "type": "font", "name": "丽", "canvas_id": 96},
        {"position": [244.59, 276.33], "rectangle_size": [56.81, 87.34], "type": "font", "name": "中", "canvas_id": 97},
        {"position": [309.66, 288.76], "rectangle_size": [50.68, 64.48], "type": "font", "name": "国", "canvas_id": 98}
    ],
    "params": {
        "coord_x": "870",
        "coord_y": "196",
        "coord_z": "78.312",
        "coord_theta": "-120.913"
    },
    "workspace_name": "在湖州看见美丽中国",
    "paper_pose": [0.4, 0.0, 0.0, 0, 0, 0],
    "brush_params": [0, 0, -0.12, 3.14159, 0, 0],
    "safe_height": 0.10,
    "brush_height": 0.02,
    "simulation_mode": true
}
JSONEOF
echo "  ✓ default_workspace.json 已创建"

# config.py
cat > misc/config.py << 'PYEOF'
# -*- coding: utf-8 -*-
SIMULATION_MODE = True
SAFE_HEIGHT = 0.10
BRUSH_HEIGHT = 0.02
BRUSH_PARAMS = [0, 0, -0.12, 3.14159, 0, 0]
PAPER_POSE = [0.4, 0.0, 0.0, 0, 0, 0]
COLUMN_INTERVAL = 150
TRAJECTORY_INTERVAL = 0.002
PYEOF
echo "  ✓ config.py 已创建"

# 7. 验证目录结构
echo -e "\n✅ 目录结构验证:"
find calligraphy_lib -type f -name "*.json" | head -10
find misc -type f -name "*.json" -o -name "*.py" | head -10

# 8. 启动 GUI
echo -e "\n🚀 启动书法 GUI..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "确保 Gazebo 已在另一个终端运行！"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
python2 calligraphy_robot_GUI.py
