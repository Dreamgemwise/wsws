// 完全沿用原文件的头文件依赖（保证兼容性）
#include <ros/ros.h>
#include <controller_interface/controller.h>
#include <hardware_interface/joint_command_interface.h>
#include <pluginlib/class_list_macros.h>
#include <pinocchio/parsers/urdf.hpp>
#include <pinocchio/algorithm/kinematics.hpp>
#include <pinocchio/algorithm/jacobian.hpp>
#include <Eigen/Dense>
#include <angles/angles.h>

// 沿用原文件的命名空间（保证插件注册一致）
namespace arm_controllers
{
// 类名仿照原文件风格，简化为SimpleImpedanceController
class SimpleImpedanceController : public controller_interface::Controller<hardware_interface::EffortJointInterface>
{
public:
    // 析构函数（原文件风格）
    ~SimpleImpedanceController() {}

    // 初始化函数：完全仿照原文件的参数加载、关节句柄获取逻辑
    bool init(hardware_interface::EffortJointInterface* hw, ros::NodeHandle& n) override
    {
        // ========== 1. 加载关节名（和原文件一致的参数加载方式） ==========
        if (!n.getParam("joints", joint_names_))
        {
            ROS_ERROR("[SimpleImpedance] 未找到参数 'joints'");
            return false;
        }
        n_joints_ = joint_names_.size();
        if (n_joints_ == 0)
        {
            ROS_ERROR("[SimpleImpedance] 关节名列表为空");
            return false;
        }

        // ========== 2. 获取关节硬件句柄（和原文件一致） ==========
        for (size_t i = 0; i < n_joints_; ++i)
        {
            try
            {
                joints_.push_back(hw->getHandle(joint_names_[i]));
            }
            catch (const hardware_interface::HardwareInterfaceException& e)
            {
                ROS_ERROR_STREAM("[SimpleImpedance] 获取关节" << joint_names_[i] << "句柄失败: " << e.what());
                return false;
            }
        }

        // ========== 3. 加载阻抗核心参数（最简M-B-K，仿照原文件param加载方式） ==========
        double Md, Bd, Kd;
        n.param("Md", Md, 2.0);   // 期望质量（默认2kg）
        n.param("Bd", Bd, 10.0);  // 期望阻尼（默认10 N·s/m）
        n.param("Kd", Kd, 50.0);  // 期望刚度（默认50 N/m）
        // 2D笛卡尔空间阻抗矩阵（对角，最简版）
        Md_ << Md, 0.0, 0.0, Md;
        Bd_ << Bd, 0.0, 0.0, Bd;
        Kd_ << Kd, 0.0, 0.0, Kd;

        // ========== 4. Pinocchio模型加载（和原文件一致的URDF加载逻辑） ==========
        std::string urdf_path;
        // 优先读取参数，默认值沿用原仓库的URDF路径（需根据实际修改）
        n.param("urdf_path", urdf_path, std::string("$(find gem_description)/urdf/gem_arm.urdf"));
        pinocchio::urdf::buildModel(urdf_path, model_);
        data_ = pinocchio::Data(model_);

        // ========== 5. 期望末端位置（仿照原文件的目标位置参数） ==========
        n.param("x_des", x_des_(0), 0.3);  // x轴目标
        n.param("y_des", x_des_(1), 0.2);  // y轴目标
        x_des_(2) = 0.0;                   // 2D控制，z轴固定

        ROS_INFO("[SimpleImpedance] 最简阻抗控制器初始化成功");
        return true;
    }

    // 启动函数：初始化关节状态（和原文件一致）
    void starting(const ros::Time& time) override
    {
        q_.resize(n_joints_);
        dq_.resize(n_joints_);
        for (size_t i = 0; i < n_joints_; ++i)
        {
            q_[i] = joints_[i].getPosition();
            dq_[i] = joints_[i].getVelocity();
        }
        // 初始化正运动学（原文件核心逻辑）
        pinocchio::forwardKinematics(model_, data_, q_, dq_);
    }

    // 更新函数：核心阻抗控制逻辑（最简版，保留原文件框架）
    void update(const ros::Time& time, const ros::Duration& period) override
    {
        // ========== 1. 读取当前关节状态（和原文件一致） ==========
        for (size_t i = 0; i < n_joints_; ++i)
        {
            q_[i] = joints_[i].getPosition();
            dq_[i] = joints_[i].getVelocity();
        }

        // ========== 2. Pinocchio计算末端雅克比/位置（原文件核心Kinematics逻辑） ==========
        const int ee_frame_id = model_.getFrameId("link_ee");  // 末端连杆名（需和URDF一致）
        pinocchio::forwardKinematics(model_, data_, q_, dq_);
        pinocchio::updateFramePlacement(model_, data_, ee_frame_id);
        // 计算6D雅克比，截取前2维做2D控制
        pinocchio::computeFrameJacobian(model_, data_, q_, ee_frame_id, J_);
        Eigen::Matrix<double, 2, Eigen::Dynamic> J_2d = J_.topRows(2);

        // ========== 3. 计算末端当前位置/速度 ==========
        Eigen::Vector3d x_current = data_.oMf[ee_frame_id].translation();
        Eigen::Vector2d x_cur_2d(x_current(0), x_current(1));
        Eigen::Vector2d dx_cur_2d = J_2d * dq_;

        // ========== 4. 最简阻抗律（无外力，仅位置/速度跟踪） ==========
        Eigen::Vector2d dx_des_2d(0.0, 0.0);  // 期望速度为0（保持目标点）
        Eigen::Vector2d x_err = x_des_.topRows(2) - x_cur_2d;
        Eigen::Vector2d dx_err = dx_des_2d - dx_cur_2d;
        Eigen::Vector2d F_imp = Bd_ * dx_err + Kd_ * x_err;  // 忽略加速度项（最简）

        // ========== 5. 笛卡尔力转关节力矩（原文件核心映射逻辑） ==========
        Eigen::VectorXd tau_cmd = J_2d.transpose() * F_imp;

        // ========== 6. 下发力矩指令（和原文件一致） ==========
        for (size_t i = 0; i < n_joints_; ++i)
        {
            joints_[i].setCommand(tau_cmd(i));
        }
    }

private:
    // 所有成员变量仿照原文件命名风格（保证一致性）
    std::vector<std::string> joint_names_;
    std::vector<hardware_interface::JointHandle> joints_;
    size_t n_joints_;

    // Pinocchio相关（原文件核心依赖）
    pinocchio::Model model_;
    pinocchio::Data data_;
    Eigen::Matrix<double, 6, Eigen::Dynamic> J_;  // 末端雅克比

    // 关节状态（原文件核心变量）
    Eigen::VectorXd q_, dq_;

    // 阻抗参数（最简版）
    Eigen::Matrix2d Md_, Bd_, Kd_;
    Eigen::Vector3d x_des_;  // 期望末端位置
};

// 插件注册：仿照原文件的PLUGINLIB_EXPORT_CLASS格式
PLUGINLIB_EXPORT_CLASS(arm_controllers::SimpleImpedanceController, controller_interface::ControllerBase)

}  // namespace arm_controllers
