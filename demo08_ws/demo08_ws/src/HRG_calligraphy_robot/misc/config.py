# -*- coding: utf-8 -*-
SIMULATION_MODE = True
SAFE_HEIGHT = 0.10
BRUSH_HEIGHT = 0.02
FENCE_GAP = 50
WORKSPACE_LIMIT = 0.5
BRUSH_PARAMS = [0, 0, -0.12, 3.14159, 0, 0]
PAPER_POSE = [0.4, 0.0, 0.0, 0, 0, 0]
COLUMN_INTERVAL = 150
ROW_INTERVAL = 150
PAPER_WIDTH = 500
PAPER_HEIGHT = 700
PAPER_MARGIN = 50
TRAJECTORY_INTERVAL = 0.002
TRAJECTORY_SPEED = 0.05
LIFT_SPEED = 0.10
ACCELERATION = 0.02
COORD_SCALE = 1.0
COORD_OFFSET_X = 0.0
COORD_OFFSET_Y = 0.0
COORD_OFFSET_Z = 0.0
COORD_THETA = 0.0
ARM_CONTROLLER_TOPIC = "/elfin_arm_controller/command"
JOINT_STATE_TOPIC = "/elfin3_joint_states"
CART_PATH_TOPIC = "/elfin_basic_api/cart_path_goal"
STROKE_LIB_PATH = "./calligraphy_lib/strokes"
FONT_LIB_PATH = "./calligraphy_lib/fonts"
CHAR_LIB_PATH = "./calligraphy_lib/characters"
WORKSPACE_LIB_PATH = "./calligraphy_lib/workspace"
CONFIG_PATH = "./misc"
DEBUG_MODE = False
LOG_LEVEL = "INFO"
ENABLE_VISUALIZATION = True

# 笔架/砚台位置参数 [x, y, z, roll, pitch, yaw]
PEN_SHELF_PARAMS = [0.2, -0.3, 0.15, 0, 0, 0]
INK_POT_PARAMS = [0.25, -0.3, 0.12, 0, 0, 0]

# Robot configuration flags
IF_ACTUAL = False  # False=仿真模式，True=真机模式
DH_params = [
    [0, 0, 0.1925, 0, -1.5708, 0],
    [0, 0, 0, 0, 1.5708, 0],
    [0, 0.266, 0, 0, -1.5708, 0],
    [0, 0, 0.324, 0, 1.5708, 0],
    [0, 0, 0, 0, -1.5708, 0],
    [0, 0, 0.1565, 0, 0, 0]
]
