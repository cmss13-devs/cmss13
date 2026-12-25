import { sortBy } from 'common/collections';
import { Fragment, useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Box, Button, Section, Table } from 'tgui/components';
import { Window } from 'tgui/layouts';

import { lobbyDepartments } from './common/lobbyDepartments';

type ReadiedUpRole = {
  title: string;
  total: number;
  high: number;
  medium: number;
  low: number;
};

type Data = {
  readyPlayers: number;
  departments: Record<string, ReadiedUpRole[]> | null;
};

const allColumns = [
  { field: 'total', label: 'Total' },
  { field: 'high', label: 'High' },
  { field: 'medium', label: 'Medium' },
  { field: 'low', label: 'Low' },
] as const;
const highOnlyColumns = [{ field: 'high', label: 'High priority' }] as const;

const cellPadding = { px: 1.5, py: 1 };
const countCellLayout = { ...cellPadding, textAlign: 'right' };

export const ReadiedUpRoles = () => {
  const { data } = useBackend<Data>();
  const { readyPlayers = 0, departments } = data;
  const [highOnly, setHighOnly] = useState(true);
  const [hideEmptyRoles, setHideEmptyRoles] = useState(true);
  const columns = highOnly ? highOnlyColumns : allColumns;
  const countField = highOnly ? 'high' : 'total';

  const visibleDepartments = lobbyDepartments
    .map(([department, name]) => ({
      department,
      name,
      roles: sortBy(
        (departments?.[department] ?? []).filter(
          (role) => !hideEmptyRoles || role[countField] > 0,
        ),
        (role) => -role[countField],
        ({ title }) => title.toLowerCase(),
      ),
    }))
    .filter(({ roles }) => roles.length > 0);

  return (
    <Window width={600} height={560}>
      <Window.Content>
        <Section
          fill
          fitted
          scrollable
          title={`${readyPlayers} ${readyPlayers === 1 ? 'player' : 'players'} ready`}
          buttons={
            <>
              <Button.Checkbox
                checked={highOnly}
                content="High only"
                onClick={() => setHighOnly(!highOnly)}
              />
              <Button.Checkbox
                checked={hideEmptyRoles}
                content="Hide empty roles"
                onClick={() => setHideEmptyRoles(!hideEmptyRoles)}
              />
            </>
          }
        >
          <Table>
            <Table.Row position="sticky" top={0} backgroundColor="#353535">
              <Box as="th" {...cellPadding} textAlign="left">
                Role
              </Box>
              {columns.map(({ field, label }) => (
                <Box key={field} as="th" {...countCellLayout} width={5} nowrap>
                  {label}
                </Box>
              ))}
            </Table.Row>
            {visibleDepartments.map(({ department, name, roles }) => (
              <Fragment key={department}>
                <Table.Row
                  backgroundColor="#545454"
                  className={`bg-dept-${department}`}
                >
                  <Table.Cell
                    backgroundColor="rgba(0, 0, 0, 0.3)"
                    colSpan={1 + columns.length}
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
                    {columns.map(({ field }) => (
                      <Table.Cell key={field} {...countCellLayout}>
                        {role[field]}
                      </Table.Cell>
                    ))}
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
