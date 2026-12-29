import { range } from 'common/collections';
import type { ReactNode } from 'react';
import { useBackend, useSharedState } from 'tgui/backend';
import { Box, Icon, ProgressBar, Stack } from 'tgui/components';

import type { DropshipEquipment } from '../DropshipWeaponsConsole';
import { MfdPanel, type MfdProps } from './MultifunctionDisplay';
import { mfdState, useWeaponState } from './stateManagers';
import {
  getLastTargetName,
  lazeMapper,
  TargetLinePaths,
  TargetLines,
  useTargetOffset,
} from './TargetAquisition';
import type { ButtonProps, FiremissionContext, TargetContext } from './types';
import {
  FiremissionState,
  getMountPointLabel,
  getRoofProtection,
  getWeaponCooldownSeconds,
} from './weaponConsoleData';

const useQuickMode = (panelId: string) => {
  const [data, set] = useSharedState<boolean>(
    `${panelId}_weapon_quick_mode`,
    false,
  );
  return {
    quickMode: data,
    setQuickMode: set,
  };
};

const EmptyWeaponPanel = () => {
  return <div>Nothing Listed</div>;
};
interface WeaponPanelContext extends TargetContext, FiremissionContext {
  equipment_data: Array<DropshipEquipment>;
  worldtime: number;
}

const WeaponAmmoBar = (props: {
  readonly ammo?: number | null;
  readonly maxAmmo?: number | null;
  readonly color: string;
}) => (
  <ProgressBar
    value={props.maxAmmo ? (props.ammo ?? 0) / props.maxAmmo : 0}
    color={props.color}
    height="0.65em"
    title="Ammunition remaining"
  >
    {null}
  </ProgressBar>
);

const WeaponPanel = (props: {
  readonly panelId: string;
  readonly equipment: DropshipEquipment;
  readonly color?: string;
  readonly quickMode?: boolean;
  readonly weaponSlots?: (DropshipEquipment | undefined)[];
}) => {
  const { data } = useBackend<WeaponPanelContext>();
  const remainingTime = getWeaponCooldownSeconds(
    props.equipment,
    data.worldtime,
  );
  const isOnCooldown = remainingTime > 0;
  const selectedTargetData = data.targets_data?.find(
    (target) => target.target_tag === data.camera_target,
  );
  const roof = getRoofProtection(selectedTargetData);

  // Helper function to get ammo color based on percentage
  const getAmmoColor = (currentAmmo: number, maxAmmo: number) => {
    const percentage = (currentAmmo / maxAmmo) * 100;
    if (percentage <= 25) return '#FF0000'; // Red
    if (percentage <= 50) return '#FFFF00'; // Yellow
    return '#00e94e'; // Green
  };

  // Helper function to render colored ammo text
  const renderAmmoText = (weapon: DropshipEquipment) => {
    const ammo = weapon.ammo ?? 0;
    if (ammo <= 0) {
      return (
        <span style={{ color: '#FF0000', fontSize: '1.1em' }}>DEPLETED</span>
      );
    }
    const ammoColor = getAmmoColor(ammo, weapon.max_ammo || ammo);
    return (
      <span style={{ color: ammoColor, fontSize: '1.1em' }}>
        {weapon.max_ammo ? `${ammo}/${weapon.max_ammo}` : ammo}
      </span>
    );
  };

  const renderWeaponReadout = (weapon?: DropshipEquipment) =>
    weapon && (
      <Stack.Item key={weapon.mount_point}>
        <h3>
          {getMountPointLabel(weapon)} {weapon.name}: {renderAmmoText(weapon)}
        </h3>
        <WeaponAmmoBar
          ammo={weapon.ammo}
          maxAmmo={weapon.max_ammo}
          color={props.color || '#00e94e'}
        />
      </Stack.Item>
    );
  return (
    <Stack>
      <Stack.Item>
        <svg height="501" width="100" overflow="visible">
          <text
            stroke={props.color || '#00e94e'}
            x={60}
            y={230}
            textAnchor="start"
          >
            {props.quickMode ? 'FIRE' : 'ACTIONS'}
          </text>
          {(props.quickMode ? props.weaponSlots?.[0] : true) && (
            <path
              fillOpacity="0"
              stroke={props.color || '#00e94e'}
              d="M 50 210 l -20 0 l -20 -180 l -40 0"
            />
          )}
          {props.quickMode && props.weaponSlots?.[1] && (
            <path
              fillOpacity="0"
              stroke={props.color || '#00e94e'}
              d="M 50 220 l -25 0 l -15 -90 l -40 0"
            />
          )}
          {false && (
            <path
              fillOpacity="0"
              stroke={props.color || '#00e94e'}
              d="M 50 230 l -20 0 l -20 0 l -40 0"
            />
          )}

          {false && (
            <path
              fillOpacity="0"
              stroke={props.color || '#00e94e'}
              d="M 50 240 l -25 0 l -15 90 l -40 0"
            />
          )}
          {false && (
            <path
              fillOpacity="0"
              stroke={props.color || '#00e94e'}
              d="M 50 250 l -20 0 l -20 180 l -40 0"
            />
          )}
        </svg>
      </Stack.Item>
      <Stack.Item>
        <Box width="300px">
          {props.quickMode ? (
            <Stack vertical className="WeaponsDesc">
              <Stack.Item>
                <h2 style={{ color: '#00e94e', textAlign: 'center' }}>
                  WEAPONS FREE
                </h2>
              </Stack.Item>
              <Stack.Item>
                <h3 style={{ textAlign: 'center', color: '#ffcc00' }}>
                  LEFT WEAPONS
                </h3>
              </Stack.Item>
              {props.weaponSlots?.slice(0, 2).map(renderWeaponReadout)}
              <Stack.Item>
                <h3 style={{ textAlign: 'center', color: '#ffcc00' }}>
                  RIGHT WEAPONS
                </h3>
              </Stack.Item>
              {props.weaponSlots?.slice(2).map(renderWeaponReadout)}
            </Stack>
          ) : (
            <Stack vertical className="WeaponsDesc">
              <Stack.Item>
                <h3>{props.equipment.name}</h3>
              </Stack.Item>
              <Stack.Item>
                <h3>{props.equipment.ammo_name}</h3>
              </Stack.Item>
              <Stack.Item>
                <h3>Ammo {renderAmmoText(props.equipment)}</h3>
              </Stack.Item>
              <Stack.Item>
                <WeaponAmmoBar
                  ammo={props.equipment.ammo}
                  maxAmmo={props.equipment.max_ammo}
                  color={props.color || '#00e94e'}
                />
              </Stack.Item>
              {isOnCooldown && (
                <Stack.Item>
                  <h3 style={{ color: '#ff8c00' }}>
                    <Icon name="clock" /> Cooldown: {remainingTime}s
                  </h3>
                </Stack.Item>
              )}
              {!isOnCooldown && props.equipment.is_weapon === 1 && (
                <Stack.Item>
                  <h3 style={{ color: '#00e94e' }}>
                    <Icon name="crosshairs" /> Ready to Fire
                  </h3>
                </Stack.Item>
              )}
              {selectedTargetData && (
                <Stack.Item>
                  <h3>
                    Roof Protection:{' '}
                    <strong style={{ color: roof.color }}>{roof.label}</strong>
                  </h3>
                </Stack.Item>
              )}
            </Stack>
          )}
        </Box>
      </Stack.Item>
      <Stack.Item>
        <svg width="50px" height="500px" overflow="visible">
          <g transform="translate(-10)">
            {!props.quickMode && data.targets_data.length === 0 && (
              <text
                stroke={props.color || '#00e94e'}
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
            {!props.quickMode && data.targets_data.length > 0 && (
              <text
                stroke={props.color || '#00e94e'}
                x={20}
                y={190}
                textAnchor="end"
              >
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
            {props.quickMode && (
              <text
                stroke={props.color || '#00e94e'}
                x={40}
                y={230}
                textAnchor="middle"
              >
                FIRE
              </text>
            )}
            {props.quickMode ? (
              <>
                {props.weaponSlots?.[2] && (
                  <path
                    fillOpacity="0"
                    stroke={props.color || '#00e94e'}
                    d="M 50 210 l 20 0 l 20 -180 l 40 0"
                  />
                )}
                {props.weaponSlots?.[3] && (
                  <path
                    fillOpacity="0"
                    stroke={props.color || '#00e94e'}
                    d="M 50 220 l 25 0 l 15 -90 l 40 0"
                  />
                )}
              </>
            ) : (
              <TargetLines panelId={props.panelId} color={props.color} />
            )}
          </g>
        </svg>
      </Stack.Item>
    </Stack>
  );
};

type WeaponAmmoProps = {
  readonly weaponName: string;
  readonly ammoName?: string | null;
  readonly ammo?: number | null;
  readonly maxAmmo?: number | null;
};

const WeaponAmmoReadout = ({
  weaponName,
  ammoName,
  ammo,
  maxAmmo,
}: WeaponAmmoProps) => (
  <Stack vertical className="WeaponsDesc">
    <Stack.Item>
      <h3>{weaponName}</h3>
    </Stack.Item>
    {ammoName && (
      <Stack.Item>
        <h3>{ammoName}</h3>
      </Stack.Item>
    )}
    <Stack.Item>
      <h3>
        Ammo {typeof ammo === 'number' ? `${ammo} / ${maxAmmo}` : 'DEPLETED'}
      </h3>
    </Stack.Item>
  </Stack>
);

export const WeaponPanelDisplay = ({
  targetCount,
  visibleTargetCount,
  latestTarget,
  readoutStatus,
  showAmmoBar = false,
  showActions = false,
  accent = '#00e94e',
  ...ammoProps
}: WeaponAmmoProps & {
  readonly targetCount: number;
  readonly visibleTargetCount: number;
  readonly latestTarget?: string;
  readonly readoutStatus?: ReactNode;
  readonly showAmmoBar?: boolean;
  readonly showActions?: boolean;
  readonly accent?: string;
}) => (
  <Box className="WeaponPanelDisplay">
    <Box className="WeaponPanelReadout">
      <WeaponAmmoReadout {...ammoProps} />
      {showAmmoBar && (
        <WeaponAmmoBar
          ammo={ammoProps.ammo}
          maxAmmo={ammoProps.maxAmmo}
          color={accent}
        />
      )}
    </Box>
    {readoutStatus && <Box className="WeaponPanelStatus">{readoutStatus}</Box>}
    <svg
      className="WeaponPanelDiagram"
      viewBox="0 0 500 500"
      preserveAspectRatio="none"
    >
      {showActions && (
        <>
          <text stroke={accent} x={60} y={230}>
            ACTIONS
          </text>
          <path
            fill="none"
            stroke={accent}
            d="M 50 210 l -20 0 l -20 -180 l -40 0"
          />
        </>
      )}
      <g transform="translate(402)">
        {targetCount ? (
          <text stroke={accent} y={190} textAnchor="end">
            <tspan x={40} dy="1.2em">
              SELECT
            </tspan>
            <tspan x={40} dy="1.2em">
              TARGETS
            </tspan>
            <tspan x={40} dy="1.2em">
              {visibleTargetCount} of {targetCount}
            </tspan>
            <tspan x={40} dy="1.2em">
              LATEST
            </tspan>
            <tspan x={40} dy="1.2em">
              {latestTarget}
            </tspan>
          </text>
        ) : (
          <text
            stroke={accent}
            textAnchor="end"
            transform="rotate(-90 20 210)"
            fontSize="2em"
          >
            <tspan x={50} y={250} dy="1.2em">
              NO TARGETS
            </tspan>
          </text>
        )}
        <TargetLinePaths count={visibleTargetCount} color={accent} />
      </g>
    </svg>
  </Box>
);

export const WeaponMfdPanel = (props: MfdProps) => {
  const { setPanelState } = mfdState(props.panelStateId);
  const { weaponState } = useWeaponState(props.panelStateId);
  const { data, act } = useBackend<WeaponPanelContext>();
  const { targetOffset, setTargetOffset } = useTargetOffset(props.panelStateId);
  const { quickMode, setQuickMode } = useQuickMode(props.panelStateId);
  const hasTarget =
    data.targets_data?.some(
      (target) =>
        target.target_tag === data.camera_target && !target.direct_fire_blocked,
    ) ?? false;
  const missionState = data.firemission_state ?? FiremissionState.Idle;
  const directFireBlocked =
    missionState !== FiremissionState.Idle &&
    missionState !== FiremissionState.Cooldown;

  const weap = data.equipment_data.find((x) => x.mount_point === weaponState);
  const isOnCooldown = getWeaponCooldownSeconds(weap, data.worldtime) > 0;
  const targets = range(targetOffset, targetOffset + 5).map((x) =>
    lazeMapper(x),
  );

  // Find equipment by mount points
  const weap1 = data.equipment_data.find((x) => x.mount_point === 1);
  const weap2 = data.equipment_data.find((x) => x.mount_point === 2);
  const weap3 = data.equipment_data.find((x) => x.mount_point === 3);
  const weap4 = data.equipment_data.find((x) => x.mount_point === 4);

  // Find targeting system equipment
  const targetingSystem = data.equipment_data.find(
    (x) => x.shorthand === 'Targeting',
  );

  const weaponSlots = [weap2, weap1, weap3, weap4].map((equipment) =>
    equipment?.is_weapon ? equipment : undefined,
  );
  const displayedWeapon = quickMode
    ? (weap ?? weaponSlots.find(Boolean))
    : weap;

  const generateWeaponButton = (weapon?: DropshipEquipment): ButtonProps => {
    if (!weapon || !weapon.is_weapon) return {};

    const hasAmmo = (weapon.ammo ?? 0) > 0;
    const cooling = getWeaponCooldownSeconds(weapon, data.worldtime) > 0;

    return {
      children: (
        <span
          style={{
            display: 'inline-block',
            lineHeight: 1.2,
            verticalAlign: 'middle',
          }}
        >
          {getMountPointLabel(weapon)}
          <br />
          {weapon.firing_blocked
            ? 'FAULT'
            : cooling
              ? 'COOL'
              : hasAmmo
                ? weapon.shorthand
                : 'EMPTY'}
        </span>
      ),
      borderColor: hasAmmo ? undefined : '#ff0000',
      disabled:
        weapon.firing_blocked ||
        cooling ||
        directFireBlocked ||
        !hasTarget ||
        !hasAmmo,
      onClick: () => act('fire-weapon', { eqp_tag: weapon.eqp_tag }),
    };
  };

  const hasAmmo = (weap?.ammo ?? 0) > 0;

  const leftButtons = quickMode
    ? [...weaponSlots.slice(0, 2).map(generateWeaponButton), {}, {}, {}]
    : [
        {
          children: weap?.firing_blocked
            ? 'FAULT'
            : isOnCooldown
              ? 'COOLING'
              : !hasAmmo
                ? 'EMPTY'
                : 'FIRE',
          disabled:
            weap?.firing_blocked ||
            isOnCooldown ||
            directFireBlocked ||
            !hasTarget ||
            !hasAmmo,
          onClick: () => act('fire-weapon', { eqp_tag: weap?.eqp_tag }),
        },
      ];

  const rightButtons = quickMode
    ? [...weaponSlots.slice(2).map(generateWeaponButton), {}, {}, {}]
    : targets;

  return (
    <MfdPanel
      panelStateId={props.panelStateId}
      color={props.color}
      leftButtons={leftButtons}
      bottomButtons={[
        {
          children: 'EXIT',
          onClick: () => setPanelState(''),
        },
        {},
        {},
        {},
        {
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
      topButtons={[
        {
          children: 'EQUIP',
          onClick: () => setPanelState('equipment'),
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
          children: 'QUICK',
          borderColor: quickMode ? '#ff0000' : undefined,
          onClick: () => setQuickMode(!quickMode),
        },
        {},
        {
          children: targetOffset > 0 ? <Icon name="arrow-up" /> : undefined,
          onClick: () => {
            if (targetOffset > 0) {
              setTargetOffset(targetOffset - 1);
            }
          },
        },
      ]}
      rightButtons={rightButtons}
    >
      <Box className="NavigationMenu">
        {displayedWeapon ? (
          <WeaponPanel
            equipment={displayedWeapon}
            panelId={props.panelStateId}
            color={props.color}
            quickMode={quickMode}
            weaponSlots={weaponSlots}
          />
        ) : (
          <EmptyWeaponPanel />
        )}
      </Box>
    </MfdPanel>
  );
};
