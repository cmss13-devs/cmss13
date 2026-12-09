import { useBackend } from 'tgui/backend';
import { Box, Icon } from 'tgui/components';
import { ByondUi } from 'tgui/components';

import { MfdPanel, type MfdProps } from './MultifunctionDisplay';
import { mfdState } from './stateManagers';
import type { MapProps } from './types';

export const MapMfdPanel = (props: MfdProps) => {
  const { setPanelState } = mfdState(props.panelStateId);
  const { act, data } = useBackend<MapProps>();
  return (
    <MfdPanel
      panelStateId={props.panelStateId}
      color={props.color}
      topButtons={[
        {
          children: 'CEIL',
          onClick: () => act('tacmap-ceiling-toggle'),
        },
        {
          children: 'TACT',
          onClick: () => act('tacmap-drawing-toggle'),
        },
        {},
        {},
        {
          children: <Icon name="arrow-up" />,
          onClick: () => act('tacmap-up'),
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
          children: <Icon name="arrow-down" />,
          onClick: () => act('tacmap-down'),
        },
      ]}
    >
      <MapPanel />
    </MfdPanel>
  );
};

const MapPanel = () => {
  const { data } = useBackend<MapProps>();
  return (
    <Box className="NavigationMenu">
      <ByondUi
        key={data.tactical_map_ref}
        winsetParams={{
          id: data.tactical_map_ref,
          type: 'map',
        }}
        boxProps={{
          className: 'MapPanel',
        }}
      />
    </Box>
  );
};
