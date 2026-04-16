#ifndef TIRE_MODEL_H
#define TIRE_MODEL_H

#include <godot_cpp/classes/ref_counted.hpp>

namespace godot {

class TireModel : public RefCounted {
    GDCLASS(TireModel, RefCounted);

private:
    double B = 10.0;
    double C = 1.9;
    double D = 1.0;
    double E = -0.97;

public:
    TireModel();
    ~TireModel();

    double calculate_force(double slip, double vertical_load, double friction_coeff) const;

    void calculate_combined_forces(
        double slip_ratio,
        double slip_angle,
        double vertical_load,
        double friction_coeff,
        double &out_fx,
        double &out_fy
    ) const;

    void set_B(double val);
    double get_B() const;
    void set_C(double val);
    double get_C() const;
    void set_D(double val);
    double get_D() const;
    void set_E(double val);
    double get_E() const;

protected:
    static void _bind_methods();
    double magic_formula(double slip, double peak_force) const;
};

}

#endif
