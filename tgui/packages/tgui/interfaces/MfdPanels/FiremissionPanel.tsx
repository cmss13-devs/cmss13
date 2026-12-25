import { range } from 'common/collections';
import { useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Box, Button, Divider, Icon, Input, Stack } from 'tgui/components';

import type {
  DropshipEquipment,
  DropshipProps,
} from '../DropshipWeaponsConsole';
import { MfdPanel, type MfdProps } from './MultifunctionDisplay';
import {
  fmEditState,
  fmState,
  fmWeaponEditState,
  mfdState,
} from './stateManagers';
import type { CasFiremission, FiremissionContext } from './types';
import {
  firemissionPreviewOffsets,
  getFiremissionPreviewTiles,
  getMountPointLabel,
  parseFiremissionLength,
} from './weaponConsoleData';

const sortWeapons = (a: DropshipEquipment, b: DropshipEquipment) => {
  return (a?.mount_point ?? 0) < (b?.mount_point ?? 0) ? -1 : 1;
};

const CreateFiremissionPanel = (props: {
  readonly fmName: string;
  readonly setFmName: React.Dispatch<React.SetStateAction<string>>;
  readonly fmLength: string;
  readonly setFmLength: React.Dispatch<React.SetStateAction<string>>;
  readonly onCreate: () => void;
}) => {
  const { fmName, setFmName, fmLength, setFmLength, onCreate } = props;

  return (
    <Stack align="center" vertical>
      <Stack.Item>
        <h3>Create Fire Mission</h3>
      </Stack.Item>
      <Stack.Item>
        Firemission Name{' '}
        <Input
          value={fmName}
          onInput={(e, value) => setFmName(value)}
          onEnter={onCreate}
        />
      </Stack.Item>
      <Stack.Item>
        Input FM Length{' '}
        <Input
          value={fmLength}
          type="number"
          onInput={(e, value) => setFmLength(value)}
          onEnter={onCreate}
        />
      </Stack.Item>
    </Stack>
  );
};

const FiremissionList = (props) => {
  const { data } = useBackend<FiremissionContext>();
  return (
    <Stack align="center" vertical>
      <Stack.Item>
        <h3>Existing Fire Missions</h3>
      </Stack.Item>
      <Stack.Item>
        {data.firemission_data.map((x, i) => (
          <Stack.Item key={x.name}>
            FM {i + 1}. {x.name}
          </Stack.Item>
        ))}
      </Stack.Item>
    </Stack>
  );
};

const FiremissionMfdHomePage = (props: MfdProps) => {
  const { setSelectedFm } = fmState(props.panelStateId);
  const [fmName, setFmName] = useState<string>('');
  const [fmLength, setFmLength] = useState<string>('');
  const { data, act } = useBackend<FiremissionContext>();
  const { setPanelState } = mfdState(props.panelStateId);
  const parsedLength = parseFiremissionLength(
    fmLength,
    data.firemission_max_length,
  );
  const canCreate = !!fmName.trim() && parsedLength !== undefined;
  const handleCreate = () => {
    if (!canCreate) {
      return;
    }
    act('firemission-create', {
      firemission_name: fmName.trim(),
      firemission_length: parsedLength,
    });
    setFmName('');
    setFmLength('');
  };

  const firemission_mapper = (x: number) => {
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
      onClick: () => setSelectedFm(firemission?.name),
    };
  };

  const [fmOffset, setFmOffset] = useState(0);

  const left_firemissions = range(fmOffset, fmOffset + 5).map(
    firemission_mapper,
  );
  const right_firemissions = range(fmOffset + 5, fmOffset + 10).map(
    firemission_mapper,
  );

  return (
    <MfdPanel
      panelStateId={props.panelStateId}
      leftButtons={left_firemissions}
      rightButtons={right_firemissions}
      topButtons={[
        {
          children: fmOffset > 0 ? <Icon name="arrow-up" /> : undefined,
          onClick: () => setFmOffset(Math.max(0, fmOffset - 1)),
        },
        {},
        canCreate
          ? {
              children: 'SAVE',
              onClick: handleCreate,
            }
          : {},

        {},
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
            fmOffset + 10 < data.firemission_data?.length ? (
              <Icon name="arrow-down" />
            ) : undefined,
          onClick: () => {
            if (fmOffset + 10 < data.firemission_data?.length) {
              setFmOffset(fmOffset + 1);
            }
          },
        },
      ]}
    >
      <Box className="NavigationMenu">
        <Stack>
          <Stack.Item width="100px" />
          <Stack.Item width="300px">
            <Stack vertical align="center">
              <Stack.Item>
                <CreateFiremissionPanel
                  fmName={fmName}
                  setFmName={setFmName}
                  fmLength={fmLength}
                  setFmLength={setFmLength}
                  onCreate={handleCreate}
                />
              </Stack.Item>
              <Stack.Item>
                <FiremissionList />
              </Stack.Item>
            </Stack>
          </Stack.Item>
          <Stack.Item width="100px" />
        </Stack>
      </Box>
    </MfdPanel>
  );
};

interface GimbalInfo {
  min: number;
  max: number;
  values: string[];
}

const ViewFiremissionMfdPanel = (
  props: MfdProps & { readonly firemission: CasFiremission },
) => {
  const { data, act } = useBackend<DropshipProps & FiremissionContext>();
  const { setPanelState } = mfdState(props.panelStateId);
  const { setSelectedFm } = fmState(props.panelStateId);
  const { editFm, setEditFm } = fmEditState(props.panelStateId);
  const { editFmWeapon, setEditFmWeapon } = fmWeaponEditState(
    props.panelStateId,
  );
  const firemission = props.firemission;
  const [firemissionLength, setFiremissionLength] = useState(
    `${firemission.mission_length}`,
  );

  const saveLength = (value: string) => {
    const parsedLength = parseFiremissionLength(
      value,
      data.firemission_max_length,
    );
    if (parsedLength === undefined) {
      return;
    }
    act('firemission-set-length', {
      firemission_tag: firemission.mission_tag,
      firemission_length: parsedLength,
    });
  };

  const parsedLength = parseFiremissionLength(
    firemissionLength,
    data.firemission_max_length,
  );
  const canSaveLength =
    parsedLength !== undefined && parsedLength !== firemission.mission_length;

  const [showGrid, setShowGrid] = useState(false);

  const [requestedStepScroll, setStepScroll] = useState(0);
  const [requestedGridStepScroll, setGridStepScroll] = useState(0);
  const visibleSteps = 12;
  const visibleGridSteps = 12;
  const stepCount = data.firemission_max_length;
  const maxStepScroll = Math.max(0, stepCount - visibleSteps);
  const maxGridStepScroll = Math.max(0, stepCount - visibleGridSteps);
  const stepScroll = Math.min(requestedStepScroll, maxStepScroll);
  const gridStepScroll = Math.min(requestedGridStepScroll, maxGridStepScroll);
  const lengthControl = editFm ? (
    <Input
      value={firemissionLength}
      type="number"
      width="50px"
      onInput={(event, value) => setFiremissionLength(value)}
      onEnter={(event, value) => saveLength(value)}
    />
  ) : (
    firemission.mission_length
  );

  const leftButtons = showGrid
    ? [
        {
          children: <Icon name="arrow-up" />,
          disabled: gridStepScroll <= 0,
          onClick: () => setGridStepScroll(Math.max(0, gridStepScroll - 1)),
        },
        {
          children: <Icon name="arrow-down" />,
          disabled: gridStepScroll >= maxGridStepScroll,
          onClick: () =>
            setGridStepScroll(Math.min(maxGridStepScroll, gridStepScroll + 1)),
        },
      ]
    : [
        {
          children: <Icon name="arrow-up" />,
          disabled: stepScroll <= 0,
          onClick: () => setStepScroll(Math.max(0, stepScroll - 1)),
        },
        {
          children: <Icon name="arrow-down" />,
          disabled: stepScroll + visibleSteps >= stepCount,
          onClick: () => setStepScroll(Math.min(maxStepScroll, stepScroll + 1)),
        },
      ];

  const rightButtons = [
    editFmWeapon === undefined
      ? {}
      : {
          children: 'BACK',
          onClick: () => {
            setEditFmWeapon(undefined);
            setShowGrid(false);
          },
        },
    ...data.equipment_data
      .filter((x) => x.is_weapon === 1)
      .sort((a, b) => {
        // Custom sort order for visual QoL, L1, L2, R1, R2
        const getDisplayOrder = (mountPoint: number) => {
          switch (mountPoint) {
            case 2:
              return 1;
            case 1:
              return 2;
            case 3:
              return 3;
            case 4:
              return 4;
            default:
              return mountPoint;
          }
        };
        return getDisplayOrder(a.mount_point) - getDisplayOrder(b.mount_point);
      })
      .map((weapon) => {
        return {
          children: `${weapon.shorthand} ${getMountPointLabel(weapon)}`,
          borderColor:
            editFmWeapon === weapon.mount_point ? '#ff0000' : undefined,
          onClick: () => {
            setEditFmWeapon(weapon.mount_point);
            setShowGrid(false);
          },
        };
      }),
  ];

  return (
    <MfdPanel
      panelStateId={props.panelStateId}
      leftButtons={leftButtons}
      topButtons={[
        {
          children: 'DELETE',
          onClick: () => {
            act('firemission-delete', {
              firemission_name: firemission.mission_tag,
            });
            setSelectedFm(undefined);
            setShowGrid(false);
          },
        },
        {
          children: 'F-MISS',
          onClick: () => {
            setSelectedFm(undefined);
            setShowGrid(false);
          },
        },
        editFm
          ? {
              children: 'VIEW',
              onClick: () => {
                setEditFm(false);
                setShowGrid(false);
              },
            }
          : {
              children: 'EDIT',
              onClick: () => {
                setEditFm(true);
                setShowGrid(false);
              },
            },
        !showGrid && editFm && canSaveLength
          ? {
              children: 'SAVE',
              onClick: () => saveLength(firemissionLength),
            }
          : {},
      ]}
      bottomButtons={[
        {
          children: 'EXIT',
          onClick: () => {
            setSelectedFm(undefined);
            setPanelState('');
          },
        },
        {},
        {
          children: 'GRID',
          borderColor: showGrid ? '#ff0000' : undefined,
          onClick: () => setShowGrid(!showGrid),
        },
        {},
        {},
      ]}
      rightButtons={editFm === true ? rightButtons : []}
    >
      <Box className="NavigationMenu">
        {showGrid ? (
          <FiremissionGridView
            fm={firemission}
            stepScroll={gridStepScroll}
            visibleSteps={visibleGridSteps}
          />
        ) : (
          <Stack>
            <Stack.Item width="10px" />
            <Stack.Item width="480px">
              <Stack vertical align="center">
                <Stack.Item>
                  <Stack>
                    <Stack.Item>
                      <h3>Firemission:</h3>
                    </Stack.Item>
                    <Stack.Item>
                      <h3>{firemission.name}</h3>
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
                <Stack.Item>
                  <Stack align="center">
                    <Stack.Item>Length:</Stack.Item>
                    <Stack.Item>{lengthControl}</Stack.Item>
                  </Stack>
                </Stack.Item>
                <Stack.Item width="100%">
                  <FiremissionView
                    panelStateId={props.panelStateId}
                    fm={firemission}
                    stepScroll={stepScroll}
                    visibleSteps={visibleSteps}
                  />
                </Stack.Item>
              </Stack>
            </Stack.Item>
            <Stack.Item width="10px" />
          </Stack>
        )}
      </Box>
    </MfdPanel>
  );
};

const FiremissionGridView = (props: {
  readonly fm: CasFiremission;
  readonly stepScroll: number;
  readonly visibleSteps: number;
}) => {
  const { data } = useBackend<DropshipProps & FiremissionContext>();
  const weapons = new Set(
    data.equipment_data
      .filter((equipment) => equipment.is_weapon === 1)
      .map((equipment) => equipment.mount_point),
  );
  const tiles = getFiremissionPreviewTiles(
    props.fm.records.filter((record) => weapons.has(record.weapon)),
    data.firemission_max_length,
    props.fm.mission_length,
    props.stepScroll,
    props.visibleSteps,
  );

  return (
    <div className="FiremissionPreview">
      <div className="FiremissionPreview__header">
        <strong className="FiremissionPreview__name" title={props.fm.name}>
          {props.fm.name}
        </strong>
        <span className="FiremissionPreview__length">
          Length: {props.fm.mission_length} tiles
        </span>
      </div>
      <div className="FiremissionPreview__plot">
        <table aria-label="Firemission preview: tile, firing step, and lateral offset">
          <thead>
            <tr>
              <th
                scope="col"
                title="Flight direction"
                className="FiremissionPreview__tileHeading"
              >
                Tile <Icon name="arrow-up" />
              </th>
              <th scope="col" className="FiremissionPreview__stepHeading">
                Step
              </th>
              {firemissionPreviewOffsets.map((offset) => (
                <th
                  key={offset}
                  scope="col"
                  data-center={offset === 0 || undefined}
                >
                  {offset > 0 ? `+${offset}` : offset}
                </th>
              ))}
            </tr>
          </thead>
          {tiles.map(({ tile, rows }) => (
            <tbody key={tile}>
              {rows.map(({ step, shots }, rowIndex) => (
                <tr key={step}>
                  {rowIndex === 0 && (
                    <th scope="rowgroup" rowSpan={rows.length}>
                      T{tile}
                    </th>
                  )}
                  <th scope="row">{step}</th>
                  {shots.map((mounts, column) => {
                    const offset = firemissionPreviewOffsets[column];
                    return (
                      <td key={offset} data-center={offset === 0 || undefined}>
                        {mounts.length > 0 && (
                          <span
                            className="FiremissionPreview__shots"
                            data-overlap={mounts.length > 1 || undefined}
                          >
                            {mounts.map((mount) => (
                              <span
                                key={mount}
                                data-mount={mount}
                                className="FiremissionPreview__shot"
                              >
                                {mount}
                              </span>
                            ))}
                          </span>
                        )}
                      </td>
                    );
                  })}
                </tr>
              ))}
            </tbody>
          ))}
        </table>
      </div>
    </div>
  );
};

const FiremissionView = (
  props: MfdProps & {
    readonly fm: CasFiremission;
    readonly stepScroll: number;
    readonly visibleSteps: number;
  },
) => {
  const { data } = useBackend<DropshipProps & FiremissionContext>();
  const { editFm } = fmEditState(props.panelStateId);
  const { editFmWeapon } = fmWeaponEditState(props.panelStateId);
  const weaponData = props.fm.records
    .map((x) => data.equipment_data.find((y) => y.mount_point === x.weapon))
    .filter((x) => x !== undefined)
    .sort(sortWeapons) as Array<DropshipEquipment>;
  const selectedWeapon = weaponData.find((x) => x.mount_point === editFmWeapon);
  const displayDetail = editFm;
  const stepCount = data.firemission_max_length;
  const { stepScroll, visibleSteps } = props;

  const offsetsForWeapon = (weapon: DropshipEquipment) => {
    const weaponFm = props.fm.records.find(
      (x) => x.weapon === weapon.mount_point,
    );
    if (!weaponFm) {
      return [];
    }
    return weaponFm.offsets.map((offset) => {
      const numOffset = parseInt(offset, 10);
      return isNaN(numOffset) ? offset : numOffset;
    });
  };

  return (
    <Stack>
      <Stack.Item style={{ marginTop: '-15px' }}>
        <Stack vertical>
          <Stack.Item className="FireMissionTitle">Weapon</Stack.Item>
          <Stack.Item className="FireMissionTitle">Ammunition</Stack.Item>
          {!displayDetail && (
            <>
              <Stack.Item className="FireMissionTitle">Consumption</Stack.Item>
              <Stack.Item className="FireMissionTitle" />
            </>
          )}
          {displayDetail && (
            <>
              <Stack.Item className="FireMissionTitle">Gimbals</Stack.Item>
              <Stack.Item className="FireMissionTitle">Fire Delay</Stack.Item>
              <Stack.Item className="FireMissionTitle">Offset</Stack.Item>
            </>
          )}
          <Stack.Item>
            <Divider />
          </Stack.Item>
          {/* Step header and offsets */}
          <Stack>
            <Stack vertical>
              {range(
                stepScroll + 1,
                Math.min(stepScroll + visibleSteps, stepCount) + 1,
              ).map((x) => (
                <Stack.Item className="FireMissionTitle" key={x}>
                  {x}
                </Stack.Item>
              ))}
            </Stack>
            <Stack.Item>
              <Divider vertical />
              <Divider vertical />
            </Stack.Item>
            {/* Render offsets for each weapon vertically, aligned with step numbers */}
            {!editFm &&
              weaponData.map((x) => (
                <Stack vertical key={x.mount_point}>
                  {offsetsForWeapon(x)
                    .slice(stepScroll, stepScroll + visibleSteps)
                    .map((val, i) => (
                      <Stack.Item
                        key={i + stepScroll}
                        className="FireMissionOffsetLabel"
                      >
                        {val}
                      </Stack.Item>
                    ))}
                </Stack>
              ))}
            {editFm && selectedWeapon === undefined && (
              <Stack.Item>Select weapon on right panel</Stack.Item>
            )}
            {editFm && selectedWeapon && (
              <Stack vertical key={selectedWeapon.mount_point}>
                {offsetsForWeapon(selectedWeapon)
                  .slice(stepScroll, stepScroll + visibleSteps)
                  .map((val, i) => (
                    <Stack.Item
                      key={i + stepScroll}
                      className="FireMissionOffsetLabel"
                    >
                      {val}
                    </Stack.Item>
                  ))}
              </Stack>
            )}
          </Stack>
        </Stack>
      </Stack.Item>
      <Stack.Item>
        <Divider vertical />
        <Divider vertical />
      </Stack.Item>
      {!editFm &&
        weaponData.map((x) => (
          <Stack.Item key={x.mount_point} grow>
            <FMOffsetStack
              displayDetail={displayDetail}
              fm={props.fm}
              panelStateId={props.panelStateId}
              equipment={x}
              stepScroll={stepScroll}
              visibleSteps={visibleSteps}
            />
          </Stack.Item>
        ))}
      {editFm && selectedWeapon === undefined && (
        <Stack.Item grow>
          <Stack vertical className="FireMissionStack">
            <Stack.Item height="130px" />
            <Divider />
            <Stack.Item>Select weapon on right panel</Stack.Item>
          </Stack>
        </Stack.Item>
      )}
      {editFm && selectedWeapon && (
        <Stack.Item grow key={selectedWeapon.mount_point}>
          <FMOffsetStack
            displayDetail={displayDetail}
            fm={props.fm}
            panelStateId={props.panelStateId}
            equipment={selectedWeapon}
            stepScroll={stepScroll}
            visibleSteps={visibleSteps}
          />
        </Stack.Item>
      )}
    </Stack>
  );
};

const gimbals: GimbalInfo[] = [
  { min: -1, max: -1, values: [] },
  { min: -6, max: 0, values: ['-6', '-5', '-4', '-3', '-2', '-1', '0', '-'] },
  { min: -6, max: 0, values: ['-6', '-5', '-4', '-3', '-2', '-1', '0', '-'] },
  { min: 0, max: 6, values: ['-', '0', '1', '2', '3', '4', '5', '6'] },
  { min: 0, max: 6, values: ['-', '0', '1', '2', '3', '4', '5', '6'] },
];

const OffsetOverview = (
  props: MfdProps & {
    readonly fm: CasFiremission;
    readonly equipment: DropshipEquipment;
  },
) => {
  const positionLabel = getMountPointLabel(props.equipment);

  const weaponFm = props.fm.records.find(
    (x) => x.weapon === props.equipment.mount_point,
  );
  if (weaponFm === undefined) {
    return <>error</>;
  }
  const ammoConsumption = weaponFm.offsets
    .map((x) => (x !== '-' ? (props.equipment.burst ?? 0) : 0))
    .reduce((accumulator, currentValue) => accumulator + currentValue, 0);
  const ammoReadout =
    props.equipment.ammo === null || props.equipment.ammo === undefined
      ? 'DEPLETED'
      : props.equipment.ammo + '/' + props.equipment.max_ammo;
  return (
    <>
      <Stack.Item className="FireMissionOffsetLabel">
        {props.equipment.shorthand} {positionLabel}
      </Stack.Item>
      <Stack.Item className="FireMissionOffsetLabel">{ammoReadout}</Stack.Item>
      <Stack.Item className="FireMissionOffsetLabel">
        {ammoConsumption}
      </Stack.Item>
    </>
  );
};

const OffsetDetailed = (
  props: MfdProps & {
    readonly fm: CasFiremission;
    readonly equipment: DropshipEquipment;
  },
) => {
  const positionLabel = getMountPointLabel(props.equipment);

  const availableGimbals = gimbals[props.equipment.mount_point] ?? gimbals[0];
  const weaponFm = props.fm.records.find(
    (x) => x.weapon === props.equipment.mount_point,
  );
  if (weaponFm === undefined) {
    return <>error</>;
  }
  const ammoConsumption = weaponFm.offsets
    .map((x) => (x === '-' ? 0 : props.equipment.burst))
    .reduce(
      (accumulator, currentValue) => (accumulator ?? 0) + (currentValue ?? 0),
      0,
    );
  const ammoReadout =
    props.equipment.ammo === null || props.equipment.ammo === undefined
      ? 'DEPLETED'
      : props.equipment.ammo +
        '/' +
        props.equipment.max_ammo +
        ' using ' +
        ammoConsumption +
        ' per run';
  return (
    <>
      <Stack.Item className="FireMissionOffsetLabel">
        {props.equipment.shorthand} {positionLabel}
      </Stack.Item>
      <Stack.Item className="FireMissionOffsetLabel">{ammoReadout}</Stack.Item>
      <Stack.Item className="FireMissionOffsetLabel">
        {availableGimbals.min} to {availableGimbals.max}
      </Stack.Item>
      <Stack.Item className="FireMissionOffsetLabel">
        {(props.equipment.firemission_delay ?? 0) - 1}
      </Stack.Item>
    </>
  );
};

const FMOffsetError = (
  props: MfdProps & {
    readonly fm: CasFiremission;
    readonly equipment: DropshipEquipment;
    readonly displayDetail?: boolean;
  },
) => {
  return (
    <Stack vertical className="FireMissionStack">
      {props.displayDetail ? (
        <OffsetDetailed
          fm={props.fm}
          panelStateId={props.panelStateId}
          equipment={props.equipment}
        />
      ) : (
        <OffsetOverview
          fm={props.fm}
          panelStateId={props.panelStateId}
          equipment={props.equipment}
        />
      )}
      <Stack.Item height="26px" />
      <Divider />
      <Stack.Item className="FireMissionError" width="100%">
        Unable to set firemission offsets.
        <br />
        Offsets depend on ammunition.
        <br />
        Load ammunition to adjust.
      </Stack.Item>
    </Stack>
  );
};

const FMOffsetStack = (
  props: MfdProps & {
    readonly fm: CasFiremission;
    readonly equipment: DropshipEquipment;
    readonly displayDetail?: boolean;
    readonly stepScroll?: number;
    readonly visibleSteps?: number;
  },
) => {
  const { fm, stepScroll = 0, visibleSteps = 12 } = props;
  const { act } = useBackend<DropshipProps & FiremissionContext>();
  const offsets = props.fm.records.find(
    (x) => x.weapon === props.equipment.mount_point,
  )?.offsets;
  const { editFm } = fmEditState(props.panelStateId);
  const availableGimbals = gimbals[props.equipment.mount_point] ?? gimbals[0];
  const firemissionOffsets = props.equipment.firemission_delay ?? 0;
  if (firemissionOffsets === 0) {
    return <FMOffsetError {...props} />;
  }
  const availableMap = offsets ? range(0, offsets.length).map((_) => true) : [];
  offsets?.forEach((x, index) => {
    if (x === undefined || x === '-') {
      return;
    }
    if (firemissionOffsets === 0) {
      range(0, availableMap.length - 1).forEach(
        (value) => (availableMap[value] = false),
      );
      return;
    }
    const indexMin = Math.max(index - firemissionOffsets + 1, 0);
    const indexMax = Math.max(
      Math.min(index + firemissionOffsets, availableMap.length - 1),
      indexMin,
    );
    range(indexMin, indexMax).forEach((value) => (availableMap[value] = false));
  });
  return (
    <Stack vertical className="FireMissionStack">
      {props.displayDetail ? (
        <OffsetDetailed
          fm={props.fm}
          panelStateId={props.panelStateId}
          equipment={props.equipment}
        />
      ) : (
        <OffsetOverview
          fm={props.fm}
          panelStateId={props.panelStateId}
          equipment={props.equipment}
        />
      )}
      <Stack.Item>
        <Stack height="1px">
          {editFm &&
            availableGimbals.values.map((x) => (
              <Stack.Item key={x} className="FireMissionOffset">
                {x === '-' ? 'UNSET' : x}
              </Stack.Item>
            ))}
        </Stack>
      </Stack.Item>
      <Stack.Item>
        <Divider />
      </Stack.Item>
      {editFm === false &&
        offsets &&
        offsets.slice(stepScroll, stepScroll + visibleSteps).map((x, i) => (
          <Stack.Item key={i + stepScroll} className="FireMissionOffsetLabel">
            {x}
          </Stack.Item>
        ))}
      {editFm === true &&
        offsets &&
        offsets.slice(stepScroll, stepScroll + visibleSteps).map((x, i) => {
          if (availableMap[i + stepScroll] === false && x === '-') {
            return (
              <Stack.Item key={i + stepScroll}>
                <Box className="FiremissionBadStep">WEAPON BUSY</Box>
              </Stack.Item>
            );
          }
          if (props.equipment.firemission_delay === 0) {
            return (
              <Stack.Item key={i + stepScroll}>
                <Box className="FiremissionBadStep">
                  Ammo unusable for firemissions
                </Box>
              </Stack.Item>
            );
          }
          return (
            <Stack.Item key={i + stepScroll}>
              <Stack>
                {availableGimbals.values.map((y) => {
                  const is_selected = x.toString() === y;
                  return (
                    <Stack.Item
                      key={y}
                      className="FireMissionOffset"
                      textAlign="center"
                    >
                      <Button
                        className={is_selected ? 'SelectedButton' : undefined}
                        onClick={(e) => {
                          act('button_push');
                          act('firemission-edit', {
                            tag: `${fm.mission_tag}`,
                            weapon_id: `${props.equipment.mount_point}`,
                            offset_id: `${i + stepScroll}`,
                            offset_value: `${y}`,
                          });
                        }}
                      >
                        {is_selected && '['}
                        {y}
                        {is_selected && ']'}
                      </Button>
                    </Stack.Item>
                  );
                })}
              </Stack>
            </Stack.Item>
          );
        })}
    </Stack>
  );
};

export const FiremissionMfdPanel = (props: MfdProps) => {
  const { data, act } = useBackend<FiremissionContext>();
  const { selectedFm } = fmState(props.panelStateId);
  const firemission = data.firemission_data.find((x) => x.name === selectedFm);
  if (firemission === undefined) {
    return <FiremissionMfdHomePage panelStateId={props.panelStateId} />;
  }
  return (
    <ViewFiremissionMfdPanel
      key={firemission.mission_tag}
      panelStateId={props.panelStateId}
      firemission={firemission}
    />
  );
};
