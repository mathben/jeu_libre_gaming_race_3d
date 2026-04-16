#include "wheel.h"
#include <cmath>
#include <algorithm>

using namespace godot;

Wheel::Wheel() {}
Wheel::~Wheel() {}

void Wheel::_bind_methods() {
    ClassDB::bind_method(D_METHOD("get_suspension_force"), &Wheel::get_suspension_force);
    ClassDB::bind_method(D_METHOD("get_fx"), &Wheel::get_fx);
    ClassDB::bind_method(D_METHOD("get_fy"), &Wheel::get_fy);
    ClassDB::bind_method(D_METHOD("get_is_on_ground"), &Wheel::get_is_on_ground);
    ClassDB::bind_method(D_METHOD("get_angular_velocity"), &Wheel::get_angular_velocity);
    ClassDB::bind_method(D_METHOD("get_rpm"), &Wheel::get_rpm);
    ClassDB::bind_method(D_METHOD("set_steer_angle", "angle"), &Wheel::set_steer_angle);
    ClassDB::bind_method(D_METHOD("set_tire_model", "model"), &Wheel::set_tire_model);
    ClassDB::bind_method(D_METHOD("set_suspension_rest_length", "val"), &Wheel::set_suspension_rest_length);
    ClassDB::bind_method(D_METHOD("get_suspension_rest_length"), &Wheel::get_suspension_rest_length);
    ClassDB::bind_method(D_METHOD("set_suspension_stiffness", "val"), &Wheel::set_suspension_stiffness);
    ClassDB::bind_method(D_METHOD("get_suspension_stiffness"), &Wheel::get_suspension_stiffness);
    ClassDB::bind_method(D_METHOD("set_suspension_damping", "val"), &Wheel::set_suspension_damping);
    ClassDB::bind_method(D_METHOD("get_suspension_damping"), &Wheel::get_suspension_damping);
    ClassDB::bind_method(D_METHOD("set_wheel_radius", "val"), &Wheel::set_wheel_radius);
    ClassDB::bind_method(D_METHOD("get_wheel_radius"), &Wheel::get_wheel_radius);

    ADD_GROUP("Suspension", "suspension_");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "suspension_rest_length"), "set_suspension_rest_length", "get_suspension_rest_length");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "suspension_stiffness"), "set_suspension_stiffness", "get_suspension_stiffness");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "suspension_damping"), "set_suspension_damping", "get_suspension_damping");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "wheel_radius"), "set_wheel_radius", "get_wheel_radius");
}

void Wheel::update_physics(
    double dt, double throttle_torque, double brake_torque,
    Vector3 body_velocity, double vertical_load_hint
) {
    if (!tire_model.is_valid()) {
        return;
    }

    Transform3D wheel_transform = get_global_transform();
    Vector3 forward = -wheel_transform.basis.get_column(2);
    Vector3 right = wheel_transform.basis.get_column(0);

    if (std::abs(steer_angle) > 0.001) {
        forward = forward.rotated(Vector3(0, 1, 0), steer_angle);
        right = right.rotated(Vector3(0, 1, 0), steer_angle);
    }

    double wheel_speed = angular_velocity * wheel_radius;
    double vx = body_velocity.dot(forward);
    double slip_ratio = 0.0;
    if (std::abs(vx) > 0.5 || std::abs(wheel_speed) > 0.5) {
        slip_ratio = (wheel_speed - vx) / std::max(std::abs(vx), std::abs(wheel_speed));
    }
    slip_ratio = std::clamp(slip_ratio, -1.0, 1.0);

    double vy = body_velocity.dot(right);
    double slip_angle = 0.0;
    if (std::abs(vx) > 1.0) {
        slip_angle = atan2(vy, std::abs(vx));
    }

    tire_model->calculate_combined_forces(
        slip_ratio, slip_angle,
        vertical_load_hint, ground_friction,
        fx, fy
    );

    double net_torque = throttle_torque - brake_torque * (angular_velocity > 0 ? 1.0 : -1.0) - fx * wheel_radius;
    double wheel_inertia = 0.5 * wheel_mass * wheel_radius * wheel_radius;
    angular_velocity += (net_torque / wheel_inertia) * dt;

    if (brake_torque > 0.0 && std::abs(angular_velocity) < 0.1 && std::abs(throttle_torque) < 0.1) {
        angular_velocity = 0.0;
    }
}

double Wheel::get_suspension_force() const { return suspension_force; }
double Wheel::get_fx() const { return fx; }
double Wheel::get_fy() const { return fy; }
bool Wheel::get_is_on_ground() const { return is_on_ground; }
double Wheel::get_angular_velocity() const { return angular_velocity; }
double Wheel::get_rpm() const { return std::abs(angular_velocity) * 60.0 / (2.0 * Math_PI); }
void Wheel::set_steer_angle(double angle) { steer_angle = angle; }
void Wheel::set_tire_model(const Ref<TireModel> &model) { tire_model = model; }
void Wheel::set_suspension_rest_length(double val) { suspension_rest_length = val; }
double Wheel::get_suspension_rest_length() const { return suspension_rest_length; }
void Wheel::set_suspension_stiffness(double val) { suspension_stiffness = val; }
double Wheel::get_suspension_stiffness() const { return suspension_stiffness; }
void Wheel::set_suspension_damping(double val) { suspension_damping = val; }
double Wheel::get_suspension_damping() const { return suspension_damping; }
void Wheel::set_wheel_radius(double val) { wheel_radius = val; }
double Wheel::get_wheel_radius() const { return wheel_radius; }
