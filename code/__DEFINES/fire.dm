#define FIRE_DAMAGE_PER_LEVEL 3
#define FIRE_DAMAGE_PER_LEVEL_MOB 1.5
#define FIRE_LEVEL_DECAY(delta_time, weather_strength) ((delta_time) * (1 + (weather_strength) * 0.5))

#define IGNITE_FAILED 0
#define IGNITE_ON_FIRE (1<<0)
#define IGNITE_IGNITED (1<<1)

/// Sources of ignition for resin walls and doors.
#define RESIN_FIRE_DIRECT 1
#define RESIN_FIRE_SPREAD 2
#define RESIN_FIRE_FLOOR_TRANSFER 3
