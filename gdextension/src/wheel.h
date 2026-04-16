#ifndef WHEEL_H
#define WHEEL_H

#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/classes/ray_cast3d.hpp>
#include "tire_model.h"

namespace godot {

class Wheel : public Node3D {
    GDCLASS(Wheel, Node3D);

private:
    double suspension_rest_length = 0.35;
    double suspension_stiffness = 45000.0;
    double suspension_damping = 4500.0;
    double suspension_current_length = 0.35;
    double wheel_radius = 0.33;
    double wheel_mass = 15.0;
    double angular_velocity = 0.0;
    double steer_angle = 0.0;
    double suspension_force = 0.0;
    double fx = 0.0;
    double fy = 0.0;
    bool is_on_ground = false;
    double ground_friction = 1.0;
    Ref<TireModel> tire_model;
    RayCast3D* raycast = nullptr;

public:
    Wheel();
    ~Wheel();

    void _ready() override;
    void update_physics(
        double dt,
        double throttle_torque,
        double brake_torque,
        Vector3 body_velocity,
        double vertical_load_hint
    );

    double get_suspension_force() const;
    double get_fx() const;
    double get_fy() const;
    bool get_is_on_ground() const;
    double get_angular_velocity() const;
    double get_rpm() const;
    void set_steer_angle(double angle);
    void set_tire_model(const Ref<TireModel> &model);
    void set_suspension_rest_length(double val);
    double get_suspension_rest_length() const;
    void set_suspension_stiffness(double val);
    double get_suspension_stiffness() const;
    void set_suspension_damping(double val);
    double get_suspension_damping() const;
    void set_wheel_radius(double val);
    double get_wheel_radius() const;

protected:
    static void _bind_methods();
};

}

#endif
