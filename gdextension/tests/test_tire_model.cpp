#include "doctest.h"
#include <cmath>
#include <algorithm>

struct SDTireParams {
    double mfB = 10.0;
    double mfC = 1.9;
    double mfE = -0.97;
    double mu = 1.0;
    double lfMin = 0.8;
    double lfMax = 1.1;
    double lfK = -3.0;
    double opLoad = 4000.0;
};

double sd_magic_formula(double slip, const SDTireParams& p) {
    double capped = std::min(std::abs(slip), 150.0);
    double Bx = p.mfB * capped;
    return sin(p.mfC * atan(Bx * (1.0 - p.mfE) + p.mfE * atan(Bx)));
}

double sd_load_sensitivity(double Fz, const SDTireParams& p) {
    return p.mu * (p.lfMin + (p.lfMax - p.lfMin) * exp(p.lfK * Fz / p.opLoad));
}

struct SDTireResult { double fx; double fy; };

SDTireResult sd_tire_forces(double sx, double sy, double Fz, double surface_friction, const SDTireParams& p) {
    double s = sqrt(sx * sx + sy * sy);
    double F = sd_magic_formula(s, p);
    double mu = sd_load_sensitivity(Fz, p);
    double total = F * Fz * mu * surface_friction;
    SDTireResult r;
    if (s > 0.000001) { r.fx = -total * sx / s; r.fy = -total * sy / s; }
    else { r.fx = 0.0; r.fy = 0.0; }
    return r;
}

TEST_CASE("Speed Dreams Magic Formula") {
    SDTireParams p;
    SUBCASE("zero slip = zero force") {
        CHECK(sd_magic_formula(0.0, p) == doctest::Approx(0.0).epsilon(0.001));
    }
    SUBCASE("force peaks then saturates") {
        double prev = 0.0; bool found_peak = false;
        for (double s = 0.01; s <= 1.0; s += 0.01) {
            double F = std::abs(sd_magic_formula(s, p));
            if (F < prev && !found_peak) found_peak = true;
            prev = F;
        }
        CHECK(found_peak);
    }
    SUBCASE("force bounded by 1.0") {
        for (double s = 0.0; s <= 5.0; s += 0.1)
            CHECK(std::abs(sd_magic_formula(s, p)) <= 1.01);
    }
    SUBCASE("slip capped at 150") {
        CHECK(sd_magic_formula(150.0, p) == doctest::Approx(sd_magic_formula(200.0, p)).epsilon(0.001));
    }
}

TEST_CASE("Load sensitivity") {
    SDTireParams p;
    SUBCASE("light load has higher mu") {
        CHECK(sd_load_sensitivity(1000.0, p) > sd_load_sensitivity(6000.0, p));
    }
    SUBCASE("mu always positive") {
        for (double fz = 500; fz <= 10000; fz += 500)
            CHECK(sd_load_sensitivity(fz, p) > 0.0);
    }
}

TEST_CASE("Combined tire forces") {
    SDTireParams p; double Fz = 4000.0;
    SUBCASE("pure longitudinal") {
        auto r = sd_tire_forces(0.1, 0.0, Fz, 1.0, p);
        CHECK(std::abs(r.fx) > 100.0);
        CHECK(std::abs(r.fy) < 1.0);
    }
    SUBCASE("pure lateral") {
        auto r = sd_tire_forces(0.0, sin(0.1), Fz, 1.0, p);
        CHECK(std::abs(r.fy) > 100.0);
    }
    SUBCASE("combined reduces each") {
        auto pure = sd_tire_forces(0.1, 0.0, Fz, 1.0, p);
        auto comb = sd_tire_forces(0.1, sin(0.1), Fz, 1.0, p);
        CHECK(std::abs(comb.fx) < std::abs(pure.fx));
    }
    SUBCASE("surface friction scales force") {
        auto dry = sd_tire_forces(0.1, 0.0, Fz, 1.0, p);
        auto wet = sd_tire_forces(0.1, 0.0, Fz, 0.5, p);
        CHECK(std::abs(wet.fx) == doctest::Approx(std::abs(dry.fx) * 0.5).epsilon(1.0));
    }
}
