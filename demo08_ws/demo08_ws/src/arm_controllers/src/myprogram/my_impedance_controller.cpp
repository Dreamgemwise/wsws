#include <controller_interface/controller.h>
#include <hardware_interface/joint_command_interface.h>
#include <pluginlib/class_list_macros.h>
#include <ros/node_handle.h>
#include <ros/subscriber.h>
#include <std_msgs/Float64MultiArray.h>
#include <geometry_msgs/WrenchStamped.h>
#include <kdl/chain.hpp>
#include <kdl/chaindynparam.hpp>
#include <kdl/chainfksolverpos_recursive.hpp>
#include <kdl/tree.hpp>
#include <kdl_parser/kdl_parser.hpp>
#include <urdf/model.h>
#include <eigen3/Eigen/Dense>
#include <fstream>
#include <cmath>

namespace arm_controllers {

class MyImpedanceController : public controller_interface::Controller<hardware_interface::EffortJointInterface>
{
public:
    ~MyImpedanceController() override
    {
        sub_joint_cmd_.shutdown();
        sub_ft_sensor_.shutdown();
        if (data_log_.is_open()) {
            data_log_.close();
            ROS_INFO("Data log file closed");
        }
    }

    bool init(hardware_interface::EffortJointInterface* hw, ros::NodeHandle& n) override
    {
        // 1. 初始化关节参数
        if (!n.getParam("joints", joint_names_)) {
            ROS_ERROR("Failed to get 'joints' parameter");
            return false;
        }
        n_joints_ = joint_names_.size();
        if (n_joints_ == 0) {
            ROS_ERROR("No joints specified");
            return false;
        }

        // 2. 获取关节控制句柄
        for (const auto& name : joint_names_) {
            try {
                joints_.push_back(hw->getHandle(name));
            } catch (const hardware_interface::HardwareInterfaceException& e) {
                ROS_ERROR_STREAM("Failed to get joint handle: " << e.what());
                return false;
            }
        }

        // 3. 加载URDF模型
        urdf::Model urdf_model;
        if (!urdf_model.initParam("robot_description")) {
            ROS_ERROR("Failed to load URDF model");
            return false;
        }

        // 4. 构建KDL运动链
        KDL::Tree kdl_tree;
        if (!kdl_parser::treeFromUrdfModel(urdf_model, kdl_tree)) {
            ROS_ERROR("Failed to build KDL tree");
            return false;
        }
        std::string root_link, tip_link;
        if (!n.getParam("root_link", root_link) || !n.getParam("tip_link", tip_link)) {
            ROS_ERROR("Failed to get root/tip link parameters");
            return false;
        }
        if (!kdl_tree.getChain(root_link, tip_link, kdl_chain_)) {
            ROS_ERROR_STREAM("Failed to get KDL chain from " << root_link << " to " << tip_link);
            return false;
        }

        // 5. 初始化动力学求解器
        gravity_ = KDL::Vector(0, 0, -9.81);
        fk_solver_.reset(new KDL::ChainFkSolverPos_recursive(kdl_chain_));
        id_solver_.reset(new KDL::ChainDynParam(kdl_chain_, gravity_));

        // 6. 加载阻抗控制参数
        if (!loadImpedanceParams(n)) {
            return false;
        }

        // 7. 初始化订阅者
        sub_joint_cmd_ = n.subscribe("joint_command", 1, &MyImpedanceController::jointCmdCB, this);
        sub_ft_sensor_ = n.subscribe("/ft_sensor/data", 1, &MyImpedanceController::ftSensorCB, this);

        // 8. 初始化数据日志
        std::string log_path;
        if (n.getParam("log_path", log_path)) {
            data_log_.open(log_path, std::ios::out | std::ios::trunc);
            if (data_log_.is_open()) {
                data_log_ << "time,q_cmd,q_actual,tau_cmd,force_x,force_y" << std::endl;
            } else {
                ROS_WARN("Failed to open log file: %s", log_path.c_str());
            }
        }

        ROS_INFO("MyImpedanceController initialized successfully");
        return true;
    }

    void starting(const ros::Time& time) override
    {
        // 初始化关节状态
        for (size_t i = 0; i < n_joints_; ++i) {
            q_actual_(i) = joints_[i].getPosition();
            q_cmd_(i) = q_actual_(i);  // 初始命令为当前位置
            q_dot_(i) = 0.0;
        }
        last_update_time_ = time;
    }

    void update(const ros::Time& time, const ros::Duration& period) override
    {
        const double dt = period.toSec();
        if (dt <= 0) return;

        // 1. 更新关节状态
        updateJointStates();

        // 2. 计算阻抗控制力矩
        computeImpedanceTorque(dt);

        // 3. 执行力矩命令
        for (size_t i = 0; i < n_joints_; ++i) {
            joints_[i].setCommand(tau_cmd_(i));
        }

        // 4. 日志记录
        logData(time);
    }

private:
    // 关节状态与命令
    std::vector<std::string> joint_names_;
    std::vector<hardware_interface::JointHandle> joints_;
    size_t n_joints_;
    Eigen::VectorXd q_actual_, q_cmd_, q_dot_;
    Eigen::VectorXd tau_cmd_;

    // KDL组件
    KDL::Chain kdl_chain_;
    KDL::Vector gravity_;
    std::unique_ptr<KDL::ChainFkSolverPos_recursive> fk_solver_;
    std::unique_ptr<KDL::ChainDynParam> id_solver_;

    // 阻抗参数
    Eigen::MatrixXd Md_;  // 期望惯性
    Eigen::MatrixXd Bd_;  // 期望阻尼
    Eigen::MatrixXd Kd_;  // 期望刚度

    // 传感器数据
    KDL::Wrench ft_meas_;  // 力传感器数据
    ros::Time last_update_time_;

    // ROS通信
    ros::Subscriber sub_joint_cmd_;
    ros::Subscriber sub_ft_sensor_;
    std::ofstream data_log_;

    // 加载阻抗控制参数
    bool loadImpedanceParams(ros::NodeHandle& n)
    {
        // 初始化参数矩阵
        Md_.setIdentity(n_joints_, n_joints_);
        Bd_.setIdentity(n_joints_, n_joints_);
        Kd_.setIdentity(n_joints_, n_joints_);

        // 从参数服务器加载参数
        std::vector<double> md, bd, kd;
        if (n.getParam("Md", md) && md.size() == n_joints_) {
            for (size_t i = 0; i < n_joints_; ++i) Md_(i, i) = md[i];
        } else {
            ROS_ERROR("Invalid or missing 'Md' parameter");
            return false;
        }

        if (n.getParam("Bd", bd) && bd.size() == n_joints_) {
            for (size_t i = 0; i < n_joints_; ++i) Bd_(i, i) = bd[i];
        } else {
            ROS_ERROR("Invalid or missing 'Bd' parameter");
            return false;
        }

        if (n.getParam("Kd", kd) && kd.size() == n_joints_) {
            for (size_t i = 0; i < n_joints_; ++i) Kd_(i, i) = kd[i];
        } else {
            ROS_ERROR("Invalid or missing 'Kd' parameter");
            return false;
        }

        // 初始化状态向量
        q_actual_.resize(n_joints_);
        q_cmd_.resize(n_joints_);
        q_dot_.resize(n_joints_);
        tau_cmd_.resize(n_joints_);

        return true;
    }

    // 更新关节状态
    void updateJointStates()
    {
        for (size_t i = 0; i < n_joints_; ++i) {
            double q_prev = q_actual_(i);
            q_actual_(i) = joints_[i].getPosition();
            q_dot_(i) = (q_actual_(i) - q_prev) / (ros::Time::now() - last_update_time_).toSec();
        }
        last_update_time_ = ros::Time::now();
    }

    // 计算阻抗控制力矩
    void computeImpedanceTorque(double dt)
    {
        // 位置误差
        Eigen::VectorXd q_err = q_cmd_ - q_actual_;
        
        // 速度误差（假设期望速度为0）
        Eigen::VectorXd q_dot_err = -q_dot_;

        // 阻抗控制律: τ = M_d * q_ddot_cmd + B_d * q_dot_err + K_d * q_err
        // 简化：假设加速度指令为0（可根据需要扩展）
        tau_cmd_ = Bd_ * q_dot_err + Kd_ * q_err;

        // 力反馈补偿（可选）
        // tau_cmd_ += forceCompensation();
    }

    // 关节命令回调
    void jointCmdCB(const std_msgs::Float64MultiArrayConstPtr& msg)
    {
        if (msg->data.size() != n_joints_) {
            ROS_ERROR_STREAM("Joint command size mismatch: expected " << n_joints_ << ", got " << msg->data.size());
            return;
        }
        for (size_t i = 0; i < n_joints_; ++i) {
            q_cmd_(i) = msg->data[i];
        }
    }

    // 力传感器数据回调
    void arm_controllers::MyImpedanceController::ftSensorCB(const WrenchStampedConstPtr& msg)
    {
        ft_meas_.force(0) = msg->wrench.force.x;
        ft_meas_.force(1) = msg->wrench.force.y;
        ft_meas_.force(2) = msg->wrench.force.z;
        ft_meas_.torque(0) = msg->wrench.torque.x;
        ft_meas_.torque(1) = msg->wrench.torque.y;
        ft_meas_.torque(2) = msg->wrench.torque.z;
    }

    // 数据日志记录
    void logData(const ros::Time& time)
    {
        if (data_log_.is_open()) {
            data_log_ << time.toSec() << ",";
            for (size_t i = 0; i < n_joints_; ++i) {
                data_log_ << q_cmd_(i) << "," << q_actual_(i) << "," << tau_cmd_(i) << ",";
            }
            data_log_ << ft_meas_.force.x() << "," << ft_meas_.force.y() << std::endl;
        }
    }
};

}  // namespace arm_controllers

PLUGINLIB_EXPORT_CLASS(arm_controllers::MyImpedanceController, controller_interface::ControllerBase)
