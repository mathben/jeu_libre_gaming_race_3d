#include "doctest.h"
#include <cmath>

// Standalone Pacejka function for testing (no Godot dependency)
struct PacejkaParams {
    double B = 10.0;   // Stiffness
    double C = 1.9;    // Shape
    double D = 1.0;    // Peak
    double E = -0.97;  // Curvature
};

double pacejka_magic_formula(double slip, const PacejkaParams& p) {
    return p.D * sin(p.C * atan(p.B * slip - p.E * (p.B * slip - atan(p.B * slip))));
}

TEST_CASE("Pacejka Magic Formula") {
    PacejkaParams params;

    SUBCASE("zero slip produces zero force") {
        double force = pacejka_magic_formula(0.0, params);
        CHECK(force == doctest::Approx(0.0).epsilon(0.001));
    }

    SUBCASE("positive slip produces positive force") {
        double force = pacejka_magic_formula(0.1, params);
        CHECK(force > 0.0);
    }

    SUBCASE("force is bounded by D parameter") {
        for (double slip = 0.0; slip <= 1.0; slip += 0.01) {
            double force = pacejka_magic_formula(slip, params);
            CHECK(std::abs(force) <= std::abs(params.D) * 1.01);
        }
    }

    SUBCASE("force peaks then decreases (saturation)") {
        double prev = 0.0;
        double peak_slip = 0.0;
        bool found_peak = false;

        for (double slip = 0.01; slip <= 0.5; slip += 0.01) {
            double force = pacejka_magic_formula(slip, params);
            if (force < prev && !found_peak) {
                found_peak = true;
                peak_slip = slip - 0.01;
            }
            prev = force;
        }
        CHECK(found_peak);
        CHECK(peak_slip > 0.05);
        CHECK(peak_slip < 0.3);
    }

    SUBCASE("antisymmetric: negative slip gives negative force") {
        double pos = pacejka_magic_formula(0.1, params);
        double neg = pacejka_magic_formula(-0.1, params);
        CHECK(neg == doctest::Approx(-pos).epsilon(0.001));
    }

    SUBCASE("higher D increases peak force proportionally") {
        PacejkaParams high_d = params;
        high_d.D = 2.0;
        double force_normal = pacejka_magic_formula(0.1, params);
        double force_high = pacejka_magic_formula(0.1, high_d);
        CHECK(force_high == doctest::Approx(force_normal * 2.0).epsilon(0.01));
    }
}

TEST_CASE("Tire force with vertical load") {
    PacejkaParams params;

    SUBCASE("force scales with vertical load") {
        double load_1 = 4000.0;
        double load_2 = 8000.0;
        double slip = 0.08;
        double mu = 1.0;
        PacejkaParams p1 = params;
        p1.D = mu * load_1;
        PacejkaParams p2 = params;
        p2.D = mu * load_2;

        double force_1 = pacejka_magic_formula(slip, p1);
        double force_2 = pacejka_magic_formula(slip, p2);

        CHECK(force_2 > force_1);
        CHECK(force_2 == doctest::Approx(force_1 * 2.0).epsilon(0.1));
    }
}
