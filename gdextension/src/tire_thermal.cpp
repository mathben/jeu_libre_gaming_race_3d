#include "tire_thermal.h"
#include <cmath>
#include <algorithm>

namespace godot {

void TireThermal::update(
    double dt, double slip, double vertical_load,
    double wheel_speed, double fx, double fy
) {
    // === HEAT GAIN ===
    // From Speed Dreams wheel.cpp:1029-1043

    // Hysteresis heat (rolling + slip) — reduced from Speed Dreams for gameplay
    double hysteresis = 0.005 * sqrt(std::max(1.0 - wear * 0.25, 0.0)) + 0.05 * slip * 2.0;
    double energy_gain = vertical_load * std::abs(wheel_speed) * dt * hysteresis;

    // Lateral + longitudinal force heating — reduced 100x for slower warm-up
    double force_total = sqrt(fx * fx + fy * fy);
    double energy_mod = force_total * std::abs(force_total) * dt * 0.000004;

    // === HEAT LOSS ===
    // Convection: h(v) = 5.9 + 3.7 * wheel_speed
    // From Speed Dreams wheel.cpp:1048-1050
    double delta_T = T - T_ambient;
    double h = convection_base + convection_speed * std::abs(wheel_speed);
    double energy_loss = h * delta_T * surface_area * dt;

    // === NET TEMPERATURE ===
    double delta_energy = energy_gain + energy_mod - energy_loss;
    T += delta_energy / heat_capacity;

    // Static cooling at low load
    if (vertical_load < 100.0) {
        T -= 0.01 * std::abs(T - T_ambient) * dt;
    }

    // Cap at 200°C (blowout)
    T = std::clamp(T, T_ambient - 10.0, 473.15);

    // === WEAR ===
    // From Speed Dreams wheel.cpp:1096-1101
    double delta_wear = slip * std::abs(wheel_speed) * dt * (energy_mod + vertical_load)
                        * wear_rate * 9e-14;
    wear = std::clamp(wear + delta_wear, 0.0, 1.0);

    // === GRAINING ===
    // From Speed Dreams wheel.cpp:1103-1119
    double grain_temp = 0.25 * T + 0.75 * T_opt;
    double delta_graining = (grain_temp - T) * delta_wear;
    if (delta_graining > 0.0) delta_graining *= wear;
    graining = std::clamp(graining + delta_graining, 0.0, 1.0);

    // === GRIP FACTOR ===
    // Temperature effect: from Speed Dreams wheel.cpp:1122-1145
    double di = 0.0;
    double min_opt = T_opt - 40.0;  // cold boundary

    if (T < T_opt - 20.0) {
        // Cold zone
        di = (T - min_opt) / std::max(min_opt - T_ambient, 1.0);
    } else if (T <= T_opt) {
        // Near-optimal zone
        di = (T - T_opt) / std::max(T_opt - min_opt, 1.0) * 0.125;
    } else {
        // Hot zone
        di = (T - T_opt) / std::max(T_opt - T_ambient, 1.0);
    }

    double temp_grip = (1.0 - std::min(di * di, 1.0)) / 4.0 + 3.0 / 4.0;

    // Graining effect
    temp_grip *= (1.0 - graining / 10.0);

    // Wear effect: from Speed Dreams wheel.cpp:1147-1166
    double wear_grip = 1.0;
    if (wear < 0.25) {
        wear_grip = 1.0;
    } else if (wear < 0.5) {
        wear_grip = 1.0 - ((wear - 0.25) / 0.5) * 0.01;  // drop to 0.99
    } else if (wear < 0.75) {
        wear_grip = 0.99 - ((wear - 0.5) / 0.25) * 0.04;  // drop to 0.95
    } else {
        wear_grip = 0.95 - ((wear - 0.75) / 0.25) * 0.15;  // drop to 0.80
    }

    grip_factor = temp_grip * wear_grip;

    // Puncture
    if (wear >= 1.0 || T >= 473.14) {
        grip_factor = 0.25;
    }
}

double TireThermal::get_grip_factor() const {
    return grip_factor;
}

}
