#! /bin/bash

gnome-terminal --window -e "roslaunch elfin5_moveit_config moveit_planning_execution.launch display:=false" \
--tab -e "roslaunch elfin_basic_api elfin_basic_api.launch" \
--tab -e "python calligraphy_robot_GUI.py"