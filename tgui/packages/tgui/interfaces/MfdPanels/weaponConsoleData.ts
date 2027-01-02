import type { DropshipEquipment } from '../DropshipWeaponsConsole';
import type { LazeTarget, TargetContext } from './types';

export enum FiremissionState {
  Idle = 0,
  InTransit = 1,
  OnTarget = 2,
  Firing = 4,
  OffTarget = 8,
  Cooldown = 16,
}

export const getMountPointLabel = (
  equipment: Pick<DropshipEquipment, 'mount_point'>,
) => {
  switch (equipment.mount_point) {
    case 1:
      return 'L2';
    case 2:
      return 'L1';
    case 3:
      return 'R1';
    case 4:
      return 'R2';
    default:
      return equipment.mount_point.toString();
  }
};

export const getWeaponCooldownSeconds = (
  equipment: Pick<DropshipEquipment, 'last_fired' | 'firing_delay'> | undefined,
  worldTime: number,
) => {
  if (!equipment?.last_fired || !equipment.firing_delay) {
    return 0;
  }

  return Math.max(
    0,
    Math.ceil(
      (equipment.last_fired + equipment.firing_delay - worldTime) * 0.1,
    ),
  );
};

export const parseFiremissionLength = (value: string, maxLength: number) => {
  if (!/^\d+$/.test(value)) {
    return undefined;
  }

  const length = Number(value);
  return Number.isSafeInteger(length) && length >= 1 && length <= maxLength
    ? length
    : undefined;
};

export const getFiremissionStepTiles = (
  steps: number,
  missionLength: number,
) => {
  const stepsPerTile = steps / missionLength;
  let nextTileStep = stepsPerTile;
  let tile = 0;

  // Match the server's one-based step check, including steps without a shot.
  return Array.from({ length: steps }, (_, index) => {
    if (index + 1 > nextTileStep) {
      tile++;
      nextTileStep += stepsPerTile;
    }
    return tile;
  });
};

export const firemissionPreviewOffsets = Array.from(
  { length: 13 },
  (_, column) => column - 6,
);

type FiremissionPreviewTile = {
  tile: number;
  rows: { step: number; shots: string[][] }[];
};

export const getFiremissionPreviewTiles = (
  records: ReadonlyArray<{
    weapon: number;
    offsets: readonly (string | number | null)[];
  }>,
  stepCount: number,
  missionLength: number,
  stepScroll: number,
  visibleSteps: number,
) => {
  const stepTiles = getFiremissionStepTiles(stepCount, missionLength);
  const tiles: FiremissionPreviewTile[] = [];
  const topStep = stepCount - stepScroll;
  const lastStep = Math.max(1, topStep - visibleSteps + 1);

  for (let step = topStep; step >= lastStep; step--) {
    const tile = stepTiles[step - 1] + 1;
    const shots = firemissionPreviewOffsets.map((): string[] => []);
    for (const record of records) {
      const offset = record.offsets[step - 1];
      if (
        offset === null ||
        offset === undefined ||
        offset === '' ||
        offset === '-'
      ) {
        continue;
      }
      const column = firemissionPreviewOffsets.indexOf(Number(offset));
      if (column !== -1) {
        shots[column].push(getMountPointLabel({ mount_point: record.weapon }));
      }
    }

    const previousTile = tiles.at(-1);
    if (previousTile?.tile === tile) {
      previousTile.rows.push({ step, shots });
    } else {
      tiles.push({ tile, rows: [{ step, shots }] });
    }
  }

  return tiles;
};

export const getRoofProtection = (
  target?: LazeTarget,
  firemission?: TargetContext,
) => {
  const antiair = firemission
    ? firemission.offset_antiair_active
    : target?.antiair;
  const chaff = firemission ? firemission.offset_chaff_active : target?.chaff;

  // Chaff blocks direct shots, while corrosion threatens firemissions.
  if (antiair && (firemission || !chaff)) {
    return { label: 'ANTI-AIR THREAT DETECTED', color: '#ff0000' };
  }
  if (chaff) {
    return { label: 'SIGNAL INTERFERENCE DETECTED', color: '#ffd700' };
  }

  const ceiling = firemission
    ? firemission.offset_ceiling_protection_tier
    : target?.ceiling_protection_tier;
  if (typeof ceiling !== 'number') {
    return { label: 'N/A' };
  }
  if (ceiling >= 2) {
    return { label: 'Bunker Buster Required', color: '#ff0000' };
  }
  if (ceiling >= 1) {
    return { label: 'Firemission Required', color: '#ffd700' };
  }
  return { label: 'All Weapons Clear', color: '#00e94e' };
};
