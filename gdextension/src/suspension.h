#ifndef SUSPENSION_H
#define SUSPENSION_H

namespace godot {

struct DamperDef {
    double C1 = 5000.0;
    double b1 = 0.0;
    double v1 = 0.5;
    double C2 = 3000.0;
    double b2 = 0.0;
};

struct Suspension {
    double K = 55000.0;
    double F0 = 0.0;
    double x0 = 0.0;
    double xMax = 0.5;
    double packers = -0.5;
    double bellcrank = 1.0;
    DamperDef bump;
    DamperDef rebound;
    double x = 0.0;
    double v = 0.0;
    double force = 0.0;

    void init();
    void check_limits();
    void update();

    static double compute_spring_force(double K, double x, double x0, double F0);
    static double compute_damper_force(double v, const DamperDef& bump, const DamperDef& rebound);
};

}

#endif
