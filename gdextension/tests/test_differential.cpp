#include "doctest.h"
#include <cmath>

struct LSDParams {
    double dSlipMax = 0.75;
    double lockInputTq = 300.0;
};

struct LSDResult { double torque_left; double torque_right; };

LSDResult lsd_update(double drive_torque, double spin_left, double spin_right, const LSDParams& p) {
    double propTq = std::abs(drive_torque) / p.lockInputTq;
    double rate = (propTq > 0.0) ? (1.0 - exp(-propTq * propTq)) : 0.0;
    double pressure = tanh(rate * (spin_right - spin_left));
    double bias = p.dSlipMax * 0.5 * pressure;
    LSDResult r;
    r.torque_left = drive_torque * (0.5 + bias);
    r.torque_right = drive_torque * (0.5 - bias);
    return r;
}

TEST_CASE("LSD Differential") {
    LSDParams p;

    SUBCASE("equal spin = equal torque") {
        auto r = lsd_update(1000.0, 100.0, 100.0, p);
        CHECK(r.torque_left == doctest::Approx(500.0).epsilon(1.0));
        CHECK(r.torque_right == doctest::Approx(500.0).epsilon(1.0));
    }

    SUBCASE("right spins faster = more torque to left") {
        auto r = lsd_update(1000.0, 50.0, 150.0, p);
        CHECK(r.torque_left > r.torque_right);
    }

    SUBCASE("left spins faster = more torque to right") {
        auto r = lsd_update(1000.0, 150.0, 50.0, p);
        CHECK(r.torque_right > r.torque_left);
    }

    SUBCASE("torque sums to input") {
        auto r = lsd_update(1000.0, 50.0, 150.0, p);
        CHECK(r.torque_left + r.torque_right == doctest::Approx(1000.0).epsilon(0.1));
    }

    SUBCASE("zero torque = zero output") {
        auto r = lsd_update(0.0, 100.0, 200.0, p);
        CHECK(r.torque_left == doctest::Approx(0.0).epsilon(0.1));
        CHECK(r.torque_right == doctest::Approx(0.0).epsilon(0.1));
    }

    SUBCASE("low torque = weak locking") {
        auto r_low = lsd_update(100.0, 50.0, 150.0, p);
        auto r_high = lsd_update(1000.0, 50.0, 150.0, p);
        double bias_low = r_low.torque_left - r_low.torque_right;
        double bias_high = r_high.torque_left - r_high.torque_right;
        CHECK(std::abs(bias_high) > std::abs(bias_low));
    }
}
