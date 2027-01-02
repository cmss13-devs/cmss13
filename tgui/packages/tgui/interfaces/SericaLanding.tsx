import { type MouseEvent, useMemo, useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Box, Button, Section, Stack } from 'tgui/components';
import { formatTime } from 'tgui/format';
import { Window } from 'tgui/layouts';

type Point = { x: number; y: number };

type Data = {
  colony: string;
  map: string;
  size: number;
  scale: number;
  x_offset: number;
  y_offset: number;
  landing_sites: string[];
  lower_deck: string[];
  decision_in: number;
  unlock_in: number;
  auto_launch_in: number;
  lz_status: string | null;
  site: (Point & { area: string; closing_lzs: string }) | null;
  status: string | null;
  error: string | null;
};

const formatCountdown = (seconds: number) => formatTime(seconds * 10).slice(3);

function tilePaths(rows: string[]) {
  let fill = '';
  let outline = '';
  rows.forEach((row, y) => {
    for (const run of row.matchAll(/1+/g)) {
      const start = run.index;
      const end = start + run[0].length;
      fill += `M${start} ${y}H${end}v1H${start}Z`;
      outline += `M${start} ${y}v1M${end} ${y}v1`;
      for (let x = start; x < end; x++) {
        if (rows[y - 1]?.[x] !== '1') {
          outline += `M${x} ${y}h1`;
        }
        if (rows[y + 1]?.[x] !== '1') {
          outline += `M${x} ${y + 1}h1`;
        }
      }
    }
  });
  return { fill, outline };
}

export const SericaLanding = () => {
  const { act, data } = useBackend<Data>();
  const { map, size, scale, x_offset, y_offset, site, status, error } = data;
  const [hover, setHover] = useState<Point | null>(null);
  const [mapState, setMapState] = useState<'loading' | 'ready' | 'error'>(
    'loading',
  );
  const deciding = data.decision_in > 0;
  const canPreview =
    mapState === 'ready' && !status && !!data.lower_deck.length;
  const canSelect = canPreview && !deciding;
  const locked = data.unlock_in > 0;
  const sites = useMemo(
    () => tilePaths(data.landing_sites),
    [data.landing_sites],
  );
  const deck = useMemo(() => tilePaths(data.lower_deck), [data.lower_deck]);
  const sitesLeft = x_offset + scale / 2;
  const sitesTop = size - y_offset - (data.landing_sites.length + 0.5) * scale;
  const candidateSite =
    hover &&
    data.landing_sites[data.landing_sites.length - hover.y]?.[hover.x - 1] ===
      '1';

  function getStatusMessage() {
    if (status) return status;
    if (mapState === 'error') return 'Tacmap unavailable. Reopen the console.';
    if (mapState === 'loading') return 'Loading colony tacmap…';
    if (deciding) return 'Choose ground assault to select a landing site.';
    if (error) return error;
    if (site) return `Landing site · ${site.area}`;
    return 'Select a site in cyan or ARES will choose one at random.';
  }

  // BVyond counts tiles from the bottom left. SVG starts at the top left.
  function getTile(event: MouseEvent<SVGSVGElement>): Point {
    const bounds = event.currentTarget.getBoundingClientRect();
    const x = ((event.clientX - bounds.left) * size) / bounds.width;
    const y = ((bounds.bottom - event.clientY) * size) / bounds.height;
    return {
      x: Math.round((x - x_offset) / scale),
      y: Math.round((y - y_offset) / scale),
    };
  }

  function footprint(point: Point, color: string) {
    if (!data.lower_deck.length) return null;
    const x = point.x * scale + x_offset;
    const y = size - point.y * scale - y_offset;
    const width = data.lower_deck[0].length * scale;
    const height = data.lower_deck.length * scale;
    return (
      <g transform={`translate(${x} ${y})`} pointerEvents="none">
        <g
          transform={`translate(${-width / 2} ${-height / 2}) scale(${scale})`}
        >
          <path d={deck.fill} fill={color} fillOpacity={0.16} />
          <path
            d={deck.outline}
            fill="none"
            stroke={color}
            strokeWidth={0.85}
            strokeLinecap="square"
          />
        </g>
        <path d="M-5 0H5 M0 -5V5" stroke={color} strokeWidth={2} />
      </g>
    );
  }

  return (
    <Window theme="crtgreen" width={560} height={700}>
      <Window.Content scrollable>
        {deciding && (
          <Section
            title="Deployment orders"
            buttons={
              <>
                <Button.Confirm
                  icon="rocket"
                  confirmContent="Commit to landing?"
                  onClick={() => act('land')}
                >
                  Ground assault
                </Button.Confirm>
                <Button.Confirm
                  icon="satellite"
                  confirmContent="Commit to orbit?"
                  onClick={() => act('orbit')}
                >
                  Stay in orbit
                </Button.Confirm>
              </>
            }
          >
            <Box color="average" bold>
              Ground assault by default in {formatCountdown(data.decision_in)}
            </Box>
            Land the Serica or deploy by dropship. Orders are final.
          </Section>
        )}
        <Section
          title={data.colony}
          buttons={
            !status &&
            !deciding && (
              <>
                {canSelect && !error && site?.closing_lzs && (
                  <Box inline color="average" bold mr={1}>
                    Landing here closes {site.closing_lzs}.
                  </Box>
                )}
                <Button.Confirm
                  key={`${site?.x},${site?.y}`}
                  icon={locked ? 'lock' : 'rocket'}
                  disabled={locked || !canSelect || !site || !!error}
                  confirmContent="Confirm landing?"
                  onClick={() =>
                    site && act('launch', { x: site.x, y: site.y })
                  }
                >
                  Launch
                </Button.Confirm>
              </>
            )
          }
        >
          {!status && !deciding && (
            <Stack justify="space-between" bold mb={1}>
              <Stack.Item color={locked ? 'average' : 'good'}>
                {locked
                  ? `Manual descent available in ${formatCountdown(data.unlock_in)}`
                  : 'Manual descent available'}
              </Stack.Item>
              <Stack.Item
                color={data.auto_launch_in <= 60 ? 'average' : 'label'}
              >
                Automatic descent in {formatCountdown(data.auto_launch_in)}
              </Stack.Item>
            </Stack>
          )}
          <Box color={error || mapState === 'error' ? 'bad' : 'label'} mb={1}>
            {getStatusMessage()}
          </Box>
          <svg
            viewBox={`0 0 ${size} ${size}`}
            width="100%"
            style={{
              display: 'block',
              background: '#080f0e',
              cursor: canSelect ? 'crosshair' : 'default',
            }}
            onMouseMove={(event) => {
              if (!canPreview) return;
              const tile = getTile(event);
              if (tile.x !== hover?.x || tile.y !== hover.y) {
                setHover(tile);
              }
            }}
            onMouseLeave={() => setHover(null)}
            onClick={(event) => canSelect && act('select', getTile(event))}
          >
            <image
              href={map}
              width={size}
              height={size}
              onLoad={() => setMapState('ready')}
              onError={() => setMapState('error')}
            />
            {canPreview && (
              <g
                transform={`translate(${sitesLeft} ${sitesTop}) scale(${scale})`}
                pointerEvents="none"
              >
                <path d={sites.fill} fill="#32eaff" fillOpacity={0.5} />
                <path
                  d={sites.outline}
                  fill="none"
                  stroke="#32eaff"
                  strokeWidth={0.75}
                />
              </g>
            )}
            {mapState === 'ready' &&
              site &&
              footprint(site, error ? '#ff5555' : '#52ffac')}
            {canPreview &&
              hover &&
              (!site || hover.x !== site.x || hover.y !== site.y) &&
              footprint(hover, candidateSite ? '#ffffff' : '#ff5555')}
          </svg>
          {data.lz_status && (
            <Section title="Dropship deployment">
              <Box color="good" bold>
                {data.lz_status}
              </Box>
            </Section>
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
