#ifndef TIRE_MODEL_H
#define TIRE_MODEL_H

#include <godot_cpp/classes/ref_counted.hpp>

namespace godot {

class TireModel : public RefCounted {
    GDCLASS(TireModel, RefCounted);

private:
    double mfB = 10.0;
    double mfC = 1.9;
    double mfE = -0.97;
    double mu = 1.0;
    double lf_min = 0.8;
    double lf_max = 1.1;
    double lf_k = -3.0;
    double op_load = 4000.0;

public:
    TireModel();
    ~TireModel();

    void calculate_forces(double sx, double sy, double Fz, double surface_friction, double &out_fx, double &out_fy) const;
    double magic_formula(double slip) const;
    double load_sensitivity(double Fz) const;

    void set_mfB(double val); double get_mfB() const;
    void set_mfC(double val); double get_mfC() const;
    void set_mfE(double val); double get_mfE() const;
    void set_mu(double val); double get_mu() const;
    void set_lf_min(double val); double get_lf_min() const;
    void set_lf_max(double val); double get_lf_max() const;
    void set_lf_k(double val); double get_lf_k() const;
    void set_op_load(double val); double get_op_load() const;

protected:
    static void _bind_methods();
};

}

#endif
