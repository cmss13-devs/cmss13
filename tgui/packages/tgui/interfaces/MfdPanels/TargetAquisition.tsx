import { range } from 'common/collections';
import { useState } from 'react';
import { useBackend, useSharedState } from 'tgui/backend';
import { Box, Icon, Stack } from 'tgui/components';

import type { DropshipEquipment } from '../DropshipWeaponsConsole';
import { MfdPanel, type MfdProps } from './MultifunctionDisplay';
import { mfdState, useLazeTarget } from './stateManagers';
import type {
  CasFiremission,
  EquipmentContext,
  FiremissionContext,
  TargetContext,
} from './types';
import {
  FiremissionState,
  getRoofProtection,
  getWeaponCooldownSeconds,
} from './weaponConsoleData';

export const directionLookup = new Map<string, number>();
directionLookup.set('SOUTH', 2);
directionLookup.set('NORTH', 1);
directionLookup.set('WEST', 8);
directionLookup.set('EAST', 4);

const useStrikeMode = () => {
  const [data, set] = useSharedState<string | undefined>(
    'strike-mode',
    undefined,
  );
  return {
    strikeMode: data,
    setStrikeMode: set,
  };
};

export const useStrikeDirection = () => {
  const [data, set] = useSharedState<string | undefined>(
    'strike-direction',
    undefined,
  );
  return {
    strikeDirection: data,
    setStrikeDirection: set,
  };
};

const useWeaponSelectedState = () => {
  const [data, set] = useSharedState<number | undefined>(
    'target-weapon-select',
    undefined,
  );
  return {
    weaponSelected: data,
    setWeaponSelected: set,
  };
};

const useTargetFiremissionSelect = () => {
  const [data, set] = useSharedState<CasFiremission | undefined>(
    'target-firemission-select',
    undefined,
  );
  return {
    firemissionSelected: data,
    setFiremissionSelected: set,
  };
};

export const useTargetOffset = (panelId: string) => {
  const [data, set] = useSharedState(`${panelId}_targetOffset`, 0); // This was originally localState
  return {
    targetOffset: data,
    setTargetOffset: set,
  };
};

const useTargetSubmenu = (panelId: string) => {
  const [data, set] = useSharedState<string | undefined>(
    `${panelId}_target_left`,
    undefined,
  );
  return {
    leftButtonMode: data,
    setLeftButtonMode: set,
  };
};

const useQuickMode = (panelId: string) => {
  const [data, set] = useSharedState<boolean>(`${panelId}_quick_mode`, false);
  return {
    quickMode: data,
    setQuickMode: set,
  };
};

const FiremissionCountdownBar = (props: { readonly color: string }) => {
  const { data } = useBackend<FiremissionContext & { worldtime: number }>();
  const state = data.firemission_state ?? FiremissionState.Idle;
  const initiateTime = data.firemission_initiate_time ?? 0;
  const executionDelay = data.firemission_execution_start ?? 0;
  const cooldownPeriod = data.firemission_cooldown_period ?? 0;

  if (state === FiremissionState.Idle || !initiateTime || !executionDelay) {
    return null;
  }

  const elapsed = data.worldtime - initiateTime;
  const isCooldownPhase = state >= FiremissionState.Firing;

  let progress: number;
  let remainingSec: number;
  let stateLabel: string;
  let barColor: string;

  if (!isCooldownPhase) {
    // Pre fire phase, counting down to firing
    progress = Math.min(1, Math.max(0, elapsed / executionDelay));
    remainingSec = Math.max(0, Math.ceil((executionDelay - elapsed) / 10));
    stateLabel =
      state === FiremissionState.InTransit ? 'IN TRANSIT' : 'ON TARGET';
    barColor = progress < 0.75 ? props.color : '#ff4444';
  } else {
    // Cooldown phase
    const cooldownDuration = cooldownPeriod - executionDelay;
    const cooldownElapsed = elapsed - executionDelay;
    progress =
      cooldownDuration > 0
        ? Math.min(1, Math.max(0, cooldownElapsed / cooldownDuration))
        : 1;
    remainingSec = Math.max(0, Math.ceil((cooldownPeriod - elapsed) / 10));
    stateLabel =
      state === FiremissionState.Firing
        ? 'FIRING'
        : state === FiremissionState.OffTarget
          ? 'OFF TARGET'
          : 'COOLDOWN';
    barColor = '#ffaa00';
  }

  return (
    <Stack.Item>
      <Box mt={1}>
        <h3 style={{ textAlign: 'center', margin: '0 0 4px 0' }}>
          {stateLabel} - {remainingSec}s
        </h3>
        <Box
          style={{
            border: `1px solid ${props.color}`,
            height: '12px',
            width: '100%',
            position: 'relative',
          }}
        >
          <Box
            style={{
              background: barColor,
              height: '100%',
              width: `${(1 - progress) * 100}%`,
              transition: 'width 0.1s linear',
            }}
          />
        </Box>
      </Box>
    </Stack.Item>
  );
};

export const TargetLines = (props: {
  readonly panelId: string;
  readonly color?: string;
}) => {
  const { data } = useBackend<
    EquipmentContext & FiremissionContext & TargetContext
  >();
  const { targetOffset } = useTargetOffset(props.panelId);

  const getColorHex = (color?: string) => {
    switch (color) {
      case 'blue':
        return '#5fb3f0';
      case 'yellow':
        return '#ffff00';
      case 'green':
        return '#00e94e';
      default:
        return '#00e94e';
    }
  };

  const strokeColor = getColorHex(props.color);

  return (
    <>
      {data.targets_data.length > targetOffset && (
        <path
          fillOpacity="0"
          stroke={strokeColor}
          d="M 50 210 l 20 0 l 20 -180 l 40 0"
        />
      )}
      {data.targets_data.length > targetOffset + 1 && (
        <path
          fillOpacity="0"
          stroke={strokeColor}
          d="M 50 220 l 25 0 l 15 -90 l 40 0"
        />
      )}
      {data.targets_data.length > targetOffset + 2 && (
        <path
          fillOpacity="0"
          stroke={strokeColor}
          d="M 50 230 l 20 0 l 20 0 l 40 0"
        />
      )}

      {data.targets_data.length > targetOffset + 3 && (
        <path
          fillOpacity="0"
          stroke={strokeColor}
          d="M 50 240 l 25 0 l 15 90 l 40 0"
        />
      )}
      {data.targets_data.length > targetOffset + 4 && (
        <path
          fillOpacity="0"
          stroke={strokeColor}
          d="M 50 250 l 20 0 l 20 180 l 40 0"
        />
      )}
    </>
  );
};

const leftButtonGenerator = (
  panelId: string,
  fmOffset: number,
  quickMode: boolean,
) => {
  const { data } = useBackend<
    EquipmentContext & FiremissionContext & TargetContext
  >();
  const { leftButtonMode, setLeftButtonMode } = useTargetSubmenu(panelId);
  const { strikeMode, setStrikeMode } = useStrikeMode();
  const { setStrikeDirection } = useStrikeDirection();
  const { firemissionSelected, setFiremissionSelected } =
    useTargetFiremissionSelect();
  const { weaponSelected, setWeaponSelected } = useWeaponSelectedState();
  const weapons = data.equipment_data.filter((x) => x.is_weapon);
  const firemission_mapper = (x: number) => {
    if (x === 0) {
      return {
        children: 'CANCEL',
        onClick: () => {
          setFiremissionSelected(undefined);
          setStrikeMode(undefined);
          setLeftButtonMode(undefined);
        },
      };
    }
    x -= 1;
    const firemission =
      data.firemission_data.length > x ? data.firemission_data[x] : undefined;
    return {
      children: firemission ? (
        <div>
          {firemission.name.length > 7
            ? firemission.name.substring(0, 7) + '...'
            : firemission.name}
        </div>
      ) : undefined,
      borderColor:
        quickMode &&
        firemission &&
        firemissionSelected?.mission_tag === firemission?.mission_tag
          ? '#ff0000'
          : undefined,
      onClick: () => {
        if (firemission) {
          setFiremissionSelected(data.firemission_data[x]);
          setLeftButtonMode(undefined);
        }
      },
    };
  };

  // QUICK MODE LOGIC
  if (quickMode) {
    if (leftButtonMode === 'QUICK_WEAPON') {
      const weaponButtons = [
        {
          children: 'WEAPON',
          onClick: () => {
            setLeftButtonMode('QUICK_FMISS');
            setStrikeMode('firemission');
          },
        },
      ];
      return weaponButtons.concat(
        weapons.map((x) => {
          const hasAmmo = x.ammo !== null && x.ammo !== undefined && x.ammo > 0;
          const isSelected = weaponSelected === x.eqp_tag;
          return {
            children: hasAmmo ? x.shorthand : `${x.shorthand} EMPTY`,
            borderColor: isSelected
              ? '#ff0000'
              : hasAmmo
                ? undefined
                : '#ff0000',
            disabled: !hasAmmo,
            onClick: () => {
              setWeaponSelected(x.eqp_tag);
              setStrikeMode('weapon');
            },
          };
        }),
      );
    }

    const fmButtons = range(fmOffset, fmOffset + 5).map(firemission_mapper);
    fmButtons[0] = {
      children: 'F-MISS',
      onClick: () => {
        setLeftButtonMode('QUICK_WEAPON');
        setStrikeMode('weapon');
      },
    };
    return fmButtons;
  }

  // ORIGINAL LOGIC (when QUICK is not enabled)
  if (leftButtonMode === undefined) {
    return [
      {
        children: 'STRIKE',
        onClick: () => setLeftButtonMode('STRIKE'),
      },
      {
        children: 'VECTOR',
        onClick: () => setLeftButtonMode('VECTOR'),
      },
    ];
  }
  if (leftButtonMode === 'STRIKE') {
    if (strikeMode === 'weapon' && weaponSelected === undefined) {
      const cancelButton = [
        {
          children: 'CANCEL',
          onClick: () => {
            setFiremissionSelected(undefined);
            setStrikeMode(undefined);
            setLeftButtonMode(undefined);
          },
        },
      ];
      return cancelButton.concat(
        weapons.map((x) => {
          return {
            children: x.shorthand,
            onClick: () => {
              setWeaponSelected(x.eqp_tag);
              setLeftButtonMode(undefined);
            },
          };
        }),
      );
    }
    if (strikeMode === 'firemission' && firemissionSelected === undefined) {
      return range(fmOffset, fmOffset + 5).map(firemission_mapper);
    }
    return [
      { children: 'CANCEL', onClick: () => setLeftButtonMode(undefined) },
      {
        children: 'WEAPON',
        onClick: () => {
          setWeaponSelected(undefined);
          setStrikeMode('weapon');
        },
      },
      {
        children: 'F-MISS',
        onClick: () => {
          setFiremissionSelected(undefined);
          setStrikeMode('firemission');
        },
      },
    ];
  }
  if (leftButtonMode === 'VECTOR') {
    return [
      { children: 'CANCEL', onClick: () => setLeftButtonMode(undefined) },
      {
        children: 'SOUTH',
        onClick: () => {
          setStrikeDirection('SOUTH');
          setLeftButtonMode(undefined);
        },
      },
      {
        children: 'NORTH',
        onClick: () => {
          setStrikeDirection('NORTH');
          setLeftButtonMode(undefined);
        },
      },
      {
        children: 'EAST',
        onClick: () => {
          setStrikeDirection('EAST');
          setLeftButtonMode(undefined);
        },
      },
      {
        children: 'WEST',
        onClick: () => {
          setStrikeDirection('WEST');
          setLeftButtonMode(undefined);
        },
      },
    ];
  }

  return [];
};

export const lazeMapper = (offset) => {
  const { act, data } = useBackend<TargetContext>();
  const { selectedTarget, setSelectedTarget } = useLazeTarget();

  const target = data.targets_data?.[offset];
  const isDebug = target?.target_name.includes('debug');

  const buttomLabel = () => {
    if (isDebug) {
      return 'd-' + target?.target_name.split(' ')[3];
    }
    const label = target?.target_name.split(' ')[0] ?? '';
    const squad = label[0] ?? undefined;
    const number = label.split('-')[1] ?? undefined;
    return squad !== undefined && number !== undefined
      ? `${squad}-${number}`
      : target?.target_name;
  };

  return {
    children: buttomLabel(),
    borderColor:
      target && selectedTarget === target.target_tag ? '#ff0000' : undefined,
    onClick: target
      ? () => {
          setSelectedTarget(target.target_tag);
          act('firemission-dual-offset-camera', {
            target_id: target.target_tag,
            x_offset_value: data.firemission_x_offset,
            y_offset_value: data.firemission_y_offset,
          });
        }
      : () => {
          act('set-camera', { equipment_id: null });
          setSelectedTarget(undefined);
        },
  };
};

export const getLastTargetName = (data) => {
  const target = data.targets_data[data.targets_data.length - 1] ?? undefined;
  const isDebug = target?.target_name.includes('debug');
  if (isDebug) {
    return 'debug ' + target.target_name.split(' ')[3];
  }
  const label = target?.target_name.split(' ')[0] ?? '';
  const squad = label[0] ?? undefined;
  const number = label.split('-')[1] ?? undefined;

  return squad !== undefined && number !== undefined
    ? `${squad}-${number}`
    : target?.target_name;
};

const getStrikeReady = ({
  strikeMode,
  strikeDirection,
  selectedTarget,
  cameraTarget,
  weapon,
  firemission,
  firemissionState,
  isOnCooldown,
}: {
  strikeMode?: string;
  strikeDirection?: string;
  selectedTarget?: number;
  cameraTarget?: number | null;
  weapon?: DropshipEquipment;
  firemission?: CasFiremission;
  firemissionState: FiremissionState;
  isOnCooldown: boolean;
}) => {
  if (selectedTarget === undefined) {
    return false;
  }
  if (strikeMode === 'weapon') {
    return (
      cameraTarget === selectedTarget &&
      (weapon?.ammo ?? 0) > 0 &&
      !isOnCooldown &&
      (firemissionState === FiremissionState.Idle ||
        firemissionState === FiremissionState.Cooldown)
    );
  }
  return (
    strikeMode === 'firemission' &&
    strikeDirection !== undefined &&
    !!firemission?.can_interact &&
    firemissionState === FiremissionState.Idle
  );
};

const getFireButtonState = (
  strikeMode: string | undefined,
  isOnCooldown: boolean,
  isFiremissionActive: boolean,
  strikeReady: boolean,
) => {
  let fireButtonText = 'FIRE';
  let fireButtonDisabled = false;

  if (strikeMode === 'weapon' && isOnCooldown) {
    fireButtonText = 'COOLING';
    fireButtonDisabled = true;
  } else if (strikeMode === 'firemission' && isFiremissionActive) {
    fireButtonText = 'ACTIVE';
    fireButtonDisabled = true;
  } else if (!strikeReady) {
    fireButtonDisabled = true;
  }

  return { fireButtonText, fireButtonDisabled };
};

// Helper function to handle fire action
const handleFireAction = (
  act: ReturnType<typeof useBackend>['act'],
  strikeMode: string | undefined,
  fireButtonDisabled: boolean,
  firemissionSelected: CasFiremission | undefined,
  strikeDirection: string | undefined,
  selectedTarget: number | undefined,
  fmXOffsetValue: number,
  fmYOffsetValue: number,
  weaponSelected: number | undefined,
) => {
  if (strikeMode === undefined || fireButtonDisabled) {
    return;
  }
  if (strikeMode === 'firemission') {
    act('firemission-execute', {
      tag: firemissionSelected?.mission_tag,
      direction: strikeDirection ? directionLookup.get(strikeDirection) : 0,
      target_id: selectedTarget,
      offset_x_value: fmXOffsetValue,
      offset_y_value: fmYOffsetValue,
    });
  }
  if (strikeMode === 'weapon') {
    act('fire-weapon', { eqp_tag: weaponSelected });
  }
};

type TargetAcquisitionContext = EquipmentContext &
  FiremissionContext &
  TargetContext & { worldtime: number };

const TargetStatus = (props: {
  readonly data: TargetAcquisitionContext;
  readonly firemissionSelected?: CasFiremission;
  readonly fmXOffsetValue: number;
  readonly fmYOffsetValue: number;
  readonly quickMode: boolean;
  readonly selectedTarget?: number;
  readonly strikeConfigLabel?: string;
  readonly strikeDirection?: string;
  readonly strikeMode?: string;
  readonly strikeReady: boolean;
  readonly themeColor: string;
}) => {
  const {
    data,
    firemissionSelected,
    fmXOffsetValue,
    fmYOffsetValue,
    quickMode,
    selectedTarget,
    strikeConfigLabel,
    strikeDirection,
    strikeMode,
    strikeReady,
    themeColor,
  } = props;
  const roof = getRoofProtection(data.offset_ceiling_protection_tier);

  return (
    <Stack vertical align="center">
      <Stack.Item height="50px">
        <svg width="500px" height="50px" overflow="visible">
          <path
            stroke={themeColor}
            strokeWidth="1"
            fillOpacity="0"
            d="M -1 0 l 50 50 l 392 0 l 50 -50"
          />
        </svg>
      </Stack.Item>
      <Stack.Item>
        <h1>Target Acquisition</h1>
      </Stack.Item>
      <Stack.Item>
        <h3>Strike mode: {strikeMode?.toUpperCase() ?? 'NONE'}</h3>
      </Stack.Item>
      <Stack.Item>
        <h3>Strike configuration {strikeConfigLabel}</h3>
      </Stack.Item>
      {firemissionSelected !== undefined && (
        <Stack.Item>
          <h3>
            Firemission Length: {firemissionSelected.mission_length ?? 'N/A'}
          </h3>
        </Stack.Item>
      )}
      <Stack.Item className="TargetText">
        <h3>
          Target selected:{' '}
          {data.targets_data.find(
            (target) => target.target_tag === selectedTarget,
          )?.target_name ?? 'NONE'}
        </h3>
      </Stack.Item>
      <Stack.Item>
        <h3>Target mode: {quickMode ? 'QUICK' : 'STANDARD'}</h3>
      </Stack.Item>
      <Stack.Item>
        <h3>Attack Vector {strikeDirection ?? 'NONE'}</h3>
      </Stack.Item>
      <Stack.Item>
        <h3>
          Offset {fmXOffsetValue},{fmYOffsetValue}
        </h3>
      </Stack.Item>
      <Stack.Item>
        <h3>
          Roof Protection:{' '}
          <strong style={{ color: roof.color }}>{roof.label}</strong>
        </h3>
      </Stack.Item>
      <Stack.Item>
        <h3>Guidance computer {strikeReady ? 'READY' : 'INCOMPLETE'}</h3>
      </Stack.Item>
      <FiremissionCountdownBar color={themeColor} />
    </Stack>
  );
};

export const TargetAquisitionMfdPanel = (props: MfdProps) => {
  const { panelStateId } = props;

  const getColorHex = (color?: string) => {
    switch (color) {
      case 'blue':
        return '#5fb3f0';
      case 'yellow':
        return '#ffff00';
      case 'green':
        return '#00e94e';
      default:
        return '#00e94e';
    }
  };

  const themeColor = getColorHex(props.color);

  const { act, data } = useBackend<TargetAcquisitionContext>();

  const { setPanelState } = mfdState(panelStateId);
  const { selectedTarget: selectedTargetId } = useLazeTarget();
  const selectedTarget = data.targets_data?.some(
    (target) => target.target_tag === selectedTargetId,
  )
    ? selectedTargetId
    : undefined;
  const { strikeMode, setStrikeMode } = useStrikeMode();
  const { strikeDirection, setStrikeDirection } = useStrikeDirection();
  const { weaponSelected } = useWeaponSelectedState();
  const { firemissionSelected: savedFiremission } =
    useTargetFiremissionSelect();
  const firemissionSelected = data.firemission_data?.find(
    (mission) => mission.name === savedFiremission?.name,
  );
  const { targetOffset, setTargetOffset } = useTargetOffset(panelStateId);
  const [fmOffset, setFmOffset] = useState(0);
  const { leftButtonMode, setLeftButtonMode } = useTargetSubmenu(
    props.panelStateId,
  );
  const { quickMode, setQuickMode } = useQuickMode(props.panelStateId);

  const {
    firemission_x_offset: fmXOffsetValue,
    firemission_y_offset: fmYOffsetValue,
  } = data;

  // Get weapon cooldown status
  const selectedWeapon = data.equipment_data?.find(
    (x) => x.eqp_tag === weaponSelected,
  );
  const isOnCooldown =
    getWeaponCooldownSeconds(selectedWeapon, data.worldtime) > 0;
  const firemissionState = data.firemission_state ?? FiremissionState.Idle;
  const isFiremissionActive = firemissionState !== FiremissionState.Idle;

  // Find targeting system equipment
  const targetingSystem = data.equipment_data?.find(
    (x) => x.shorthand === 'Targeting',
  );

  const strikeConfigLabel =
    strikeMode === 'weapon'
      ? selectedWeapon?.name
      : (firemissionSelected?.name ?? 'NONE');

  const strikeReady = getStrikeReady({
    strikeMode,
    strikeDirection,
    selectedTarget,
    cameraTarget: data.camera_target,
    weapon: selectedWeapon,
    firemission: firemissionSelected,
    firemissionState,
    isOnCooldown,
  });

  const { fireButtonText, fireButtonDisabled } = getFireButtonState(
    strikeMode,
    isOnCooldown,
    isFiremissionActive,
    strikeReady,
  );

  const targets = range(targetOffset, targetOffset + 5).map((x) =>
    lazeMapper(x),
  );

  return (
    <MfdPanel
      panelStateId={panelStateId}
      color={props.color}
      topButtons={[
        {
          children: fireButtonText,
          disabled: fireButtonDisabled,
          onClick: () => {
            handleFireAction(
              act,
              strikeMode,
              fireButtonDisabled,
              firemissionSelected,
              strikeDirection,
              selectedTarget,
              fmXOffsetValue,
              fmYOffsetValue,
              weaponSelected,
            );
          },
        },
        {
          children:
            ((leftButtonMode === 'STRIKE' &&
              strikeMode === 'firemission' &&
              firemissionSelected === undefined) ||
              (quickMode && leftButtonMode === 'QUICK_FMISS')) &&
            fmOffset > 0 ? (
              <Icon name="arrow-up" />
            ) : undefined,
          onClick: () => {
            if (fmOffset > 0) {
              setFmOffset(fmOffset - 1);
            }
          },
        },
        {
          children: 'QUICK',
          borderColor: quickMode ? '#ff0000' : undefined,
          onClick: () => {
            setQuickMode(!quickMode);
            if (!quickMode) {
              // When enabling quick mode, default to F-MISS with fire missions shown
              setLeftButtonMode('QUICK_FMISS');
              setStrikeMode('firemission');
            } else {
              // When disabling quick mode, reset to default
              setLeftButtonMode(undefined);
            }
          },
        },
        targetingSystem
          ? {
              children: 'WTS',
              borderColor: targetingSystem?.data?.enabled
                ? '#ff0000'
                : undefined,
              disabled: !targetingSystem,
              onClick: () => {
                if (targetingSystem) {
                  act('deploy-equipment', {
                    equipment_id: targetingSystem.mount_point,
                  });
                }
              },
            }
          : {},
        {
          children: targetOffset > 0 ? <Icon name="arrow-up" /> : undefined,
          onClick: () => {
            if (targetOffset > 0) {
              setTargetOffset(targetOffset - 1);
            }
          },
        },
      ]}
      bottomButtons={[
        {
          children: 'EXIT',
          onClick: () => setPanelState(''),
        },
        // In QUICK mode, show vector directions; otherwise show fire mission arrows
        quickMode
          ? {
              children: 'NORTH',
              borderColor: strikeDirection === 'NORTH' ? '#ff0000' : undefined,
              onClick: () => {
                setStrikeDirection('NORTH');
              },
            }
          : {
              children:
                ((leftButtonMode === 'STRIKE' &&
                  strikeMode === 'firemission' &&
                  firemissionSelected === undefined) ||
                  (quickMode && leftButtonMode === 'QUICK_FMISS')) &&
                fmOffset + 4 < data.firemission_data?.length ? (
                  <Icon name="arrow-down" />
                ) : undefined,
              onClick: () => {
                if (fmOffset + 4 < data.firemission_data?.length) {
                  setFmOffset(fmOffset + 1);
                }
              },
            },
        quickMode
          ? {
              children: 'SOUTH',
              borderColor: strikeDirection === 'SOUTH' ? '#ff0000' : undefined,
              onClick: () => {
                setStrikeDirection('SOUTH');
              },
            }
          : {},
        quickMode
          ? {
              children: 'EAST',
              borderColor: strikeDirection === 'EAST' ? '#ff0000' : undefined,
              onClick: () => {
                setStrikeDirection('EAST');
              },
            }
          : {},
        quickMode
          ? {
              children: 'WEST',
              borderColor: strikeDirection === 'WEST' ? '#ff0000' : undefined,
              onClick: () => {
                setStrikeDirection('WEST');
              },
            }
          : {
              children:
                targetOffset + 5 < data.targets_data?.length ? (
                  <Icon name="arrow-down" />
                ) : undefined,
              onClick: () => {
                if (targetOffset + 5 < data.targets_data?.length) {
                  setTargetOffset(targetOffset + 1);
                }
              },
            },
      ]}
      leftButtons={leftButtonGenerator(panelStateId, fmOffset, quickMode)}
      rightButtons={targets}
    >
      <Box className="NavigationMenu">
        <Stack>
          <Stack.Item width="50px">
            <svg width="50px" height="500px" overflow="visible">
              <defs>
                <marker
                  id="arrowhead"
                  markerWidth="10"
                  markerHeight="7"
                  refX="0"
                  refY="3.5"
                  fill={themeColor}
                  orient="auto"
                >
                  <polygon points="0 0, 10 3.5, 0 7" />
                </marker>
              </defs>
              <path
                stroke={themeColor}
                strokeWidth="1"
                fillOpacity="0"
                d="M 0 0 l 50 50 l 0 400 l -50 50"
              />
            </svg>
          </Stack.Item>
          <Stack.Item width="390px">
            <TargetStatus
              data={data}
              firemissionSelected={firemissionSelected}
              fmXOffsetValue={fmXOffsetValue}
              fmYOffsetValue={fmYOffsetValue}
              quickMode={quickMode}
              selectedTarget={selectedTarget}
              strikeConfigLabel={strikeConfigLabel}
              strikeDirection={strikeDirection}
              strikeMode={strikeMode}
              strikeReady={strikeReady}
              themeColor={themeColor}
            />
          </Stack.Item>
          <Stack.Item>
            <svg width="50px" height="500px" overflow="visible">
              <path
                stroke={themeColor}
                strokeWidth="1"
                fillOpacity="0"
                d="M 40 0 l -50 50 l 0 400 l 50 50"
              />
              <g transform="translate(-60)">
                {data.targets_data.length === 0 && (
                  <text
                    stroke={themeColor}
                    x={-20}
                    y={210}
                    textAnchor="end"
                    transform="rotate(-90 20 210)"
                    fontSize="2em"
                  >
                    <tspan x={50} y={250} dy="1.2em">
                      NO TARGETS
                    </tspan>
                  </text>
                )}
                {data.targets_data.length > 0 && (
                  <text stroke={themeColor} x={20} y={190} textAnchor="end">
                    <tspan x={40} dy="1.2em">
                      SELECT
                    </tspan>
                    <tspan x={40} dy="1.2em">
                      TARGETS
                    </tspan>
                    <tspan x={40} dy="1.2em">
                      {Math.min(5, data.targets_data.length)} of{' '}
                      {data.targets_data.length}
                    </tspan>
                    {data.targets_data.length > 0 && (
                      <>
                        <tspan x={40} dy="1.2em">
                          LATEST
                        </tspan>
                        <tspan x={40} dy="1.2em">
                          {getLastTargetName(data)}
                        </tspan>
                      </>
                    )}
                  </text>
                )}
                <TargetLines panelId={props.panelStateId} color={props.color} />
              </g>
            </svg>
          </Stack.Item>
        </Stack>
      </Box>
    </MfdPanel>
  );
};

// Bellygun Target Acquisition Panel
