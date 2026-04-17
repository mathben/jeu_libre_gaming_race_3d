#ifndef VEHICLE_BODY_H
#define VEHICLE_BODY_H

#include <godot_cpp/classes/rigid_body3d.hpp>
#include "wheel.h"
#include "tire_model.h"
#include "differential.h"

namespace godot {

class VehicleBody : public RigidBody3D {
    GDCLASS(VehicleBody, RigidBody3D);

private:
    // Engine
    double engine_max_torque = 350.0;      // Nm
    double engine_max_rpm = 7000.0;
    double engine_idle_rpm = 900.0;
    double engine_rpm = 900.0;

    // Transmission
    PackedFloat64Array gear_ratios;         // Set from resource
    double final_drive_ratio = 3.7;
    int current_gear = 1;                   // 0=reverse, 1-6=forward

    // Dimensions
    double wheelbase = 2.6;
    double front_track = 1.55;
    double rear_track = 1.55;
    double cg_height = 0.45;
    double front_weight_ratio = 0.5;

    // Aero
    double drag_coefficient = 0.35;
    double frontal_area = 2.1;             // m^2
    double downforce_coefficient = 0.3;

    // Brakes
    double max_brake_torque = 3000.0;      // Nm total
    double brake_bias = 0.6;               // front ratio

    Differential rear_diff;

    // Anti-roll bar
    double arb_front_K = 5000.0;
    double arb_rear_K = 3000.0;

    // Previous frame velocity for acceleration calc
    Vector3 prev_velocity = Vector3();
    bool _initialized = false;

    // Input state
    double input_throttle = 0.0;
    double input_brake = 0.0;
    double input_steer = 0.0;

    // Wheel references (set in _ready)
    Wheel* wheels[4] = {nullptr, nullptr, nullptr, nullptr};
    // 0=FL, 1=FR, 2=RL, 3=RR

    Ref<TireModel> tire_model;

public:
    VehicleBody();
    ~VehicleBody();

    void _ready() override;
    void _deferred_init();
    void _physics_process(double delta) override;

    // Input setters (called by GDScript controller)
    void set_throttle(double val);
    void set_brake(double val);
    void set_steering(double val);
    void shift_up();
    void shift_down();

    // Telemetry getters
    double get_speed_kmh() const;
    double get_engine_rpm() const;
    int get_current_gear() const;

    // Config
    void set_gear_ratios(const PackedFloat64Array &ratios);
    PackedFloat64Array get_gear_ratios() const;
    void set_engine_max_torque(double val);
    double get_engine_max_torque() const;
    void set_engine_max_rpm(double val);
    double get_engine_max_rpm() const;
    void set_final_drive_ratio(double val);
    double get_final_drive_ratio() const;
    void set_wheelbase(double val);
    double get_wheelbase() const;
    void set_cg_height(double val);
    double get_cg_height() const;
    void set_front_weight_ratio(double val);
    double get_front_weight_ratio() const;
    void set_drag_coefficient(double val);
    double get_drag_coefficient() const;
    void set_max_brake_torque(double val);
    double get_max_brake_torque() const;
    void set_brake_bias(double val);
    double get_brake_bias() const;
    void set_tire_model(const Ref<TireModel> &model);

    void set_arb_front_K(double val);
    double get_arb_front_K() const;
    void set_arb_rear_K(double val);
    double get_arb_rear_K() const;

protected:
    static void _bind_methods();

    double engine_torque_at_rpm(double rpm) const;
    void update_weight_distribution(double *loads, double delta);
    void update_engine(double dt);
};

}

#endif
