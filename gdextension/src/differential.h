#ifndef DIFFERENTIAL_H
#define DIFFERENTIAL_H

namespace godot {

struct Differential {
    double dSlipMax = 0.75;
    double lockInputTq = 300.0;

    void update(double drive_torque, double spin_left, double spin_right,
                double &out_left, double &out_right) const;
};

}

#endif
