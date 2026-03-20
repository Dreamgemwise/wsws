#!/bin/bash
echo "╔══════════════════════════════════════════════════════╗"
echo "║  🔧 书法机器人完整配置修复 (含 FENCE_GAP)            ║"
echo "╚══════════════════════════════════════════════════════╝"

cd ~/demo08_ws/src/HRG_calligraphy_robot

# 1. 创建完整的 config.py
echo -e "\n📝 步骤 1: 创建完整的 config.py..."
cat > misc/config.py << 'PYEOF'
# -*- coding: utf-8 -*-
# Elfin3 书法机器人配置文件

# 仿真模式
SIMULATION_MODE = True

# 安全参数
SAFE_HEIGHT = 0.10
BRUSH_HEIGHT = 0.02
FENCE_GAP = 50
WORKSPACE_LIMIT = 0.5

# 毛笔标定 [dx, dy, dz, dr, dp, dy]
BRUSH_PARAMS = [0, 0, -0.12, 3.14159, 0, 0]

# 宣纸配置
PAPER_POSE = [0.4, 0.0, 0.0, 0, 0, 0]
COLUMN_INTERVAL = 150
ROW_INTERVAL = 150
PAPER_WIDTH = 500
PAPER_HEIGHT = 700
PAPER_MARGIN = 50

# 轨迹参数
TRAJECTORY_INTERVAL = 0.002
TRAJECTORY_SPEED = 0.05
LIFT_SPEED = 0.10
ACCELERATION = 0.02

# 坐标变换
COORD_SCALE = 1.0
COORD_OFFSET_X = 0.0
COORD_OFFSET_Y = 0.0
COORD_OFFSET_Z = 0.0
COORD_THETA = 0.0

# ROS 话题
ARM_CONTROLLER_TOPIC = "/elfin_arm_controller/command"
JOINT_STATE_TOPIC = "/elfin3_joint_states"
CART_PATH_TOPIC = "/elfin_basic_api/cart_path_goal"

# 文件路径
STROKE_LIB_PATH = "./calligraphy_lib/strokes"
FONT_LIB_PATH = "./calligraphy_lib/fonts"
CHAR_LIB_PATH = "./calligraphy_lib/characters"
WORKSPACE_LIB_PATH = "./calligraphy_lib/workspace"
CONFIG_PATH = "./misc"

# 调试选项
DEBUG_MODE = False
LOG_LEVEL = "INFO"
ENABLE_VISUALIZATION = True
PYEOF
echo "  ✓ config.py 已创建"

# 2. 验证参数
echo -e "\n✅ 验证配置参数..."
python2 << 'PYTEST'
import sys
sys.path.insert(0, './misc')
import config

required_params = [
    'FENCE_GAP', 'SAFE_HEIGHT', 'BRUSH_HEIGHT', 'BRUSH_PARAMS',
    'PAPER_POSE', 'COLUMN_INTERVAL', 'TRAJECTORY_INTERVAL',
    'SIMULATION_MODE', 'ARM_CONTROLLER_TOPIC'
]

missing = []
for param in required_params:
    if hasattr(config, param):
        print(f"  ✓ {param}: {getattr(config, param)}")
    else:
        print(f"  ❌ {param}: 缺失")
        missing.append(param)

if missing:
    print(f"\n⚠️  缺少参数：{missing}")
    exit(1)
else:
    print("\n🎉 所有必需参数已配置!")
    exit(0)
PYTEST

if [ $? -ne 0 ]; then
    echo "❌ 配置验证失败!"
    exit 1
fi

# 3. 复制上传的 JSON 文件到正确位置
echo -e "\n📁 步骤 2: 复制工作空间 JSON 文件..."
mkdir -p calligraphy_lib/workspace
cp ~/在湖州看见美丽中国.json calligraphy_lib/workspace/ 2>/dev/null && echo "  ✓ 在湖州看见美丽中国.json"
cp ~/妙笔生花.json calligraphy_lib/workspace/ 2>/dev/null && echo "  ✓ 妙笔生花.json"
cp ~/zhou.json calligraphy_lib/workspace/ 2>/dev/null && echo "  ✓ zhou.json"
cp ~/在湖州看见美丽中国 1.json calligraphy_lib/workspace/ 2>/dev/null && echo "  ✓ 在湖州看见美丽中国 1.json"

# 4. 更新 default_workspace.json
echo -e "\n📝 步骤 3: 更新 default_workspace.json..."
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
    "fence_gap": 50,
    "simulation_mode": true
}
JSONEOF
echo "  ✓ default_workspace.json 已更新"

# 5. 创建 misc/__init__.py (确保可以作为模块导入)
echo -e "\n📝 步骤 4: 创建模块初始化文件..."
cat > misc/__init__.py << 'PYEOF'
# -*- coding: utf-8 -*-
from . import config
PYEOF
echo "  ✓ __init__.py 已创建"

# 6. 启动 GUI
echo -e "\n🚀 启动书法 GUI..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "确保 Gazebo 已在另一个终端运行!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
python2 calligraphy_robot_GUI.py
