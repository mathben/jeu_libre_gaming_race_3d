#include "vehicle_body.h"
#include <godot_cpp/variant/utility_functions.hpp>
#include <cmath>
#include <algorithm>

using namespace godot;

VehicleBody::VehicleBody() {
    // Default gear ratios: 6-speed + reverse
    gear_ratios.resize(8);
    gear_ratios[0] = -3.2;  // reverse
    gear_ratios[1] = 3.4;   // 1st
    gear_ratios[2] = 2.5;   // 2nd
    gear_ratios[3] = 1.8;   // 3rd
    gear_ratios[4] = 1.3;   // 4th
    gear_ratios[5] = 1.0;   // 5th
    gear_ratios[6] = 0.75;  // 6th
    gear_ratios[7] = 0.0;   // neutral (unused)
}

VehicleBody::~VehicleBody() {}

void VehicleBody::_bind_methods() {
    ClassDB::bind_method(D_METHOD("set_throttle", "val"), &VehicleBody::set_throttle);
    ClassDB::bind_method(D_METHOD("set_brake", "val"), &VehicleBody::set_brake);
    ClassDB::bind_method(D_METHOD("set_steering", "val"), &VehicleBody::set_steering);
    ClassDB::bind_method(D_METHOD("shift_up"), &VehicleBody::shift_up);
    ClassDB::bind_method(D_METHOD("shift_down"), &VehicleBody::shift_down);

    ClassDB::bind_method(D_METHOD("get_speed_kmh"), &VehicleBody::get_speed_kmh);
    ClassDB::bind_method(D_METHOD("get_engine_rpm"), &VehicleBody::get_engine_rpm);
    ClassDB::bind_method(D_METHOD("get_current_gear"), &VehicleBody::get_current_gear);

    ClassDB::bind_method(D_METHOD("set_gear_ratios", "ratios"), &VehicleBody::set_gear_ratios);
    ClassDB::bind_method(D_METHOD("get_gear_ratios"), &VehicleBody::get_gear_ratios);
    ClassDB::bind_method(D_METHOD("set_engine_max_torque", "val"), &VehicleBody::set_engine_max_torque);
    ClassDB::bind_method(D_METHOD("get_engine_max_torque"), &VehicleBody::get_engine_max_torque);
    ClassDB::bind_method(D_METHOD("set_engine_max_rpm", "val"), &VehicleBody::set_engine_max_rpm);
    ClassDB::bind_method(D_METHOD("get_engine_max_rpm"), &VehicleBody::get_engine_max_rpm);
    ClassDB::bind_method(D_METHOD("set_final_drive_ratio", "val"), &VehicleBody::set_final_drive_ratio);
    ClassDB::bind_method(D_METHOD("get_final_drive_ratio"), &VehicleBody::get_final_drive_ratio);
    ClassDB::bind_method(D_METHOD("set_tire_model", "model"), &VehicleBody::set_tire_model);

    ClassDB::bind_method(D_METHOD("set_max_brake_torque", "val"), &VehicleBody::set_max_brake_torque);
    ClassDB::bind_method(D_METHOD("get_max_brake_torque"), &VehicleBody::get_max_brake_torque);
    ClassDB::bind_method(D_METHOD("set_brake_bias", "val"), &VehicleBody::set_brake_bias);
    ClassDB::bind_method(D_METHOD("get_brake_bias"), &VehicleBody::get_brake_bias);
    ClassDB::bind_method(D_METHOD("set_drag_coefficient", "val"), &VehicleBody::set_drag_coefficient);
    ClassDB::bind_method(D_METHOD("get_drag_coefficient"), &VehicleBody::get_drag_coefficient);
    ClassDB::bind_method(D_METHOD("set_wheelbase", "val"), &VehicleBody::set_wheelbase);
    ClassDB::bind_method(D_METHOD("get_wheelbase"), &VehicleBody::get_wheelbase);
    ClassDB::bind_method(D_METHOD("set_cg_height", "val"), &VehicleBody::set_cg_height);
    ClassDB::bind_method(D_METHOD("get_cg_height"), &VehicleBody::get_cg_height);
    ClassDB::bind_method(D_METHOD("set_front_weight_ratio", "val"), &VehicleBody::set_front_weight_ratio);
    ClassDB::bind_method(D_METHOD("get_front_weight_ratio"), &VehicleBody::get_front_weight_ratio);

    ADD_GROUP("Engine", "engine_");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "engine_max_torque"), "set_engine_max_torque", "get_engine_max_torque");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "engine_max_rpm"), "set_engine_max_rpm", "get_engine_max_rpm");
    ADD_PROPERTY(PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "gear_ratios"), "set_gear_ratios", "get_gear_ratios");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "final_drive_ratio"), "set_final_drive_ratio", "get_final_drive_ratio");

    ADD_GROUP("Chassis", "");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "wheelbase"), "set_wheelbase", "get_wheelbase");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "cg_height"), "set_cg_height", "get_cg_height");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "front_weight_ratio"), "set_front_weight_ratio", "get_front_weight_ratio");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "max_brake_torque"), "set_max_brake_torque", "get_max_brake_torque");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "brake_bias"), "set_brake_bias", "get_brake_bias");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "drag_coefficient"), "set_drag_coefficient", "get_drag_coefficient");

    ClassDB::bind_method(D_METHOD("set_arb_front_K", "val"), &VehicleBody::set_arb_front_K);
    ClassDB::bind_method(D_METHOD("get_arb_front_K"), &VehicleBody::get_arb_front_K);
    ClassDB::bind_method(D_METHOD("set_arb_rear_K", "val"), &VehicleBody::set_arb_rear_K);
    ClassDB::bind_method(D_METHOD("get_arb_rear_K"), &VehicleBody::get_arb_rear_K);

    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "arb_front_K"), "set_arb_front_K", "get_arb_front_K");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "arb_rear_K"), "set_arb_rear_K", "get_arb_rear_K");
}

void VehicleBody::_ready() {
    // Find wheel children
    wheels[0] = Object::cast_to<Wheel>(find_child("WheelFL"));
    wheels[1] = Object::cast_to<Wheel>(find_child("WheelFR"));
    wheels[2] = Object::cast_to<Wheel>(find_child("WheelRL"));
    wheels[3] = Object::cast_to<Wheel>(find_child("WheelRR"));

    // DON'T pass tire_model here — Controller._ready() already called
    // _apply_config() before we found the wheels. The tire_model member
    // is already set to the correct config. Pass it now that wheels exist.
    if (tire_model.is_valid()) {
        for (int i = 0; i < 4; i++) {
            if (wheels[i]) {
                wheels[i]->set_tire_model(tire_model);
            }
        }
    }
    _init_skip = 0;
}

void VehicleBody::_physics_process(double delta) {
    if (!is_inside_tree()) return;
    if (_init_skip < 3) { _init_skip++; return; }
    // 1. Weight distribution (uses real acceleration)
    double loads[4];
    update_weight_distribution(loads, delta);

    // 2. Engine
    update_engine(delta);

    // 3. Drive torque through LSD (Speed Dreams: differential.cpp:301-330)
    double gear = gear_ratios[current_gear];
    double drive_torque = engine_torque_at_rpm(engine_rpm) * input_throttle * gear * final_drive_ratio;

    double torque_left = 0.0, torque_right = 0.0;
    double spin_left = wheels[2] ? wheels[2]->get_angular_velocity() : 0.0;
    double spin_right = wheels[3] ? wheels[3]->get_angular_velocity() : 0.0;
    rear_diff.update(drive_torque, spin_left, spin_right, torque_left, torque_right);

    // 4. Brake torque
    double front_brake = max_brake_torque * input_brake * brake_bias * 0.5;
    double rear_brake = max_brake_torque * input_brake * (1.0 - brake_bias) * 0.5;

    // 5. Steering — reduce at high speed (realistic)
    double max_steer_angle = 0.55; // ~31 degrees at low speed
    double speed_kmh = get_linear_velocity().length() * 3.6;
    double speed_factor = 1.0 / (1.0 + speed_kmh / 60.0);  // halved at 60 km/h
    double steer_rad = input_steer * max_steer_angle * speed_factor;

    // 6. Update each wheel
    Vector3 velocity = get_linear_velocity();
    Transform3D t = get_global_transform();
    Vector3 local_velocity = t.basis.xform_inv(velocity);

    for (int i = 0; i < 4; i++) {
        if (!wheels[i] || !wheels[i]->is_inside_tree()) continue;

        // Steering: front wheels only
        if (i < 2) {
            wheels[i]->set_steer_angle(steer_rad);
        }

        // Drive: rear wheels with LSD split
        double throttle_t = 0.0;
        if (i == 2) throttle_t = torque_left;
        if (i == 3) throttle_t = torque_right;
        double brake_t = (i < 2) ? front_brake : rear_brake;

        wheels[i]->update_physics(delta, throttle_t, brake_t, velocity, loads[i]);
    }

    // 6.5 Anti-roll bars (Speed Dreams: axle.cpp:104-135)
    for (int axle = 0; axle < 2; axle++) {
        int left = axle * 2 + 1;   // FL=1, RL=3
        int right = axle * 2;      // FR=0, RR=2
        if (!wheels[left] || !wheels[right]) continue;

        double K = (axle == 0) ? arb_front_K : arb_rear_K;
        double diff = wheels[left]->get_susp_x() - wheels[right]->get_susp_x();
        double sgn = (diff >= 0) ? 1.0 : -1.0;
        double arb_force = K * std::abs(diff);

        wheels[right]->set_axle_fz(sgn * arb_force);
        wheels[left]->set_axle_fz(-sgn * arb_force);
    }

    // 7. Apply wheel forces to body (Speed Dreams: car.cpp:654-669)
    Vector3 total_force = Vector3();
    Vector3 total_torque = Vector3();

    for (int i = 0; i < 4; i++) {
        if (!wheels[i] || !wheels[i]->get_is_on_ground()) continue;

        double wheel_steer = (i < 2) ? steer_rad : 0.0;

        Vector3 forward = -t.basis.get_column(2);
        Vector3 right = t.basis.get_column(0);
        Vector3 up = t.basis.get_column(1);

        if (std::abs(wheel_steer) > 0.001) {
            forward = forward.rotated(Vector3(0, 1, 0), wheel_steer);
            right = right.rotated(Vector3(0, 1, 0), wheel_steer);
        }

        double w_fx = wheels[i]->get_fx();
        double w_fy = -wheels[i]->get_fy();  // negate: tire positive = rightward, we need opposing
        double w_fz = wheels[i]->get_suspension_force();

        // World-space drive/lateral forces
        Vector3 wheel_force = forward * w_fx + right * w_fy;
        total_force += wheel_force;

        // Suspension force at wheel position (keeps car up)
        Vector3 wheel_pos = wheels[i]->get_position();
        apply_force(up * w_fz, wheel_pos);

        // Yaw moment: M.z = -Fx * y + Fy * x (Speed Dreams: car.cpp:666-667)
        double wx = wheel_pos.z;  // longitudinal distance from CG
        double wy = wheel_pos.x;  // lateral distance from CG
        double yaw = -w_fx * wy + w_fy * wx;
        // Self-aligning torque resists steering
        yaw += wheels[i]->get_align_torque();
        total_torque += up * yaw;
    }

    // DEBUG
    static int _fdbg = 0;
    if (++_fdbg % 120 == 0) {
        double spd = velocity.length() * 3.6;
        double lat = velocity.dot(t.basis.get_column(0));
        godot::UtilityFunctions::print("BODY: spd=", spd, " lat_vel=", lat, " force=(", total_force.x, ",", total_force.z, ") yaw=", total_torque.y, " steer=", input_steer);
    }

    // Apply net drive force at center (no roll torque from drive forces)
    apply_central_force(total_force);
    // Apply yaw torque for steering response
    apply_torque(total_torque);

    // 8. Aerodynamic drag
    double speed = velocity.length();
    double air_density = 1.225;
    double drag_force = 0.5 * air_density * drag_coefficient * frontal_area * speed * speed;
    if (speed > 0.1) {
        apply_central_force(-velocity.normalized() * drag_force);
    }

    // 8.5 Rolling resistance (Speed Dreams: car.cpp:685-713)
    double total_roll_res = 0.0;
    for (int i = 0; i < 4; i++) {
        if (wheels[i] && wheels[i]->get_is_on_ground()) {
            total_roll_res += wheels[i]->get_roll_res();
        }
    }
    if (speed > 0.5) {
        apply_central_force(-velocity.normalized() * total_roll_res);
    } else if (speed > 0.01) {
        apply_central_force(-velocity.normalized() * total_roll_res * (speed / 0.5));
    }

    // 9. Anti-roll: dampen roll and pitch angular velocity
    Vector3 angular_vel = get_angular_velocity();
    double roll_damp = 80.0;   // was 200
    double pitch_damp = 40.0;  // was 100
    Vector3 local_angular = t.basis.xform_inv(angular_vel);
    Vector3 anti_roll_torque = t.basis.xform(Vector3(
        -local_angular.x * roll_damp,
        0.0,
        -local_angular.z * pitch_damp
    ));
    apply_torque(anti_roll_torque);
}

double VehicleBody::engine_torque_at_rpm(double rpm) const {
    double peak_rpm = engine_max_rpm * 0.6;
    double normalized = (rpm - peak_rpm) / peak_rpm;
    return engine_max_torque * (1.0 - normalized * normalized * 0.4);
}

void VehicleBody::update_weight_distribution(double *loads, double delta) {
    double total_weight = get_mass() * 9.81;
    Vector3 velocity = get_linear_velocity();
    Transform3D t = get_global_transform();

    // Real acceleration from velocity delta
    Vector3 accel_vec = (velocity - prev_velocity) / std::max(delta, 0.001);
    prev_velocity = velocity;
    Vector3 fwd_dir = -t.basis.get_column(2);
    Vector3 right_dir = t.basis.get_column(0);
    double accel_long = accel_vec.dot(fwd_dir);
    double accel_lat = accel_vec.dot(right_dir);

    double long_transfer = (get_mass() * accel_long * cg_height) / wheelbase;
    double lat_transfer = (get_mass() * accel_lat * cg_height) / front_track;

    double front_total = total_weight * front_weight_ratio - long_transfer;
    double rear_total = total_weight * (1.0 - front_weight_ratio) + long_transfer;

    loads[0] = front_total * 0.5 - lat_transfer * front_weight_ratio;
    loads[1] = front_total * 0.5 + lat_transfer * front_weight_ratio;
    loads[2] = rear_total * 0.5 - lat_transfer * (1.0 - front_weight_ratio);
    loads[3] = rear_total * 0.5 + lat_transfer * (1.0 - front_weight_ratio);
}

void VehicleBody::update_engine(double dt) {
    // Calculate RPM from rear wheel speed
    // Engine RPM from ground speed (not wheel RPM — wheels may spin)
    double speed_ms = get_linear_velocity().length();
    double wheel_circ = 2.0 * Math_PI * 0.33;
    double ground_wheel_rpm = (speed_ms / std::max(wheel_circ, 0.1)) * 60.0;

    double gear = std::abs(gear_ratios[current_gear]);
    if (gear > 0.001) {
        engine_rpm = ground_wheel_rpm * gear * final_drive_ratio;
    }
    engine_rpm = std::clamp(engine_rpm, engine_idle_rpm, engine_max_rpm);

    // Auto-shift based on ground-speed RPM
    int max_gear = gear_ratios.size() - 1;
    while (max_gear > 0 && std::abs(gear_ratios[max_gear]) < 0.01) max_gear--;

    double shift_up_rpm = engine_max_rpm * 0.55;  // shift earlier for short gears
    double shift_down_rpm = engine_max_rpm * 0.20;

    if (engine_rpm >= shift_up_rpm && current_gear < max_gear && current_gear > 0) {
        if (current_gear + 1 < gear_ratios.size() && std::abs(gear_ratios[current_gear + 1]) > 0.01) {
            current_gear++;
        }
    } else if (engine_rpm <= shift_down_rpm && current_gear > 1 && input_throttle > 0.1) {
        current_gear--;
    }
}

// Input setters
void VehicleBody::set_throttle(double val) { input_throttle = std::clamp(val, 0.0, 1.0); }
void VehicleBody::set_brake(double val) { input_brake = std::clamp(val, 0.0, 1.0); }
void VehicleBody::set_steering(double val) { input_steer = std::clamp(val, -1.0, 1.0); }

void VehicleBody::shift_up() {
    int max_gear = gear_ratios.size() - 1;
    while (max_gear > 0 && std::abs(gear_ratios[max_gear]) < 0.01) max_gear--;
    if (current_gear < max_gear) current_gear++;
}

void VehicleBody::shift_down() {
    if (current_gear > 0) current_gear--;
}

// Telemetry
double VehicleBody::get_speed_kmh() const {
    if (!is_inside_tree()) return 0.0;
    return get_linear_velocity().length() * 3.6;
}

double VehicleBody::get_engine_rpm() const { return engine_rpm; }
int VehicleBody::get_current_gear() const { return current_gear; }

// Config setters
void VehicleBody::set_gear_ratios(const PackedFloat64Array &ratios) { gear_ratios = ratios; }
PackedFloat64Array VehicleBody::get_gear_ratios() const { return gear_ratios; }
void VehicleBody::set_engine_max_torque(double val) { engine_max_torque = val; }
double VehicleBody::get_engine_max_torque() const { return engine_max_torque; }
void VehicleBody::set_engine_max_rpm(double val) { engine_max_rpm = val; }
double VehicleBody::get_engine_max_rpm() const { return engine_max_rpm; }
void VehicleBody::set_final_drive_ratio(double val) { final_drive_ratio = val; }
double VehicleBody::get_final_drive_ratio() const { return final_drive_ratio; }
void VehicleBody::set_max_brake_torque(double val) { max_brake_torque = val; }
double VehicleBody::get_max_brake_torque() const { return max_brake_torque; }
void VehicleBody::set_brake_bias(double val) { brake_bias = std::clamp(val, 0.0, 1.0); }
double VehicleBody::get_brake_bias() const { return brake_bias; }
void VehicleBody::set_drag_coefficient(double val) { drag_coefficient = val; }
double VehicleBody::get_drag_coefficient() const { return drag_coefficient; }
void VehicleBody::set_wheelbase(double val) { wheelbase = val; }
double VehicleBody::get_wheelbase() const { return wheelbase; }
void VehicleBody::set_cg_height(double val) { cg_height = val; }
double VehicleBody::get_cg_height() const { return cg_height; }
void VehicleBody::set_front_weight_ratio(double val) { front_weight_ratio = std::clamp(val, 0.0, 1.0); }
double VehicleBody::get_front_weight_ratio() const { return front_weight_ratio; }
void VehicleBody::set_tire_model(const Ref<TireModel> &model) {
    tire_model = model;
    // Propagate to all wheels
    for (int i = 0; i < 4; i++) {
        if (wheels[i]) {
            wheels[i]->set_tire_model(tire_model);
        }
    }
}
void VehicleBody::set_arb_front_K(double val) { arb_front_K = val; }
double VehicleBody::get_arb_front_K() const { return arb_front_K; }
void VehicleBody::set_arb_rear_K(double val) { arb_rear_K = val; }
double VehicleBody::get_arb_rear_K() const { return arb_rear_K; }
