#!/bin/bash
echo "🔧 修复 IF_ACTUAL 配置缺失"
echo "=========================="

cd ~/demo08_ws/src/HRG_calligraphy_robot

# 1. 检查是否已有 IF_ACTUAL
if grep -q "IF_ACTUAL" misc/config.py 2>/dev/null; then
    echo "  ✓ IF_ACTUAL 已存在"
else
    echo "  📝 添加 IF_ACTUAL..."
    cat >> misc/config.py << 'PY'

# Robot configuration flags
IF_ACTUAL = False  # False=仿真模式，True=真机模式

# DH parameters for Elfin3 (单位：米，弧度)
DH_params = [
    [0, 0, 0.1925, 0, -1.5708, 0],
    [0, 0, 0, 0, 1.5708, 0],
    [0, 0.266, 0, 0, -1.5708, 0],
    [0, 0, 0.324, 0, 1.5708, 0],
    [0, 0, 0, 0, -1.5708, 0],
    [0, 0, 0.1565, 0, 0, 0]
]

# 坐标变换参数（从上传的 JSON 文件提取）
COORD_X_DEFAULT = 870
COORD_Y_DEFAULT = 196
COORD_Z_DEFAULT = 78.312
COORD_THETA_DEFAULT = -120.913
PY
    echo "  ✓ 配置已添加"
fi

# 2. 验证配置
echo -e "\n✅ 验证配置:"
python2 -c "
import sys
sys.path.insert(0, './misc')
import config
print('  IF_ACTUAL:', getattr(config, 'IF_ACTUAL', 'MISSING'))
print('  DH_params:', '存在' if hasattr(config, 'DH_params') else '缺失')
"

# 3. 重启 GUI
echo -e "\n🔄 重启 GUI..."
pkill -f "python2.*calligraphy_robot_GUI" 2>/dev/null
sleep 2
python2 calligraphy_robot_GUI.py &
echo "  ✓ GUI 已启动"
