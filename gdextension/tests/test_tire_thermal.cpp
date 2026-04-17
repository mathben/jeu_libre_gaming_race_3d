#include "doctest.h"
#include <cmath>
#include <algorithm>

// Standalone thermal model for testing
struct TestThermal {
    double T = 300.0;
    double T_ambient = 300.0;
    double T_opt = 360.0;
    double wear = 0.0;
    double grip_factor = 1.0;
    double heat_capacity = 5000.0;

    void update(double dt, double slip, double Fz, double wheel_speed, double fx, double fy) {
        double hysteresis = 0.05 * sqrt(std::max(1.0 - wear * 0.25, 0.0)) + 0.5 * slip * 2.0;
        double energy_gain = Fz * std::abs(wheel_speed) * dt * hysteresis;
        double force_total = sqrt(fx * fx + fy * fy);
        double energy_mod = force_total * std::abs(force_total) * dt * 0.0004;
        double delta_T = T - T_ambient;
        double h = 5.9 + 3.7 * std::abs(wheel_speed);
        double energy_loss = h * delta_T * 0.15 * dt;
        T += (energy_gain + energy_mod - energy_loss) / heat_capacity;
        T = std::clamp(T, T_ambient - 10.0, 473.15);

        // Grip from temperature
        double di = 0.0;
        double min_opt = T_opt - 40.0;
        if (T < T_opt - 20.0)
            di = (T - min_opt) / std::max(min_opt - T_ambient, 1.0);
        else if (T <= T_opt)
            di = (T - T_opt) / std::max(T_opt - min_opt, 1.0) * 0.125;
        else
            di = (T - T_opt) / std::max(T_opt - T_ambient, 1.0);

        grip_factor = (1.0 - std::min(di * di, 1.0)) / 4.0 + 3.0 / 4.0;
    }
};

TEST_CASE("Tire thermal") {
    TestThermal t;

    SUBCASE("starts at ambient") {
        CHECK(t.T == doctest::Approx(300.0));
        CHECK(t.grip_factor == doctest::Approx(1.0));
    }

    SUBCASE("heats up with slip") {
        for (int i = 0; i < 1000; i++)
            t.update(1.0/120.0, 0.2, 4000, 30.0, 3000, 500);
        CHECK(t.T > 310.0);
    }

    SUBCASE("cools down at rest") {
        t.T = 380.0;
        double start_T = t.T;
        for (int i = 0; i < 5000; i++)
            t.update(1.0/120.0, 0.0, 1000, 5.0, 0, 0);  // slight airflow
        CHECK(t.T < start_T);  // temperature decreased
    }

    SUBCASE("grip best at T_opt") {
        t.T = t.T_opt;
        t.update(0.001, 0, 0, 0, 0, 0);
        CHECK(t.grip_factor > 0.99);
    }

    SUBCASE("grip drops when cold") {
        t.T = 280.0;  // very cold
        t.update(0.001, 0, 0, 0, 0, 0);
        CHECK(t.grip_factor < 0.95);
    }

    SUBCASE("grip drops when hot") {
        t.T = 450.0;  // very hot
        t.update(0.001, 0, 0, 0, 0, 0);
        CHECK(t.grip_factor < 0.90);
    }

    SUBCASE("temperature capped at 200C") {
        t.T = 500.0;
        t.update(0.001, 0, 0, 0, 0, 0);
        CHECK(t.T <= 473.15);
    }
}
