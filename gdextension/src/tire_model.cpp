#include "tire_model.h"
#include <cmath>
#include <algorithm>

using namespace godot;

TireModel::TireModel() {}
TireModel::~TireModel() {}

void TireModel::_bind_methods() {
    ClassDB::bind_method(D_METHOD("set_mfB", "val"), &TireModel::set_mfB);
    ClassDB::bind_method(D_METHOD("get_mfB"), &TireModel::get_mfB);
    ClassDB::bind_method(D_METHOD("set_mfC", "val"), &TireModel::set_mfC);
    ClassDB::bind_method(D_METHOD("get_mfC"), &TireModel::get_mfC);
    ClassDB::bind_method(D_METHOD("set_mfE", "val"), &TireModel::set_mfE);
    ClassDB::bind_method(D_METHOD("get_mfE"), &TireModel::get_mfE);
    ClassDB::bind_method(D_METHOD("set_mu", "val"), &TireModel::set_mu);
    ClassDB::bind_method(D_METHOD("get_mu"), &TireModel::get_mu);
    ClassDB::bind_method(D_METHOD("set_lf_min", "val"), &TireModel::set_lf_min);
    ClassDB::bind_method(D_METHOD("get_lf_min"), &TireModel::get_lf_min);
    ClassDB::bind_method(D_METHOD("set_lf_max", "val"), &TireModel::set_lf_max);
    ClassDB::bind_method(D_METHOD("get_lf_max"), &TireModel::get_lf_max);
    ClassDB::bind_method(D_METHOD("set_lf_k", "val"), &TireModel::set_lf_k);
    ClassDB::bind_method(D_METHOD("get_lf_k"), &TireModel::get_lf_k);
    ClassDB::bind_method(D_METHOD("set_op_load", "val"), &TireModel::set_op_load);
    ClassDB::bind_method(D_METHOD("get_op_load"), &TireModel::get_op_load);

    ADD_GROUP("Magic Formula", "mf_");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "mf_B"), "set_mfB", "get_mfB");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "mf_C"), "set_mfC", "get_mfC");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "mf_E"), "set_mfE", "get_mfE");
    ADD_GROUP("Friction", "");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "mu"), "set_mu", "get_mu");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "lf_min"), "set_lf_min", "get_lf_min");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "lf_max"), "set_lf_max", "get_lf_max");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "lf_k"), "set_lf_k", "get_lf_k");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "op_load"), "set_op_load", "get_op_load");
}

double TireModel::magic_formula(double slip) const {
    double capped = std::min(std::abs(slip), 150.0);
    double Bx = mfB * capped;
    return sin(mfC * atan(Bx * (1.0 - mfE) + mfE * atan(Bx)));
}

double TireModel::load_sensitivity(double Fz) const {
    return mu * (lf_min + (lf_max - lf_min) * exp(lf_k * Fz / op_load));
}

void TireModel::calculate_forces(double sx, double sy, double Fz, double surface_friction, double &out_fx, double &out_fy) const {
    double s = sqrt(sx * sx + sy * sy);
    double F = magic_formula(s);
    double mu_eff = load_sensitivity(Fz);
    double total_force = F * Fz * mu_eff * surface_friction;
    if (s > 0.000001) {
        // Positive = force in direction of slip component
        // fx > 0 when sx > 0 = forward driving force
        // fy > 0 when sy > 0 = rightward force (opposing left slide)
        out_fx = total_force * sx / s;
        out_fy = total_force * sy / s;
    } else {
        out_fx = 0.0;
        out_fy = 0.0;
    }
}

void TireModel::set_mfB(double val) { mfB = val; }
double TireModel::get_mfB() const { return mfB; }
void TireModel::set_mfC(double val) { mfC = val; }
double TireModel::get_mfC() const { return mfC; }
void TireModel::set_mfE(double val) { mfE = val; }
double TireModel::get_mfE() const { return mfE; }
void TireModel::set_mu(double val) { mu = val; }
double TireModel::get_mu() const { return mu; }
void TireModel::set_lf_min(double val) { lf_min = val; }
double TireModel::get_lf_min() const { return lf_min; }
void TireModel::set_lf_max(double val) { lf_max = val; }
double TireModel::get_lf_max() const { return lf_max; }
void TireModel::set_lf_k(double val) { lf_k = val; }
double TireModel::get_lf_k() const { return lf_k; }
void TireModel::set_op_load(double val) { op_load = val; }
double TireModel::get_op_load() const { return op_load; }
