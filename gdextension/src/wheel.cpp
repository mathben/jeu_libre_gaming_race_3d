#include "wheel.h"
#include <godot_cpp/variant/utility_functions.hpp>
#include <cmath>
#include <algorithm>

using namespace godot;

Wheel::Wheel() {
    susp.K = 55000.0;
    susp.xMax = 0.5;
    susp.packers = -0.5;
    susp.bump.C1 = 5000.0; susp.bump.C2 = 3000.0; susp.bump.v1 = 0.5; susp.bump.b1 = 0.0;
    susp.rebound.C1 = 4000.0; susp.rebound.C2 = 2500.0; susp.rebound.v1 = 0.5; susp.rebound.b1 = 0.0;
    susp.init();
}

Wheel::~Wheel() {}

void Wheel::_ready() {
    raycast = memnew(RayCast3D);
    raycast->set_target_position(Vector3(0, -(susp.xMax + wheel_radius + 0.1), 0));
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
    if (!tire_model.is_valid() || !raycast || !is_inside_tree() || !raycast->is_inside_tree()) {
        return;
    }

    // Ground detection via raycast
    is_on_ground = raycast->is_colliding();
    if (!is_on_ground) {
        fx = 0.0;
        fy = 0.0;
        susp.force = 0.0;
        return;
    }

    // Suspension travel from raycast
    Vector3 collision_point = raycast->get_collision_point();
    double ground_dist = get_global_position().y - collision_point.y - wheel_radius;
    double prev_x = susp.x;
    susp.x = ground_dist - susp.xMax;  // 0 = fully extended, negative = compressed

    // Velocity with first-frame protection (avoid massive spike on init)
    double raw_v = (susp.x - prev_x) / dt;
    susp.v = std::clamp(raw_v, -2.0, 2.0);  // cap at 2 m/s to prevent bounce
    susp.update();

    // Vertical load = suspension force + ARB contribution
    double vertical_load = susp.force + axle_fz;
    if (vertical_load < 0.0) vertical_load = 0.0;

    // Wheel directions (accounting for steer)
    Transform3D wheel_transform = get_global_transform();
    Vector3 forward = -wheel_transform.basis.get_column(2);
    Vector3 right = wheel_transform.basis.get_column(0);

    if (std::abs(steer_angle) > 0.001) {
        forward = forward.rotated(Vector3(0, 1, 0), steer_angle);
        right = right.rotated(Vector3(0, 1, 0), steer_angle);
    }

    // Compute slip components (Speed Dreams convention)
    double sx = 0.0;
    double sy = 0.0;

    double wheel_speed = angular_velocity * wheel_radius;
    double vx = body_velocity.dot(forward);
    double vy = body_velocity.dot(right);
    double speed = body_velocity.length();

    // Longitudinal slip — use max of vx and wheel_speed as denominator
    if (std::abs(vx) > 1.0 || std::abs(wheel_speed) > 1.0) {
        double denom = std::max(std::abs(vx), std::abs(wheel_speed));
        sx = (wheel_speed - vx) / denom;
    }
    sx = std::clamp(sx, -0.5, 0.5);  // limit to ±0.5 — Pacejka peak is at ~0.1

    // Lateral slip — proportional to slip angle, not binary
    if (speed > 1.0) {
        double slip_angle = atan2(vy, std::max(std::abs(vx), 1.0));
        sy = sin(slip_angle);
        sy = std::clamp(sy, -0.5, 0.5);  // limit lateral slip too
    }

    // Traction control: clamp wheel spin to prevent runaway
    double effective_throttle = throttle_torque;
    double wheel_speed_abs = std::abs(angular_velocity * wheel_radius);
    double ground_speed_abs = std::max(std::abs(vx), 0.1);
    if (wheel_speed_abs > ground_speed_abs * 1.3 && throttle_torque > 0.0) {
        // Wheel spinning 30% faster than ground — cut throttle proportionally
        effective_throttle = throttle_torque * (ground_speed_abs * 1.3 / std::max(wheel_speed_abs, 0.1));
    }

    // Tire forces (Pacejka)
    tire_model->calculate_forces(sx, sy, vertical_load, ground_friction, fx, fy);

    // Fade forces at low speed to prevent oscillation
    if (speed < 5.0) {
        double fade = speed / 5.0;  // 0 at standstill, 1 at 5 m/s (18 km/h)
        fx *= fade;
        fy *= fade;
    }

    // DEBUG lateral forces when turning
    static int _ldbg = 0;
    if (++_ldbg % 240 == 0 && std::abs(sy) > 0.01 && is_inside_tree()) {
        double mu_check = tire_model->load_sensitivity(vertical_load);
        double s_check = sqrt(sx * sx + sy * sy);
        double mf_check = tire_model->magic_formula(s_check);
        godot::UtilityFunctions::print(
            "LATERAL: sy=", sy, " sx=", sx, " s=", s_check,
            " MF=", mf_check, " mu=", mu_check,
            " fy=", fy, " Fz=", vertical_load
        );
    }

    // Rolling resistance (Speed Dreams: wheel.cpp:774)
    double kRollRes = 0.015;
    roll_res = vertical_load * kRollRes;

    // Self-aligning torque (Speed Dreams: wheel.cpp:760-767)
    if (std::abs(sy) > 0.000001 && speed > 1.5) {
        double optimal_slip = 0.1;
        double align_factor = 0.6;
        double max_torque_angle = align_factor * asin(std::min(optimal_slip, 1.0));
        double sa = atan2(vy, std::max(std::abs(vx), 0.5));
        align_torque = 0.025 * vertical_load * ground_friction *
                       sin(2.0 * atan(sa / std::max(max_torque_angle, 0.01)));
    } else {
        align_torque = 0.0;
    }

    // Wheel spin integration
    double net_torque = effective_throttle - brake_torque * (angular_velocity > 0 ? 1.0 : -1.0) - fx * wheel_radius;
    double wheel_inertia = 0.5 * wheel_mass * wheel_radius * wheel_radius;
    angular_velocity += (net_torque / wheel_inertia) * dt;

    // Clamp: wheel can spin up to 2x ground speed (generous, Pacejka handles the rest)
    double ground_angular = vx / std::max(wheel_radius, 0.1);
    double max_angular = std::abs(ground_angular) * 2.0 + 30.0;
    angular_velocity = std::clamp(angular_velocity, -max_angular, max_angular);

    // Smooth fx to prevent frame-to-frame oscillation
    fx = prev_fx * 0.3 + fx * 0.7;
    fy = prev_fy * 0.3 + fy * 0.7;
    prev_fx = fx;
    prev_fy = fy;

    if (brake_torque > 0.0 && std::abs(angular_velocity) < 0.1 && std::abs(throttle_torque) < 0.1) {
        angular_velocity = 0.0;
    }
}

double Wheel::get_suspension_force() const { return susp.force; }
double Wheel::get_fx() const { return fx; }
double Wheel::get_fy() const { return fy; }
double Wheel::get_roll_res() const { return roll_res; }
double Wheel::get_align_torque() const { return align_torque; }
bool Wheel::get_is_on_ground() const { return is_on_ground; }
double Wheel::get_angular_velocity() const { return angular_velocity; }
double Wheel::get_rpm() const { return std::abs(angular_velocity) * 60.0 / (2.0 * Math_PI); }
double Wheel::get_susp_x() const { return susp.x; }
void Wheel::set_axle_fz(double fz) { axle_fz = fz; }
void Wheel::set_steer_angle(double angle) { steer_angle = angle; }
void Wheel::set_tire_model(const Ref<TireModel> &model) { tire_model = model; }
void Wheel::set_suspension_rest_length(double val) { susp.xMax = val; }
double Wheel::get_suspension_rest_length() const { return susp.xMax; }
void Wheel::set_suspension_stiffness(double val) { susp.K = val; susp.init(); }
double Wheel::get_suspension_stiffness() const { return susp.K; }
void Wheel::set_suspension_damping(double val) {
    susp.bump.C1 = val;
    susp.bump.C2 = val * 0.6;
    susp.rebound.C1 = val * 0.8;
    susp.rebound.C2 = val * 0.5;
    susp.init();
}
double Wheel::get_suspension_damping() const { return susp.bump.C1; }
void Wheel::set_wheel_radius(double val) { wheel_radius = val; }
double Wheel::get_wheel_radius() const { return wheel_radius; }
double Wheel::get_tire_temp() const { return thermal.T - 273.15; }  // return Celsius
double Wheel::get_tire_wear() const { return thermal.wear * 100.0; }  // return percentage
double Wheel::get_tire_grip_factor() const { return thermal.grip_factor; }
