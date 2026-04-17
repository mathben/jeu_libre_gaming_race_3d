#ifndef TIRE_THERMAL_H
#define TIRE_THERMAL_H

namespace godot {

struct TireThermal {
    // Temperature (Kelvin)
    double T = 345.0;          // start pre-warmed (72°C) like tire blankets
    double T_ambient = 300.0;  // ambient air temp
    double T_opt = 350.0;      // optimal grip temperature (77°C) — near start temp

    // Wear (0.0 = new, 1.0 = destroyed)
    double wear = 0.0;
    double wear_rate = 1.0;     // compound wear multiplier

    // Graining
    double graining = 0.0;

    // Output
    double grip_factor = 1.0;   // 0.0 to 1.0, multiplied to tire force

    // Thermal parameters
    double heat_capacity = 5000.0;  // J/K (simplified)
    double convection_base = 5.9;   // W/(m²·K) base
    double convection_speed = 3.7;  // W/(m²·K) per m/s
    double surface_area = 0.15;     // m² tire surface

    // Update temperature and grip from physics state
    void update(double dt, double slip, double vertical_load,
                double wheel_speed, double fx, double fy);

    // Get grip multiplier (temperature + wear + graining)
    double get_grip_factor() const;
};

}

#endif
