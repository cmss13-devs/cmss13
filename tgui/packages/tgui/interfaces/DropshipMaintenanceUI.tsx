import { classes } from 'common/react';
import { useState } from 'react';
import { useBackend } from 'tgui/backend';
import { ProgressBar, Tabs } from 'tgui/components';
import { Window } from 'tgui/layouts';

import {
  DrawDropshipOutline,
  getEquipmentPosition,
} from './MfdPanels/EquipmentPanel';

type Repair = {
  id: string;
  damage_name: string;
  shuttle_name: string | null;
  equipment_name: string;
  mount_point: number | null;
  original_mount_point: number | null;
  steps: string[];
  completed_steps: number;
  remaining: number | null;
  requires_dismount: boolean;
  blocks_reload: boolean;
  blocks_firing: boolean;
  next_repair: boolean;
};

type MaintenanceData = {
  linked: boolean;
  charge: number;
  repair_list: Repair[];
};

type Scan = Repair & { scanNumber: number };

const timeRemaining = (ticks: number) => {
  const seconds = Math.ceil(ticks / 10);
  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`;
};

const getDisplayMount = (repair: Repair) =>
  repair.mount_point ?? repair.original_mount_point;

const DropshipDiagram = ({ repairs }: { readonly repairs: Repair[] }) => {
  const mounts = new Map<number, Repair>();
  for (const repair of repairs) {
    const mount = getDisplayMount(repair);
    if (mount && (repair.mount_point || !mounts.has(mount))) {
      mounts.set(mount, repair);
    }
  }
  return (
    <div className="MountDiagram">
      <div className="PanelTitle">Mount locations</div>
      <svg width="100%" viewBox="60 0 380 500">
        <DrawDropshipOutline color="green" />
        {Array.from(mounts, ([mount, repair]) => {
          const position = getEquipmentPosition(mount);
          if (!position) {
            return null;
          }
          return (
            <g
              key={mount}
              className={repair.mount_point ? 'Installed' : 'Removed'}
            >
              <rect x={position.x + 5} y={position.y} width={10} height={20} />
              <text
                x={position.textX}
                y={position.textY + 15}
                textAnchor="middle"
                fontSize={20}
              >
                #{mount}
              </text>
            </g>
          );
        })}
      </svg>
      <div className="Legend">
        <div className="Installed">Installed</div>
        <div className="Removed">Removed</div>
      </div>
    </div>
  );
};

const RepairSequence = ({ repair }: { readonly repair: Scan }) => {
  const { completed_steps, steps, mount_point, original_mount_point } = repair;
  const mount = getDisplayMount(repair);
  const removeFirst = repair.requires_dismount && !!mount_point;
  const ready = repair.next_repair && !removeFirst;
  const urgent = repair.remaining !== null && repair.remaining <= 600;

  return (
    <div className="Repair">
      <div className="PanelTitle">
        <div>
          <div className="ScanNumber">
            Scan {repair.scanNumber} · {repair.damage_name}
          </div>
          {repair.equipment_name}
        </div>
        <div className={classes(['Countdown', urgent && 'Urgent'])}>
          <div>Time left</div>
          {repair.remaining === null
            ? 'No timer'
            : timeRemaining(repair.remaining)}
        </div>
      </div>
      <div className="MountStatus">
        <b>{mount ? `Mount #${mount}` : 'Unknown mount'}</b>
        {!!original_mount_point &&
          !!mount_point &&
          original_mount_point !== mount_point && (
            <> (moved from #{original_mount_point})</>
          )}
        <b className={mount_point ? 'Installed' : 'Removed'}>
          {mount_point ? 'Installed' : 'Removed'}
        </b>
      </div>
      <div className="RepairStatus">
        {!repair.next_repair
          ? 'Repair the earlier fault on this weapon first.'
          : removeFirst
            ? 'Unload and remove this weapon before repairs.'
            : 'Ready for repairs.'}
        {!!repair.blocks_reload && ' Reload blocked.'}
        {!!repair.blocks_firing && ' Firing blocked.'}
      </div>
      <div className="SequenceTitle">
        <b>Repair sequence</b>
        <b>
          {completed_steps} / {steps.length} complete
        </b>
      </div>
      <ProgressBar
        value={completed_steps}
        maxValue={steps.length}
        height="0.5rem"
      >
        {null}
      </ProgressBar>
      {steps.map((tool, index) => {
        const done = index < completed_steps;
        const next = ready && index === completed_steps;
        return (
          <div
            key={`${index}-${tool}`}
            className={classes(['Step', done && 'Done', next && 'Next'])}
          >
            <b>{index + 1}</b>
            {tool}
            {done && <b>Done</b>}
            {next && <b>Next</b>}
          </div>
        );
      })}
    </div>
  );
};

const EmptyDisplay = ({ linked }: { readonly linked: boolean }) => (
  <div className="EmptyDisplay">
    <div className="Manufacturer" />
    <h2>{linked ? 'No outstanding faults' : 'Awaiting tuner link'}</h2>
    <div>
      {linked
        ? 'Scan damaged weapons with the linked tuner to display repair sequences.'
        : 'Power on the aircraft maintenance tuner and scan the damaged weapons. Use the powered tuner on this computer to link it.'}
    </div>
  </div>
);

export const DropshipMaintenanceUI = () => {
  const { data } = useBackend<MaintenanceData>();
  const { charge, linked } = data;
  const [selected, setSelected] = useState<string>();
  const repairs = data.repair_list.map((repair, index) => ({
    ...repair,
    scanNumber: index + 1,
  }));
  const active = repairs.find((repair) => repair.id === selected);
  const ships = Map.groupBy(
    active ? [active] : repairs,
    (repair) => repair.shuttle_name,
  );

  return (
    <Window theme="crtgreen" height={700} width={700}>
      <Window.Content fitted className="DropshipMaintenance">
        <div className="TopPanelSlide" aria-hidden="true" />
        <div className="BottomPanelSlide" aria-hidden="true" />
        <div className="Terminal">
          <div className="TitlePanel">
            <div className="Manufacturer" />
            <div>
              <h1>Aircraft maintenance</h1>
              <div className="LinkStatus">
                {linked ? 'Tuner linked' : 'No tuner linked'} · {repairs.length}{' '}
                {repairs.length === 1 ? 'fault' : 'faults'}
              </div>
            </div>
            <div className="Battery">
              <b>Battery</b>
              <b>{Math.round(charge)}%</b>
              <ProgressBar value={charge} maxValue={100} height="0.75rem">
                {null}
              </ProgressBar>
            </div>
          </div>
          {!repairs.length ? (
            <EmptyDisplay linked={linked} />
          ) : (
            <>
              <Tabs>
                <Tabs.Tab
                  selected={!active}
                  onClick={() => setSelected(undefined)}
                >
                  All scans
                </Tabs.Tab>
                {repairs.map((repair) => (
                  <Tabs.Tab
                    key={repair.id}
                    selected={active === repair}
                    onClick={() => setSelected(repair.id)}
                  >
                    Scan {repair.scanNumber}
                  </Tabs.Tab>
                ))}
              </Tabs>
              <div className="Diagnostics" key={active?.id}>
                {Array.from(ships, ([ship, faults]) => (
                  <div className="Aircraft" key={ship ?? 'unknown'}>
                    <div className="ShipName">
                      {ship || 'Unmounted equipment'}
                    </div>
                    <div>
                      {faults.map((repair) => (
                        <RepairSequence key={repair.id} repair={repair} />
                      ))}
                    </div>
                    <DropshipDiagram repairs={faults} />
                  </div>
                ))}
              </div>
              <div className="ServiceNotice">
                <b>Service notice</b>
                Repair faults in order. If any timer expires, the weapon will be
                destroyed. Scan again after a new hit.
              </div>
            </>
          )}
        </div>
      </Window.Content>
    </Window>
  );
};
