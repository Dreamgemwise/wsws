#!/bin/bash
set -e

echo "╔══════════════════════════════════════════════════════╗"
echo "║  🔧 修复 PID 参数并重启仿真                          ║"
echo "╚══════════════════════════════════════════════════════╝"

cd ~/demo08_ws

# 1. 创建控制器配置文件
echo -e "\n📝 步骤 1: 创建控制器配置..."
mkdir -p src/elfin_robot/elfin_gazebo/config

cat > src/elfin_robot/elfin_gazebo/config/elfin3_control.yaml << 'YAML'
joint_state_controller:
  type: joint_state_controller/JointStateController
  publish_rate: 50

elfin_arm_controller:
  type: position_controllers/JointTrajectoryController
  joints: 
    - elfin_joint1
    - elfin_joint2
    - elfin_joint3
    - elfin_joint4
    - elfin_joint5
    - elfin_joint6
  
  constraints:
    goal_time: 0.6
    stopped_velocity_tolerance: 0.05

  stop_trajectory_duration: 0.5
  state_publish_rate: 25
  action_monitor_rate: 10

gazebo_ros_control:
  pid_gains:
    elfin_joint1: {p: 100.0, i: 0.0, d: 10.0}
    elfin_joint2: {p: 100.0, i: 0.0, d: 10.0}
    elfin_joint3: {p: 100.0, i: 0.0, d: 10.0}
    elfin_joint4: {p: 50.0, i: 0.0, d: 5.0}
    elfin_joint5: {p: 30.0, i: 0.0, d: 3.0}
    elfin_joint6: {p: 30.0, i: 0.0, d: 3.0}
YAML

echo "  ✓ 控制器配置已创建"

# 2. 修改 launch 文件加载配置
echo -e "\n🔧 步骤 2: 修改 launch 文件..."
cat > src/elfin_robot/elfin_gazebo/launch/elfin3_empty_world.launch << 'LAUNCH'
<?xml version="1.0"?>
<launch>
  <param name="robot_description" 
         command="$(find xacro)/xacro '$(find elfin_description)/urdf/elfin3.urdf.xacro'"/>

  <rosparam file="$(find elfin_gazebo)/config/elfin3_control.yaml" command="load"/>

  <include file="$(find gazebo_ros)/launch/empty_world.launch">
    <arg name="paused" value="false"/>
    <arg name="use_sim_time" value="true"/>
    <arg name="gui" value="true"/>
  </include>

  <node name="urdf_spawner" pkg="gazebo_ros" type="spawn_model"
        args="-urdf -param robot_description -model elfin3 -x 0 -y 0 -z 0.5"/>

  <node name="robot_state_publisher" pkg="robot_state_publisher" 
        type="robot_state_publisher" output="screen"/>

  <node name="controller_spawner" pkg="controller_manager" 
        type="spawner" respawn="false" output="screen"
        args="--timeout 30 joint_state_controller elfin_arm_controller"/>

  <node name="fake_calib" pkg="rostopic" type="rostopic"
        args="pub /calibrated std_msgs/Bool true --once"/>
</launch>
LAUNCH

echo "  ✓ Launch 文件已更新"

# 3. 重新编译
echo -e "\n📦 步骤 3: 重新编译..."
rm -rf build/ devel/
catkin_make -j4 >/dev/null 2>&1
source devel/setup.bash

# 4. 清理
echo -e "\n🧹 步骤 4: 清理旧进程..."
killall -9 gzserver gzclient rosmaster 2>/dev/null || true

# 5. 启动
echo -e "\n🚀 步骤 5: 启动仿真..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "观察要点:"
echo "  ✓ 机械臂应稳定站立（不倒塌！）"
echo "  ✓ PID 参数应为非零值"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "按 Enter 启动..."
read

export LIBGL_ALWAYS_SOFTWARE=1
roslaunch elfin_gazebo elfin3_empty_world.launch
