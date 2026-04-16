#include "wheel.h"
#include <cmath>
#include <algorithm>

using namespace godot;

Wheel::Wheel() {}
Wheel::~Wheel() {}

void Wheel::_ready() {
    // Create a downward raycast to detect ground contact
    raycast = memnew(RayCast3D);
    raycast->set_target_position(Vector3(0, -(suspension_rest_length + wheel_radius), 0));
    raycast->set_enabled(true);
    add_child(raycast);
}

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
    if (!tire_model.is_valid() || !raycast) {
        return;
    }

    // Ground detection via raycast
    is_on_ground = raycast->is_colliding();
    if (!is_on_ground) {
        fx = 0.0;
        fy = 0.0;
        suspension_force = 0.0;
        return;
    }

    // Suspension: spring-damper from raycast hit distance
    Vector3 collision_point = raycast->get_collision_point();
    double ground_dist = get_global_position().y - collision_point.y - wheel_radius;
    double new_length = std::clamp(ground_dist, 0.0, suspension_rest_length);
    double compression = suspension_rest_length - new_length;
    double susp_velocity = (new_length - suspension_current_length) / dt;
    suspension_current_length = new_length;

    double spring = suspension_stiffness * compression;
    double damper = -suspension_damping * susp_velocity;
    suspension_force = std::max(0.0, spring + damper);

    // Use suspension force as vertical load for tire model
    double vertical_load = suspension_force;

    // Wheel directions (accounting for steer)
    Transform3D wheel_transform = get_global_transform();
    Vector3 forward = -wheel_transform.basis.get_column(2);
    Vector3 right = wheel_transform.basis.get_column(0);

    if (std::abs(steer_angle) > 0.001) {
        forward = forward.rotated(Vector3(0, 1, 0), steer_angle);
        right = right.rotated(Vector3(0, 1, 0), steer_angle);
    }

    // Longitudinal slip
    double wheel_speed = angular_velocity * wheel_radius;
    double vx = body_velocity.dot(forward);
    double slip_ratio = 0.0;
    double min_speed = 0.1;
    if (std::abs(vx) > min_speed || std::abs(wheel_speed) > min_speed) {
        double denom = std::max(std::abs(vx), std::abs(wheel_speed));
        slip_ratio = (wheel_speed - vx) / denom;
    }
    slip_ratio = std::clamp(slip_ratio, -1.0, 1.0);

    // Lateral slip
    double vy = body_velocity.dot(right);
    double slip_angle = 0.0;
    if (std::abs(vx) > 0.5) {
        slip_angle = atan2(vy, std::abs(vx));
    }

    // Simple traction control: limit slip_ratio to keep tire near peak grip
    double max_slip = 0.15;
    double effective_throttle = throttle_torque;
    if (std::abs(slip_ratio) > max_slip && throttle_torque > 0.0) {
        // Reduce throttle proportionally to excess slip
        double slip_excess = (std::abs(slip_ratio) - max_slip) / (1.0 - max_slip);
        effective_throttle = throttle_torque * (1.0 - std::clamp(slip_excess, 0.0, 0.9));
    }

    // Tire forces from Pacejka
    tire_model->calculate_combined_forces(
        slip_ratio, slip_angle,
        vertical_load, ground_friction,
        fx, fy
    );

    // Wheel spin
    double net_torque = effective_throttle - brake_torque * (angular_velocity > 0 ? 1.0 : -1.0) - fx * wheel_radius;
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
