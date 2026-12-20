import { clamp } from 'common/math';
import { useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Button, Flex, Section, Stack, Tabs } from 'tgui/components';
import { Window } from 'tgui/layouts';

import { DrawnMap } from './DrawnMap';

const PAGES = [
  {
    title: 'USCM',
    component: () => FactionPage,
    color: 'blue',
    icon: 'medal',
  },
  {
    title: 'Hive',
    component: () => FactionPage,
    color: 'purple',
    icon: 'star',
  },
];

type Data = {
  uscm_ckeys: string[];
  uscm_names: string[];
  uscm_times: string[];
  xeno_ckeys: string[];
  xeno_names: string[];
  xeno_times: string[];
  uscm_maps: string[] | null;
  uscm_drawings: string[] | null;
  xeno_maps: string[] | null;
  xeno_drawings: string[] | null;
  uscm_selection: number;
  xeno_selection: number;
  map_fallback: string;
  last_update_time: number;
  ground_zs: number[];
};

export const TacmapAdminPanel = (props) => {
  const { data } = useBackend<Data>();
  const {
    uscm_maps,
    xeno_maps,
    uscm_drawings,
    xeno_drawings,
    uscm_ckeys,
    xeno_ckeys,
    uscm_names,
    xeno_names,
    uscm_times,
    xeno_times,
    uscm_selection,
    xeno_selection,
    map_fallback,
    last_update_time,
    ground_zs,
  } = data;

  const [pageIndex, setPageIndex] = useState(0);
  const [currentZ, setCurrentZ] = useState(0);

  function handleAdjustment(adjustment: number) {
    setCurrentZ((prev) => clamp(prev + adjustment, 0, ground_zs.length - 1));
  }

  const PageComponent = PAGES[pageIndex].component();

  const uscm_map = uscm_maps?.[currentZ] ?? '';
  const uscm_drawing = uscm_drawings?.[currentZ] ?? '';
  const xeno_map = xeno_maps?.[currentZ] ?? '';
  const xeno_drawing = xeno_drawings?.[currentZ] ?? '';
  const current_map = pageIndex === 0 ? uscm_map : xeno_map;
  const current_drawing = pageIndex === 0 ? uscm_drawing : xeno_drawing;

  return (
    <Window
      width={600}
      height={800}
      theme={pageIndex === 0 ? 'ntos' : 'hive_status'}
    >
      <Window.Content scrollable>
        <Stack direction="column" fill>
          <Stack.Item basis="content" grow={0} pb={1}>
            <Tabs>
              {PAGES.map((page, i) => {
                return (
                  <Tabs.Tab
                    key={i}
                    color={page.color}
                    selected={i === pageIndex}
                    icon={page.icon}
                    onClick={() => setPageIndex(i)}
                  >
                    {page.title}
                  </Tabs.Tab>
                );
              })}
            </Tabs>
          </Stack.Item>
          <Stack.Item mx={0} basis="content">
            <PageComponent
              ckeys={pageIndex === 0 ? uscm_ckeys : xeno_ckeys}
              names={pageIndex === 0 ? uscm_names : xeno_names}
              times={pageIndex === 0 ? uscm_times : xeno_times}
              selected_map={pageIndex === 0 ? uscm_selection : xeno_selection}
              is_uscm={pageIndex === 0}
            />
          </Stack.Item>
          <Stack.Item mx={0} grow={0}>
            <div
              style={{
                justifyContent: 'center',
                textAlign: 'center',
                fontSize: '30px',
              }}
            >
              <DrawnMap
                key={current_map + last_update_time + pageIndex}
                flatImage={current_map}
                backupImage={map_fallback}
              />
              <DrawnMap
                key={current_drawing + last_update_time + pageIndex + 2} // +2 because the other page is +1
                flatImage={current_drawing}
                backupImage={map_fallback}
                showLoading={false}
              />
            </div>
          </Stack.Item>
          <Stack.Item mt={1}>
            <Flex direction="row" justify="space-between">
              <Flex.Item>
                <Button
                  icon="chevron-left"
                  width={3}
                  onClick={() => handleAdjustment(-1)}
                  disabled={currentZ === 0 || ground_zs.length < 2}
                  textAlign="left"
                />
              </Flex.Item>
              <Flex.Item>
                <Button
                  icon="chevron-right"
                  width={3}
                  onClick={() => handleAdjustment(1)}
                  disabled={
                    currentZ === ground_zs.length - 1 || ground_zs.length < 2
                  }
                  textAlign="right"
                />
              </Flex.Item>
            </Flex>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const FactionPage = (props) => {
  const { act } = useBackend();
  const { svg, ckeys, names, times, selected_map, is_uscm } = props;

  return (
    <Section
      title={is_uscm ? 'USCM Maps' : 'Xenomorph Maps'}
      buttons={
        <Button
          icon="fa-solid fa-download"
          tooltip="Attempt to send flat tacmap data for the current selection. Use this if the map is incorrectly a wiki map."
          tooltipPosition="bottom"
          ml={0.5}
          onClick={() =>
            act('recache', {
              uscm: is_uscm,
            })
          }
        >
          Fix Cache
        </Button>
      }
    >
      {Object(ckeys).map((ckey, ckey_index) => (
        <Flex
          direction="row"
          key={ckey_index}
          backgroundColor={ckey_index % 2 === 1 ? 'rgba(255,255,255,0.1)' : ''}
        >
          <Flex.Item grow={0} basis="content" mx={0.5} mt={0.8}>
            <Button.Checkbox
              textAlign="center"
              verticalAlignContent="bottom"
              checked={selected_map === ckey_index}
              disabled={selected_map === ckey_index}
              onClick={() =>
                act('change_selection', {
                  uscm: is_uscm,
                  index: ckey_index,
                })
              }
            >
              View
            </Button.Checkbox>
          </Flex.Item>
          <Flex.Item grow={1} align="center" m={1} p={0.2}>
            {names[ckey_index]} ({ckey}) - {times[ckey_index]}
          </Flex.Item>
          {ckey_index === ckeys.length - 1 && ckey !== 'DELETED' && (
            <Flex.Item grow={0} basis="content" mr={0.5} mt={0.8}>
              <Button.Confirm
                icon="trash"
                color="white"
                confirmColor="bad"
                textAlign="center"
                verticalAlignContent="bottom"
                width={6.5}
                disabled={selected_map !== ckey_index || svg === null}
                onClick={() =>
                  act('delete', {
                    uscm: is_uscm,
                    index: ckey_index,
                  })
                }
              >
                Delete
              </Button.Confirm>
            </Flex.Item>
          )}
        </Flex>
      ))}
    </Section>
  );
};
