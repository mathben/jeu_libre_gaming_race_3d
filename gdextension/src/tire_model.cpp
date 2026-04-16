#include "tire_model.h"
#include <cmath>

using namespace godot;

TireModel::TireModel() {}
TireModel::~TireModel() {}

void TireModel::_bind_methods() {
    ClassDB::bind_method(D_METHOD("calculate_force", "slip", "vertical_load", "friction_coeff"), &TireModel::calculate_force);
    ClassDB::bind_method(D_METHOD("set_B", "val"), &TireModel::set_B);
    ClassDB::bind_method(D_METHOD("get_B"), &TireModel::get_B);
    ClassDB::bind_method(D_METHOD("set_C", "val"), &TireModel::set_C);
    ClassDB::bind_method(D_METHOD("get_C"), &TireModel::get_C);
    ClassDB::bind_method(D_METHOD("set_D", "val"), &TireModel::set_D);
    ClassDB::bind_method(D_METHOD("get_D"), &TireModel::get_D);
    ClassDB::bind_method(D_METHOD("set_E", "val"), &TireModel::set_E);
    ClassDB::bind_method(D_METHOD("get_E"), &TireModel::get_E);

    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "stiffness_B"), "set_B", "get_B");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "shape_C"), "set_C", "get_C");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "peak_D"), "set_D", "get_D");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "curvature_E"), "set_E", "get_E");
}

double TireModel::magic_formula(double slip, double peak_force) const {
    double Bx = B * slip;
    return peak_force * sin(C * atan(Bx - E * (Bx - atan(Bx))));
}

double TireModel::calculate_force(double slip, double vertical_load, double friction_coeff) const {
    double peak = D * vertical_load * friction_coeff;
    return magic_formula(slip, peak);
}

void TireModel::calculate_combined_forces(
    double slip_ratio, double slip_angle,
    double vertical_load, double friction_coeff,
    double &out_fx, double &out_fy
) const {
    double peak = D * vertical_load * friction_coeff;

    double total_slip = sqrt(slip_ratio * slip_ratio + slip_angle * slip_angle);
    if (total_slip < 0.0001) {
        out_fx = 0.0;
        out_fy = 0.0;
        return;
    }

    double total_force = magic_formula(total_slip, peak);
    out_fx = total_force * (slip_ratio / total_slip);
    out_fy = total_force * (slip_angle / total_slip);
}

void TireModel::set_B(double val) { B = val; }
double TireModel::get_B() const { return B; }
void TireModel::set_C(double val) { C = val; }
double TireModel::get_C() const { return C; }
void TireModel::set_D(double val) { D = val; }
double TireModel::get_D() const { return D; }
void TireModel::set_E(double val) { E = val; }
double TireModel::get_E() const { return E; }
