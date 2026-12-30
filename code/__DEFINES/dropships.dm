// Legacy identifiers of dropship hardpoint/equipment types
#define DROPSHIP_WEAPON "dropship_weapon"
#define DROPSHIP_CREW_WEAPON "dropship_crew_weapon"
#define DROPSHIP_ELECTRONICS "dropship_electronics"
#define DROPSHIP_FUEL_EQP "dropship_fuel_equipment"
#define DROPSHIP_COMPUTER "dropship_computer"

// Dropship equipment mount compatibility flags
#define DROPSHIP_CATEGORY_WEAPON (1<<0)
#define DROPSHIP_CATEGORY_CREW_WEAPON (1<<1)
#define DROPSHIP_CATEGORY_ELECTRONICS (1<<2)
#define DROPSHIP_CATEGORY_FUEL (1<<3)
#define DROPSHIP_CATEGORY_COMPUTER (1<<4)

//Automated transport
#define DROPSHIP_MAX_AUTO_DELAY 60 SECONDS
#define DROPSHIP_MIN_AUTO_DELAY 10 SECONDS
#define DROPSHIP_AUTO_RETRY_COOLDOWN 20 SECONDS
#define DROPSHIP_MEDEVAC_COOLDOWN 20 SECONDS

// Firemission shadow animation
#define CAS_SHADOW_EXIT_DURATION (1.4 SECONDS)
#define CAS_SHADOW_FADE_IN 0.1
#define CAS_SHADOW_CLIMB_START 0.55
#define CAS_SHADOW_FINAL_SCALE 0.45

//Hatches states
#define SHUTTLE_DOOR_BROKEN -1
#define SHUTTLE_DOOR_UNLOCKED 0
#define SHUTTLE_DOOR_LOCKED 1

// Omaha/Midway /obj/deployer/shuttle/dropship/dummy_part ramp parts
#define SHUTTLE_RAMP_FIRST "first_ramp"
#define SHUTTLE_RAMP_SECOND "second_ramp"
#define SHUTTLE_RAMP_THIRD "third_ramp"
#define SHUTTLE_RAMP_FOURTH "fourth_ramp"
#define SHUTTLE_RAMP_FIFTH "fith_ramp"

/// Independent of a hive's normal ceiling protection. Spore pylons provide both effects.
#define ANTIAIR_DAMAGE_WEAPONS (1<<0)
#define ANTIAIR_BLOCK_CAMERA (1<<1)
#define ANTIAIR_BLOCK_DIRECT_FIRE (1<<2)
#define ANTIAIR_EXTINGUISH_FLARES (1<<3)
#define ANTIAIR_INTERFERENCE (ANTIAIR_BLOCK_CAMERA | ANTIAIR_BLOCK_DIRECT_FIRE)

/// Corrosion tiers used for field selection and overlay defaults.
#define CORROSION_WEAK 1
#define CORROSION_REGULAR 2
#define CORROSION_STRONG 3
