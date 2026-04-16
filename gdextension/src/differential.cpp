#include "differential.h"
#include <cmath>

namespace godot {

void Differential::update(
    double drive_torque, double spin_left, double spin_right,
    double &out_left, double &out_right
) const {
    double propTq = std::abs(drive_torque) / lockInputTq;
    double rate = (propTq > 0.0) ? (1.0 - exp(-propTq * propTq)) : 0.0;
    double pressure = tanh(rate * (spin_right - spin_left));
    double bias = dSlipMax * 0.5 * pressure;
    out_left = drive_torque * (0.5 + bias);
    out_right = drive_torque * (0.5 - bias);
}

}
