import type { BooleanLike } from 'common/react';
import { useBackend } from 'tgui/backend';
import {
  Box,
  Button,
  Flex,
  LabeledList,
  Section,
  Tooltip,
} from 'tgui/components';
import { Window } from 'tgui/layouts';

type DataEntry = {
  name: string;
  desc?: string;
  summary?: string;
  details?: Record<string, string>;
  cost: number;
  index: number;
  is_ammo: BooleanLike;
};

type EquipmentCategories = Record<string, DataEntry[]>;

type Data = {
  Equipment: EquipmentCategories;
  Ammo: EquipmentCategories;
  points: number;
  omnisentrygun_price: number;
  BuildQueue: { name: string; cost: number; index: number }[];
};

export const PartFabricator = () => {
  return (
    <Window width={900} height={850}>
      <Window.Content scrollable>
        <GeneralPanel />
      </Window.Content>
    </Window>
  );
};

const FabricatorPart = (props: {
  readonly part: DataEntry;
  readonly cost: number;
}) => {
  const { act } = useBackend<Data>();
  const { part, cost } = props;
  const tooltip = part.details ? (
    <>
      {part.summary && (
        <span style={{ display: 'block', marginBottom: '0.4em' }}>
          {part.summary}
        </span>
      )}
      {Object.entries(part.details).map(([label, value]) => (
        <span key={label} style={{ display: 'block' }}>
          <b>{label}:</b> {value}
        </span>
      ))}
    </>
  ) : (
    part.desc
  );

  return (
    <LabeledList.Item
      label={
        tooltip ? (
          <Tooltip content={tooltip}>
            <span>{part.name}:</span>
          </Tooltip>
        ) : (
          part.name
        )
      }
      className="underline"
      buttons={
        <Button
          icon="wrench"
          tooltip={tooltip}
          tooltipPosition="left"
          onClick={() =>
            act('produce', { index: part.index, is_ammo: part.is_ammo })
          }
        >
          Fabricate ({cost})
        </Button>
      }
    />
  );
};

const GeneralPanel = () => {
  const { act, data } = useBackend<Data>();
  const { points, omnisentrygun_price, Equipment, Ammo, BuildQueue } = data;
  return (
    <div>
      <Section title={`Points: ${points}`}>
        <Flex height="100%" direction="row">
          <Flex.Item grow={1}>
            <Section title="Equipment">
              {Object.entries(Equipment).map(
                ([categoryName, equipmentList]) => (
                  <Box key={categoryName} mb={2}>
                    <Box bold mb={1}>
                      {categoryName}
                    </Box>
                    <LabeledList>
                      {[...equipmentList]
                        .sort((a, b) => a.name.localeCompare(b.name))
                        .map((equipment) => (
                          <FabricatorPart
                            key={equipment.name}
                            part={equipment}
                            cost={equipment.cost}
                          />
                        ))}
                    </LabeledList>
                  </Box>
                ),
              )}
            </Section>
          </Flex.Item>
          <Flex.Item width="2rem" />
          <Flex.Item grow={1}>
            <Section title="Ammo">
              {Object.entries(Ammo).map(([categoryName, ammoList]) => (
                <Box key={categoryName} mb={2}>
                  <Box bold mb={1}>
                    {categoryName}
                  </Box>
                  <LabeledList>
                    {[...ammoList]
                      .sort((a, b) => a.name.localeCompare(b.name))
                      .map((ammo) => {
                        const fabricationCost =
                          ammo.name === 'A/C-49-P Air Deployable Sentry'
                            ? omnisentrygun_price
                            : ammo.cost;
                        return (
                          <FabricatorPart
                            key={ammo.name}
                            part={ammo}
                            cost={fabricationCost}
                          />
                        );
                      })}
                  </LabeledList>
                </Box>
              ))}
            </Section>
          </Flex.Item>
        </Flex>
      </Section>
      <Section title="Build Queue">
        <Flex height="100%" direction="row">
          <Flex.Item>
            <LabeledList>
              {BuildQueue.map((entry) => (
                <LabeledList.Item
                  key={entry.name}
                  label={`${entry.index}. ${entry.name}`}
                  className="underline"
                >
                  <Button
                    icon="xmark"
                    tooltip={entry.cost}
                    tooltipPosition="left"
                    onClick={() =>
                      act('cancel', {
                        index: entry.index,
                        name: entry.name,
                      })
                    }
                  />
                </LabeledList.Item>
              ))}
            </LabeledList>
          </Flex.Item>
        </Flex>
      </Section>
    </div>
  );
};
