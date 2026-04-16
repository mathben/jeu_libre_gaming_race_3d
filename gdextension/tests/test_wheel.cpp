#include "doctest.h"
#include <cmath>
#include <algorithm>

// Standalone suspension model for testing
struct SuspensionState {
    double rest_length = 0.35;     // m
    double stiffness = 45000.0;    // N/m
    double damping = 4500.0;       // N*s/m
    double current_length = 0.35;  // m
    double velocity = 0.0;         // m/s
};

struct SuspensionResult {
    double force;            // N (upward)
    double compression;      // 0-1
};

SuspensionResult calculate_suspension(const SuspensionState& s, double ground_distance, double dt) {
    SuspensionResult result;

    double new_length = std::clamp(ground_distance, 0.0, s.rest_length);
    double compression_dist = s.rest_length - new_length;
    double velocity = (new_length - s.current_length) / dt;

    double spring_force = s.stiffness * compression_dist;
    double damper_force = -s.damping * velocity;

    result.force = std::max(0.0, spring_force + damper_force);
    result.compression = compression_dist / s.rest_length;
    return result;
}

TEST_CASE("Suspension spring force") {
    SuspensionState s;
    double dt = 1.0 / 120.0;

    SUBCASE("at rest length produces zero force") {
        auto r = calculate_suspension(s, s.rest_length, dt);
        CHECK(r.force == doctest::Approx(0.0).epsilon(1.0));
        CHECK(r.compression == doctest::Approx(0.0).epsilon(0.01));
    }

    SUBCASE("compressed produces upward force") {
        s.current_length = 0.25;  // already at this position, velocity ~= 0
        auto r = calculate_suspension(s, 0.25, dt);
        CHECK(r.force > 0.0);
        CHECK(r.force > 3000.0);
        CHECK(r.force < 6000.0);
    }

    SUBCASE("fully compressed gives max force") {
        auto r = calculate_suspension(s, 0.0, dt);
        CHECK(r.compression == doctest::Approx(1.0).epsilon(0.01));
        CHECK(r.force > 10000.0);
    }

    SUBCASE("beyond rest length gives zero force (no tension)") {
        auto r = calculate_suspension(s, 0.5, dt);
        CHECK(r.force == doctest::Approx(0.0).epsilon(1.0));
    }
}

TEST_CASE("Suspension damping") {
    double dt = 1.0 / 120.0;

    SUBCASE("fast compression increases force") {
        SuspensionState s1;
        s1.current_length = 0.35;
        auto r1 = calculate_suspension(s1, 0.30, dt);

        SuspensionState s2;
        s2.current_length = 0.34;
        auto r2 = calculate_suspension(s2, 0.30, dt);

        CHECK(r1.force > r2.force);
    }
}
