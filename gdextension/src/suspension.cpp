#include "suspension.h"
#include <cmath>
#include <algorithm>

namespace godot {

void Suspension::init() {
    bump.b2 = (bump.C1 - bump.C2) * bump.v1 + bump.b1;
    rebound.b2 = (rebound.C1 - rebound.C2) * rebound.v1 + rebound.b1;
}

void Suspension::check_limits() {
    x = std::clamp(x, packers, xMax);
}

double Suspension::compute_spring_force(double K, double x, double x0, double F0) {
    double f = -K * (x - x0) + F0;
    return std::max(0.0, f);
}

double Suspension::compute_damper_force(double v, const DamperDef& bump_def, const DamperDef& rebound_def) {
    double clamped_v = std::clamp(v, -10.0, 10.0);
    const DamperDef& def = (clamped_v < 0.0) ? rebound_def : bump_def;
    double av = std::abs(clamped_v);
    double f = (av < def.v1) ? (def.C1 * av + def.b1) : (def.C2 * av + def.b2);
    return f * ((clamped_v >= 0) ? 1.0 : -1.0);
}

void Suspension::update() {
    check_limits();
    double sf = compute_spring_force(K, x, x0, F0);
    double df = compute_damper_force(v, bump, rebound);
    force = (sf + df) * bellcrank;
}

}
