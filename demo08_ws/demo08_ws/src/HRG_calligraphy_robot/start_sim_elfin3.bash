#!/bin/bash
# =====================================================
# 书法机器人仿真启动脚本 (Elfin3 + ROS Melodic)
# =====================================================

# 1. 加载环境
source ~/demo08_ws/devel/setup.bash

# 2. 启动 Gazebo 仿真环境（加载 Elfin3 模型）
echo "🔹 启动 Gazebo + Elfin3 模型..."
roslaunch elfin_gazebo elfin3_empty_world.launch &
GAZEBO_PID=$!

# 3. 等待 Gazebo 加载完成（首次运行可能需要更长时间下载模型）
echo "⏳ 等待 Gazebo 初始化 (10 秒)..."
sleep 10

# 4. 启动 MoveIt! 运动规划（不显示 RViz，节省资源）
echo "🔹 启动 MoveIt! 规划器..."
roslaunch elfin3_moveit_config moveit_planning_execution.launch display:=false &

# 5. 启动基础控制 API
echo "🔹 启动 elfin_basic_api..."
roslaunch elfin_basic_api elfin_basic_api.launch &

# 6. 等待所有节点就绪
echo "⏳ 等待 ROS 节点初始化 (5 秒)..."
sleep 5

# 7. 启动书法机器人 GUI
echo "🔹 启动书法控制界面..."
cd $(dirname $0)
python2 calligraphy_robot_GUI.py

# 8. 清理（当 GUI 关闭时）
echo "🔚 关闭仿真环境..."
kill $GAZEBO_PID 2>/dev/null
rosnode kill -a 2>/dev/null
