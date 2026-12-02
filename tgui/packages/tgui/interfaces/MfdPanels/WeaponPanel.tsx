import { range } from 'common/collections';
import type { ReactNode } from 'react';
import { useBackend } from 'tgui/backend';
import { Box, Icon, ProgressBar, Stack } from 'tgui/components';

import type { DropshipEquipment } from '../DropshipWeaponsConsole';
import { MfdPanel, type MfdProps } from './MultifunctionDisplay';
import { mfdState, useWeaponState } from './stateManagers';
import {
  getLastTargetName,
  lazeMapper,
  TargetLinePaths,
  useTargetOffset,
} from './TargetAquisition';
import type { LazeTarget } from './types';

const EmptyWeaponPanel = (props) => {
  return <div>Nothing Listed</div>;
};
interface EquipmentContext {
  equipment_data: Array<DropshipEquipment>;
  targets_data: Array<LazeTarget>;
}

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
        <ProgressBar
          value={
            ammoProps.maxAmmo ? (ammoProps.ammo ?? 0) / ammoProps.maxAmmo : 0
          }
          color={accent}
          height="0.65em"
          title="Ammunition remaining"
        >
          {null}
        </ProgressBar>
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
  const { data, act } = useBackend<EquipmentContext>();
  const { targetOffset, setTargetOffset } = useTargetOffset(props.panelStateId);
  const weap = data.equipment_data.find((x) => x.mount_point === weaponState);
  const targetingSystem = data.equipment_data.find(
    (equipment) => equipment.shorthand === 'Targeting',
  );
  const targets = range(targetOffset, targetOffset + 5).map((x) =>
    lazeMapper(x),
  );

  return (
    <MfdPanel
      panelStateId={props.panelStateId}
      leftButtons={[
        {
          children: 'FIRE',
          onClick: () => act('fire-weapon', { eqp_tag: weap?.eqp_tag }),
        },
      ]}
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
        { children: 'EQUIP', onClick: () => setPanelState('equipment') },
        targetingSystem
          ? {
              children: 'WTS',
              borderColor: targetingSystem.data?.enabled
                ? '#ff0000'
                : undefined,
              onClick: () =>
                act('deploy-equipment', {
                  equipment_id: targetingSystem.mount_point,
                }),
            }
          : {},
        {},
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
      rightButtons={targets}
    >
      <Box className="NavigationMenu">
        {weap ? (
          <WeaponPanelDisplay
            weaponName={weap.name}
            ammoName={weap.ammo_name}
            ammo={weap.ammo}
            maxAmmo={weap.max_ammo}
            targetCount={data.targets_data.length}
            visibleTargetCount={Math.max(
              0,
              Math.min(5, data.targets_data.length - targetOffset),
            )}
            latestTarget={getLastTargetName(data)}
            showAmmoBar
            showActions
          />
        ) : (
          <EmptyWeaponPanel />
        )}
      </Box>
    </MfdPanel>
  );
};
