//Life variables

/// Defines how much oxyloss humans can get per tick. A tile with no air at all (such as space) applies this value, otherwise it's a percentage of it.
#define HUMAN_MAX_OXYLOSS 1
/// The amount of damage you'll get when in critical condition. We want this to be a 5 minute deal = 300s. There are 50HP to get through, so (1/6)*last_tick_duration per second. Breaths however only happen every 3 ticks.
#define HUMAN_CRIT_MAX_OXYLOSS 1

///////////////////HUMAN BLOODTYPES///////////////////
#define HUMAN_BLOODTYPES list("O-","O+","A-","A+","B-","B+","AB-","AB+")

/// this is added to human skin tone to get value of pale_max variable
#define HUMAN_MAX_PALENESS 30

/// takes 40ds = 4s to strip someone.
#define HUMAN_STRIP_DELAY 40
#define POCKET_STRIP_DELAY 20

///////////////////LIMB FLAGS///////////////////

#define LIMB_ORGANIC (1<<0)
#define LIMB_ROBOT (1<<1)

/// not completely robot, but pseudohuman
#define LIMB_SYNTHSKIN (1<<2)

#define LIMB_BROKEN (1<<3)

/// limb is missing
#define LIMB_DESTROYED (1<<4)
#define LIMB_SPLINTED (1<<5)

/// limb is deformed by mutations
#define LIMB_MUTATED (1<<6)
/// limb was amputated cleanly or destroyed limb was cleaned up, thus causing no pain
#define LIMB_AMPUTATED (1<<7)
/// Splint is indestructible
#define LIMB_SPLINTED_INDESTRUCTIBLE (1<<8)
/// A prosthetic that's been attached to the body but not connected to the brain.
#define LIMB_UNCALIBRATED_PROSTHETIC (1<<9)
/// Limb has third degree burns
#define LIMB_THIRD_DEGREE_BURNS (1<<10)
/// Limb has eschar
#define LIMB_ESCHAR (1<<11)

///////////////////SURGERY FLAGS///////////////////
//Surgery defines strictly for overlay application.

///The surgical site is bleeding.
#define INCISION_BLEEDING (1<<0)

///The surgical site is not bleeding.
#define INCISION_CLAMPED (1<<1)

///The incision has not yet been widened.
#define INCISION_MADE (1<<2)

///The incision has been widened.
#define INCISION_WIDENED (1<<3)

///The widened incision's skull or ribcage can be mended on this step.
#define INCISION_BONE_CLOSED (1<<4)

///The widened incision's skull or ribcage cannot be mended on this step.
#define INCISION_BONE_OPENED (1<<5)

////The widened incision's pelvic bones cannot be mended on this step.
#define INCISION_PELVIS_HIDDEN (1<<6)

///The widened incision's pelvic bones can be mended on this step.
#define INCISION_PELVIS_EXPOSED (1<<7)

///The operation is on a limb that is internally bleeding. Can be any step until IB is fixed.
#define INCISION_INT_BLEEDING (1<<8)

///////////////////WOUND DEFINES///////////////////

//wound flags. Different examine text + bandage overlays + whether various medical items can be used.
#define WOUND_BANDAGED (1<<0)
#define WOUND_SUTURED (1<<1)

//return values for suturing.
#define SUTURED (1<<0)
#define SUTURED_FULLY (1<<1)

//return values for bandaging/salving.

/// Relevant wounds exist, bandaged them.
#define WOUNDS_BANDAGED (1<<0)
/// Relevant wounds exist, but they're already bandaged.
#define WOUNDS_ALREADY_TREATED (1<<1)

///////////////OLD SURGERY DEFINES, USED BY AUTODOC///////////////
#define HEMOSTAT_MIN_DURATION 20
#define HEMOSTAT_MAX_DURATION 40

#define BONESETTER_MIN_DURATION 40
#define BONESETTER_MAX_DURATION 60

#define BONEGEL_REPAIR_MIN_DURATION 20
#define BONEGEL_REPAIR_MAX_DURATION 40

#define FIXVEIN_MIN_DURATION 40
#define FIXVEIN_MAX_DURATION 60

#define FIX_ORGAN_MIN_DURATION 40
#define FIX_ORGAN_MAX_DURATION 60

#define RETRACTOR_MIN_DURATION 10
#define RETRACTOR_MAX_DURATION 20

#define CIRCULAR_SAW_MIN_DURATION 40
#define CIRCULAR_SAW_MAX_DURATION 60

#define INCISION_MANAGER_MIN_DURATION 40
#define INCISION_MANAGER_MAX_DURATION 60

#define SCALPEL_MIN_DURATION 20
#define SCALPEL_MAX_DURATION 40

#define CAUTERY_MIN_DURATION 40
#define CAUTERY_MAX_DURATION 60

#define AMPUTATION_MIN_DURATION 70
#define AMPUTATION_MAX_DURATION 90

#define SURGICAL_DRILL_MIN_DURATION 70
#define SURGICAL_DRILL_MAX_DURATION 90

#define IMPLANT_MIN_DURATION 40
#define IMPLANT_MAX_DURATION 60

#define REMOVE_OBJECT_MIN_DURATION 40
#define REMOVE_OBJECT_MAX_DURATION 60

#define BONECHIPS_MAX_DAMAGE 20

#define BRAIN_DAMAGE_STAGE_SIZE 20
#define BRAIN_DAMAGE_INTERACTION_LIMIT (3 * BRAIN_DAMAGE_STAGE_SIZE)
#define BRAIN_DAMAGE_REVIVAL_LIMIT (5 * BRAIN_DAMAGE_STAGE_SIZE)

// Revival blockers. Both repairable failures can occur together.
#define REVIVAL_BLOCK_HEART (1<<0)
#define REVIVAL_BLOCK_BRAIN (1<<1)
#define REVIVAL_BLOCK_PERMANENT (1<<2)

#define LIMB_PRINTING_TIME 550
#define LIMB_METAL_AMOUNT 125

// Holocard defines
#define HOLOCARD_ACCURACY_HANDHELD 0
#define HOLOCARD_ACCURACY_MANUAL 1
#define HOLOCARD_ACCURACY_BODYSCANNER 2 //! Bodyscanners will always be able to set the correct holotag

// ORDERS
#define COMMAND_ORDER_RANGE 7
#define COMMAND_ORDER_COOLDOWN 800 // 1 minute 20 seconds
#define COMMAND_ORDER_MOVE "move"
#define COMMAND_ORDER_FOCUS "focus"
#define COMMAND_ORDER_HOLD "hold"

#define ORDER_HOLD_MAX_LEVEL 15
#define ORDER_HOLD_CALC_LEVEL 20
#define ORDER_MOVE_MAX_LEVEL 50
#define ORDER_FOCUS_MAX_LEVEL   50

//Human Overlays Indexes used in update_icons/////////
#define BODYPARTS_LAYER 45
#define DAMAGE_LAYER 44
#define EYES_LAYER 43	//eyes above damage

#define UNDERWEAR_LAYER 42
#define UNDERSHIRT_LAYER 41
#define MUTANTRACE_LAYER 40

/// For use by Hunter Flay
#define FLAY_LAYER 39
#define UNIFORM_LAYER 38

/// bs12 specific. this hack is probably gonna come back to haunt me
#define TAIL_LAYER 37

#define ID_LAYER 36
#define SHOES_LAYER 35
#define GLOVES_LAYER 34

/// For splint and gauze overlays
#define SURGERY_LAYER 33
#define MEDICAL_LAYER 32

#define SUIT_LAYER 31
#define SUIT_GARB_LAYER 30
#define SUIT_SQUAD_LAYER 29
#define GLASSES_LAYER 28
#define BELT_LAYER 27
#define BACK_LAYER 26
#define HAIR_LAYER 25
#define HAIR_GRADIENT_LAYER 24
#define SUIT_STORE_LAYER 23
#define FACIAL_LAYER 22
#define EARS_LAYER 21
#define FACEMASK_LAYER 20

/// Unrevivable headshot overlays, suicide/execution.
#define HEADSHOT_LAYER 19
#define HEAD_LAYER 18
#define HEAD_SQUAD_LAYER 17
#define HEAD_GARB_LAYER_6 16 // These actual defines are unused but this space within the overlays list is
#define HEAD_GARB_LAYER_5 15 //  |
#define HEAD_GARB_LAYER_4 14 //  |
#define HEAD_GARB_LAYER_3 13 //  |
#define HEAD_GARB_LAYER_2 12 // End here
#define HEAD_GARB_LAYER 11

/// For backpacks when mob is facing north
#define BACK_FRONT_LAYER 10
#define COLLAR_LAYER 9
#define HANDCUFF_LAYER 8
#define LEGCUFF_LAYER 7
#define L_HAND_LAYER 6
#define R_HAND_LAYER 5

/// Chestburst overlay
#define BURST_LAYER 4
/// for target sprites when held at gun point, and holo cards.
#define TARGETED_LAYER 3
/// If you're on fire
#define FIRE_LAYER 2
/// If you're hit by an acid DoT
#define EFFECTS_LAYER 1

#define TOTAL_LAYERS 45
#define MAX_HEAD_GARB_LAYERS 6
//////////////////////////////////

//Synthetic Defines
#define SYNTH_GEN_ONE "First Generation Synthetic"
#define SYNTH_GEN_TWO "Second Generation Synthetic"
#define SYNTH_GEN_THREE "Third Generation Synthetic"
#define SYNTH_COMBAT "W-Y Combat Android"
#define SYNTH_INFILTRATOR "Infiltrator Synthetic"
#define SYNTH_WORKING_JOE "Working Joe"
#define SYNTH_HAZARD_JOE "Hazard Joe"
#define SYNTH_UPP_JOE "Dzho Automaton"
#define SYNTH_DANIEL "Daniel"
#define SYNTH_K9 "Synthetic K9"

#define PLAYER_SYNTHS list(SYNTH_GEN_ONE, SYNTH_GEN_TWO, SYNTH_GEN_THREE)
#define SYNTH_TYPES list(SYNTH_COMBAT, SYNTH_INFILTRATOR, SYNTH_WORKING_JOE, SYNTH_DANIEL, SYNTH_GEN_ONE, SYNTH_GEN_TWO, SYNTH_GEN_THREE)

// Human religion defines
#define RELIGION_PROTESTANT "Christianity (Protestant)"
#define RELIGION_CATHOLIC "Christianity (Catholic)"
#define RELIGION_ORTHODOX "Christianity (Orthodox)"
#define RELIGION_MORMONISM "Christianity (Mormonism)"
#define RELIGION_CHRISTIANITY_OTHER "Christianity (Other)"
#define RELIGION_JUDAISM "Judaism"
#define RELIGION_SHIA "Islam (Shia)"
#define RELIGION_SUNNI "Islam (Sunni)"
#define RELIGION_BUDDHISM "Buddhism"
#define RELIGION_HINDUISM "Hinduism"
#define RELIGION_SIKHISM "Sikhism"
#define RELIGION_SHINTOISM "Shintoism"
#define RELIGION_WICCANISM "Wiccanism"
#define RELIGION_PAGANISM "Paganism (Wicca)"
#define RELIGION_MINOR "Minor Religion"
#define RELIGION_ATHEISM "Atheism"
#define RELIGION_AGNOSTICISM "Agnostic"

#define MAXIMUM_DROPPED_OBJECTS_REMEMBERED 5

//--- body 'cosmetic' stuff ---//

#define BODY_TYPE_NOMUSCLE "No Muscles"
/// default body type
#define BODY_TYPE_LEAN "Lean"
#define BODY_TYPE_RIPPED "Ripped"

#define BODY_SIZE_THIN "Thin"
/// default body size
#define BODY_SIZE_AVERAGE "Average"
#define BODY_SIZE_LARGE "Large"

/// default skin color
#define SKIN_COLOR_PALE2 "Pale 2"

/// eyelid states
#define EYELID_OPEN "open"
#define EYELID_CLOSED "closed"
#define EYELID_CLOSED_VOLUNTARILY "closed_voluntarily"
#define EYELID_SWITCH "switch"
#define EYELID_FLAYED "flayed"
/// How long the lids stay closed during a normal life blink
#define EYELID_BLINK_CLOSED_TIME (0.15 SECONDS)
/// Base open interval between normal blinks (seconds, before status modifiers)
#define EYELID_BLINK_OPEN_BASE 3
/// Sleep levels, lower means closer to waking, progressive actions while sleeping will force waking
#define NAPPING_LEVEL_AWAKE 0
#define NAPPING_LEVEL_SHALLOW 1
#define NAPPING_LEVEL_TRANSITIONAL 2
#define NAPPING_LEVEL_DEEP 3

//--- end ---//
