#include "doctest.h"
#include <cmath>
#include <algorithm>

struct DamperDef {
    double C1 = 5000.0; double b1 = 0.0; double v1 = 0.5;
    double C2 = 3000.0; double b2 = 0.0;
};

struct SDSusp {
    double K = 55000.0; double F0 = 0.0; double x0 = 0.0;
    double xMax = 0.5; double packers = -0.5; double bellcrank = 1.0;
    DamperDef bump; DamperDef rebound;
    double x = 0.0; double v = 0.0; double force = 0.0;
};

void init_damper(DamperDef& d) { d.b2 = (d.C1 - d.C2) * d.v1 + d.b1; }

double damper_force(const SDSusp& s) {
    double v = std::clamp(s.v, -10.0, 10.0);
    const DamperDef& def = (v < 0.0) ? s.rebound : s.bump;
    double av = std::abs(v);
    double f = (av < def.v1) ? (def.C1 * av + def.b1) : (def.C2 * av + def.b2);
    return f * ((v >= 0) ? 1.0 : -1.0);
}

double spring_force(const SDSusp& s) {
    return std::max(0.0, -s.K * (s.x - s.x0) + s.F0);
}

double susp_update(SDSusp& s) {
    s.x = std::clamp(s.x, s.packers, s.xMax);
    s.force = (spring_force(s) + damper_force(s)) * s.bellcrank;
    return s.force;
}

TEST_CASE("Spring force") {
    SDSusp s; s.K = 55000.0;
    SUBCASE("at rest = zero") { s.x = 0.0; CHECK(spring_force(s) == doctest::Approx(0.0)); }
    SUBCASE("compressed = positive") {
        s.x = -0.05;
        CHECK(spring_force(s) == doctest::Approx(2750.0).epsilon(1.0));
    }
    SUBCASE("extended = clamped zero") { s.x = 0.05; CHECK(spring_force(s) == doctest::Approx(0.0)); }
    SUBCASE("preload") { s.F0 = 500.0; s.x = 0.0; CHECK(spring_force(s) == doctest::Approx(500.0)); }
}

TEST_CASE("2-stage damper") {
    SDSusp s;
    s.bump = {5000.0, 0.0, 0.5, 3000.0, 0.0}; init_damper(s.bump);
    s.rebound = {4000.0, 0.0, 0.5, 2500.0, 0.0}; init_damper(s.rebound);

    SUBCASE("slow bump") { s.v = 0.3; CHECK(damper_force(s) == doctest::Approx(1500.0).epsilon(1.0)); }
    SUBCASE("fast bump") {
        s.v = 1.0;
        // b2 = (5000-3000)*0.5 = 1000, f = 3000*1.0 + 1000 = 4000
        CHECK(damper_force(s) == doctest::Approx(4000.0).epsilon(1.0));
    }
    SUBCASE("continuity at v1") {
        s.v = 0.499; double f1 = damper_force(s);
        s.v = 0.501; double f2 = damper_force(s);
        CHECK(f1 == doctest::Approx(f2).epsilon(10.0));
    }
    SUBCASE("rebound negative") {
        s.v = -0.3; CHECK(damper_force(s) == doctest::Approx(-1200.0).epsilon(1.0));
    }
    SUBCASE("asymmetric") {
        s.v = 0.3; double bf = std::abs(damper_force(s));
        s.v = -0.3; double rf = std::abs(damper_force(s));
        CHECK(bf > rf);
    }
    SUBCASE("velocity clamped") {
        s.v = 15.0; double f15 = damper_force(s);
        s.v = 10.0; double f10 = damper_force(s);
        CHECK(f15 == doctest::Approx(f10).epsilon(1.0));
    }
}

TEST_CASE("Full suspension") {
    SDSusp s; s.K = 55000.0;
    s.bump = {5000.0, 0.0, 0.5, 3000.0, 0.0}; init_damper(s.bump);
    s.rebound = {4000.0, 0.0, 0.5, 2500.0, 0.0}; init_damper(s.rebound);
    s.xMax = 0.5; s.bellcrank = 1.0;

    SUBCASE("compressed with bump") {
        s.x = -0.05; s.v = 0.3;
        CHECK(susp_update(s) > 2750.0);
    }
    SUBCASE("bellcrank scales") {
        s.x = -0.05; s.v = 0.0; s.bellcrank = 0.8;
        CHECK(susp_update(s) == doctest::Approx(2750.0 * 0.8).epsilon(10.0));
    }
    SUBCASE("packers clamp") {
        s.x = -0.1; s.packers = -0.05;
        susp_update(s);
        CHECK(s.x == doctest::Approx(-0.05));
    }
}
