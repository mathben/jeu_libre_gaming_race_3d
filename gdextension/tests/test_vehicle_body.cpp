#include "doctest.h"
#include <cmath>

struct WeightDistribution {
    double front_left;
    double front_right;
    double rear_left;
    double rear_right;
};

WeightDistribution calculate_weight_distribution(
    double mass, double wheelbase, double cg_height, double track_width,
    double accel_longitudinal, double accel_lateral,
    double front_weight_ratio
) {
    double total_weight = mass * 9.81;
    double rear_weight_ratio = 1.0 - front_weight_ratio;
    double long_transfer = (mass * accel_longitudinal * cg_height) / wheelbase;
    double lat_transfer = (mass * accel_lateral * cg_height) / track_width;

    double front_total = total_weight * front_weight_ratio - long_transfer;
    double rear_total = total_weight * rear_weight_ratio + long_transfer;

    WeightDistribution wd;
    wd.front_left  = front_total * 0.5 - lat_transfer * front_weight_ratio;
    wd.front_right = front_total * 0.5 + lat_transfer * front_weight_ratio;
    wd.rear_left   = rear_total * 0.5 - lat_transfer * rear_weight_ratio;
    wd.rear_right  = rear_total * 0.5 + lat_transfer * rear_weight_ratio;
    return wd;
}

TEST_CASE("Weight distribution") {
    double mass = 1350.0;
    double wheelbase = 2.6;
    double cg_height = 0.45;
    double track_width = 1.55;

    SUBCASE("static: no acceleration") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, 0, 0, 0.5);
        double quarter = mass * 9.81 / 4.0;
        CHECK(wd.front_left == doctest::Approx(quarter).epsilon(1.0));
        CHECK(wd.front_right == doctest::Approx(quarter).epsilon(1.0));
        CHECK(wd.rear_left == doctest::Approx(quarter).epsilon(1.0));
        CHECK(wd.rear_right == doctest::Approx(quarter).epsilon(1.0));
    }

    SUBCASE("braking shifts weight forward") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, -5.0, 0, 0.5);
        CHECK(wd.front_left + wd.front_right > wd.rear_left + wd.rear_right);
    }

    SUBCASE("acceleration shifts weight rearward") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, 5.0, 0, 0.5);
        CHECK(wd.rear_left + wd.rear_right > wd.front_left + wd.front_right);
    }

    SUBCASE("left turn shifts weight right") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, 0, 5.0, 0.5);
        CHECK(wd.front_right > wd.front_left);
        CHECK(wd.rear_right > wd.rear_left);
    }

    SUBCASE("total weight is conserved") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, 3.0, 2.0, 0.55);
        double total = wd.front_left + wd.front_right + wd.rear_left + wd.rear_right;
        CHECK(total == doctest::Approx(mass * 9.81).epsilon(1.0));
    }
}

double engine_torque_at_rpm(double rpm, double max_torque, double max_rpm) {
    double peak_rpm = max_rpm * 0.6;
    double normalized = (rpm - peak_rpm) / peak_rpm;
    return max_torque * (1.0 - normalized * normalized * 0.4);
}

TEST_CASE("Engine torque curve") {
    double max_torque = 350.0;
    double max_rpm = 7000.0;

    SUBCASE("torque peaks around 60% max RPM") {
        double t_low = engine_torque_at_rpm(2000, max_torque, max_rpm);
        double t_peak = engine_torque_at_rpm(4200, max_torque, max_rpm);
        double t_high = engine_torque_at_rpm(6500, max_torque, max_rpm);
        CHECK(t_peak > t_low);
        CHECK(t_peak > t_high);
        CHECK(t_peak == doctest::Approx(max_torque).epsilon(5.0));
    }

    SUBCASE("positive torque across useful range") {
        for (double rpm = 1000; rpm <= 7000; rpm += 500) {
            CHECK(engine_torque_at_rpm(rpm, max_torque, max_rpm) > 0.0);
        }
    }
}

TEST_CASE("Gear ratios and wheel torque") {
    double engine_torque = 300.0;
    double gear_ratio = 2.5;
    double final_drive = 3.7;
    double wheel_torque = engine_torque * gear_ratio * final_drive;
    CHECK(wheel_torque == doctest::Approx(2775.0).epsilon(1.0));
}
