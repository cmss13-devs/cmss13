import { useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Box, Icon } from 'tgui/components';
import { Window } from 'tgui/layouts';

import { CameraView } from './MfdPanels/CameraPanel';
import { MfdPanel } from './MfdPanels/MultifunctionDisplay';
import { getTargetCode } from './MfdPanels/TargetAquisition';
import { WeaponPanelDisplay } from './MfdPanels/WeaponPanel';

type Camera = {
  id: string;
  name: string;
  signalName?: string | null;
};

type GunnerData = {
  activeCamera?: Camera | null;
  cameras: Camera[];
  mapRef?: string;
  ammoName?: string | null;
  currentAmmo?: number | null;
  totalAmmo?: number | null;
};

const camerasPerPage = 5;
const getCameraCode = (camera: Camera) =>
  getTargetCode(camera.signalName ?? camera.name);

export const DropshipGunnerConsole = () => {
  const { act, data } = useBackend<GunnerData>();
  const [cameraPage, setCameraPage] = useState(0);
  const {
    activeCamera,
    cameras = [],
    mapRef,
    ammoName,
    currentAmmo,
    totalAmmo,
  } = data;
  const pageCount = Math.max(1, Math.ceil(cameras.length / camerasPerPage));
  const page = Math.min(cameraPage, pageCount - 1);
  const firstCamera = page * camerasPerPage;
  const visibleCameras = cameras.slice(
    firstCamera,
    firstCamera + camerasPerPage,
  );
  const latestCamera = cameras[cameras.length - 1];
  const hasSelectedTarget =
    !!mapRef && cameras.some((camera) => camera.id === activeCamera?.id);

  return (
    <Window width={1420} height={700}>
      <Window.Content>
        <Box className="WeaponsConsoleBackground GunnerConsoleBackground">
          <Box className="WeaponsConsole GunnerConsole">
            <MfdPanel
              panelStateId="gunner-controls"
              color="yellow"
              rightButtons={visibleCameras.map((camera) => ({
                children: (
                  <span
                    className="GunnerTargetLabel"
                    data-selected={activeCamera?.id === camera.id}
                    title={camera.name}
                  >
                    {getCameraCode(camera)}
                  </span>
                ),
                borderColor: 'var(--gunner-accent)',
                onClick: () => act('change_camera', { cameraId: camera.id }),
              }))}
              topButtons={[
                {},
                {},
                {},
                {},
                page > 0
                  ? {
                      children: <Icon name="arrow-up" />,
                      onClick: () => setCameraPage(page - 1),
                    }
                  : {},
              ]}
              bottomButtons={[
                {},
                {},
                {},
                {},
                page + 1 < pageCount
                  ? {
                      children: <Icon name="arrow-down" />,
                      onClick: () => setCameraPage(page + 1),
                    }
                  : {},
              ]}
            >
              <Box className="NavigationMenu">
                <WeaponPanelDisplay
                  weaponName="M90 Twin Miniguns"
                  ammoName={ammoName}
                  ammo={currentAmmo}
                  maxAmmo={totalAmmo}
                  showAmmoBar
                  targetCount={cameras.length}
                  visibleTargetCount={visibleCameras.length}
                  latestTarget={latestCamera && getCameraCode(latestCamera)}
                  accent="var(--gunner-accent)"
                  readoutStatus={
                    hasSelectedTarget && (
                      <>
                        <Box bold fontSize="1.7em">
                          WEAPONS FREE
                        </Box>
                        <Box mt={0.5} fontSize="1.4em">
                          Click anywhere to Fire
                        </Box>
                      </>
                    )
                  }
                />
              </Box>
            </MfdPanel>
            <MfdPanel panelStateId="gunner-camera" color="yellow">
              <Box className="NavigationMenu GunnerCamera">
                {activeCamera && mapRef ? (
                  <CameraView mapRef={mapRef} />
                ) : (
                  <Box>NO TARGET SELECTED</Box>
                )}
              </Box>
            </MfdPanel>
          </Box>
        </Box>
      </Window.Content>
    </Window>
  );
};
