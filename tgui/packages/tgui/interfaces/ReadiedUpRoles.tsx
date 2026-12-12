import { sortBy } from 'common/collections';
import { Fragment, useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Box, Button, Section, Table } from 'tgui/components';
import { Window } from 'tgui/layouts';

import { lobbyDepartments } from './common/lobbyDepartments';

type ReadiedUpRole = {
  title: string;
  high: number;
};

type Data = {
  readyPlayers: number;
  departments: Record<string, ReadiedUpRole[]> | null;
};

const cellPadding = { px: 1.5, py: 1 };

export const ReadiedUpRoles = () => {
  const { data } = useBackend<Data>();
  const { readyPlayers = 0, departments } = data;
  const [hideEmptyRoles, setHideEmptyRoles] = useState(true);

  const visibleDepartments = lobbyDepartments
    .map(([department, name]) => ({
      department,
      name,
      roles: sortBy(
        (departments?.[department] ?? []).filter(
          ({ high }) => !hideEmptyRoles || high > 0,
        ),
        ({ high }) => -high,
        ({ title }) => title.toLowerCase(),
      ),
    }))
    .filter(({ roles }) => roles.length > 0);

  return (
    <Window width={460} height={560}>
      <Window.Content>
        <Section
          fill
          fitted
          scrollable
          title={`${readyPlayers} ${readyPlayers === 1 ? 'player' : 'players'} ready`}
          buttons={
            <Button.Checkbox
              checked={hideEmptyRoles}
              content="Hide empty roles"
              onClick={() => setHideEmptyRoles(!hideEmptyRoles)}
            />
          }
        >
          <Table>
            <Table.Row position="sticky" top={0} backgroundColor="#353535">
              <Box as="th" {...cellPadding} textAlign="left">
                Role
              </Box>
              <Box as="th" {...cellPadding} textAlign="right" nowrap>
                High priority
              </Box>
            </Table.Row>
            {visibleDepartments.map(({ department, name, roles }) => (
              <Fragment key={department}>
                <Table.Row
                  backgroundColor="#545454"
                  className={`bg-dept-${department}`}
                >
                  <Table.Cell
                    backgroundColor="rgba(0, 0, 0, 0.3)"
                    colSpan={2}
                    fontWeight="600"
                    {...cellPadding}
                  >
                    {name}
                  </Table.Cell>
                </Table.Row>
                {roles.map((role, index) => (
                  <Table.Row
                    key={role.title}
                    className={index % 2 === 0 ? 'row-even' : 'row-odd'}
                  >
                    <Table.Cell {...cellPadding}>{role.title}</Table.Cell>
                    <Table.Cell {...cellPadding} textAlign="right">
                      {role.high}
                    </Table.Cell>
                  </Table.Row>
                ))}
              </Fragment>
            ))}
          </Table>
          {visibleDepartments.length === 0 && (
            <Box color="label" textAlign="center" p={2}>
              No roles to show.
            </Box>
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
