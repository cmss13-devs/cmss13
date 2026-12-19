import type { BooleanLike } from 'common/react';
import { useBackend } from 'tgui/backend';
import { Box, Button, NoticeBox, Section, Stack } from 'tgui/components';
import { Window } from 'tgui/layouts';

type Target = {
  name: string;
  id: string;
};

type Data = {
  inflight: BooleanLike;
  ready: BooleanLike;
  first_drop: BooleanLike;
  targets: Target[];
};

export const PersonnelDropPod = () => {
  const { act, data } = useBackend<Data>();

  return (
    <Window width={520} height={440}>
      <Window.Content scrollable>
        <Section
          title="Deployment target"
          buttons={
            <Button
              icon="door-open"
              disabled={!!data.inflight}
              onClick={() => act('exit')}
            >
              Exit pod
            </Button>
          }
        >
          {data.inflight ? (
            <NoticeBox info>
              Descent in progress. Remain inside the pod.
            </NoticeBox>
          ) : !data.first_drop ? (
            <NoticeBox>
              Deployment becomes available after the first dropship lands.
            </NoticeBox>
          ) : !data.ready ? (
            <NoticeBox info>
              Landing complete. Exit the pod to deploy.
            </NoticeBox>
          ) : (
            <Box mb={1}>
              This pod is single-use. Select an RTO, APC, signal flare or CAS
              laser to land on clear ground nearby.
            </Box>
          )}
          {!!data.ready && !data.targets.length && (
            <NoticeBox>No groundside targets are available.</NoticeBox>
          )}
          <Stack vertical>
            {data.targets.map((target) => (
              <Stack.Item key={target.id}>
                <Stack align="center">
                  <Stack.Item grow>{target.name}</Stack.Item>
                  <Stack.Item>
                    <Button.Confirm
                      icon="arrow-down"
                      color="good"
                      disabled={!data.ready}
                      onClick={() => act('launch', { target: target.id })}
                    >
                      Launch
                    </Button.Confirm>
                  </Stack.Item>
                </Stack>
              </Stack.Item>
            ))}
          </Stack>
        </Section>
      </Window.Content>
    </Window>
  );
};
