import { useEffect, useState } from 'react';
import { useBackend, useSharedState } from 'tgui/backend';
import {
  Box,
  Button,
  Divider,
  Flex,
  Icon,
  NoticeBox,
  ProgressBar,
  Section,
  Stack,
} from 'tgui/components';
import { Window } from 'tgui/layouts';

import {
  CancelLaunchButton,
  DisabledScreen,
  type DockingPort,
  InFlightCountdown,
  LaunchButton,
  LaunchCountdown,
  type NavigationProps,
  ShuttleRecharge,
} from './NavigationShuttle';

const DoorStatusEnum = {
  SHUTTLE_DOOR_BROKEN: -1,
  SHUTTLE_DOOR_UNLOCKED: 0,
  SHUTTLE_DOOR_LOCKED: 1,
} as const;

const doorControlOrder = ['port', 'aft', 'starboard'];

type DoorStatusEnums = (typeof DoorStatusEnum)[keyof typeof DoorStatusEnum];

interface DoorStatus {
  id: string;
  value: DoorStatusEnums;
  is_ramp: string; // idk how to pass a boolean. simple (....xxx, "is_ramp" = controller.is_ramp) in shuttle/helpers @ln75 is not working for some reason
}

interface AutomatedControl {
  is_automated: 0 | 1;
  hangar_lz: null | string;
  ground_lz: null | string;
}

type ShuttleRef = {
  name: string;
  id: string;
};

interface DropshipNavigationProps extends NavigationProps {
  shuttle_id: string;
  door_status: Array<DoorStatus>;
  has_flight_optimisation?: 0 | 1;
  is_flight_optimised?: 0 | 1;
  can_fly_by?: 0 | 1;
  can_set_automated?: 0 | 1;
  primary_lz?: string;
  flights_on_hold: 0 | 1;
  automated_control: AutomatedControl;
  has_flyby_skill: 0 | 1;
  playing_launch_announcement_alarm: boolean;
  can_change_shuttle: 0 | 1;
  alternative_shuttles: Array<ShuttleRef>;
}

const DropshipDoorControl = () => {
  const { data, act } = useBackend<DropshipNavigationProps>();
  const in_flight =
    data.shuttle_mode === 'called' || data.shuttle_mode === 'pre-arrival';
  const disable_door_controls = in_flight;
  return (
    <Section
      m="0"
      mb="6px"
      title="Door Controls"
      buttons={data.door_status
        .filter((x) => x.id === 'all')
        .map((x) => (
          <>
            {x.value === DoorStatusEnum.SHUTTLE_DOOR_UNLOCKED && (
              <Button
                disabled={disable_door_controls}
                width="100%"
                onClick={() =>
                  act('door-control', {
                    interaction: 'force-lock',
                    location: 'all',
                  })
                }
                icon="triangle-exclamation"
              >
                Lockdown
              </Button>
            )}

            {x.value === DoorStatusEnum.SHUTTLE_DOOR_LOCKED && (
              <Button
                disabled={disable_door_controls}
                width="100%"
                onClick={() =>
                  act('door-control', {
                    interaction: 'unlock',
                    location: 'all',
                  })
                }
                icon="triangle-exclamation"
              >
                Lift Lockdown
              </Button>
            )}
          </>
        ))}
    >
      <Stack justify="space-between" className="DoorControlStack">
        {data.door_status
          .filter((x) => x.id !== 'all')
          .sort(
            (a, b) =>
              doorControlOrder.indexOf(a.id) - doorControlOrder.indexOf(b.id),
          )
          .map((x) => {
            const name = x.id.substr(0, 1).toLocaleUpperCase() + x.id.substr(1);
            return (
              <Stack.Item key={x.id} grow>
                <>
                  {x.value === DoorStatusEnum.SHUTTLE_DOOR_BROKEN && (
                    <Button disabled icon="ban" width="100%" textAlign="center">
                      No response
                    </Button>
                  )}
                  {x.is_ramp === '0' &&
                    x.value === DoorStatusEnum.SHUTTLE_DOOR_UNLOCKED && (
                      <Button
                        disabled={disable_door_controls}
                        width="100%"
                        textAlign="center"
                        onClick={() =>
                          act('door-control', {
                            interaction: 'force-lock',
                            location: x.id,
                          })
                        }
                        icon="door-closed"
                      >
                        Lock {name}
                      </Button>
                    )}
                  {x.is_ramp === '0' &&
                    x.value === DoorStatusEnum.SHUTTLE_DOOR_LOCKED && (
                      <Button
                        disabled={disable_door_controls}
                        width="100%"
                        textAlign="center"
                        onClick={() =>
                          act('door-control', {
                            interaction: 'unlock',
                            location: x.id,
                          })
                        }
                        icon="door-open"
                      >
                        Unlock {name}
                      </Button>
                    )}
                  {x.is_ramp === '1' &&
                    x.value === DoorStatusEnum.SHUTTLE_DOOR_UNLOCKED && (
                      <Button
                        disabled={disable_door_controls}
                        width="100%"
                        textAlign="center"
                        onClick={() =>
                          act('door-control', {
                            interaction: 'force-lock',
                            location: x.id,
                          })
                        }
                        icon="door-closed"
                      >
                        Raise {name} Ramp
                      </Button>
                    )}
                  {x.is_ramp === '1' &&
                    x.value === DoorStatusEnum.SHUTTLE_DOOR_LOCKED && (
                      <Button
                        disabled={disable_door_controls}
                        width="100%"
                        textAlign="center"
                        onClick={() =>
                          act('door-control', {
                            interaction: 'unlock',
                            location: x.id,
                          })
                        }
                        icon="door-open"
                      >
                        Lower {name} Ramp
                      </Button>
                    )}
                </>
              </Stack.Item>
            );
          })}
      </Stack>
    </Section>
  );
};

export const DropshipDestinationSelection = () => {
  const { data, act } = useBackend<DropshipNavigationProps>();
  const [siteselection, setSiteSelection] = useSharedState<string | undefined>(
    'target_site',
    undefined,
  );
  const [lockedHangarDestination] = useSharedState<string | null>(
    'locked_hangar_destination',
    null,
  );
  const [lockedPlanetDestination] = useSharedState<string | null>(
    'locked_planet_destination',
    null,
  );

  // Auto-select locked destination if available
  useEffect(() => {
    if (
      !siteselection &&
      (lockedHangarDestination || lockedPlanetDestination)
    ) {
      const availableLockedDestination = data.destinations.find((dest) => {
        return (
          dest.available === 1 &&
          (dest.id === lockedHangarDestination ||
            dest.id === lockedPlanetDestination)
        );
      });
      if (availableLockedDestination) {
        setSiteSelection(availableLockedDestination.id);
        act('button-push');
      }
    }
  }, [
    data.destinations,
    lockedHangarDestination,
    lockedPlanetDestination,
    siteselection,
    setSiteSelection,
    act,
  ]);

  return (
    <Section m="0" mb="6px" title="Flight Controls">
      <Stack justify="space-evenly">
        <Stack.Item align="center">
          <CancelLaunchButton />
        </Stack.Item>
        <Stack.Item>
          <Divider vertical />
        </Stack.Item>
        <Stack.Item align="center">
          <LaunchButton />
        </Stack.Item>
      </Stack>
      <Divider />
      <Stack vertical className="DestinationSelector">
        <DestinationSelector
          options={data.destinations}
          selected={siteselection}
          showLockButtons
          onClick={(value) => {
            setSiteSelection(value);
            act('button-push');
          }}
        />
      </Stack>
    </Section>
  );
};

interface DestinationProps {
  readonly options: DockingPort[];
  readonly onClick: (value: string) => void;
  readonly selected?: string;
  readonly applyFilter?: boolean;
  readonly availableOnly?: boolean;
  readonly showLockButtons?: boolean;
}

const DestinationSelector = (props: DestinationProps) => {
  const { data } = useBackend<DropshipNavigationProps>();
  const [lockedHangarDestination, setLockedHangarDestination] = useSharedState<
    string | null
  >('locked_hangar_destination', null);
  const [lockedPlanetDestination, setLockedPlanetDestination] = useSharedState<
    string | null
  >('locked_planet_destination', null);

  const toggleLockDestination = (destinationId: string) => {
    const destination = data.destinations.find(
      (dest) => dest.id === destinationId,
    );
    const isHangar = destination
      ? destination.name.toLowerCase().includes('hangar')
      : false;

    if (isHangar) {
      if (lockedHangarDestination === destinationId) {
        setLockedHangarDestination(null);
      } else {
        setLockedHangarDestination(destinationId);
      }
    } else {
      if (lockedPlanetDestination === destinationId) {
        setLockedPlanetDestination(null);
      } else {
        setLockedPlanetDestination(destinationId);
      }
    }
  };

  return (
    <>
      {props.options
        .filter((x) => (props.applyFilter === false ? true : x.available === 1))
        .map((x) => (
          <Stack.Item key={x.id}>
            <Flex align="center">
              {props.selected === x.id && (
                <>
                  <Flex.Item>
                    <Icon name="play" />
                  </Flex.Item>
                  <Flex.Item>
                    <Box width={1} />
                  </Flex.Item>
                </>
              )}
              <Flex.Item grow={1}>
                <Button
                  disabled={
                    props.availableOnly === false ? false : x.available === 0
                  }
                  icon={x.id === data.primary_lz ? 'home' : undefined}
                  iconPosition="right"
                  onClick={() => props.onClick(x.id)}
                >
                  {x.name}
                </Button>
              </Flex.Item>
              {props.showLockButtons && (
                <Flex.Item>
                  <Button
                    icon={
                      lockedHangarDestination === x.id ||
                      lockedPlanetDestination === x.id
                        ? 'lock'
                        : 'unlock'
                    }
                    color={
                      lockedHangarDestination === x.id ||
                      lockedPlanetDestination === x.id
                        ? 'good'
                        : 'transparent'
                    }
                    onClick={() => toggleLockDestination(x.id)}
                    tooltip={
                      lockedHangarDestination === x.id ||
                      lockedPlanetDestination === x.id
                        ? `Locked: Auto-select ${x.name}`
                        : `Lock ${x.name} for auto-selection`
                    }
                  />
                </Flex.Item>
              )}
            </Flex>
          </Stack.Item>
        ))}
    </>
  );
};

export const TouchdownCooldown = () => {
  const { data } = useBackend<NavigationProps>();
  return (
    <Section
      m="0"
      mb="6px"
      title={`Final Approach: ${data.target_destination}`}
    >
      <div className="InFlightCountdown">
        <Stack vertical>
          <Stack.Item>
            <span>
              Time until landing: <u>T-{data.flight_time}s</u>.
            </span>
          </Stack.Item>
          <Stack.Item>
            <ProgressBar
              maxValue={data.max_pre_arrival_duration}
              value={data.flight_time}
            >
              T-{data.flight_time}s
            </ProgressBar>
          </Stack.Item>
        </Stack>
      </div>
    </Section>
  );
};

const AutopilotConfig = () => {
  const { data, act } = useBackend<DropshipNavigationProps>();
  const [automatedHangar, setAutomatedHangar] = useSharedState<
    string | undefined
  >('autopilot_hangar', undefined);
  const [automatedLZ, setAutomatedLZ] = useSharedState<string | undefined>(
    'autopilot_groundside',
    undefined,
  );
  const [lockedHangarDestination] = useSharedState<string | null>(
    'locked_hangar_destination',
    null,
  );
  const [lockedPlanetDestination] = useSharedState<string | null>(
    'locked_planet_destination',
    null,
  );

  // Auto-select locked destinations for autopilot
  useEffect(() => {
    if (!automatedHangar && lockedHangarDestination) {
      const lockedHangar = data.destinations.find(
        (dest) => dest.id === lockedHangarDestination,
      );
      if (lockedHangar) {
        setAutomatedHangar(lockedHangar.id);
      }
    }
    if (!automatedLZ && lockedPlanetDestination) {
      const lockedLZ = data.destinations.find(
        (dest) => dest.id === lockedPlanetDestination,
      );
      if (lockedLZ) {
        setAutomatedLZ(lockedLZ.id);
      }
    }
  }, [
    data.destinations,
    lockedHangarDestination,
    lockedPlanetDestination,
    automatedHangar,
    automatedLZ,
    setAutomatedHangar,
    setAutomatedLZ,
  ]);

  return (
    <Section
      m="0"
      mb="6px"
      title="Autopilot Control"
      buttons={
        <>
          {data.automated_control.is_automated === 0 && (
            <Button
              onClick={() =>
                act('set-automate', {
                  hangar_id: automatedHangar,
                  ground_id: automatedLZ,
                  delay: 30,
                })
              }
            >
              Enable
            </Button>
          )}
          {data.automated_control.is_automated === 1 && (
            <Button onClick={() => act('disable-automate')}>Disable</Button>
          )}
        </>
      }
    >
      <Stack vertical className="DestinationSelector">
        <Stack.Item>From</Stack.Item>
        <DestinationSelector
          options={data.destinations.filter((x) =>
            data.automated_control.is_automated
              ? x.id === data.automated_control.hangar_lz
              : true,
          )}
          selected={automatedHangar}
          applyFilter={false}
          availableOnly={false}
          showLockButtons
          onClick={(value) => {
            setAutomatedHangar(value);
            act('button-push');
          }}
        />
        <Stack.Item>
          <hr />
        </Stack.Item>
        <Stack.Item>To</Stack.Item>
        <DestinationSelector
          options={data.destinations.filter((x) =>
            data.automated_control.is_automated
              ? x.id === data.automated_control.ground_lz
              : true,
          )}
          selected={automatedLZ}
          applyFilter={false}
          availableOnly={false}
          showLockButtons
          onClick={(value) => {
            setAutomatedLZ(value);
            act('button-push');
          }}
        />
      </Stack>
    </Section>
  );
};

const StopLaunchAnnouncementAlarm = () => {
  const { act } = useBackend<NavigationProps>();
  return (
    <Button
      icon="ban"
      onClick={() => {
        act('stop_playing_launch_announcement_alarm');
        act('button-push');
      }}
    >
      Stop Alarm
    </Button>
  );
};

const PlayLaunchAnnouncementAlarm = () => {
  const { act } = useBackend<NavigationProps>();
  return (
    <Button
      icon="rocket"
      onClick={() => {
        act('play_launch_announcement_alarm');
        act('button-push');
      }}
    >
      Start Alarm
    </Button>
  );
};

const LaunchAnnouncementAlarm = () => {
  const { data } = useBackend<DropshipNavigationProps>();
  return (
    <Section
      m="0"
      fitted
      title="Launch Announcement Alarm"
      buttons={
        !data.playing_launch_announcement_alarm ? (
          <PlayLaunchAnnouncementAlarm />
        ) : (
          <StopLaunchAnnouncementAlarm />
        )
      }
    />
  );
};

const DropshipButton = (props: {
  readonly shipId: string;
  readonly shipName: string;
  readonly disable: boolean;
  readonly onClick: () => void;
}) => {
  const { act, data } = useBackend<DropshipNavigationProps>();
  const match = props.shipId === data.shuttle_id;

  return (
    <Button
      width="30%"
      textAlign="center"
      disabled={match || props.disable}
      onClick={() => {
        act('change_shuttle', { new_shuttle: props.shipId });
        act('button-push');
        props.onClick();
      }}
    >
      {match && '['}
      {props.shipName}
      {match && ']'}
    </Button>
  );
};

const DropshipSelector = () => {
  const { data } = useBackend<DropshipNavigationProps>();
  const [refreshTimeout, setRefreshTimeout] = useState<
    NodeJS.Timeout | undefined
  >(undefined);

  useEffect(() => {
    if (refreshTimeout) {
      return () => clearTimeout(refreshTimeout);
    }
    return () => {};
  }, [refreshTimeout]);

  return (
    <Section m="0" mb="6px" title="Select Dropship">
      <Stack justify="space-evenly">
        {data.alternative_shuttles
          .sort((a, b) => a.id.localeCompare(b.id))
          .map((x) => (
            <DropshipButton
              key={x.id}
              shipId={x.id}
              shipName={x.name}
              disable={refreshTimeout !== undefined}
              onClick={() => {
                const freeze = setTimeout(
                  () => setRefreshTimeout(undefined),
                  2000,
                );
                setRefreshTimeout(freeze);
              }}
            />
          ))}
      </Stack>
    </Section>
  );
};

const RenderScreen = () => {
  const { data } = useBackend<DropshipNavigationProps>();
  return (
    <Section fill scrollable>
      {data.alternative_shuttles.length > 0 && <DropshipSelector />}
      {data.flights_on_hold ? (
        <NoticeBox warning>
          Flight clearance withheld pending Serica deployment orders.
        </NoticeBox>
      ) : (
        data.shuttle_mode === 'idle' && <DropshipDestinationSelection />
      )}
      {data.shuttle_mode === 'idle' && data.can_set_automated === 1 && (
        <AutopilotConfig />
      )}
      {data.shuttle_mode === 'igniting' && <LaunchCountdown />}
      {data.shuttle_mode === 'pre-arrival' && <TouchdownCooldown />}
      {data.shuttle_mode === 'recharging' && <ShuttleRecharge />}
      {data.shuttle_mode === 'recharging' && data.can_set_automated === 1 && (
        <AutopilotConfig />
      )}
      {data.shuttle_mode === 'called' && data.target_destination && (
        <InFlightCountdown />
      )}
      {data.shuttle_mode === 'called' && !data.target_destination && (
        <DropshipDestinationSelection />
      )}
      {data.door_status.length > 0 && <DropshipDoorControl />}
      {data.alternative_shuttles.length === 0 && <LaunchAnnouncementAlarm />}
    </Section>
  );
};

const DropshipDisabledScreen = () => {
  const { data } = useBackend<DropshipNavigationProps>();
  return (
    <>
      {data.alternative_shuttles.length > 0 && <DropshipSelector />}
      <DisabledScreen />
    </>
  );
};

export const DropshipFlightControl = () => {
  const { data } = useBackend<DropshipNavigationProps>();
  return (
    <Window theme="crtgreen" height={550} width={700}>
      <Window.Content className="NavigationMenu">
        {data.is_disabled === 0 ? <RenderScreen /> : <DropshipDisabledScreen />}
      </Window.Content>
    </Window>
  );
};
