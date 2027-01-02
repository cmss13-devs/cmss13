import { useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Box, Button, Icon, Section, Stack } from 'tgui/components';
import { Window } from 'tgui/layouts';

type TunnelPosition = {
  name: string;
  x: number;
  y: number;
  z: number;
};

type Destination = TunnelPosition & {
  ref: string;
  distance: number;
};

type Data = {
  origin: TunnelPosition;
  hive_color: string | null;
  destinations: Destination[];
  maps: Record<number, string>;
  marker: string;
  map_size: number;
};

export const Tunnel = () => {
  const { act, data } = useBackend<Data>();
  const { destinations, hive_color, origin } = data;
  const [selectedRef, setSelectedRef] = useState(destinations[0]?.ref);
  const [closeUp, setCloseUp] = useState(false);
  const selected = destinations.find((exit) => exit.ref === selectedRef);

  return (
    <Window width={700} height={530} theme="hive_status">
      <Window.Content>
        <Stack vertical fill>
          <Stack.Item>
            <Stack align="center">
              <Stack.Item color="label">
                <Icon name="map-marker-alt" mr={0.5} /> Current tunnel
              </Stack.Item>
              <Stack.Item grow bold className="Tunnel__name">
                {origin.name}
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon={closeUp ? 'search-minus' : 'search-plus'}
                  disabled={!selected || !data.maps[selected.z]}
                  onClick={() => setCloseUp(!closeUp)}
                >
                  {closeUp ? 'Zoom out' : 'Zoom in'}
                </Button>
              </Stack.Item>
            </Stack>
          </Stack.Item>
          <Stack.Item grow={4} className="Tunnel__map">
            {selected ? (
              <TunnelMap destination={selected} zoom={closeUp ? 4 : 2} />
            ) : (
              <Box color="label" textAlign="center">
                {destinations.length
                  ? 'Select a tunnel to preview the exit.'
                  : 'No other tunnels are available. Alt-click this tunnel to exit.'}
              </Box>
            )}
          </Stack.Item>
          <Stack.Item grow={destinations.length > 4 ? 3 : 2} minHeight={0}>
            <Section
              className="Tunnel__list"
              fill
              scrollable
              title={`Linked Tunnels (${destinations.length})`}
            >
              <Box className="Tunnel__exits">
                {destinations.map((exit) => (
                  <Button
                    key={exit.ref}
                    className="Tunnel__exit"
                    selected={exit === selected}
                    backgroundColor={
                      (exit === selected && hive_color) || undefined
                    }
                    tooltip={exit.name}
                    onClick={() => setSelectedRef(exit.ref)}
                  >
                    <Stack align="center">
                      <Stack.Item>
                        <img
                          className="Tunnel__blip"
                          src={`data:image/png;base64,${data.marker}`}
                          alt=""
                        />
                      </Stack.Item>
                      <Stack.Item grow className="Tunnel__name">
                        {exit.name}
                      </Stack.Item>
                      <Stack.Item color="#dfcde9">{exit.distance} m</Stack.Item>
                    </Stack>
                  </Button>
                ))}
              </Box>
            </Section>
          </Stack.Item>
          {selected && (
            <Stack.Item className="Tunnel__travel">
              <Stack align="center">
                <Stack.Item grow minWidth={0}>
                  <Box color="label">Destination</Box>
                  <Box bold fontSize="14px" className="Tunnel__name">
                    {selected.name}
                  </Box>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    color="good"
                    icon="angle-double-right"
                    px={1.5}
                    py={0.5}
                    onClick={() => act('travel', { destination: selected.ref })}
                  >
                    Travel
                  </Button>
                </Stack.Item>
              </Stack>
            </Stack.Item>
          )}
        </Stack>
      </Window.Content>
    </Window>
  );
};

function TunnelMap({
  destination,
  zoom,
}: {
  readonly destination: Destination;
  readonly zoom: number;
}) {
  const { data } = useBackend<Data>();
  const { maps, marker, map_size, origin } = data;
  const { x, y, z } = destination;
  if (!maps[z]) {
    return <Box color="label">Map preview unavailable.</Box>;
  }

  const offsetX = (origin.x - x) * zoom;
  const offsetY = (y - origin.y) * zoom;

  // Move the focus toward the edge for outlying tunnels to show more of the map.
  return (
    <Box
      position="absolute"
      left={`${Math.max(8, Math.min(92, (100 * x) / map_size))}%`}
      bottom={`${20 + (60 * y) / map_size}%`}
    >
      <img
        alt=""
        src={maps[z]}
        draggable={false}
        style={{
          position: 'absolute',
          left: -x * zoom,
          bottom: -y * zoom,
          width: map_size * zoom,
          maxWidth: 'none',
          imageRendering: 'pixelated',
        }}
      />
      {origin.z === z && (
        <>
          <svg className="Tunnel__route" width="1" height="1">
            <line
              x1={offsetX}
              y1={offsetY}
              x2={0}
              y2={0}
              stroke="#b4ec82"
              strokeWidth={2}
              strokeDasharray="5 3"
            />
          </svg>
          <img
            className="Tunnel__target Tunnel__target--origin"
            alt="Current tunnel"
            title={origin.name}
            src={`data:image/png;base64,${marker}`}
            draggable={false}
            style={{ left: offsetX, top: offsetY }}
          />
        </>
      )}
      <img
        className="Tunnel__target"
        alt="Tunnel exit"
        src={`data:image/png;base64,${marker}`}
        draggable={false}
      />
    </Box>
  );
}
