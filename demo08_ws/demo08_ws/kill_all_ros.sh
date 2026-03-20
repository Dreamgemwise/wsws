#!/bin/bash
echo "╔══════════════════════════════════════════════════════╗"
echo "║  🔴 强制清理所有 ROS/Gazebo/书法机器人进程          ║"
echo "╚══════════════════════════════════════════════════════╝"

# 1. 杀死进程
echo -e "\n🔴 终止进程..."
killall -9 roslaunch rosmaster rosout gzserver gzclient 2>/dev/null
killall -9 python2 2>/dev/null
pkill -9 -f "elfin" 2>/dev/null
pkill -9 -f "calligraphy" 2>/dev/null
pkill -9 -f "robot_state_publisher" 2>/dev/null
pkill -9 -f "controller_spawner" 2>/dev/null

sleep 2

# 2. 清理缓存
echo -e "\n🧹 清理缓存..."
rm -rf ~/.ros/log/* 2>/dev/null
rm -rf /tmp/ros* 2>/dev/null
rm -rf ~/.gazebo/models/elfin* 2>/dev/null

# 3. 验证
echo -e "\n✅ 验证清理结果:"
REMAINING=$(ps aux | grep -E "(roslaunch|rosmaster|gzserver|calligraphy)" | grep -v grep | wc -l)

if [ $REMAINING -eq 0 ]; then
    echo "  ✅ 所有进程已清理干净！"
else
    echo "  ⚠️  仍有 $REMAINING 个残留进程:"
    ps aux | grep -E "(roslaunch|rosmaster|gzserver|calligraphy)" | grep -v grep
    echo -e "\n  尝试二次清理..."
    killall -9 -r ".*" 2>/dev/null
fi

echo -e "\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ 清理完成！可以重新启动"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
